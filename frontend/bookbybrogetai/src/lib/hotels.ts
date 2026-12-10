/**
 * Hotel data for the booking flow.
 *
 * There is no hotel supplier connected yet, so these are SAMPLE properties with made-up names and
 * prices. Every screen says so and nothing can be paid for. To go live, replace the bodies of
 * searchHotels() and getHotel() with API calls that return the same shapes, then set
 * HOTELS_ARE_SAMPLES to false and wire the last step of /hotels/book to checkout.
 */
export const HOTELS_ARE_SAMPLES = true;

export type Room = { id: string; name: string; photo: string; bed: string; size: string; sleeps: number; breakfast: boolean; freeCancellation: boolean; price: number };
export type Hotel = {
  id: string;
  name: string;
  city: string;
  area: string;
  stars: number;
  photos: string[];
  about: string;
  amenities: string[];
  rooms: Room[];
  /** Cheapest room, per night, before tax. */
  price: number;
};
export type StaySearch = { city: string; checkIn: string; checkOut: string; rooms: number; adults: number };

type Kind = "coast" | "hill" | "city";
const places: { city: string; kind: Kind; base: number; areas: string[]; words?: string }[] = [
  { city: "Goa", kind: "coast", base: 3200, areas: ["Calangute", "Candolim", "Anjuna", "Palolem", "Panaji", "Morjim"], words: "Panjim" },
  { city: "Mumbai", kind: "city", base: 4200, areas: ["Bandra", "Andheri East", "Colaba", "Powai", "Juhu", "Lower Parel"], words: "Bombay" },
  { city: "Delhi", kind: "city", base: 3000, areas: ["Connaught Place", "Aerocity", "Karol Bagh", "Saket", "Hauz Khas", "Paharganj"], words: "New Delhi" },
  { city: "Bengaluru", kind: "city", base: 2900, areas: ["Indiranagar", "Koramangala", "MG Road", "Whitefield", "Hebbal", "Jayanagar"], words: "Bangalore" },
  { city: "Jaipur", kind: "city", base: 2600, areas: ["Bani Park", "C Scheme", "Amer Road", "Malviya Nagar", "Civil Lines", "Vaishali Nagar"] },
  { city: "Udaipur", kind: "hill", base: 3100, areas: ["Lake Pichola", "Fateh Sagar", "Hanuman Ghat", "Sajjangarh Road", "Old City", "Ambamata"] },
  { city: "Manali", kind: "hill", base: 2400, areas: ["Old Manali", "Vashisht", "Mall Road", "Solang Road", "Aleo", "Naggar Road"] },
  { city: "Srinagar", kind: "hill", base: 3000, areas: ["Dal Lake", "Nishat", "Rajbagh", "Boulevard Road", "Nigeen Lake", "Lal Chowk"], words: "Kashmir" },
  { city: "Kochi", kind: "coast", base: 2700, areas: ["Fort Kochi", "Marine Drive", "Mattancherry", "Vypin", "Edappally", "Kumbalangi"], words: "Cochin" },
  { city: "Hyderabad", kind: "city", base: 2700, areas: ["Banjara Hills", "HITEC City", "Gachibowli", "Jubilee Hills", "Begumpet", "Secunderabad"] },
  { city: "Chennai", kind: "coast", base: 2600, areas: ["T Nagar", "Besant Nagar", "ECR", "Mylapore", "Guindy", "Egmore"], words: "Madras" },
  { city: "Pune", kind: "city", base: 2500, areas: ["Koregaon Park", "Viman Nagar", "Shivajinagar", "Baner", "Hinjewadi", "Camp"] },
];

export const hotelCities = places.map(({ city, words }) => ({ value: city, title: city, words }));

/** Same order as `tiers`: only tiers with a pool get a pool photo. */
const covers: Record<Kind, string[]> = {
  coast: ["cliff-pool", "tree-deck", "garden-pool", "room-wood", "deck-pool", "room-loft"],
  hill: ["lake-view", "hill-view", "room-loft", "room-wood", "terrace-pool", "room-suite"],
  city: ["courtyard", "night-pool", "white-house", "room-light", "terrace-pool", "room-suite"],
};
const names: Record<Kind, string[]> = {
  coast: ["Salt & Palm Resort", "Driftwood House", "Palm Court Villas", "Blue Shutter Stay", "Teak Deck Retreat", "Casa Marina Inn"],
  hill: ["Pinewater Lodge", "Cloudline Retreat", "Cedar Loft", "Stone Hearth House", "Lakeside Terrace", "Amber Hall"],
  city: ["Courtyard Nine", "Indigo Night Hotel", "The White Portico", "Glasshouse Suites", "Lantern Street Hotel", "Amber Hall"],
};
const tiers = [
  { stars: 5, factor: 3.1, amenities: ["Pool", "Spa", "Free Wi-Fi", "Restaurant", "Gym", "Airport pickup"] },
  { stars: 4, factor: 1.9, amenities: ["Pool", "Free Wi-Fi", "Restaurant", "Gym", "Parking"] },
  { stars: 4, factor: 1.7, amenities: ["Pool", "Free Wi-Fi", "Restaurant", "Parking"] },
  { stars: 3, factor: 1.15, amenities: ["Free Wi-Fi", "Restaurant", "Parking", "Air conditioning"] },
  { stars: 5, factor: 2.6, amenities: ["Pool", "Spa", "Free Wi-Fi", "Restaurant", "Parking"] },
  { stars: 3, factor: 1, amenities: ["Free Wi-Fi", "Air conditioning", "Room service"] },
];
const path = (name: string) => `/images/hotels/${name}.jpg`;
const round = (n: number) => Math.round(n / 50) * 50 - 1;

