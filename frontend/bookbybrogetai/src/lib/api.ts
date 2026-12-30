const base = (process.env.NEXT_PUBLIC_API_BASE_URL || "/api/v1").replace(/\/+$/, "");
const tokenKey = "bbb-token";
const userKey = "bbb-user";
const refreshKey = "bbb-refresh";
const tripsKey = "bbb-trips";
const pickKey = "bbb-pick";

export type Traveller = { id: string; name: string; email: string; phone: string; city: string; gender: string; createdAt: string };

export type Flight = {
  id: string;
  airlineCode: string;
  airlineName: string;
  flightNumber: string;
  fromCode: string;
  toCode: string;
  fromCity: string;
  toCity: string;
  depart: string;
  arrive: string;
  duration: string;
  stops: number;
  refundable: boolean;
  cabinBaggage: string;
  checkInBaggage: string;
  baseFare: number;
  taxes: number;
  price: number;
  /** Each leg; dates are "MM/DD/YYYY HH:MM" local to the airport. */
  segments?: { origin: string; destination: string; originCity: string; destinationCity: string; depart: string; arrive: string }[];
};

export type SearchInput = { origin: string; destination: string; travelDate: string; adults: number; cabin: string };
export type Picked = { flight: Flight; search: SearchInput };
export type Quote = { netFare: number; markup: number; gst: number; total: number; sector: string };
export type Order = Quote & {
  requestId: string;
  status: string;
  paymentUrl?: string;
  checkoutUrl?: string;
  demo?: boolean;
  message?: string;
  pnr?: string;
  travellerName?: string;
  travellerEmail?: string;
  travellerPhone?: string;
  flight?: Record<string, string>;
  createdAt?: string;
  paymentMode?: string;
  passengers?: { fullName?: string; title?: string }[];
  /** Set while a Razorpay order is unpaid: open Razorpay Checkout with it. */
  razorpay?: { keyId: string; orderId: string; amount: number; currency: string; testMode: boolean } | null;
};

export type RazorpaySuccess = { razorpay_order_id: string; razorpay_payment_id: string; razorpay_signature: string };

/** Same as book-mobile digitsPhone(): keep the last 10 digits. */
export function digitsPhone(raw: string) {
  const d = String(raw || "").replace(/\D/g, "");
  return d.length >= 10 ? d.slice(-10) : d;
}

const safe = <T,>(fn: () => T, fallback: T) => {
  try {
    return fn();
  } catch {
    return fallback;
  }
};

export const session = {
  token: () => safe(() => localStorage.getItem(tokenKey) || "", ""),
  user: () => safe(() => {
    const raw = JSON.parse(localStorage.getItem(userKey) || "null") as RawTraveller | null;
    return raw ? toTraveller(raw) : null;
  }, null),
  refreshToken: () => safe(() => localStorage.getItem(refreshKey) || "", ""),
  save: (token: string, user: Traveller, refreshToken?: string) => safe(() => {
    localStorage.setItem(tokenKey, token);
    localStorage.setItem(userKey, JSON.stringify(user));
    if (refreshToken) localStorage.setItem(refreshKey, refreshToken);
    window.dispatchEvent(new Event("bbb-auth"));
  }, undefined),
  clear: () => safe(() => {
    localStorage.removeItem(tokenKey);
    localStorage.removeItem(userKey);
    localStorage.removeItem(refreshKey);
    window.dispatchEvent(new Event("bbb-auth"));
  }, undefined),
};

export const picked = {
  set: (value: Picked) => safe(() => sessionStorage.setItem(pickKey, JSON.stringify(value)), undefined),
  get: () => safe(() => JSON.parse(sessionStorage.getItem(pickKey) || "null") as Picked | null, null),
};

export const trips = {
  list: () => safe(() => JSON.parse(localStorage.getItem(tripsKey) || "[]") as string[], []),
  add: (id: string) => safe(() => localStorage.setItem(tripsKey, JSON.stringify([id, ...trips.list().filter((x) => x !== id)].slice(0, 50))), undefined),
};

const TIMEOUT_MS = 25_000; // same as book-mobile

let renewing: Promise<boolean> | null = null;

