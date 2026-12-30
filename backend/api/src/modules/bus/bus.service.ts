import { BadGatewayException, BadRequestException, ConflictException, GoneException, Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { randomBytes } from 'crypto';
import { BosBusClient } from './bos-bus.client';
import { AVAILABLE_ROUTES, POPULAR_BUS_CITIES } from './bus-cities';
import { toPaise, toRupees } from './bus-pricing';
import { bosDate, indiaNow, readClock } from './bus-time';

type Row = Record<string, any>;
export type BusCity = { id: string; name: string };
export type BusStop = { id: string; name: string; address: string; landmark: string; contact: string; time: string };
export type BusSeat = {
  number: string;
  row: number;
  column: number;
  deck: 'lower' | 'upper';
  length: number;
  width: number;
  available: boolean;
  ladies: boolean;
  price: number;
};

export type BusOffer = {
  id: string;
  operator: string;
  type: string;
  ac: boolean;
  sleeper: boolean;
  seater: boolean;
  depart: string;
  arrive: string;
  durationMinutes: number;
  seatsLeft: number;
  fromPrice: number;
  boarding: BusStop[];
  dropping: BusStop[];
  dropRequired: boolean;
  mTicket: boolean;
  policy: string;
};

type StoredSearch = { id: string; at: number; searchKey: string; date: string; from: BusCity; to: BusCity; offers: BusOffer[]; keys: Map<string, string> };

const SEARCH_FRESH_MS = 3 * 60_000;
/**
 * A result this old is still shown at once while a fresh copy loads in the background, so a
 * traveller never waits ten seconds for BOS. Seats and prices are read live on the seat map.
 */
const SEARCH_SERVE_MS = 15 * 60_000;
/** Popular routes are searched ahead of time this often, so most searches answer from memory. */
const WARM_EVERY_MS = 10 * 60_000;
/** A traveller can keep using a result page this long; the seat map itself is always read live. */
const SEARCH_KEEP_MS = 30 * 60_000;
const CITIES_FRESH_MS = 24 * 3_600_000;
/** The "available now" list is checked again after this long, and only while people are visiting the bus page. */
const AVAILABLE_FRESH_MS = 10 * 60_000;
/** Routes are dropped before their search expires, so "Select seats" still works for someone reading the list. */
const AVAILABLE_KEEP_MS = 20 * 60_000;
/** A route without buses is left alone for an hour. */
const EMPTY_ROUTE_MS = 60 * 60_000;

/** Spellings people type that the BOS list does not have. */
const ALSO: Record<string, string> = {
  solapur: '106', bengaluru: '7', mysuru: '926', belagavi: '695', bombay: '4', panjim: '102', sambhajinagar: 'Aurangabad', thiruvananthapuram: 'Trivandrum', mangaluru: 'Mangalore', calcutta: '163', hubballi: '898',
};

@Injectable()
export class BusService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(BusService.name);
  private cities: { at: number; rows: BusCity[]; byId: Map<string, string> } | null = null;
  private citiesLoading: Promise<void> | null = null;
  private readonly searches = new Map<string, StoredSearch>();
  private readonly searching = new Map<string, Promise<StoredSearch>>();
  private readonly available = new Map<string, StoredSearch>();
  private readonly emptyRoutes = new Map<string, number>();
  private availableAt = 0;
  private availableRunning: Promise<void> | null = null;

  private warmTimers: NodeJS.Timeout[] = [];

  constructor(private readonly bos: BosBusClient) {}

  onModuleInit() {
    if (this.bos.environment() === 'mock') return;
    this.warmTimers = [setTimeout(() => this.warm(), 5_000), setInterval(() => this.warm(), WARM_EVERY_MS)];
  }

  onModuleDestroy() {
    for (const t of this.warmTimers) clearTimeout(t);
  }

  /** Checks the popular routes once; does nothing while a check is already running. */
  private warm() {
    if (this.availableRunning) return this.availableRunning;
    this.availableRunning = this.checkRoutes()
      .catch((error: unknown) => this.logger.warn(`Available buses check failed: ${String(error)}`))
      .finally(() => {
        this.availableAt = Date.now();
        this.availableRunning = null;
      });
    return this.availableRunning;
  }

  async findCities(query: string) {
    const q = query.trim().toLowerCase();
    if (!q) return POPULAR_BUS_CITIES.map(([id, name]) => ({ id: String(id), name }));
    const { rows } = await this.loadCities();
    const best = new Map<string, { rank: number; city: BusCity }>();
    const offer = (city: BusCity, rank: number) => {
      const old = best.get(city.id);
      if (!old || rank < old.rank) best.set(city.id, { rank, city });
    };
    for (const city of rows) {
      const name = city.name.toLowerCase();
      // Pickup points, bypasses and tour packages share the list with real cities; show them last.
      const minor = /by ?pass|tour|package|darshan|airport|drop|site ?seeing/.test(name) ? 4 : 0;
      if (name === q) offer(city, 0);
      else if (name.startsWith(q)) offer(city, 1 + minor + (POPULAR_IDS.has(city.id) ? -0.5 : 0));
      else if (name.includes(` ${q}`) || name.includes(`(${q}`)) offer(city, 2 + minor);
      else if (q.length > 2 && name.includes(q)) offer(city, 3 + minor);
    }
    for (const [spelling, target] of Object.entries(ALSO)) {
      if (!spelling.startsWith(q)) continue;
      const city = rows.find((c) => c.id === target || c.name === target);
      if (city) offer(city, 0.2);
    }
    return [...best.values()]
      .sort((a, b) => a.rank - b.rank || a.city.name.length - b.city.name.length || a.city.name.localeCompare(b.city.name))
      .slice(0, 12)
      .map((r) => r.city);
  }

  /** Every bus we know is on sale now, by route. Answers at once; `checking` means more routes may follow. */
  listAvailable() {
    if (Date.now() - this.availableAt > AVAILABLE_FRESH_MS) void this.warm();
    const today = indiaNow().date;
    const routes = [...this.available.values()]
      .filter((s) => Date.now() - s.at < AVAILABLE_KEEP_MS && s.date > today)
      .sort((a, b) => b.offers.length - a.offers.length)
      .map((s) => ({
        searchId: s.id,
        from: s.from,
        to: s.to,
        date: s.date,
        // Stops and policy come with the seat map, so the list stays small.
        buses: s.offers.map(({ id, operator, type, ac, sleeper, seater, depart, arrive, durationMinutes, seatsLeft, fromPrice }) => ({ id, operator, type, ac, sleeper, seater, depart, arrive, durationMinutes, seatsLeft, fromPrice })),
      }));
    return { environment: this.bos.environment(), checking: this.availableRunning !== null, routes };
  }

  /** Looks at each route for tomorrow, then the day after. Three at a time, so BOS is not flooded. */
  private async checkRoutes() {
    const today = Date.parse(indiaNow().date);
    const dates = [1, 2].map((n) => new Date(today + n * 86_400_000).toISOString().slice(0, 10));
    const queue = AVAILABLE_ROUTES.map(([from, to]) => [String(from), String(to)]);
    const worker = async () => {
      for (let next = queue.shift(); next; next = queue.shift()) {
        const [from, to] = next;
        const route = `${from}|${to}`;
        if (Date.now() - (this.emptyRoutes.get(route) ?? 0) < EMPTY_ROUTE_MS) continue;
        let failed = false;
        let found: StoredSearch | null = null;
        for (const date of dates) {
          const result = await this.runSearch(from, to, date, true).catch(() => null);
          if (!result) failed = true;
          else if (result.offers.length) {
            found = result;
            break;
          }
        }
        if (found) this.available.set(route, found);
        else if (!failed) {
          this.available.delete(route);
          this.emptyRoutes.set(route, Date.now());
        }
      }
    };
    await Promise.all([worker(), worker(), worker()]);
  }

  async search(fromId: string, toId: string, date: string) {
    if (fromId === toId) throw new BadRequestException('Choose two different cities.');
    const today = indiaNow().date;
    const last = new Date(Date.parse(today) + 90 * 86_400_000).toISOString().slice(0, 10);
    const day = new Date(`${date}T00:00:00Z`);
    if (Number.isNaN(day.getTime()) || day.toISOString().slice(0, 10) !== date || date < today || date > last) throw new BadRequestException('Choose a travel date within the next 90 days.');

    const route = `${fromId}|${toId}|${date}`;
    const hit = [...this.searches.values()].reverse().find((s) => `${s.from.id}|${s.to.id}|${s.date}` === route && Date.now() - s.at < SEARCH_SERVE_MS);
    const load = (quiet: boolean) => {
      const running = this.searching.get(route) ?? this.runSearch(fromId, toId, date, quiet).finally(() => this.searching.delete(route));
      this.searching.set(route, running);
      return running;
    };
    let found = hit ?? null;
    if (found && Date.now() - found.at > SEARCH_FRESH_MS) load(true).catch(() => undefined);
    if (!found) found = await load(false);
    return { searchId: found.id, from: found.from, to: found.to, date, environment: this.bos.environment(), buses: found.offers };
  }

  private async runSearch(fromId: string, toId: string, date: string, quiet = false) {
    const { byId } = await this.loadCities();
    const from = { id: fromId, name: byId.get(fromId) ?? '' };
    const to = { id: toId, name: byId.get(toId) ?? '' };
    if (!from.name || !to.name) throw new BadRequestException('Choose both cities from the list.');
    const result = await this.bos.call('BusSearch', { from_City: fromId, to_City: toId, travelDate: bosDate(date) }, 45_000, quiet);
    if (!result.ok && !(result.kind === 'rejected' && /no (bus|record|data|result|service|trip)|not (found|available)/i.test(result.message))) {
      throw new BadGatewayException('Buses could not be loaded right now. Please try again in a few minutes.');
    }
    const data: Row = result.ok ? result.data : {};
    const stored: StoredSearch = { id: randomBytes(9).toString('base64url'), at: Date.now(), searchKey: String(data.search_Key ?? ''), date, from, to, offers: [], keys: new Map() };
    for (const raw of list(data.buses)) {
      const offer = readOffer(raw, String(stored.offers.length + 1));
      if (!offer) continue;
      stored.offers.push(offer);
      stored.keys.set(offer.id, String(raw.bus_Key));
    }
    const now = Date.now();
    for (const [id, s] of this.searches) if (now - s.at > SEARCH_KEEP_MS || this.searches.size > 400) this.searches.delete(id);
    this.searches.set(stored.id, stored);
    return stored;
  }

  /** The bus a visitor picked, from our own copy of the search, so operator, time and keys cannot be edited in the browser. */
  pick(searchId: string, busId: string) {
    const search = this.searches.get(searchId);
    const offer = search?.offers.find((o) => o.id === busId);
    const busKey = search?.keys.get(busId);
    if (!search || !offer || !busKey || Date.now() - search.at > SEARCH_KEEP_MS) throw new GoneException('These results are old now. Please search again.');
    return { search, offer, keys: { search_Key: search.searchKey, bus_Key: busKey } };
  }

  async seatMap(searchId: string, busId: string, boardingId?: string, droppingId?: string) {
    const { search, offer, keys } = this.pick(searchId, busId);
    const boarding = offer.boarding.find((s) => s.id === boardingId) ?? offer.boarding[0];
    const dropping = offer.dropping.find((s) => s.id === droppingId) ?? offer.dropping[0];
    const result = await this.bos.call('BusSeatMap', { ...keys, boarding_Id: boarding?.id ?? '', dropping_Id: dropping?.id ?? '' });
    if (!result.ok) {
      if (result.kind === 'rejected') throw new ConflictException('Seats for this bus are not available any more. Please pick another bus.');
      throw new BadGatewayException('The seat map could not be loaded. Please try again.');
    }
    const data: Row = result.data;
    const seats = list(data.seatMap).map(readSeat).filter((s): s is BusSeat => s !== null);
    if (!seats.length) throw new ConflictException('Seats for this bus are not available any more. Please pick another bus.');
    const need: Row = data.required_PAX_Detail ?? {};
    const freshBoarding = readStops(data.boardingDetails, 'boarding');
    const freshDropping = readStops(data.droppingDetails, 'dropping');
    return {
      seatMapKey: String(data.seatMap_Key ?? ''),
      view: {
        environment: this.bos.environment(),
        from: search.from,
        to: search.to,
        date: search.date,
        bus: {
          ...offer,
          // The seat map can answer with only the chosen stop, so the longer list wins.
          boarding: freshBoarding.length >= offer.boarding.length ? freshBoarding : offer.boarding,
          dropping: freshDropping.length >= offer.dropping.length ? freshDropping : offer.dropping,
          dropRequired: offer.dropRequired || yes(data.dropPoint_Mandatory),
        },
        seats,
        need: { dob: yes(need.dob), idProof: yes(need.iD_Proof) },
      },
    };
  }

  private async loadCities() {
    if (this.cities && Date.now() - this.cities.at < CITIES_FRESH_MS) return this.cities;
    this.citiesLoading ??= this.fetchCities().finally(() => (this.citiesLoading = null));
    if (this.cities) void this.citiesLoading;
    else await this.citiesLoading;
    return this.cities!;
  }

  private async fetchCities() {
    const result = await this.bos.call('BusCityList');
    let rows = result.ok ? list(result.data.cityDetails).map((c) => ({ id: String(c.cityID ?? ''), name: String(c.cityName ?? '').trim() })).filter((c) => c.id && c.name) : [];
    const loaded = rows.length > 0;
    if (!loaded) {
      this.logger.warn('City list could not be loaded, using the built-in big cities.');
      if (this.cities) return;
      rows = POPULAR_BUS_CITIES.map(([id, name]) => ({ id: String(id), name }));
    }
    const byId = new Map(POPULAR_BUS_CITIES.map(([id, name]) => [String(id), name]));
    for (const city of rows) if (!byId.has(city.id)) byId.set(city.id, city.name);
    // After a failed load try again in five minutes instead of tomorrow.
    this.cities = { at: loaded ? Date.now() : Date.now() - CITIES_FRESH_MS + 5 * 60_000, rows, byId };
  }
}

