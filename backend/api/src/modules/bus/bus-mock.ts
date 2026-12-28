import { randomBytes } from 'crypto';
import { POPULAR_BUS_CITIES } from './bus-cities';
import { indiaNow, readClock, toClock } from './bus-time';
import type { BusMethod } from './bos-bus.client';

/**
 * Sample answers in the exact BOS Bus API V1 shapes, so the whole booking flow can be built and tested
 * before BOS switches on our account. Operators are clearly named "Demo" and nothing here is sold.
 */

type Layout = 'seater' | 'sleeper' | 'mixed';
type Template = { name: string; type: string; ac: boolean; layout: Layout; depart: string; minutes: number; fare: number };

const TEMPLATES: Template[] = [
  { name: 'Demo Morning Express', type: 'Non A/C Seater (2+2)', ac: false, layout: 'seater', depart: '06:15', minutes: 480, fare: 420 },
  { name: 'Demo City Line', type: 'A/C Seater Push Back (2+2)', ac: true, layout: 'seater', depart: '09:30', minutes: 450, fare: 640 },
  { name: 'Demo Day Coach', type: 'Volvo Multi Axle A/C Semi Sleeper (2+2)', ac: true, layout: 'seater', depart: '14:00', minutes: 435, fare: 890 },
  { name: 'Demo Evening Rider', type: 'A/C Seater / Sleeper (2+1)', ac: true, layout: 'mixed', depart: '18:45', minutes: 540, fare: 720 },
  { name: 'Demo Night Sleeper', type: 'A/C Sleeper (2+1)', ac: true, layout: 'sleeper', depart: '21:00', minutes: 560, fare: 1050 },
  { name: 'Demo Budget Sleeper', type: 'Non A/C Sleeper (2+1)', ac: false, layout: 'sleeper', depart: '21:45', minutes: 600, fare: 680 },
  { name: 'Demo Volvo Sleeper', type: 'Volvo A/C Sleeper (2+1)', ac: true, layout: 'sleeper', depart: '22:27', minutes: 520, fare: 1290 },
  { name: 'Demo Late Night', type: 'A/C Seater / Sleeper (2+1)', ac: true, layout: 'mixed', depart: '23:30', minutes: 510, fare: 810 },
];

type Row = Record<string, any>;
const bookings = new Map<string, Row>();

const ok = (data: Row, request: Row) => ({
  ...data,
  response_Header: { error_Code: '0000', error_Desc: 'SUCCESS', error_InnerException: '', request_Id: request.request_Id, status_Id: '11' },
  statuss: 'True',
  message: '',
  value: '',
});
const refuse = (message: string, request: Row) => ({
  response_Header: { error_Code: '0007', error_Desc: message, error_InnerException: '', request_Id: request.request_Id, status_Id: '0' },
  statuss: 'False',
  message,
  value: '',
});

