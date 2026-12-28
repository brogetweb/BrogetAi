import { BadGatewayException, Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { BosFlightClient } from './bos-flight.client';
import { AirSearchDto } from './dto/air-search.dto';
import { TicketPdfDto } from './dto/ticket-pdf.dto';
import { mockAirSearchRaw } from './flight-mock';
import { buildFlightTicketPdf } from './flight-ticket.pdf';

type SearchResult = Awaited<ReturnType<FlightsService['fetchSearch']>>;
type CacheEntry = { at: number; result?: SearchResult; pending?: Promise<SearchResult> };

/** Fares this young are served straight from memory. */
const FRESH_MS = 5 * 60_000;
/**
 * Older fares (up to this age) are still shown instantly while a refresh runs in the background.
 * BOS often takes over a minute or drops the connection, so a recent answer beats an error page.
 * The fare is checked again when the booking is priced.
 */
const STALE_MS = 6 * 60 * 60_000;
const MAX_ENTRIES = 400;
/** How long a website search waits for BOS before answering "still searching" (the browser then asks again). */
const POLL_WAIT_MS = 15_000;
/** Busy routes are kept warm so most visitors never wait on BOS. */
const WARM_EVERY_MS = 8 * 60_000;
const WARM_ROUTES: [string, string][] = [
  ['DEL', 'BOM'], ['BOM', 'DEL'], ['DEL', 'BLR'], ['BLR', 'DEL'], ['BOM', 'BLR'], ['BLR', 'BOM'],
  ['DEL', 'HYD'], ['HYD', 'DEL'], ['BOM', 'GOI'], ['DEL', 'CCU'], ['BLR', 'HYD'], ['DEL', 'PNQ'],
];
const PENDING = Symbol('pending');

@Injectable()
export class FlightsService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(FlightsService.name);
  private readonly cache = new Map<string, CacheEntry>();
  private warmTimer?: NodeJS.Timeout;

  constructor(private readonly bos: BosFlightClient) {}

  onModuleInit() {
    if (this.bos.mockEnabled() || process.env.NODE_ENV === 'test') return;
    let warming = false;
    // One route at a time, so BOS is never hit with a burst.
    const warm = async () => {
      if (warming) return;
      warming = true;
      try {
        const jobs = [...WARM_ROUTES.map(([origin, destination]) => ({ origin, destination, travelDate: istDay(1) })), { origin: 'DEL', destination: 'BOM', travelDate: istDay(2) }];
        for (const job of jobs) {
          await this.search({ ...job, adults: 1, cabin: '0' }, { refresh: true }).catch((error: unknown) =>
            this.logger.warn(`Warm-up ${job.origin}-${job.destination} failed: ${error instanceof Error ? error.message : String(error)}`),
          );
        }
      } finally {
        warming = false;
      }
    };
    setTimeout(() => void warm(), 3_000).unref();
    this.warmTimer = setInterval(() => void warm(), WARM_EVERY_MS);
    this.warmTimer.unref();
  }

  onModuleDestroy() {
    if (this.warmTimer) clearInterval(this.warmTimer);
  }

  /**
   * Website search: answers within POLL_WAIT_MS. If BOS is still working it says `pending` and the
   * search keeps running here, so the browser's next ask picks up the same answer.
   */
  async searchOrPending(input: AirSearchDto) {
    const running = this.search(input);
    let timer: NodeJS.Timeout | undefined;
    const waited = await Promise.race([running, new Promise<typeof PENDING>((resolve) => (timer = setTimeout(() => resolve(PENDING), POLL_WAIT_MS)))]).finally(() => clearTimeout(timer));
    if (waited !== PENDING) return waited;
    running.catch(() => undefined);
    return { pending: true, flights: [], count: 0, mock: this.bos.mockEnabled(), cached: false };
  }

  /** Cached AirSearch: fresh hits return at once, stale hits return at once and refresh in the background. */
  async search(input: AirSearchDto, options: { refresh?: boolean } = {}): Promise<SearchResult> {
    const key = cacheKey(input);
    const now = Date.now();
    const entry = this.cache.get(key);

    if (entry?.result && !options.refresh) {
      const age = now - entry.at;
      if (age < FRESH_MS) return { ...entry.result, cached: true };
      if (age < STALE_MS) {
        if (!entry.pending) void this.load(key, input).catch(() => undefined);
        return { ...entry.result, cached: true };
      }
    }
    if (entry?.pending) return entry.pending;
    return this.load(key, input);
  }

  /**
   * Per-person fares this server showed for one flight in a recent search. Checkout prices only from
   * these, never from the amount the browser or app sends. Empty when the search is no longer in memory.
   */
  knownFares(flight: { id: string; fromCode: string; toCode: string; flightCode: string; date: string }): number[] {
    const code = flight.flightCode.replace(/\s+/g, '').toUpperCase();
    const isoDate = /^\d{4}-\d{2}-\d{2}$/.test(flight.date) ? flight.date : '';
    const fares = new Set<number>();
    for (const entry of this.cache.values()) {
      const result = entry.result;
      if (!result || result.origin !== flight.fromCode.toUpperCase() || result.destination !== flight.toCode.toUpperCase()) continue;
      if (isoDate && result.travelDate !== isoDate) continue;
      for (const row of result.flights) {
        if (row.id !== flight.id) continue;
        if (code && `${row.airlineCode}${row.flightNumber}`.replace(/\s+/g, '').toUpperCase() !== code) continue;
        for (const value of [row.price, ...row.fares.map((fare) => fare.total)]) if (value > 0) fares.add(value);
      }
    }
    return [...fares];
  }

  private load(key: string, input: AirSearchDto): Promise<SearchResult> {
    const previous = this.cache.get(key);
    const pending = this.fetchSearch(input)
      .then((result) => {
        this.cache.set(key, { at: Date.now(), result });
        this.trimCache();
        return result;
      })
      .catch((error: unknown) => {
        // Keep the last good fares if a refresh fails; drop the entry if there were none.
        if (previous?.result) this.cache.set(key, { at: previous.at, result: previous.result });
        else this.cache.delete(key);
        throw error;
      });
    this.cache.set(key, { at: previous?.at ?? 0, result: previous?.result, pending });
    return pending;
  }

  private trimCache() {
    if (this.cache.size <= MAX_ENTRIES) return;
    const now = Date.now();
    for (const [key, entry] of this.cache) {
      if (!entry.pending && now - entry.at > STALE_MS) this.cache.delete(key);
    }
    while (this.cache.size > MAX_ENTRIES) {
      const oldest = this.cache.keys().next().value;
      if (oldest === undefined) break;
      this.cache.delete(oldest);
    }
  }

  private async fetchSearch(input: AirSearchDto) {
    const origin = codeOf(input.origin);
    const destination = codeOf(input.destination);
    if (origin === destination) throw new BadGatewayException('Origin and destination must be different.');

    const requestId = this.bos.newRequestId();
    const mock = this.bos.mockEnabled();

    let raw: unknown;
    if (mock) {
      this.logger.log(`Local mock AirSearch ${origin}→${destination} (BOS_FLIGHT_MOCK=true)`);
      raw = mockAirSearchRaw({ requestId, origin, destination, travelDateIso: input.travelDate });
    } else {
      const tripInfo = [
        {
          origin,
          destination,
          travelDate: toBosDate(input.travelDate),
          trip_Id: 0,
        },
      ];
      if (input.bookingType === 1 && input.returnDate) {
        tripInfo.push({
          origin: destination,
          destination: origin,
          travelDate: toBosDate(input.returnDate),
          trip_Id: 0,
        });
      }

      const payload = {
        request_Id: requestId,
        imeI_Number: this.bos.imei(),
        travel_Type: 0,
        booking_Type: input.bookingType ?? 0,
        tripInfo,
        adult_Count: String(input.adults ?? 1),
        child_Count: String(input.children ?? 0),
        infant_Count: String(input.infants ?? 0),
        class_Of_Travel: input.cabin ?? '0',
        inventoryType: 0,
        source_Type: 0,
        srCitizen_Search: false,
        studentFare_Search: false,
        defenceFare_Search: false,
        filtered_Airline: [{ airline_Code: input.airlineCode?.trim() || '' }],
        registrationID: this.bos.registrationId(),
        ipAddress: this.bos.ipAddress(),
      };
      raw = await this.bos.airSearch(payload);
    }

    const header = asRecord(asRecord(raw).response_Header);
    const errorCode = String(header.error_Code ?? '');
    if (errorCode && errorCode !== '0000') {
      throw new BadGatewayException(String(header.error_Desc || 'Flight search failed.'));
    }

    const flights = flattenFlights(raw).map((flight) => presentFlight(flight));
    return {
      requestId: String(header.request_Id ?? requestId),
      searchKey: String(asRecord(raw).search_Key ?? ''),
      origin,
      destination,
      travelDate: input.travelDate,
      count: flights.length,
      mock,
      cached: false,
      fetchedAt: new Date().toISOString(),
      flights,
      // The raw BOS payload is ~1 MB per search and no client reads it, so it is not sent.
      provider: { mode: mock ? 'local_mock' : 'live_bos' },
    };
  }

  /**
   * Local/mock e-ticket PDF now. Live later: AirTicketing → AirReprint PDF from BOS.
   * AO Pay does not auto-mail/SMS end customers via this API alone — app/agency must deliver.
   */
  async ticketPdf(input: TicketPdfDto) {
    const pnr = (input.pnr?.trim() || `BG${input.bookingId.replace(/\D/g, '').slice(-6) || Date.now().toString().slice(-6)}`).toUpperCase();
    const body = await buildFlightTicketPdf({
      bookingId: input.bookingId,
      pnr,
      airline: input.airline,
      flightCode: input.flightCode,
      fromCode: input.fromCode.toUpperCase(),
      toCode: input.toCode.toUpperCase(),
      date: input.date,
      depart: input.depart,
      arrive: input.arrive,
      duration: input.duration || '',
      travellerName: input.travellerName,
      email: input.email,
      phone: input.phone,
      total: input.total,
      cabin: input.cabin,
      airlineCode: input.airlineCode,
      fromCity: input.fromCity,
      toCity: input.toCity,
      passengers: input.passengers,
      netFare: input.netFare,
      convenienceFee: input.convenienceFee,
      gst: input.gst,
    });
    return {
      body,
      filename: `eticket-${pnr}.pdf`,
      pnr,
      mock: this.bos.mockEnabled(),
      delivery: {
        emailByAoPay: false,
        smsByAoPay: false,
        note: 'Ticket PDF from Broget API. AO Pay/BOS Air API does not guarantee customer email/SMS — confirm with AO Pay account manager, or send from Broget after booking.',
      },
    };
  }
}