const POPULAR_IDS = new Set(POPULAR_BUS_CITIES.map(([id]) => String(id)));

function list(value: unknown): Row[] {
  return Array.isArray(value) ? value.filter((v) => v && typeof v === 'object') : [];
}

const text = (value: unknown) => (value == null ? '' : String(value).trim());

/** BOS sends flags as text ("true"), not as booleans. */
const yes = (value: unknown) => /^(true|1)$/i.test(text(value));

/** The `ac` flag is "false" even on buses named "AC Seater", so the bus type counts too. */
function isAc(raw: Row, type: string) {
  if (/non[\s-]*a[./]?c\b/i.test(type)) return false;
  return yes(raw.ac) || /\ba[./]?c\b/i.test(type);
}

/** Some operators send "name^time^id^address^landmark^contact^name" as the address. */
function cleanAddress(value: string) {
  return value.includes('^') ? (value.split('^')[3] ?? '').trim() : value;
}

/** A stop without an id cannot be booked: BOS answers "Boarding ID Param is Required". */
function readStops(value: unknown, kind: 'boarding' | 'dropping') {
  return list(value)
    .map((s) => readStop(s, kind))
    .filter((s) => s.id);
}

function readStop(raw: Row, kind: 'boarding' | 'dropping'): BusStop {
  const get = (name: string) => text(raw[`${kind}_${name}`]);
  const address = cleanAddress(get('Address'));
  return { id: get('Id'), name: get('Name') || address || 'Stop', address, landmark: get('Landmark'), contact: get('Contact'), time: get('Time') };
}

