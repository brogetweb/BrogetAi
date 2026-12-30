"use client";

import { useRouter } from "next/navigation";
import type { ReactNode } from "react";
import { openAuth } from "@/components/auth-drawer";
import { Icon } from "@/components/icons";
import { inr, picked, session, type Flight, type SearchInput } from "@/lib/api";

/** Sends the picked flight to /book, or opens the login drawer first when logged out. */
export function useBookFlight() {
  const router = useRouter();
  return (flight: Flight, search: SearchInput) => {
    picked.set({ flight, search });
    if (session.token()) router.push("/book");
    else openAuth("login", "/book");
  };
}

/** Stack of flight rows with a small gap between each one. */
export function FlightList({ children }: { children: ReactNode }) {
  return <div className="space-y-2">{children}</div>;
}

export function FlightListHead() {
  return (
    <div className="hidden grid-cols-[minmax(0,1.3fr)_minmax(0,2fr)_minmax(0,1fr)_auto] gap-6 px-5 pb-0.5 text-[11px] font-bold uppercase tracking-wider text-subtle md:grid">
      <span>Airline</span>
      <span>Departure · Duration · Arrival</span>
      <span className="text-right">Price</span>
      <span className="w-[76px]" />
    </div>
  );
}

/** Badge colours close to each airline's own, so rows are easy to tell apart at a glance. */
const airlineTone: Record<string, string> = {
  "6E": "bg-[#1f2a8c]",
  AI: "bg-[#b0152b]",
  IX: "bg-[#d9480f]",
  QP: "bg-[#5b2a86]",
  SG: "bg-[#c8102e]",
  S5: "bg-[#0f5fa8]",
  "9I": "bg-[#0b7a75]",
};

export function AirlineBadge({ code }: { code: string }) {
  return (
    <span className={`grid h-10 w-10 shrink-0 place-items-center rounded-full font-display text-xs font-extrabold text-white ${airlineTone[code] ?? "bg-ink"}`}>
      {code || <Icon name="plane" size={16} />}
    </span>
  );
}

/** Calendar days between take-off and landing (0 for same-day arrivals). */
function daysLater(f: Flight) {
  const first = f.segments?.[0]?.depart;
  const last = f.segments?.[f.segments.length - 1]?.arrive;
  if (!first || !last) return 0;
  const days = (Date.parse(last.split(" ")[0]) - Date.parse(first.split(" ")[0])) / 86_400_000;
  return Number.isFinite(days) ? Math.max(0, Math.round(days)) : 0;
}

/** "02:25" or "2H:25M" as "2h 25m". */
function niceDuration(value: string) {
  const hm = /^(\d{1,3})h?:(\d{1,2})m?$/i.exec(value.trim());
  return hm ? `${Number(hm[1])}h ${hm[2].padStart(2, "0")}m` : value;
}