function codeOf(value: string) {
  const match = /\(([A-Z]{3})\)/i.exec(value);
  if (match) return match[1].toUpperCase();
  const trimmed = value.trim().toUpperCase();
  if (/^[A-Z]{3}$/.test(trimmed)) return trimmed;
  return trimmed.slice(0, 3);
}

/** Same search, same key: route, dates, travellers, cabin and airline filter. */
function cacheKey(input: AirSearchDto) {
  return [
    codeOf(input.origin),
    codeOf(input.destination),
    input.travelDate,
    input.bookingType ?? 0,
    input.bookingType === 1 ? input.returnDate ?? '' : '',
    input.adults ?? 1,
    input.children ?? 0,
    input.infants ?? 0,
    input.cabin ?? '0',
    input.airlineCode?.trim().toUpperCase() ?? '',
  ].join('|');
}

/** Calendar day in India (YYYY-MM-DD), `offset` days from today. */
function istDay(offset: number) {
  const ist = new Date(Date.now() + 5.5 * 3_600_000 + offset * 86_400_000);
  return ist.toISOString().slice(0, 10);
}

/** YYYY-MM-DD → MM/DD/YYYY for BOS AirSearch. */
function toBosDate(iso: string) {
  const [y, m, d] = iso.split('-');
  return `${m}/${d}/${y}`;
}

