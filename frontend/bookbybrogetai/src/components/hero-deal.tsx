"use client";

import Link from "next/link";
import { useMemo, useState } from "react";
import { cityOf, inr, localDay, type Flight, type SearchInput } from "@/lib/api";
import { useFlightSearch } from "@/lib/use-flight-search";

const lowest = (list: Flight[]) => list.reduce<Flight | null>((best, f) => (!best || f.price < best.price ? f : best), null);

/** Hero side card: tomorrow's lowest live fare on the home route, styled as a boarding pass. */
export function HeroDeal() {
  const [search] = useState<SearchInput>(() => ({ origin: "DEL", destination: "BOM", travelDate: localDay(1), adults: 1, cabin: "0" }));
  const { flights } = useFlightSearch(search);
  const deal = useMemo(() => {
    const flight = flights && lowest(flights);
    return flight ? { flight, count: flights.length } : null;
  }, [flights]);
  const failed = flights !== null && !deal;

  const href = `/flights?from=${search.origin}&to=${search.destination}&date=${search.travelDate}&adults=1&cabin=0`;
  const day = new Date(`${search.travelDate}T00:00:00`).toLocaleDateString("en-IN", { weekday: "short", day: "numeric", month: "short" });
  const f = deal?.flight;

  return (
    <div className="relative mx-auto w-full max-w-[400px]">
      <div aria-hidden className="absolute inset-0 translate-x-4 translate-y-4 rotate-3 rounded-[26px] bg-white/10 ring-1 ring-white/15" />
      <div className="relative overflow-hidden rounded-[26px] bg-white text-ink shadow-[0_30px_70px_-30px_rgba(0,0,0,.55)]">
        <div className="flex items-center justify-between bg-[linear-gradient(120deg,#0b1630,#1d3f9a)] px-6 py-4 text-white">
          <span className="text-[11px] font-extrabold tracking-[.2em] text-white/70">LOWEST FARE TOMORROW</span>
          <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-400/15 px-2.5 py-1 text-[10px] font-extrabold tracking-wide text-emerald-300">
            <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-emerald-300" />LIVE
          </span>
        </div>

        <div className="px-6 pb-5 pt-5">
          <div className="flex items-end justify-between gap-3">
            <div>
              <p className="font-display text-4xl font-extrabold leading-none">{search.origin}</p>
              <p className="mt-1 text-xs font-semibold text-muted">{cityOf(search.origin)}</p>
            </div>
            <div className="mb-4 flex flex-1 items-center gap-1.5 text-brand">
              <span className="h-px flex-1 border-t border-dashed border-brand/40" />
              <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true" className="rotate-90"><path d="M21 16v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0V9l-8 5v2l8-2.5V19l-2 1.5V22l3.5-1 3.5 1v-1.5L13 19v-5.5z" /></svg>
              <span className="h-px flex-1 border-t border-dashed border-brand/40" />
            </div>
            <div className="text-right">
              <p className="font-display text-4xl font-extrabold leading-none">{search.destination}</p>
              <p className="mt-1 text-xs font-semibold text-muted">{cityOf(search.destination)}</p>
            </div>
          </div>

          <dl className="mt-5 grid grid-cols-3 gap-3 rounded-2xl bg-soft px-4 py-3 text-xs">
            <div>
              <dt className="font-semibold text-subtle">Date</dt>
              <dd className="mt-0.5 font-bold">{day}</dd>
            </div>
            <div>
              <dt className="font-semibold text-subtle">Departs</dt>
              <dd className="mt-0.5 font-bold">{f ? f.depart : <Shimmer />}</dd>
            </div>
            <div>
              <dt className="font-semibold text-subtle">Flight</dt>
              <dd className="mt-0.5 truncate font-bold">{f ? `${f.airlineCode} ${f.flightNumber}` : <Shimmer />}</dd>
            </div>
          </dl>
        </div>

        <div className="relative border-t-2 border-dashed border-line px-6 py-5">
          <span aria-hidden className="absolute -left-3 -top-3 h-6 w-6 rounded-full bg-[#143c97]" />
          <span aria-hidden className="absolute -right-3 -top-3 h-6 w-6 rounded-full bg-[#1a52e0]" />
          <div className="flex items-end justify-between gap-4">
            <div className="min-w-0">
              <p className="truncate text-xs font-semibold text-muted">{f ? `${f.airlineName} · ${f.stops === 0 ? "Non-stop" : `${f.stops} stop${f.stops > 1 ? "s" : ""}`}` : failed ? "Live fares" : "Checking airlines"}</p>
              <p className="mt-0.5 font-display text-3xl font-extrabold text-ink">
                {f ? inr(f.price) : failed ? "See fares" : <Shimmer wide />}
              </p>
              <p className="text-[11px] text-subtle">{deal ? `per adult · ${deal.count} flights compared` : "per adult, taxes included"}</p>
            </div>
            <Link href={href} className="btn-sun shrink-0 px-5 py-3">View flights</Link>
          </div>
        </div>
      </div>
    </div>
  );
}

function Shimmer({ wide = false }: { wide?: boolean }) {
  return <span className={`inline-block animate-pulse rounded bg-line align-middle ${wide ? "h-7 w-32" : "h-3.5 w-14"}`} />;
}
