import { BadGatewayException, BadRequestException, ConflictException, GoneException, Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { randomBytes } from 'crypto';
import { bosDate, indiaNow } from '../bus/bus-time';
import { BosHotelClient, field } from './bos-hotel.client';
import { toPaise, toRupees } from './hotel-pricing';

type Row = Record<string, any>;

/** A place to stay in: a city, or one hotel picked by name. `label` is the exact BOS text, e.g. "Goa,Goa,India". */
export type HotelPlace = { key: 'City' | 'Hotel'; label: string; name: string; region: string };
export type StayRoom = { adults: number };
export type Stay = { key: 'City' | 'Hotel'; place: string; name: string; checkIn: string; checkOut: string; nights: number; rooms: StayRoom[] };

export type HotelCard = {
  id: string;
  name: string;
  address: string;
  city: string;
  area: string;
  stars: number;
  photo: string;
  facilities: string[];
  /** Whole stay (all nights, all rooms) with the hotel's tax, before our fee. */
  total: number;
  tax: number;
  checkInTime: string;
  checkOutTime: string;
};

export type HotelPlan = {
  id: string;
  name: string;
  /** One line per room, when BOS joins them with " | ". */
  rooms: string[];
  inclusions: string[];
  breakfast: boolean;
  policy: string[];
  info: string;
  total: number;
  tax: number;
};

export type HotelDetail = HotelCard & { about: string[]; amenities: string[]; photos: string[]; importantInfo: string; plans: HotelPlan[] };

type StoredSearch = { id: string; at: number; stay: Stay; searchKey: string; searchID: string; hotels: HotelCard[]; keys: Map<string, string> };
type StoredDetail = { at: number; detail: HotelDetail; plans: Map<string, string> };

const SEARCH_FRESH_MS = 5 * 60_000;
/** A traveller can keep using a result page this long; room prices are always read live before booking. */
const SEARCH_KEEP_MS = 30 * 60_000;
/** Shown at once while a fresh copy loads behind it. Room prices are always read live before booking. */
const SEARCH_SERVE_MS = 15 * 60_000;
/** The stay the website offers first (a week out, two nights, two adults) is searched ahead this often. */
const WARM_EVERY_MS = 12 * 60_000;
const WARM_CITIES = 8;
const DETAIL_FRESH_MS = 5 * 60_000;
const PLACES_FRESH_MS = 24 * 3_600_000;
/** BOS sends the first few hotels, then the rest through HotelSearchMore. */
const MAX_MORE_PAGES = 6;

/** Shown before anything is typed. Labels checked against HotelSearchByName. */
export const POPULAR_PLACES: HotelPlace[] = [
  ['Goa', 'Goa,Goa,India'],
  ['Mumbai', 'Mumbai,Maharashtra,India'],
  ['New Delhi', 'New delhi,Delhi,India'],
  ['Bengaluru', 'Bengaluru,Karnataka,India'],
  ['Jaipur', 'Jaipur,Rajasthan,India'],
  ['Udaipur', 'Udaipur,Rajasthan,India'],
  ['Chennai', 'Chennai,Tamil Nadu,India'],
  ['Pune', 'Pune,Maharashtra,India'],
  ['Manali', 'Manali,Himachal Pradesh,India'],
  ['Shimla', 'Shimla,Himachal Pradesh,India'],
  ['Agra', 'Agra,Uttar Pradesh,India'],
  ['Varanasi', 'Varanasi,Uttar Pradesh,India'],
  ['Rishikesh', 'Rishikesh,Uttarakhand,India'],
  ['Kolkata', 'Kolkata,West Bengal,India'],
  ['Ooty', 'Ooty,Tamil Nadu,India'],
].map(([name, label]) => ({ key: 'City' as const, label, name, region: regionOf(label) }));

@Injectable()
export class HotelService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(HotelService.name);
  private warmTimers: NodeJS.Timeout[] = [];
  private warming: Promise<void> | null = null;
  private readonly places = new Map<string, { at: number; rows: HotelPlace[] }>();
  private readonly searches = new Map<string, StoredSearch>();
  private readonly searching = new Map<string, Promise<StoredSearch>>();
  private readonly details = new Map<string, StoredDetail>();

  constructor(private readonly bos: BosHotelClient) {}

  onModuleInit() {
    this.warmTimers = [setTimeout(() => void this.warm(), 15_000), setInterval(() => void this.warm(), WARM_EVERY_MS)];
  }

  onModuleDestroy() {
    for (const t of this.warmTimers) clearTimeout(t);
  }

  /** Searches the popular cities for the website's first stay, two at a time, so the first visitor does not wait. */
  private warm() {
    if (this.warming) return this.warming;
    const checkIn = addDays(indiaNow().date, 7);
    const queue = POPULAR_PLACES.slice(0, WARM_CITIES).map((p) => this.stayOf({ key: 'City', place: p.label, checkIn, checkOut: addDays(checkIn, 2), rooms: [{ adults: 2 }] }));
    const worker = async () => {
      for (let stay = queue.shift(); stay; stay = queue.shift()) {
        const id = JSON.stringify(stay);
        const hit = this.latest(id);
        if (hit && Date.now() - hit.at < SEARCH_FRESH_MS) continue;
        await this.load(id, stay, true).catch(() => undefined);
      }
    };
    this.warming = Promise.all([worker(), worker()])
      .then(() => undefined)
      .catch((error: unknown) => this.logger.warn(`Hotel warm-up failed: ${String(error)}`))
      .finally(() => (this.warming = null));
    return this.warming;
  }

  private latest(id: string) {
    return [...this.searches.values()].reverse().find((s) => JSON.stringify(s.stay) === id && Date.now() - s.at < SEARCH_SERVE_MS) ?? null;
  }

  private load(id: string, stay: Stay, quiet = false) {
    const running = this.searching.get(id) ?? this.runSearch(stay, quiet).finally(() => this.searching.delete(id));
    this.searching.set(id, running);
    return running;
  }

  private stayOf(input: { key: 'City' | 'Hotel'; place: string; checkIn: string; checkOut: string; rooms: StayRoom[] }): Stay {
    const nights = Math.round((Date.parse(input.checkOut) - Date.parse(input.checkIn)) / 86_400_000);
    return { key: input.key, place: input.place.trim(), name: input.place.split(',')[0].trim(), checkIn: input.checkIn, checkOut: input.checkOut, nights, rooms: input.rooms.map((r) => ({ adults: r.adults })) };
  }

  environment() {
    return this.bos.environment();
  }

  /** Indian cities matching the text; popular cities when it is empty. */
  async findPlaces(query: string): Promise<HotelPlace[]> {
    const q = query.trim().toLowerCase().replace(/\s+/g, ' ');
    if (q.length < 2) return POPULAR_PLACES;
    const hit = this.places.get(q);
    if (hit && Date.now() - hit.at < PLACES_FRESH_MS) return hit.rows;
    const result = await this.bos.call('HotelSearchByName', { SearchInput: q }, 20_000, true);
    if (!result.ok) {
      const popular = POPULAR_PLACES.filter((p) => p.name.toLowerCase().startsWith(q));
      if (result.kind === 'rejected' && /no (record|data|result|destination)|not found/i.test(result.message)) return popular;
      if (popular.length) return popular;
      throw new BadGatewayException('Places could not be loaded right now. Please try again.');
    }
    const seen = new Set<string>();
    const rows = list(field(result.data, 'destinationList'))
      // Searching by one hotel's name answers "No hotels available" on BOS, so only cities are offered.
      .filter((d) => text(d.countryCode).toUpperCase() === 'IN' && text(d.key) === 'City' && text(d.label))
      .map((d) => ({ key: text(d.key) as 'City' | 'Hotel', label: text(d.label), name: text(d.label).split(',')[0].trim(), region: regionOf(text(d.label)) }))
      .filter((p) => !seen.has(`${p.key}|${p.label}`) && seen.add(`${p.key}|${p.label}`))
      .slice(0, 12);
    if (this.places.size > 500) this.places.clear();
    this.places.set(q, { at: Date.now(), rows });
    return rows;
  }

  async search(input: { key: 'City' | 'Hotel'; place: string; checkIn: string; checkOut: string; rooms: StayRoom[] }) {
    const today = indiaNow().date;
    const last = addDays(today, 365);
    if (!isDay(input.checkIn) || input.checkIn < today || input.checkIn > last) throw new BadRequestException('Choose a check-in date within the next year.');
    if (!isDay(input.checkOut) || input.checkOut <= input.checkIn) throw new BadRequestException('Check-out has to be after check-in.');
    const stay = this.stayOf(input);
    if (stay.nights > 30) throw new BadRequestException('You can book up to 30 nights at a time.');

    const id = JSON.stringify(stay);
    let found = this.latest(id);
    if (found && Date.now() - found.at > SEARCH_FRESH_MS) this.load(id, stay, true).catch(() => undefined);
    if (!found) found = await this.load(id, stay);
    return { searchId: found.id, environment: this.bos.environment(), stay: found.stay, hotels: found.hotels };
  }

  private async runSearch(stay: Stay, quiet = false) {
    const result = await this.bos.call('HotelSearch', {
      CheckInDate: bosDate(stay.checkIn),
      CheckOutDate: bosDate(stay.checkOut),
      HotelRoomDetail: stay.rooms.map((r) => ({ AdultCount: r.adults, ChildCount: 0, Child1Age: '0', Child2Age: '0' })),
      Key: stay.key,
      Origin: stay.place,
      RoomCount: stay.rooms.length,
      TravelType: 0,
    }, 60_000, quiet);
    if (!result.ok && !(result.kind === 'rejected' && /no hotel|not available|no (record|data|result)|not found/i.test(result.message))) {
      throw new BadGatewayException('Hotels could not be loaded right now. Please try again in a few minutes.');
    }
    const data: Row = result.ok ? result.data : {};
    const stored: StoredSearch = {
      id: randomBytes(9).toString('base64url'),
      at: Date.now(),
      stay,
      searchKey: text(field(data, 'searchKey')),
      searchID: text(field(data, 'searchID')),
      hotels: [],
      keys: new Map(),
    };
    const add = (rows: Row[]) => {
      for (const raw of rows) {
        const card = readCard(raw);
        if (!card || stored.keys.has(card.id)) continue;
        stored.hotels.push(card);
        stored.keys.set(card.id, text(raw.hotelKey));
      }
    };
    add(list(field(data, 'hotelDetails')));
    let more = yes(field(data, 'moreHotels'));
    for (let page = 0; more && page < MAX_MORE_PAGES && stored.searchKey && stored.searchID; page++) {
      const next = await this.bos.call('HotelSearchMore', { SearchID: stored.searchID, SearchKey: stored.searchKey }, 45_000, true);
      if (!next.ok) break;
      const rows = list(field(next.data, 'hotelDetails'));
      add(rows);
      more = rows.length > 0 && yes(field(next.data, 'moreHotels'));
    }
    stored.hotels.sort((a, b) => a.total - b.total);
    const now = Date.now();
    for (const [key, s] of this.searches) if (now - s.at > SEARCH_KEEP_MS || this.searches.size > 300) this.searches.delete(key);
    this.searches.set(stored.id, stored);
    return stored;
  }

  /** The hotel a visitor picked, from our own copy of the search, so names and keys cannot be edited in the browser. */
  pick(searchId: string, hotelId: string) {
    const search = this.searches.get(searchId);
    const hotel = search?.hotels.find((h) => h.id === hotelId);
    const hotelKey = search?.keys.get(hotelId);
    if (!search || !hotel || !hotelKey || Date.now() - search.at > SEARCH_KEEP_MS) throw new GoneException('These results are old now. Please search again.');
    return { search, hotel, hotelKey };
  }

  /** Rooms and prices for one hotel. `fresh` skips the short cache, for the price check before booking. */
  async detail(searchId: string, hotelId: string, fresh = false) {
    const { search, hotel, hotelKey } = this.pick(searchId, hotelId);
    const cacheKey = `${searchId}|${hotelId}`;
    const hit = this.details.get(cacheKey);
    if (!fresh && hit && Date.now() - hit.at < DETAIL_FRESH_MS) return { search, ...hit };

    const result = await this.bos.call('HotelDetails', { HotelKey: hotelKey, SearchKey: search.searchKey });
    if (!result.ok) {
      if (result.kind === 'rejected') throw new ConflictException('Rooms at this hotel are not available any more. Please pick another hotel.');
      throw new BadGatewayException('Rooms could not be loaded. Please try again.');
    }
    const data: Row = result.data;
    const plans = new Map<string, string>();
    const planRows: HotelPlan[] = [];
    for (const raw of list(field(data, 'hotelRatePlanDetails'))) {
      const plan = readPlan(raw, String(planRows.length + 1));
      if (!plan) continue;
      planRows.push(plan);
      plans.set(plan.id, text(raw.rateplanId));
    }
    if (!planRows.length) throw new ConflictException('Rooms at this hotel are not available any more. Please pick another hotel.');
    planRows.sort((a, b) => a.total - b.total);

    const gallery = list(field(data, 'hotelGallery')).map((g) => photoUrl(g.imageURL)).filter(Boolean);
    const detail: HotelDetail = {
      ...hotel,
      name: text(field(data, 'hotelName')) || hotel.name,
      photo: photoUrl(field(data, 'hotelImage')) || hotel.photo,
      about: paragraphs(field(data, 'aboutHotel')),
      amenities: unique(text(field(data, 'amenities')).split(/\s*,\s*/)).slice(0, 40),
      photos: unique([hotel.photo, ...gallery].filter(Boolean)).slice(0, 30),
      importantInfo: paragraphs(field(data, 'importantInformation')).join('\n'),
      // Lowest price follows the rooms we can really sell.
      total: planRows[0].total,
      tax: planRows[0].tax,
      plans: planRows,
    };
    const stored: StoredDetail = { at: Date.now(), detail, plans };
    if (this.details.size > 500) this.details.clear();
    this.details.set(cacheKey, stored);
    return { search, ...stored };
  }
}