function asRecord(value: unknown): Record<string, unknown> {
  return value && typeof value === 'object' ? (value as Record<string, unknown>) : {};
}

function asArray(value: unknown): unknown[] {
  return Array.isArray(value) ? value : [];
}

function flattenFlights(raw: unknown) {
  const trips = asArray(asRecord(raw).tripDetails);
  const out: Record<string, unknown>[] = [];
  for (const trip of trips) {
    const flights = asArray(asRecord(trip).flights);
    for (const flight of flights) out.push(asRecord(flight));
  }
  return out;
}

function presentFlight(flight: Record<string, unknown>) {
  const segments = asArray(flight.segments).map((row) => asRecord(row));
  const first = segments[0] ?? {};
  const last = segments[segments.length - 1] ?? first;
  const fares = asArray(flight.fares).map((row) => asRecord(row));
  const cheapest = pickCheapestFare(fares);
  const fareDetail = asRecord(asArray(cheapest.fareDetails)[0]);
  const baggage = asRecord(fareDetail.free_Baggage);

  return {
    id: String(flight.flight_Id ?? ''),
    flightKey: String(flight.flight_Key ?? ''),
    airlineCode: String(flight.airline_Code ?? first.airline_Code ?? ''),
    airlineName: String(first.airline_Name ?? flight.airline_Code ?? 'Airline'),
    flightNumber: String(first.flight_Number ?? flight.flight_Numbers ?? ''),
    fromCode: String(flight.origin ?? first.origin ?? ''),
    toCode: String(flight.destination ?? last.destination ?? ''),
    fromCity: String(first.origin_City ?? ''),
    toCity: String(last.destination_City ?? ''),
    depart: timeOf(String(first.departure_DateTime ?? '')),
    arrive: timeOf(String(last.arrival_DateTime ?? '')),
    duration: totalDuration(segments),
    stops: Math.max(0, segments.length - 1),
    isLcc: Boolean(flight.isLCC),
    refundable: Boolean(cheapest.refundable),
    food: String(cheapest.food_onboard ?? ''),
    cabinBaggage: String(baggage.hand_Baggage ?? ''),
    checkInBaggage: String(baggage.check_In_Baggage ?? ''),
    fareId: String(cheapest.fare_Id ?? ''),
    baseFare: Number(fareDetail.basic_Amount ?? 0),
    taxes: Number(fareDetail.airportTax_Amount ?? 0),
    price: Number(fareDetail.total_Amount ?? 0),
    currency: String(fareDetail.currency_Code ?? 'INR'),
    fares: fares.map((fare) => {
      const detail = asRecord(asArray(fare.fareDetails)[0]);
      const bag = asRecord(detail.free_Baggage);
      return {
        fareId: String(fare.fare_Id ?? ''),
        productClass: String(fare.productClass ?? ''),
        refundable: Boolean(fare.refundable),
        food: String(fare.food_onboard ?? ''),
        baseFare: Number(detail.basic_Amount ?? 0),
        taxes: Number(detail.airportTax_Amount ?? 0),
        total: Number(detail.total_Amount ?? 0),
        cabinBaggage: String(bag.hand_Baggage ?? ''),
        checkInBaggage: String(bag.check_In_Baggage ?? ''),
      };
    }),
    segments: segments.map((segment) => ({
      airlineCode: String(segment.airline_Code ?? ''),
      airlineName: String(segment.airline_Name ?? ''),
      flightNumber: String(segment.flight_Number ?? ''),
      origin: String(segment.origin ?? ''),
      destination: String(segment.destination ?? ''),
      originCity: String(segment.origin_City ?? ''),
      destinationCity: String(segment.destination_City ?? ''),
      depart: String(segment.departure_DateTime ?? ''),
      arrive: String(segment.arrival_DateTime ?? ''),
      duration: String(segment.duration ?? ''),
      aircraft: String(segment.aircraft_Type ?? ''),
    })),
  };
}

