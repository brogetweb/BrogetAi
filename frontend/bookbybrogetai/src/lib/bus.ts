import { call, remember, savePdf, send, type RazorpaySuccess } from "@/lib/api";

export type City = { id: string; name: string };
export type Stop = { id: string; name: string; address: string; landmark: string; contact: string; time: string };
export type Bus = {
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
  boarding: Stop[];
  dropping: Stop[];
  dropRequired: boolean;
  mTicket: boolean;
  policy: string;
};
export type BusSummary = Omit<Bus, "boarding" | "dropping" | "dropRequired" | "mTicket" | "policy">;
export type AvailableRoute = { searchId: string; from: City; to: City; date: string; buses: BusSummary[] };
export type AvailableBuses = { environment: Environment; checking: boolean; routes: AvailableRoute[] };
export type Seat = { number: string; row: number; column: number; deck: "lower" | "upper"; length: number; width: number; available: boolean; ladies: boolean; price: number };
/** Only "production" sells real tickets. Everything else is a test and takes no money. */
export type Environment = "mock" | "uat" | "production";
export type BusSearch = { searchId: string; from: City; to: City; date: string; environment: Environment; buses: Bus[] };
export type SeatMap = { environment: Environment; from: City; to: City; date: string; bus: Bus; seats: Seat[]; need: { dob: boolean; idProof: boolean } };
export type Passenger = { seat: string; name: string; gender: "male" | "female"; age: number; dob?: string; idType?: number; idNumber?: string };
export type BusOrder = {
  kind: "bus";
  requestId: string;
  status: "pending" | "expired" | "paid" | "ticketing" | "review" | "ticketed" | "cancelling" | "cancelled" | "failed";
  testBooking: boolean;
  holdUntil: string | null;
  netFare: number;
  markup: number;
  gst: number;
  total: number;
  pnr: string;
  razorpay: { keyId: string; orderId: string; amount: number; currency: string; testMode: boolean } | null;
  refund: { amount: number; done: boolean } | null;
  travellerName: string;
  travellerEmail: string;
  travellerPhone: string;
  trip: { fromCity: string; toCity: string; date: string; operator: string; type: string; depart: string; arrive: string; durationMinutes: number; boarding?: Stop; dropping?: Stop; policy: string };
  passengers: { seat: string; name: string; title: string; gender: string; age: number; fare: number }[];
  createdAt: string;
};
export type CancelQuote = { paid: number; charge: number; fee: number; refund: number; policy: string };

export const MAX_SEATS = 6;
const post = <T,>(path: string, body: unknown, auth = false) => call<T>(`/book/bus${path}`, { method: "POST", auth, body: JSON.stringify(body) });
const orderPath = (id: string) => `/orders/${encodeURIComponent(id)}`;

const cityCache = new Map<string, Promise<City[]>>();

/** Cities matching the text; the big ones when it is empty. */
export function findCities(text: string) {
  const q = text.trim().toLowerCase();
  let hit = cityCache.get(q);
  if (!hit) {
    hit = call<{ cities: City[] }>(`/book/bus/cities?q=${encodeURIComponent(q)}`).then((r) => r.cities);
    hit.catch(() => cityCache.delete(q));
    cityCache.set(q, hit);
  }
  return hit;
}

/** Reused for 5 minutes, so going back to the list does not load it again. Seats are always read live. */
export const searchBuses = (from: string, to: string, date: string) => remember(`bus:${from}:${to}:${date}`, 5 * 60_000, () => post<BusSearch>("/search", { from, to, date }));
export const availableBuses = () => call<AvailableBuses>("/book/bus/available");
export const getSeatMap = (searchId: string, busId: string) => post<SeatMap>("/seat-map", { searchId, busId });
export const holdSeats = (body: { searchId: string; busId: string; boardingId?: string; droppingId?: string; passengers: Passenger[]; mobile: string; expectedFare: number }) => post<BusOrder>("/checkout", body, true);
export const confirmTestBooking = (id: string) => post<BusOrder>(`${orderPath(id)}/confirm-test`, {}, true);
export const verifyBusPayment = (id: string, result: RazorpaySuccess) => post<BusOrder>(`${orderPath(id)}/razorpay/verify`, result, true);
export const getBusOrder = (id: string) => call<BusOrder>(`/book/bus${orderPath(id)}`, { auth: true });
export const listBusOrders = () => call<{ orders: BusOrder[] }>("/book/bus/orders", { auth: true }).then((r) => r.orders);
export const getCancelQuote = (id: string) => call<CancelQuote>(`/book/bus${orderPath(id)}/cancel`, { auth: true });
export const cancelBusOrder = (id: string, expectedRefund: number) => post<BusOrder>(`${orderPath(id)}/cancel`, { expectedRefund }, true);
export const downloadBusTicket = async (o: BusOrder) => savePdf(await send(`/book/bus${orderPath(o.requestId)}/ticket`, { auth: true }), `bus-ticket-${o.requestId}.pdf`);

/** Same fee rule as the server (4% fee, 18% GST on it), used only to show the total before the seats are held. */
export function priceSeats(seats: { price: number }[]) {
  const fare = seats.reduce((sum, s) => sum + Math.round(s.price * 100), 0);
  const fee = Math.round(fare * 0.04);
  const gst = Math.round(fee * 0.18);
  return { fare: fare / 100, fee: fee / 100, gst: gst / 100, total: (fare + fee + gst) / 100 };
}

/** "10:27 PM" to minutes after midnight. */
export function clock(value: string) {
  const m = /^(\d{1,2}):(\d{2})(?::\d{2})?\s*(am|pm)?$/i.exec(value.trim());
  if (!m) return 0;
  const hour = (Number(m[1]) % 12) + (m[3] ? (m[3].toLowerCase() === "pm" ? 12 : 0) : Number(m[1]) >= 12 ? 12 : 0);
  return hour * 60 + Number(m[2]);
}

export const longTime = (minutes: number) => (minutes > 0 ? `${Math.floor(minutes / 60)}h ${String(minutes % 60).padStart(2, "0")}m` : "");
export const niceDay = (date: string, weekday: "short" | "long" = "short") => new Date(`${date}T00:00:00`).toLocaleDateString("en-IN", { weekday, day: "numeric", month: "short", year: "numeric" });

export type BusQuery = { from: City; to: City; date: string };
export const busQuery = (q: BusQuery) => new URLSearchParams({ from: q.from.id, to: q.to.id, date: q.date, fromName: q.from.name, toName: q.to.name }).toString();

export function readBusQuery(params: URLSearchParams, today: string): BusQuery | null {
  const get = (key: string) => (params.get(key) ?? "").slice(0, 60);
  const ok = /^\d{1,7}$/.test(get("from")) && /^\d{1,7}$/.test(get("to"));
  if (!ok) return null;
  const date = /^\d{4}-\d{2}-\d{2}$/.test(get("date")) && !Number.isNaN(Date.parse(get("date"))) && get("date") >= today ? get("date") : today;
  return { from: { id: get("from"), name: get("fromName") || "From" }, to: { id: get("to"), name: get("toName") || "To" }, date };
}