/** Trades the saved refresh token for a new pair. Calls made at the same moment share one refresh. */
function renewSession(): Promise<boolean> {
  renewing ??= (async () => {
    const refreshToken = session.refreshToken();
    if (!refreshToken) return false;
    try {
      const res = await fetch(`${base}/book/auth/refresh`, { method: "POST", headers: { "Content-Type": "application/json", Accept: "application/json" }, body: JSON.stringify({ refreshToken }), signal: AbortSignal.timeout(TIMEOUT_MS) });
      if (res.ok) {
        const body = (await res.json()) as AuthResponse;
        session.save(body.accessToken, toTraveller(body.user), body.refreshToken);
        return true;
      }
      // Another tab may have refreshed first and saved a newer token.
      const now = session.refreshToken();
      return Boolean(now) && now !== refreshToken;
    } catch {
      return false;
    }
  })().finally(() => {
    renewing = null;
  });
  return renewing;
}

type SendInit = RequestInit & { auth?: boolean; timeoutMs?: number };

export async function send(path: string, init: SendInit, retried = false): Promise<Response> {
  const headers: Record<string, string> = { "Content-Type": "application/json", Accept: "application/json" };
  const token = session.token();
  if (init.auth && token) headers.Authorization = `Bearer ${token}`;
  try {
    const res = await fetch(`${base}${path}`, { ...init, headers: { ...headers, ...(init.headers as Record<string, string>) }, signal: AbortSignal.timeout(init.timeoutMs ?? TIMEOUT_MS) });
    // The 15 minute login token ran out: renew it quietly and ask again, so nobody is logged out mid-booking.
    if (res.status === 401 && init.auth && token && !retried && (await renewSession())) return send(path, init, true);
    return res;
  } catch (error) {
    if (error instanceof DOMException && (error.name === "TimeoutError" || error.name === "AbortError")) {
      throw new Error("Server timed out. Check internet and try again.");
    }
    throw new Error("Cannot reach server. Check your internet and try again.");
  }
}

export async function call<T>(path: string, init: SendInit = {}): Promise<T> {
  const res = await send(path, init);
  const body = await res.json().catch(() => ({}));
  if (res.status === 401 && init.auth) session.clear();
  if (!res.ok) {
    const msg = (body as { message?: string | string[] }).message;
    const text = Array.isArray(msg) ? msg[0] : msg;
    throw Object.assign(new Error(text || `Request failed (HTTP ${res.status}). Please try again.`), { status: res.status });
  }
  return body as T;
}

type RawTraveller = Partial<Traveller> & { fullName?: string };
type AuthResponse = { accessToken: string; refreshToken?: string; user: RawTraveller };

/** Backend sends `fullName` (same as book-mobile reads); the site uses `name`. */
function toTraveller(u: RawTraveller): Traveller {
  return { id: u.id || "", name: u.fullName || u.name || "", email: u.email || "", phone: u.phone || "", city: u.city || "", gender: u.gender || "Male", createdAt: u.createdAt || "" };
}

export async function register(input: { fullName: string; email: string; phone: string; password: string; city?: string; gender?: string }) {
  const body = { fullName: input.fullName, email: input.email, phone: digitsPhone(input.phone), password: input.password, city: input.city ?? "", gender: input.gender ?? "Male" };
  const res = await call<AuthResponse>("/book/auth/register", { method: "POST", body: JSON.stringify(body) });
  const user = toTraveller(res.user);
  session.save(res.accessToken, user, res.refreshToken);
  return user;
}

export async function login(emailOrPhone: string, password: string) {
  const key = emailOrPhone.trim();
  const normalized = /^\d/.test(key) || key.startsWith("+") ? digitsPhone(key) : key;
  const res = await call<AuthResponse>("/book/auth/login", { method: "POST", body: JSON.stringify({ emailOrPhone: normalized, password }) });
  const user = toTraveller(res.user);
  session.save(res.accessToken, user, res.refreshToken);
  return user;
}

export async function me() {
  const user = toTraveller(await call<RawTraveller>("/book/auth/me", { auth: true }));
  session.save(session.token(), user);
  return user;
}

