import { call, remember, type RazorpaySuccess } from "@/lib/api";

/** Only "production" sells real rooms. "uat" is the supplier's test system and takes no money. */
export type Environment = "uat" | "production";
/** A city to stay in. `label` is the supplier's exact text, e.g. "Goa,Goa,India". */
export type Place = { key: "City"; label: string; name: string; region: string };
export type StaySearch = { place: string; name: string; checkIn: string; checkOut: string; rooms: number; adults: number };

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
export type Plan = { id: string; name: string; rooms: string[]; inclusions: string[]; breakfast: boolean; policy: string[]; info: string; total: number; tax: number };
export type HotelDetail = HotelCard & { about: string[]; amenities: string[]; photos: string[]; importantInfo: string; plans: Plan[] };
export type ServerStay = { key: "City"; place: string; name: string; checkIn: string; checkOut: string; nights: number; rooms: { adults: number }[] };
export type HotelSearchResult = { searchId: string; environment: Environment; stay: ServerStay; hotels: HotelCard[] };
export type HotelView = { environment: Environment; stay: ServerStay; hotel: HotelDetail };
export type Guest = { title: "Mr" | "Ms" | "Mrs"; firstName: string; lastName: string };

export type HotelOrder = {
  kind: "hotel";
  requestId: string;
  status: "pending" | "expired" | "paid" | "ticketing" | "review" | "ticketed" | "cancelling" | "cancelled" | "failed";
  testBooking: boolean;
  holdUntil: string | null;
  netFare: number;
  markup: number;
  gst: number;
  total: number;
  voucher: string;
  razorpay: { keyId: string; orderId: string; amount: number; currency: string; testMode: boolean } | null;
  refund: { amount: number; done: boolean } | null;
  travellerName: string;
  travellerEmail: string;
  travellerPhone: string;
  stay: {
    hotelName: string;
    address: string;
    city: string;
    stars: number;
    photo: string;
    checkIn: string;
    checkOut: string;
    checkInTime: string;
    checkOutTime: string;
    nights: number;
    rooms: number;
    adults: number;
    roomName: string;
    roomLines: string[];
    inclusions: string[];
    breakfast: boolean;
    policy: string[];
  };
  guests: { room: number; title: string; firstName: string; lastName: string }[];
  createdAt: string;
};

export const MAX_ROOMS = 4;
export const MAX_ADULTS_PER_ROOM = 4;

/** Shown before anything is typed. The same list is on the server. */
export const popularPlaces: Place[] = [
  ["Goa", "Goa,Goa,India", "Goa"],
  ["Mumbai", "Mumbai,Maharashtra,India", "Maharashtra"],
  ["New Delhi", "New delhi,Delhi,India", "Delhi"],
  ["Bengaluru", "Bengaluru,Karnataka,India", "Karnataka"],
  ["Jaipur", "Jaipur,Rajasthan,India", "Rajasthan"],
  ["Udaipur", "Udaipur,Rajasthan,India", "Rajasthan"],
  ["Chennai", "Chennai,Tamil Nadu,India", "Tamil Nadu"],
  ["Pune", "Pune,Maharashtra,India", "Maharashtra"],
].map(([name, label, region]) => ({ key: "City" as const, label, name, region }));

const placeCache = new Map<string, Promise<Place[]>>();

/** Cities matching the text; popular ones when it is empty. */
export function findPlaces(text: string) {
  const q = text.trim().toLowerCase();
  let hit = placeCache.get(q);
  if (!hit) {
    hit = call<{ places: Place[] }>(`/book/hotels/places?q=${encodeURIComponent(q)}`).then((r) => r.places);
    hit.catch(() => placeCache.delete(q));
    placeCache.set(q, hit);
  }
  return hit;
}

/** Holding and confirming a room can take BOS up to a minute and a half. */
const SLOW_MS = 150_000;
const post = <T,>(path: string, body: unknown, auth = false, timeoutMs?: number) => call<T>(`/book/hotels${path}`, { method: "POST", auth, body: JSON.stringify(body), timeoutMs });
const orderPath = (id: string) => `/orders/${encodeURIComponent(id)}`;

/** Adults shared out over the rooms, the extra ones in the first rooms. */
export function roomsOf(s: Pick<StaySearch, "rooms" | "adults">) {
  return Array.from({ length: s.rooms }, (_, i) => ({ adults: Math.floor(s.adults / s.rooms) + (i < s.adults % s.rooms ? 1 : 0) }));
}