/** One compact flight row: airline, times, price and Book on a single line (two short lines on mobile). */
export function FlightCard({ flight: f, onBook, lowest = false, index = 0, className = "" }: { flight: Flight; onBook: () => void; lowest?: boolean; index?: number; className?: string }) {
  const plus = daysLater(f);
  const via = (f.segments ?? []).slice(0, -1).map((s) => s.destination).filter(Boolean).join(", ");
  const bags = [f.cabinBaggage && `Cabin ${f.cabinBaggage}`, f.checkInBaggage && `Check-in ${f.checkInBaggage}`].filter(Boolean).join(" · ");
  return (
    <article style={{ "--d": `${Math.min(index, 12) * 35}ms` } as React.CSSProperties} className={`rise group grid grid-cols-[minmax(0,1fr)_96px] items-center gap-x-4 gap-y-2 rounded-xl border bg-white px-4 py-3.5 transition duration-300 hover:-translate-y-0.5 hover:border-brand/50 hover:shadow-[0_18px_34px_-22px_rgba(11,22,48,.5)] ${lowest ? "border-emerald-300" : "border-line"} md:grid-cols-[minmax(0,1.3fr)_minmax(0,2fr)_minmax(0,1fr)_auto] md:gap-6 md:px-5 ${className}`}>
      <div className="col-start-1 row-start-1 flex min-w-0 items-center gap-3 md:col-start-auto md:row-start-auto">
        <AirlineBadge code={f.airlineCode} />
        <div className="min-w-0">
          <p className="truncate text-sm font-bold">{f.airlineName}</p>
          <p className="truncate text-xs text-muted">{f.airlineCode} {f.flightNumber}{bags ? <span className="hidden lg:inline"> · {bags}</span> : null}</p>
        </div>
      </div>

      <div className="col-start-1 row-start-2 flex items-center gap-3 md:col-start-auto md:row-start-auto">
        <div className="w-14 shrink-0">
          <p className="font-display text-lg font-extrabold leading-tight">{f.depart}</p>
          <p className="text-[11px] font-semibold text-muted">{f.fromCode}</p>
        </div>
        <div className="min-w-0 flex-1 text-center">
          <p className="text-[11px] font-semibold text-muted">{niceDuration(f.duration)}</p>
          <div aria-hidden className="my-1 flex items-center gap-1 text-brand">
            <span className="h-1.5 w-1.5 shrink-0 rounded-full border border-current" />
            <span className="h-px flex-1 bg-brand/25" />
            {f.stops ? <><span className="h-1.5 w-1.5 shrink-0 rounded-full bg-sun" /><span className="h-px flex-1 bg-brand/25" /></> : null}
            <Icon name="plane" size={13} className="shrink-0 rotate-45 transition duration-500 group-hover:translate-x-1" />
          </div>
          <p className={`truncate text-[11px] font-semibold ${f.stops ? "text-[#b4530f]" : "text-emerald-700"}`}>{f.stops ? <>{f.stops} stop{f.stops > 1 ? "s" : ""}{via ? <span className="hidden sm:inline"> via {via}</span> : null}</> : "Non-stop"}</p>
        </div>
        <div className="w-14 shrink-0">
          <p className="relative w-max font-display text-lg font-extrabold leading-tight">{f.arrive}{plus ? <sup className="absolute -right-4 top-0.5 text-[10px] font-bold text-[#b4530f]" title={`Arrives ${plus} day${plus > 1 ? "s" : ""} later`}>+{plus}</sup> : null}</p>
          <p className="text-[11px] font-semibold text-muted">{f.toCode}</p>
        </div>
      </div>

      <div className="col-start-2 row-start-1 text-right md:col-start-auto md:row-start-auto">
        <p className="font-display text-xl font-extrabold leading-tight">{inr(f.price)}</p>
        <p className={`text-[11px] ${lowest ? "font-bold text-emerald-700" : "text-muted"}`}>{lowest ? "Lowest fare" : f.refundable ? "Refundable" : "Non-refundable"}</p>
      </div>

      <button type="button" onClick={onBook} className="btn-primary col-start-2 row-start-2 w-full px-0 md:w-[76px] py-2 text-sm md:col-start-auto md:row-start-auto">Book</button>
    </article>
  );
}

/** Text match on airline name, airline code or flight number (e.g. "indigo", "6E", "6E 2031"). */
export function matchesQuery(f: Flight, query: string) {
  const q = query.trim().toLowerCase().replace(/[\s-]/g, "");
  if (!q) return true;
  const hay = `${f.airlineName}|${f.airlineCode}|${f.flightNumber}|${f.airlineCode}${f.flightNumber}`.toLowerCase().replace(/[\s-]/g, "");
  return hay.includes(q);
}

export function FlightFilter({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  return (
    <label className="relative block w-full sm:w-72">
      <span className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-subtle"><Icon name="plane" size={16} /></span>
      <input value={value} onChange={(e) => onChange(e.target.value)} placeholder="Find airline or flight no." aria-label="Find airline or flight number" className="field mt-0 pl-9" />
    </label>
  );
}
