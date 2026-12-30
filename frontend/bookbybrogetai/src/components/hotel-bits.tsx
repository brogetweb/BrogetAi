"use client";

import { useEffect, useState } from "react";
import { Icon, type IconName } from "@/components/icons";
import { getHotel, searchHotels, type Environment, type HotelView, type StaySearch } from "@/lib/hotels";

export function Stars({ count }: { count: number }) {
  if (!count) return null;
  return (
    <span role="img" aria-label={`${count} star hotel`} className="inline-flex gap-0.5 text-[#e08a00]">
      {Array.from({ length: count }, (_, i) => (
        <svg key={i} width="14" height="14" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="m12 2.6 2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.4l-5.9 3.2 1.2-6.5L2.5 9.5l6.6-.9z" /></svg>
      ))}
    </span>
  );
}

const AMENITY_ICONS: [RegExp, IconName][] = [
  [/wi-?fi|internet/i, "wifi"],
  [/pool/i, "pool"],
  [/breakfast/i, "coffee"],
  [/restaurant|dining|room service|bar\b|lounge/i, "food"],
  [/parking|valet/i, "parking"],
  [/\bspa\b|massage/i, "spa"],
  [/gym|fitness|health club/i, "gym"],
  [/24-hour|front desk|check-in|check-out/i, "clock"],
  [/airport|shuttle|transport/i, "plane"],
  [/business|meeting|conference|banquet/i, "suitcase"],
  [/laundry|dry clean/i, "tag"],
  [/newspaper|elevator|luggage|concierge/i, "check"],
];

/** "Verna Plateau, , Goa,India" to "Verna Plateau, Goa, India". */
export const tidyAddress = (text: string) => text.split(",").map((x) => x.trim()).filter(Boolean).join(", ");

/** Useful facilities first; counts and sizes ("Number of meeting rooms - 2") last. */
export function rankAmenities(list: string[]) {
  const dull = (a: string) => /^number of|size \(|\(surcharge\)/i.test(a);
  return [...list.filter((a) => !dull(a)), ...list.filter(dull)];
}

/** A line icon that fits a facility, or a tick when nothing fits. */
export const amenityIcon = (text: string): IconName => AMENITY_ICONS.find(([re]) => re.test(text))?.[1] ?? "check";

/** The supplier sends "Free Wifi" and "WIFI" for one thing; keep the first wording only. */
export function uniqueFacilities(list: string[]) {
  const seen = new Set<string>();
  return list.filter((f) => {
    const k = f.toLowerCase().replace(/[^a-z]/g, "").replace(/^free/, "");
    if (!k || seen.has(k)) return false;
    seen.add(k);
    return true;
  });
}

export function FacilityChips({ items, max = 4, size = "sm" }: { items: string[]; max?: number; size?: "sm" | "md" }) {
  const list = uniqueFacilities(items);
  if (!list.length) return null;
  const chip = size === "md" ? "px-3 py-1.5 text-[13px]" : "px-2.5 py-1 text-xs";
  return (
    <ul className="flex flex-wrap gap-1.5">
      {list.slice(0, max).map((f) => (
        <li key={f} className={`inline-flex items-center gap-1.5 rounded-full border border-line bg-soft/70 font-semibold text-ink ${chip}`}>
          <Icon name={amenityIcon(f)} size={size === "md" ? 15 : 13} className="text-brand" />
          {f}
        </li>
      ))}
      {list.length > max ? <li className={`rounded-full font-semibold text-muted ${chip}`}>+{list.length - max} more</li> : null}
    </ul>
  );
}

/** Calm stand in when a hotel shares no usable photo. Never a stock room that could be mistaken for this hotel. */
export function PhotoPlaceholder({ label, className = "", big = false }: { label?: string; className?: string; big?: boolean }) {
  return (
    <span role={label ? "img" : undefined} aria-label={label || undefined} className={`relative grid h-full w-full place-items-center overflow-hidden bg-[radial-gradient(120%_90%_at_10%_0%,#e7eeff_0%,#f3efff_55%,#fdf3ec_100%)] ${className}`}>
      <span aria-hidden className="absolute inset-0 opacity-[.35] [background-image:radial-gradient(#c9d6f5_1px,transparent_1px)] [background-size:14px_14px]" />
      <span className="relative flex flex-col items-center gap-2 text-brand/55">
        <span className={`grid place-items-center rounded-2xl bg-white/80 shadow-[0_8px_24px_-12px_rgba(29,91,255,.45)] ${big ? "h-16 w-16" : "h-12 w-12"}`}>
          <Icon name="hotel" size={big ? 30 : 24} />
        </span>
        {big ? <span className="text-xs font-bold text-muted">Photos not shared by the hotel yet</span> : null}
      </span>
    </span>
  );
}

/**
 * Supplier photos come from another site, so they load as plain images. When one is missing or
 * blocked we show the placeholder instead.
 */
export function HotelPhoto({ src, alt = "", className = "", eager = false }: { src: string; seed?: string; alt?: string; className?: string; eager?: boolean }) {
  const [failed, setFailed] = useState("");
  if (!src || failed === src) return <PhotoPlaceholder label={alt} className={className} />;
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={src} alt={alt} loading={eager ? "eager" : "lazy"} decoding="async" referrerPolicy="no-referrer" onError={() => setFailed(src)} className={`h-full w-full object-cover ${className}`} />
  );
}