export function mockBusApi(method: BusMethod, request: Row): Row {
  switch (method) {
    case 'BusCityList':
      return ok({ cityDetails: POPULAR_BUS_CITIES.map(([cityID, cityName]) => ({ cityID, cityName })) }, request);
    case 'BusSearch':
      return ok({ buses: search(request), search_Key: `MOCK|${request.from_City}|${request.to_City}|${request.travelDate}` }, request);
    case 'BusSeatMap':
      return seatMap(request);
    case 'BusTempBooking':
      return tempBooking(request);
    case 'BusAddMoney':
      return ok({ amount: 0, debitedAmount: 0, paymentID: `DEMO${randomBytes(3).toString('hex').toUpperCase()}` }, request);
    case 'BusTicketing': {
      const b = bookings.get(String(request.booking_RefNo));
      if (!b) return refuse('Demo booking not found. The server was restarted.', request);
      if (!String(request.PaymentID ?? '').trim()) return refuse('PaymentID is required.', request);
      b.pnr = `DEMO${randomBytes(3).toString('hex').toUpperCase()}`;
      b.status = 'Confirmed';
      return ok({ booking_RefNo: request.booking_RefNo, supplier_Refno: b.pnr, transport_PNR: b.pnr }, request);
    }
    case 'BusRequery': {
      const b = bookings.get(String(request.booking_RefNo));
      if (!b) return refuse('Demo booking not found. The server was restarted.', request);
      return ok(
        {
          booking_RefNo: request.booking_RefNo,
          transport_PNR: b.pnr ?? '',
          ticket_Status_Desc: b.status,
          ticket_Status_Id: '0',
          cancellationPolicy: POLICY,
          paX_Details: b.pax.map((p: Row, i: number) => ({ ...p, status: b.status, ticket_Number: `${request.booking_RefNo}${i}` })),
        },
        request,
      );
    }
    case 'BusCancellationCharges':
      return ok(
        {
          cancellable: 'true',
          cancellationCharge_Key: 'MOCK',
          cancellationPenaltyValues: request.cancelTicket_Details.map((t: Row) => ({ ...t, cancellation_Penalty: '100' })),
          serviceCharge: '0',
        },
        request,
      );
    case 'BusCancellation': {
      const b = bookings.get(String(request.booking_RefNo));
      if (b) b.status = 'Cancelled';
      return ok({ cancellationPenaltyValues: request.busTicketstoCancel }, request);
    }
    default:
      return ok({ busAvailableBookings: [] }, request);
  }
}

const POLICY =
  'Within 3 hours of departure time - 100%;From 3 to 5 hours from departure time - 50%;From 5 to 12 hours from departure time - 25%;Before 12 hours of departure time - 10%;';

function cityName(id: string) {
  return POPULAR_BUS_CITIES.find(([cityID]) => String(cityID) === String(id))?.[1] ?? 'City';
}

/** Stable pseudo random number 0..1 for a text, so the same bus always has the same seats free. */
function chance(seed: string) {
  let h = 2166136261;
  for (let i = 0; i < seed.length; i++) h = Math.imul(h ^ seed.charCodeAt(i), 16777619);
  h ^= h >>> 13;
  h = Math.imul(h, 1540483477);
  return ((h ^ (h >>> 15)) >>> 0) / 4294967296;
}

function stops(city: string, start: string, kind: 'boarding' | 'dropping') {
  const names = kind === 'boarding' ? ['Central Bus Stand', 'Railway Station', 'Highway Bypass'] : ['City Entry Toll', 'Railway Station', 'Central Bus Stand'];
  return names.map((name, i) => ({
    [`${kind}_Id`]: `${kind === 'boarding' ? 1 : 2}0${i + 1}`,
    [`${kind}_Name`]: name,
    [`${kind}_Address`]: `${name}, ${city}`,
    [`${kind}_Landmark`]: '',
    [`${kind}_Contact`]: '',
    [`${kind}_Time`]: toClock(readClock(start) + i * 20),
  }));
}

function search(request: Row) {
  const [month, day, year] = String(request.travelDate).split('/');
  const now = indiaNow();
  const isToday = `${year}-${month}-${day}` === now.date;
  return TEMPLATES.map((t, i) => ({ t, i }))
    .filter(({ t }) => !isToday || readClock(t.depart) > now.minutes + 60)
    .map(({ t, i }) => {
      const key = `MOCK|${request.from_City}|${request.to_City}|${request.travelDate}|${i}`;
      const seats = seatsFor(key);
      const fares = [...new Set(seats.map((s) => s.fareMaster.total_Amount as number))].sort((a, b) => a - b);
      return {
        ac: t.ac,
        arrival_Time: toClock(readClock(t.depart) + t.minutes),
        departure_Time: toClock(readClock(t.depart)),
        available_Seats: seats.filter((s) => s.bookable).length,
        boardingDetails: stops(cityName(request.from_City), t.depart, 'boarding'),
        droppingDetails: stops(cityName(request.to_City), toClock(readClock(t.depart) + t.minutes - 40), 'dropping'),
        bookable: true,
        bus_Key: key,
        bus_Type: t.type,
        dropPoint_Mandatory: true,
        fareMasters: fares.map(fare),
        from_City: request.from_City,
        to_City: request.to_City,
        travelDate: request.travelDate,
        operator_Name: t.name,
        partial_Cancellation_Allowed: true,
        seat_Type: 0,
        vehicle_Type: 'BUS',
        mTicket: true,
        cancellationPolicy: POLICY,
      };
    });
}