const hotels: Hotel[] = places.flatMap(({ city, kind, base, areas }) =>
  areas.map((area, i) => {
    const tier = tiers[i];
    const from = round(base * tier.factor);
    const rooms: Room[] = [
      { id: "standard", name: "Standard room", photo: path("room-light"), bed: "1 queen bed", size: "220 sq ft", sleeps: 2, breakfast: false, freeCancellation: i % 2 === 0, price: from },
      { id: "deluxe", name: "Deluxe room", photo: path(kind === "hill" ? "room-wood" : "room-king"), bed: "1 king bed", size: "300 sq ft", sleeps: 3, breakfast: true, freeCancellation: true, price: round(from * 1.28) },
      { id: "suite", name: "Suite", photo: path(kind === "city" ? "room-suite" : "room-loft"), bed: "1 king bed and sofa bed", size: "480 sq ft", sleeps: 4, breakfast: true, freeCancellation: true, price: round(from * 1.85) },
    ];
    const photos = [...new Set([covers[kind][i], "room-king", tier.amenities.includes("Pool") ? "sea-deck" : "room-light", "room-light", "room-suite", "room-wood", "room-loft"])].slice(0, 5).map(path);
    return {
      id: `${city}-${i + 1}`.toLowerCase(),
      name: names[kind][i],
      city,
      area,
      stars: tier.stars,
      photos,
      about: `A ${tier.stars} star stay in ${area}, ${city}, with ${tier.amenities.slice(0, 3).join(", ")} and a front desk that is open all day.`,
      amenities: tier.amenities,
      rooms,
      price: from,
    };
  }),
);

export async function searchHotels(search: StaySearch): Promise<Hotel[]> {
  return hotels.filter((h) => h.city === search.city);
}

export async function getHotel(id: string): Promise<Hotel | null> {
  return hotels.find((h) => h.id === id) ?? null;
}

export const addDays = (iso: string, days: number) => new Date(Date.parse(`${iso}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);
export const nightsOf = (s: StaySearch) => Math.max(1, Math.round((Date.parse(s.checkOut) - Date.parse(s.checkIn)) / 86_400_000));
export const shortDay = (iso: string) => new Date(`${iso}T00:00:00`).toLocaleDateString("en-IN", { weekday: "short", day: "numeric", month: "short" });
export const guestsLabel = (s: Pick<StaySearch, "rooms" | "adults">) => `${s.rooms} room${s.rooms > 1 ? "s" : ""}, ${s.adults} adult${s.adults > 1 ? "s" : ""}`;

/** Stay total. GST on rooms: 5% up to ₹7,500 a night, 18% above that. */
export function stayTotal(room: Room, search: StaySearch) {
  const nights = nightsOf(search);
  const base = room.price * nights * search.rooms;
  const rate = room.price > 7500 ? 18 : 5;
  const gst = Math.round(base * rate) / 100;
  return { nights, base, rate, gst, total: base + gst };
}

const isDay = (v: string | null): v is string => Boolean(v && /^\d{4}-\d{2}-\d{2}$/.test(v) && Number.isFinite(Date.parse(v)));
const clamp = (v: string | null, min: number, max: number, fallback: number) => Math.min(max, Math.max(min, Math.trunc(Number(v)) || fallback));

/** Reads a stay from the URL; anything missing or impossible falls back to a sensible value. */
export function stayFromParams(params: { get(name: string): string | null }, today: string): StaySearch {
  const inParam = params.get("in");
  const checkIn = isDay(inParam) && inParam >= today ? inParam : addDays(today, 7);
  const outParam = params.get("out");
  const checkOut = isDay(outParam) && outParam > checkIn && outParam <= addDays(checkIn, 30) ? outParam : addDays(checkIn, 2);
  const rooms = clamp(params.get("rooms"), 1, 4, 1);
  const city = params.get("city");
  return { city: places.find((p) => p.city === city)?.city ?? "Goa", checkIn, checkOut, rooms, adults: clamp(params.get("adults"), rooms, rooms * 4, rooms * 2) };
}

export const stayQuery = (s: StaySearch) => new URLSearchParams({ city: s.city, in: s.checkIn, out: s.checkOut, rooms: String(s.rooms), adults: String(s.adults) }).toString();