export async function updateMe(input: { fullName?: string; phone?: string; city?: string; gender?: string }) {
  const user = toTraveller(await call<RawTraveller>("/book/auth/me", { method: "PATCH", auth: true, body: JSON.stringify(input) }));
  session.save(session.token(), user);
  return user;
}

export function verifyRazorpay(requestId: string, result: RazorpaySuccess) {
  return call<Order>(`/book/flights/orders/${encodeURIComponent(requestId)}/razorpay/verify`, { method: "POST", body: JSON.stringify(result) });
}

export function changePassword(currentPassword: string, newPassword: string) {
  return call<{ ok: boolean; message: string }>("/book/auth/change-password", { method: "POST", auth: true, body: JSON.stringify({ currentPassword, newPassword }) });
}

/** Calendar day in India as YYYY-MM-DD, `offset` days from today. Same answer on the server and in the browser. */
export function localDay(offset = 0) {
  return new Date(Date.now() + 5.5 * 3_600_000 + offset * 86_400_000).toISOString().slice(0, 10);
}

type SearchResponse = { flights: Flight[]; mock: boolean; pending?: boolean; fetchedAt?: string };
type CachedSearch = { at: number; flights: Flight[] };

const CACHE_PREFIX = "bb:search:";
/** Results this old are shown instantly on the next visit while fresh fares load. */
const CACHE_MAX_AGE = 30 * 60_000;
const CACHE_KEEP = 4;

const searchKey = (input: SearchInput) => `${CACHE_PREFIX}${input.origin}|${input.destination}|${input.travelDate}|${input.adults}|${input.cabin}`;

/** Last results for this exact search from this browser, if recent enough to show while refreshing. */
export function cachedFlights(input: SearchInput): CachedSearch | null {
  if (typeof window === "undefined") return null;
  try {
    const hit = JSON.parse(localStorage.getItem(searchKey(input)) || "null") as CachedSearch | null;
    return hit && Date.now() - hit.at < CACHE_MAX_AGE && Array.isArray(hit.flights) ? hit : null;
  } catch {
    return null;
  }
}

function rememberFlights(input: SearchInput, flights: Flight[]) {
  try {
    const keys = Object.keys(localStorage).filter((k) => k.startsWith(CACHE_PREFIX) && k !== searchKey(input));
    const byAge = keys.map((k) => [k, (JSON.parse(localStorage.getItem(k) || "{}") as Partial<CachedSearch>).at ?? 0] as const).sort((a, b) => b[1] - a[1]);
    byAge.slice(CACHE_KEEP - 1).forEach(([k]) => localStorage.removeItem(k));
    localStorage.setItem(searchKey(input), JSON.stringify({ at: Date.now(), flights } satisfies CachedSearch));
  } catch {
    // Storage full or blocked: caching is only a speed-up.
  }
}

const inflight = new Map<string, Promise<SearchResponse>>();
/** Total time a search keeps asking before it shows an error. */
const SEARCH_GIVE_UP_MS = 150_000;

/** Flight search. Two components asking for the same search at the same time share one request. */
export function searchFlights(input: SearchInput): Promise<SearchResponse> {
  const key = searchKey(input);
  const pending = inflight.get(key);
  if (pending) return pending;
  const request = runSearch(input).finally(() => inflight.delete(key));
  inflight.set(key, request);
  return request;
}

async function runSearch(input: SearchInput): Promise<SearchResponse> {
  const body = JSON.stringify({ origin: input.origin, destination: input.destination, travelDate: input.travelDate, adults: input.adults, cabin: input.cabin, bookingType: 0 });
  // Always the guest search: fares are the same, and an expired login must never block a search.
  // The server answers within ~15 s. If the airline system is still working it says `pending` and
  // keeps going, so asking again a moment later picks up that same search.
  const started = Date.now();
  let result: SearchResponse;
  for (;;) {
    try {
      result = await call<SearchResponse>("/book/flights/search/guest?poll=1", { method: "POST", body, timeoutMs: 30_000 });
    } catch (error) {
      const status = (error as { status?: number }).status;
      const retryable = !status || status === 502 || status === 503 || status === 504;
      if (!retryable) throw error;
      if (Date.now() - started > SEARCH_GIVE_UP_MS) throw new Error("Flights could not be loaded right now. Please try again in a minute.");
      await new Promise((r) => setTimeout(r, 2_500));
      continue;
    }
    if (!result.pending) break;
    if (Date.now() - started > SEARCH_GIVE_UP_MS) throw new Error("The airline system is slow right now. Please try again in a minute.");
    await new Promise((r) => setTimeout(r, 1_500));
  }
  if (!result.mock) rememberFlights(input, result.flights);
  return result;
}