function regionOf(label: string) {
  return label
    .split(',')
    .slice(1)
    .map((p) => p.trim())
    .filter((p) => p && p.toLowerCase() !== 'india')
    .join(', ');
}

function list(value: unknown): Row[] {
  return Array.isArray(value) ? value.filter((v) => v && typeof v === 'object') : [];
}

const text = (value: unknown) => (value == null ? '' : String(value).trim());
const yes = (value: unknown) => value === true || /^(true|1)$/i.test(text(value));
const unique = (values: string[]) => [...new Set(values.map((v) => v.trim()).filter(Boolean))];
const isDay = (v: string) => /^\d{4}-\d{2}-\d{2}$/.test(v) && new Date(`${v}T00:00:00Z`).toISOString().slice(0, 10) === v;
const addDays = (iso: string, days: number) => new Date(Date.parse(`${iso}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);
const money = (value: unknown) => toRupees(toPaise(value));

/** BOS photo links come with spaces and sometimes plain http. */
function photoUrl(value: unknown) {
  const url = text(value).replace(/^http:\/\//i, 'https://');
  return /^https:\/\/[^\s"'<>]+$/i.test(url) ? url : '';
}

const ENTITIES: Record<string, string> = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ', '#39': "'" };

/** The hotel text is HTML. Keep one line per paragraph, nothing else. */
function paragraphs(value: unknown) {
  return text(value)
    .replace(/<\s*(br|\/p|\/li|\/div|\/h\d)\s*\/?>/gi, '\n')
    .replace(/<[^>]*>/g, '')
    .replace(/&(#?\w+);/g, (m, name: string) => ENTITIES[name.toLowerCase()] ?? m)
    .split('\n')
    .map((line) => line.replace(/\s+/g, ' ').trim())
    .filter(Boolean)
    .slice(0, 40);
}

function readCard(raw: Row): HotelCard | null {
  const id = text(raw.hotelId);
  const total = money(raw.totalAmount);
  if (!/^[\w-]{1,40}$/.test(id) || !text(raw.hotelKey) || total <= 0) return null;
  // BOS addresses often have empty parts, like "Vagator Beach Rd, ,Goa,India".
  const address = text(raw.address)
    .split(',')
    .map((p) => p.trim())
    .filter(Boolean)
    .join(', ');
  const city = text(raw.city);
  return {
    id,
    name: text(raw.hotelName) || 'Hotel',
    address,
    city,
    area: text(raw.location) || address.split(',').slice(-3, -2)[0]?.trim() || city,
    stars: Math.min(5, Math.max(0, Math.round(Number(raw.starCategoryId) || 0))),
    photo: photoUrl(raw.hotelImage),
    facilities: unique(list(raw.hotelFacilities).map((f) => text(f.facilityName))).slice(0, 12),
    total,
    tax: money(raw.lowestRateTax),
    checkInTime: text(raw.checkInTime),
    checkOutTime: text(raw.checkOutTime),
  };
}

/** BOS has not documented the policy rows yet, so every simple value is kept as text. */
function policyLine(value: unknown) {
  if (value == null) return '';
  if (typeof value !== 'object') return text(value);
  return Object.values(value as Row)
    .filter((v) => v != null && typeof v !== 'object' && text(v))
    .map(text)
    .join(', ');
}

function readPlan(raw: Row, id: string): HotelPlan | null {
  const total = money(raw.total_Amount);
  if (!text(raw.rateplanId) || total <= 0) return null;
  const name = text(raw.hotelRoomTypeDesc) || 'Room';
  const inclusions = unique(text(raw.inclusion).split(/\s*,\s*/));
  const info = text(raw.additionalInfo);
  return {
    id,
    name: unique(name.split('|'))[0] ?? name,
    rooms: name.split('|').map((r) => r.trim()).filter(Boolean),
    inclusions,
    breakfast: inclusions.some((i) => /breakfast/i.test(i) && !/surcharge|extra|paid/i.test(i)),
    policy: [...(Array.isArray(raw.cancellationPolicy) ? raw.cancellationPolicy : []), ...(Array.isArray(raw.cancellationCharges) ? raw.cancellationCharges : [])].map(policyLine).filter(Boolean),
    // BOS often repeats the inclusions here as one line.
    info: info && info !== '-' && !unique(info.split(',')).every((part) => inclusions.includes(part)) ? info : '',
    total,
    tax: money(raw.tax),
  };
}