/** Finds which photos really load, so a gallery never shows a wall of empty frames. `null` while checking. */
export function useWorkingPhotos(list: string[]) {
  const key = list.join("|");
  const [state, setState] = useState<{ key: string; ok: string[] } | null>(null);
  useEffect(() => {
    let live = true;
    const urls = key ? key.split("|").filter(Boolean) : [];
    if (!urls.length) {
      queueMicrotask(() => live && setState({ key, ok: [] }));
      return () => {
        live = false;
      };
    }
    const ok = new Array<string | null>(urls.length).fill(null);
    let left = urls.length;
    const settle = () => {
      left -= 1;
      if (!left && live) setState({ key, ok: ok.filter((u): u is string => Boolean(u)) });
    };
    const timer = setTimeout(() => {
      left = 1;
      settle();
    }, 6000);
    urls.forEach((u, i) => {
      const img = new Image();
      img.referrerPolicy = "no-referrer";
      img.onload = () => {
        ok[i] = u;
        settle();
      };
      img.onerror = settle;
      img.src = u;
    });
    return () => {
      live = false;
      clearTimeout(timer);
    };
  }, [key]);
  return state?.key === key ? state.ok : null;
}

/** "Hotel Overview: Situated in..." to a heading and its text. */
export function aboutParts(line: string) {
  const m = /^([A-Z][A-Za-z &/]{2,40}):\s+([\s\S]+)$/.exec(line.trim());
  return m ? { title: m[1], text: m[2] } : { title: "", text: line };
}

/** Shown until real rooms are on sale, so nobody plans a trip around a test. */
export function HotelTestNotice({ environment }: { environment: Environment | undefined }) {
  if (!environment || environment === "production") return null;
  return (
    <p className="flex items-start gap-3 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">
      <Icon name="alert" size={18} className="mt-px shrink-0" />
      <span><b>Preview only.</b> These hotels come from the supplier&apos;s test system. No money is taken and bookings are not valid for a stay.</span>
    </p>
  );
}

export type HotelLoad = { key: string; view?: HotelView; searchId?: string; error?: string; gone?: boolean };

/**
 * Loads one hotel. A search is kept on the server for 30 minutes; after that the same stay is
 * searched again and the hotel is looked up by its id, so a refreshed page keeps working.
 */
export function useHotel(searchId: string, hotelId: string, stay: StaySearch, attempt = 0): HotelLoad | null {
  const key = `${searchId}|${hotelId}|${attempt}|${stay.place}|${stay.checkIn}|${stay.checkOut}|${stay.rooms}|${stay.adults}`;
  const [loaded, setLoaded] = useState<HotelLoad | null>(null);

  useEffect(() => {
    if (!hotelId) return;
    let live = true;
    const done = (value: Omit<HotelLoad, "key">) => live && setLoaded({ key, ...value });
    const fresh = async () => {
      const found = await searchHotels(stay);
      if (!found.hotels.some((h) => h.id === hotelId)) return done({ error: "This hotel has no rooms for these dates any more. Please pick another hotel.", gone: true });
      done({ view: await getHotel(found.searchId, hotelId), searchId: found.searchId });
    };
    (searchId ? getHotel(searchId, hotelId).then((view) => done({ view, searchId })) : fresh()).catch(async (e: Error & { status?: number }) => {
      if (searchId && e.status === 410) {
        try {
          return await fresh();
        } catch (again) {
          e = again as Error & { status?: number };
        }
      }
      done({ error: e.message || "Rooms could not be loaded. Please try again.", gone: e.status === 409 });
    });
    return () => {
      live = false;
    };
    // `key` covers every input.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key]);

  return loaded?.key === key ? loaded : null;
}