export const quote = (netFare: number, sector: string) => call<Quote>("/book/flights/quote", { method: "POST", body: JSON.stringify({ netFare, sector }) });

export const checkout = (body: unknown) => call<Order>("/book/flights/checkout", { method: "POST", auth: true, body: JSON.stringify(body) });

export const getOrder = (id: string) => call<Order>(`/book/flights/orders/${encodeURIComponent(id)}`, { auth: true });

export const demoPay = (id: string) => call<Order>(`/book/flights/orders/${encodeURIComponent(id)}/demo-pay`, { method: "POST", auth: true, body: "{}" });

/** POST /book/flights/ticket-pdf - same fields as book-mobile downloadTicketPdf(). Saves the PDF. */
export async function downloadTicket(order: Order) {
  const f = order.flight || {};
  const res = await send("/book/flights/ticket-pdf", {
    method: "POST",
    body: JSON.stringify({
      bookingId: order.requestId,
      pnr: order.pnr || "",
      airline: f.airline || "",
      flightCode: f.flightCode || "",
      fromCode: f.fromCode || "",
      toCode: f.toCode || "",
      date: f.date || "",
      depart: f.depart || "",
      arrive: f.arrive || "",
      duration: f.duration || "",
      travellerName: order.travellerName || "",
      email: order.travellerEmail || "",
      phone: digitsPhone(order.travellerPhone || ""),
      total: order.total,
      cabin: f.cabin || "",
      airlineCode: f.airlineCode || "",
      fromCity: cityOf(f.fromCode || ""),
      toCity: cityOf(f.toCode || ""),
      passengers: (order.passengers ?? []).map((p) => [p.title, p.fullName].filter(Boolean).join(" ")).filter(Boolean),
      netFare: order.netFare,
      convenienceFee: order.markup,
      gst: order.gst,
    }),
  });
  await savePdf(res, `eticket-${order.requestId}.pdf`);
}

/** Saves a ticket answer from our API as a file. */
export async function savePdf(res: Response, fallbackName: string) {
  if (!res.ok) {
    const body = (await res.json().catch(() => ({}))) as { message?: string | string[] };
    const detail = Array.isArray(body.message) ? body.message.join(", ") : body.message;
    throw new Error(`Could not download the e-ticket${detail ? `: ${detail}` : ` (HTTP ${res.status})`}.`);
  }
  const name = /filename="?([^";]+)"?/.exec(res.headers.get("Content-Disposition") || "")?.[1] || fallbackName;
  const url = URL.createObjectURL(await res.blob());
  const a = Object.assign(document.createElement("a"), { href: url, download: name });
  a.click();
  setTimeout(() => URL.revokeObjectURL(url), 2000);
}