/** Results stay usable on the server for 30 minutes; we reuse them here for 5. */
export const searchHotels = (s: StaySearch) => {
  const body = { key: "City", place: s.place, checkIn: s.checkIn, checkOut: s.checkOut, rooms: roomsOf(s) };
  return remember(`hotels:${JSON.stringify(body)}`, 5 * 60_000, () => post<HotelSearchResult>("/search", body, false, 60_000));
};
/** Also called when a hotel card is hovered or touched, so its rooms are ready when it opens. */
export const getHotel = (searchId: string, hotelId: string) => remember(`hotel:${searchId}:${hotelId}`, 2 * 60_000, () => post<HotelView>("/details", { searchId, hotelId }));
export const holdRoom = (body: { searchId: string; hotelId: string; planId: string; rooms: { adults: Guest[] }[]; mobile: string; address: string; pinCode: string; pan?: string; requests?: string; expectedFare: number }) => post<HotelOrder>("/checkout", body, true, SLOW_MS);
export const confirmTestHotel = (id: string) => post<HotelOrder>(`${orderPath(id)}/confirm-test`, {}, true, SLOW_MS);
export const verifyHotelPayment = (id: string, result: RazorpaySuccess) => post<HotelOrder>(`${orderPath(id)}/razorpay/verify`, result, true, SLOW_MS);
export const getHotelOrder = (id: string) => call<HotelOrder>(`/book/hotels${orderPath(id)}`, { auth: true });
export const listHotelOrders = () => call<{ orders: HotelOrder[] }>("/book/hotels/orders", { auth: true }).then((r) => r.orders);
export const cancelHotelOrder = (id: string) => post<HotelOrder>(`${orderPath(id)}/cancel`, { confirm: true }, true, SLOW_MS);

/** Same fee rule as the server (4% fee, 18% GST on it), used only to show the total before the room is held. */
export function priceStay(total: number) {
  const fare = Math.round(total * 100);
  const fee = Math.round(fare * 0.04);
  const gst = Math.round(fee * 0.18);
  return { fare: fare / 100, fee: fee / 100, gst: gst / 100, total: (fare + fee + gst) / 100 };
}

export const addDays = (iso: string, days: number) => new Date(Date.parse(`${iso}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);
export const nightsOf = (s: Pick<StaySearch, "checkIn" | "checkOut">) => Math.max(1, Math.round((Date.parse(s.checkOut) - Date.parse(s.checkIn)) / 86_400_000));
export const shortDay = (iso: string) => new Date(`${iso}T00:00:00`).toLocaleDateString("en-IN", { weekday: "short", day: "numeric", month: "short" });
export const guestsLabel = (s: Pick<StaySearch, "rooms" | "adults">) => `${s.rooms} room${s.rooms > 1 ? "s" : ""}, ${s.adults} adult${s.adults > 1 ? "s" : ""}`;

/** "14:00" or "2:00 PM" to "2:00 pm". */
export function niceTime(value: string) {
  const m = /^(\d{1,2}):(\d{2})(?::\d{2})?\s*(am|pm)?$/i.exec(value.trim());
  if (!m) return value;
  const h = Number(m[1]);
  const pm = m[3] ? m[3].toLowerCase() === "pm" : h >= 12;
  return `${h % 12 || 12}:${m[2]} ${pm ? "pm" : "am"}`;
}

const isDay = (v: string | null): v is string => Boolean(v && /^\d{4}-\d{2}-\d{2}$/.test(v) && Number.isFinite(Date.parse(v)));
const clamp = (v: string | null, min: number, max: number, fallback: number) => Math.min(max, Math.max(min, Math.trunc(Number(v)) || fallback));

/** Reads a stay from the URL; anything missing or impossible falls back to a sensible value. */
export function stayFromParams(params: { get(name: string): string | null }, today: string): StaySearch {
  const inParam = params.get("in");
  const checkIn = isDay(inParam) && inParam >= today ? inParam : addDays(today, 7);
  const outParam = params.get("out");
  const checkOut = isDay(outParam) && outParam > checkIn && outParam <= addDays(checkIn, 30) ? outParam : addDays(checkIn, 2);
  const rooms = clamp(params.get("rooms"), 1, MAX_ROOMS, 1);
  // Older links carried only a city name.
  const raw = (params.get("place") || params.get("city") || "").slice(0, 160);
  const known = popularPlaces.find((p) => p.label === raw || p.name.toLowerCase() === raw.toLowerCase());
  const place = known?.label ?? (raw.includes(",") ? raw : popularPlaces[0].label);
  const name = known?.name ?? ((params.get("name") || "").slice(0, 60) || place.split(",")[0]);
  return { place, name, checkIn, checkOut, rooms, adults: clamp(params.get("adults"), rooms, rooms * MAX_ADULTS_PER_ROOM, rooms * 2) };
}

export const stayQuery = (s: StaySearch) => new URLSearchParams({ place: s.place, name: s.name, in: s.checkIn, out: s.checkOut, rooms: String(s.rooms), adults: String(s.adults) }).toString();