function readOffer(raw: Row, id: string): BusOffer | null {
  const seatsLeft = Number(raw.available_Seats) || 0;
  const fares = list(raw.fareMasters).map((f) => toPaise(f.total_Amount)).filter((p) => p > 0);
  if (!raw.bus_Key || raw.bookable === false || seatsLeft < 1 || !fares.length) return null;
  const type = text(raw.bus_Type);
  const sleeper = /sleeper/i.test(type.replace(/semi[\s-]*sleeper/gi, ''));
  const depart = readClock(raw.departure_Time);
  const arrive = readClock(raw.arrival_Time);
  return {
    id,
    operator: text(raw.operator_Name) || 'Bus operator',
    type,
    ac: isAc(raw, type),
    sleeper,
    seater: !sleeper || /seater|semi[\s-]*sleeper/i.test(type),
    depart: text(raw.departure_Time),
    arrive: text(raw.arrival_Time),
    durationMinutes: depart < 0 || arrive < 0 ? 0 : (arrive - depart + 1440) % 1440,
    seatsLeft,
    fromPrice: toRupees(Math.min(...fares)),
    boarding: readStops(raw.boardingDetails, 'boarding'),
    dropping: readStops(raw.droppingDetails, 'dropping'),
    dropRequired: yes(raw.dropPoint_Mandatory),
    mTicket: yes(raw.mTicket),
    policy: text(raw.cancellationPolicy),
  };
}

function readSeat(raw: Row): BusSeat | null {
  const number = text(raw.seat_Number);
  if (!number) return null;
  const price = toRupees(toPaise(raw.fareMaster?.total_Amount));
  return {
    number,
    row: Number(raw.row) || 0,
    column: Number(raw.column) || 0,
    deck: Number(raw.zIndex) > 0 ? 'upper' : 'lower',
    length: Math.max(1, Number(raw.length) || 1),
    width: Math.max(1, Number(raw.width) || 1),
    available: yes(raw.bookable) && price > 0,
    ladies: yes(raw.ladies_Seat),
    price,
  };
}