/** Every Indian airport with scheduled passenger flights (big cities first, then A to Z), then a few abroad. */
export const airports: [string, string][] = [
  ["DEL", "Delhi"],
  ["BOM", "Mumbai"],
  ["BLR", "Bengaluru"],
  ["MAA", "Chennai"],
  ["CCU", "Kolkata"],
  ["HYD", "Hyderabad"],
  ["PNQ", "Pune"],
  ["GOI", "Goa"],
  ["AMD", "Ahmedabad"],
  ["JAI", "Jaipur"],
  ["COK", "Kochi"],
  ["LKO", "Lucknow"],
  ["NMI", "Navi Mumbai"],
  ["GOX", "Goa Mopa"],
  ["AIP", "Adampur"],
  ["IXA", "Agartala"],
  ["AGX", "Agatti"],
  ["AGR", "Agra"],
  ["AJL", "Aizawl"],
  ["ATQ", "Amritsar"],
  ["IXU", "Aurangabad"],
  ["AYJ", "Ayodhya"],
  ["IXB", "Bagdogra"],
  ["BEK", "Bareilly"],
  ["BUP", "Bathinda"],
  ["IXG", "Belagavi"],
  ["BHU", "Bhavnagar"],
  ["BHO", "Bhopal"],
  ["BBI", "Bhubaneswar"],
  ["BHJ", "Bhuj"],
  ["IXX", "Bidar"],
  ["BKB", "Bikaner"],
  ["PAB", "Bilaspur"],
  ["IXC", "Chandigarh"],
  ["CJB", "Coimbatore"],
  ["COH", "Cooch Behar"],
  ["DBR", "Darbhanga"],
  ["DED", "Dehradun"],
  ["DGH", "Deoghar"],
  ["DHM", "Dharamshala"],
  ["RUP", "Dhubri"],
  ["DIB", "Dibrugarh"],
  ["DMU", "Dimapur"],
  ["DIU", "Diu"],
  ["RDP", "Durgapur"],
  ["PYG", "Gangtok"],
  ["GAY", "Gaya"],
  ["GOP", "Gorakhpur"],
  ["GAU", "Guwahati"],
  ["GWL", "Gwalior"],
  ["HSS", "Hisar"],
  ["HBX", "Hubballi"],
  ["IMF", "Imphal"],
  ["IDR", "Indore"],
  ["HGI", "Itanagar"],
  ["JLR", "Jabalpur"],
  ["JGB", "Jagdalpur"],
  ["JSA", "Jaisalmer"],
  ["JLG", "Jalgaon"],
  ["IXJ", "Jammu"],
  ["JGA", "Jamnagar"],
  ["IXW", "Jamshedpur"],
  ["PYB", "Jeypore"],
  ["JRG", "Jharsuguda"],
  ["JDH", "Jodhpur"],
  ["JRH", "Jorhat"],
  ["CDP", "Kadapa"],
  ["GBI", "Kalaburagi"],
  ["IXY", "Kandla"],
  ["CNN", "Kannur"],
  ["KNU", "Kanpur"],
  ["IXK", "Keshod"],
  ["HJR", "Khajuraho"],
  ["KQH", "Kishangarh"],
  ["KLH", "Kolhapur"],
  ["CCJ", "Kozhikode"],
  ["KUU", "Kullu"],
  ["KJB", "Kurnool"],
  ["KBK", "Kushinagar"],
  ["IXL", "Leh"],
  ["IXI", "Lilabari"],
  ["IXM", "Madurai"],
  ["IXE", "Mangaluru"],
  ["MYQ", "Mysuru"],
  ["NAG", "Nagpur"],
  ["NDC", "Nanded"],
  ["ISK", "Nashik"],
  ["PGH", "Pantnagar"],
  ["IXT", "Pasighat"],
  ["IXP", "Pathankot"],
  ["PAT", "Patna"],
  ["PBD", "Porbandar"],
  ["IXZ", "Port Blair"],
  ["IXD", "Prayagraj"],
  ["PNY", "Puducherry"],
  ["RPR", "Raipur"],
  ["RJA", "Rajahmundry"],
  ["HSR", "Rajkot"],
  ["IXR", "Ranchi"],
  ["REW", "Rewa"],
  ["RRK", "Rourkela"],
  ["SXV", "Salem"],
  ["TNI", "Satna"],
  ["SHL", "Shillong"],
  ["SLV", "Shimla"],
  ["SAG", "Shirdi"],
  ["RQY", "Shivamogga"],
  ["IXS", "Silchar"],
  ["SDW", "Sindhudurg"],
  ["SSE", "Solapur"],
  ["SXR", "Srinagar"],
  ["STV", "Surat"],
  ["TEZ", "Tezpur"],
  ["TEI", "Tezu"],
  ["TRV", "Thiruvananthapuram"],
  ["TCR", "Thoothukudi"],
  ["TRZ", "Tiruchirappalli"],
  ["TIR", "Tirupati"],
  ["UDR", "Udaipur"],
  ["BDQ", "Vadodara"],
  ["VNS", "Varanasi"],
  ["VDY", "Vidyanagar"],
  ["VGA", "Vijayawada"],
  ["VTZ", "Visakhapatnam"],
  ["ZER", "Ziro"],
  ["DXB", "Dubai"],
  ["SIN", "Singapore"],
  ["BKK", "Bangkok"],
];
/** Other names people type for these cities. */
/** Other names people type for the same airport. */
export const airportWords: Record<string, string> = {
  DEL: "New Delhi Noida Gurgaon Gurugram",
  BOM: "Bombay",
  BLR: "Bangalore",
  MAA: "Madras",
  CCU: "Calcutta",
  HYD: "Secunderabad",
  GOI: "Dabolim Panaji Panjim",
  AMD: "Gandhinagar",
  COK: "Cochin Ernakulam",
  GOX: "Manohar North Goa",
  AIP: "Jalandhar Punjab",
  IXA: "Tripura",
  AGX: "Lakshadweep",
  AGR: "Taj",
  AJL: "Mizoram",
  IXU: "Chhatrapati Sambhajinagar",
  IXB: "Siliguri Darjeeling",
  IXG: "Belgaum",
  BBI: "Odisha Puri",
  BHJ: "Kutch",
  IXC: "Mohali Panchkula",
  CJB: "Ooty",
  DED: "Rishikesh Haridwar Jolly Grant",
  DHM: "Kangra Gaggal",
  RUP: "Rupsi",
  DMU: "Nagaland",
  PYG: "Pakyong Sikkim",
  GAY: "Bodh Gaya",
  GAU: "Assam",
  HBX: "Hubli Dharwad",
  IMF: "Manipur",
  HGI: "Hollongi Donyi Polo Arunachal",
  JGB: "Bastar",
  CDP: "Cuddapah",
  GBI: "Gulbarga",
  IXY: "Gandhidham",
  IXK: "Junagadh Somnath",
  KQH: "Ajmer Pushkar",
  KLH: "Sangli Miraj",
  CCJ: "Calicut",
  KUU: "Manali Bhuntar",
  KJB: "Orvakal",
  IXL: "Ladakh",
  IXI: "North Lakhimpur",
  IXE: "Mangalore Udupi",
  MYQ: "Mysore",
  ISK: "Ozar",
  PGH: "Nainital",
  IXZ: "Sri Vijaya Puram Andaman",
  IXD: "Allahabad",
  PNY: "Pondicherry",
  RJA: "Rajamahendravaram",
  HSR: "Hirasar",
  SHL: "Meghalaya",
  SAG: "Sai Baba",
  SSE: "Sholapur",
  SDW: "Chipi Malvan Konkan",
  RQY: "Shimoga",
  PAB: "Chhattisgarh",
  RRK: "Odisha",
  PYB: "Koraput",
  SXR: "Kashmir",
  TRV: "Trivandrum Kovalam",
  TCR: "Tuticorin",
  TRZ: "Trichy",
  TIR: "Tirumala",
  BDQ: "Baroda",
  VNS: "Banaras Kashi",
  VDY: "Ballari Bellary Hampi Toranagallu",
  VTZ: "Vizag",
};
const international = new Set(["DXB", "SIN", "BKK"]);
export const sectorOf = (from: string, to: string) => (international.has(from) || international.has(to) ? "international" : "domestic");
export const cityOf = (code: string) => airports.find(([c]) => c === code)?.[1] ?? code;
/** Exact rupees: whole amounts without decimals, otherwise 2 decimals (e.g. ₹6,890.58). */
export const inr = (n: number) => {
  const v = Number(n || 0);
  return `₹${v.toLocaleString("en-IN", { minimumFractionDigits: Number.isInteger(v) ? 0 : 2, maximumFractionDigits: 2 })}`;
};

const remembered = new Map<string, { at: number; value: Promise<unknown> }>();

/**
 * Keeps an answer in memory for `ms`, so going back to a results page, or a search started from the
 * form before the page opens, never loads twice. Failed answers are forgotten at once.
 */
export function remember<T>(key: string, ms: number, load: () => Promise<T>): Promise<T> {
  const hit = remembered.get(key);
  if (hit && Date.now() - hit.at < ms) return hit.value as Promise<T>;
  const value = load();
  remembered.set(key, { at: Date.now(), value });
  value.catch(() => remembered.get(key)?.value === value && remembered.delete(key));
  if (remembered.size > 60) remembered.delete(remembered.keys().next().value!);
  return value;
}