function fare(total: number) {
  const basic = Math.round((total / 1.05) * 100) / 100;
  return { basic_Amount: basic, other_Amount: Math.round((total - basic) * 100) / 100, total_Amount: total, gst: 0, service_Fee_Amount: 0, cancellation_Charges: 0, fareDetails: [] };
}

/** Seats along the bus are `column`, across the bus are `row`, upper deck is zIndex 1 and sleeper berths have length 2. */
function seatsFor(busKey: string) {
  const t = TEMPLATES[Number(busKey.split('|')[4])] ?? TEMPLATES[0];
  const route = busKey.split('|').slice(1, 3).join('-');
  const base = Math.round((t.fare * (0.85 + chance(route) * 0.5)) / 10) * 10;
  const seats: Row[] = [];
  const add = (seat_Number: string, column: number, row: number, zIndex: number, length: number, price: number) => {
    const roll = chance(`${busKey}|${seat_Number}`);
    const bookable = roll > 0.36;
    seats.push({
      seat_Number,
      seat_Key: `${busKey}|${seat_Number}`,
      column,
      row: String(row),
      zIndex: String(zIndex),
      length: String(length),
      width: '1',
      bookable,
      ladies_Seat: bookable && roll > 0.93,
      fareMaster: fare(price),
    });
  };
  if (t.layout === 'seater') {
    for (let c = 0; c < 10; c++) [0, 1, 3, 4].forEach((r, i) => add(`${c + 1}${'ABCD'[i]}`, c, r, 0, 1, base + (c < 3 ? 50 : 0)));
  } else {
    for (const deck of [0, 1]) {
      const seaterDeck = t.layout === 'mixed' && deck === 0;
      const prefix = deck ? 'U' : 'L';
      if (seaterDeck) {
        for (let c = 0; c < 12; c++) [0, 1].forEach((r, i) => add(`${c + 1}${'AB'[i]}`, c, r, 0, 1, base - 150));
        for (let c = 0; c < 6; c++) add(`L${c + 1}`, c * 2, 3, 0, 2, base + 120);
      } else {
        let n = 1;
        for (let c = 0; c < 6; c++) [0, 2, 3].forEach((r) => add(`${prefix}${n++}`, c * 2, r, deck, 2, base + (r === 0 ? 120 : 0) - (deck ? 80 : 0)));
      }
    }
  }
  return seats;
}

function seatMap(request: Row) {
  const key = String(request.bus_Key);
  const bus = search({ from_City: key.split('|')[1], to_City: key.split('|')[2], travelDate: key.split('|')[3] }).find((b) => b.bus_Key === key);
  if (!bus) return refuse('This bus has already left.', request);
  return ok(
    {
      boardingDetails: bus.boardingDetails,
      droppingDetails: bus.droppingDetails,
      dropPoint_Mandatory: true,
      required_PAX_Detail: { age: true, dob: false, gender: true, iD_Proof: false, name: true, title: true },
      seatMap: seatsFor(key),
      seatMap_Key: `MOCK-SEATS|${key}`,
    },
    request,
  );
}

function tempBooking(request: Row) {
  const seats = seatsFor(String(request.bus_Key));
  for (const p of request.paX_Details as Row[]) {
    if (!seats.find((s) => s.seat_Number === p.seat_Number)?.bookable) return refuse(`Seat ${p.seat_Number} is no longer available.`, request);
  }
  const ref = `DEMO${randomBytes(4).toString('hex').toUpperCase()}`;
  bookings.set(ref, { pax: request.paX_Details, status: 'Payment Pending' });
  return ok({ booking_RefNo: ref, updatedFares: [] }, request);
}