function pickCheapestFare(fares: Record<string, unknown>[]) {
  let best = fares[0] ?? {};
  let bestTotal = Number.POSITIVE_INFINITY;
  for (const fare of fares) {
    const detail = asRecord(asArray(fare.fareDetails)[0]);
    const total = Number(detail.total_Amount ?? Number.POSITIVE_INFINITY);
    if (total < bestTotal) {
      bestTotal = total;
      best = fare;
    }
  }
  return best;
}

/** Whole journey as HH:MM: flying time of every segment plus the layovers between them. */
function totalDuration(segments: Record<string, unknown>[]) {
  const fallback = String(segments[0]?.duration ?? '');
  if (segments.length < 2) return fallback;
  let minutes = 0;
  for (const [i, segment] of segments.entries()) {
    const hm = /^(\d{1,3})h?:(\d{1,2})m?$/i.exec(String(segment.duration ?? '').trim());
    // BOS sends "01:40" for most airlines and "1H:40M" for some.
    if (!hm) return fallback;
    minutes += Number(hm[1]) * 60 + Number(hm[2]);
    if (i === 0) continue;
    // Both times are local to the same connecting airport, so time zones cancel out.
    const layover = (Date.parse(String(segment.departure_DateTime)) - Date.parse(String(segments[i - 1].arrival_DateTime))) / 60_000;
    if (!Number.isFinite(layover) || layover < 0) return fallback;
    minutes += layover;
  }
  return `${String(Math.floor(minutes / 60)).padStart(2, '0')}:${String(minutes % 60).padStart(2, '0')}`;
}

function timeOf(value: string) {
  const match = /(\d{1,2}:\d{2})\s*$/.exec(value.trim());
  return match?.[1] ?? value;
}
