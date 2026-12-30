"use client";

import Link from "next/link";
import { useMemo, useState } from "react";
import { FlightCard, FlightFilter, FlightList, FlightListHead, matchesQuery, useBookFlight } from "@/components/flight-card";
import { Icon } from "@/components/icons";
import { cityOf, localDay, type SearchInput } from "@/lib/api";
import { useFlightSearch } from "@/lib/use-flight-search";

const FIRST = 8;
const DAYS = [1, 2, 3, 4, 5, 6, 7];

/** Live list of bookable flights on the home page, straight from the same search API. */
export function HomeFlights() {
  const book = useBookFlight();
  const [search, setSearch] = useState<SearchInput>(() => ({ origin: "DEL", destination: "BOM", travelDate: localDay(1), adults: 1, cabin: "0" }));
  const { flights, error, refreshing } = useFlightSearch(search);
  const [query, setQuery] = useState("");
  const [all, setAll] = useState(false);

  const sorted = useMemo(() => [...(flights ?? [])].sort((a, b) => a.price - b.price), [flights]);
  const matched = useMemo(() => sorted.filter((f) => matchesQuery(f, query)), [sorted, query]);
  const shown = all || query ? matched : matched.slice(0, FIRST);
  const more = `/flights?from=${search.origin}&to=${search.destination}&date=${search.travelDate}&adults=1&cabin=0`;

  return (
    <section className="mx-auto max-w-6xl px-4 pt-12 md:pt-16">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h2 className="text-3xl font-extrabold md:text-4xl">{cityOf(search.origin)} to {cityOf(search.destination)}</h2>
          <p className="mt-1.5 text-sm text-muted" aria-live="polite">
            {flights ? `${flights.length} flights, cheapest first` : "Checking live fares with the airlines. This can take a few seconds."}
            {refreshing ? ". Updating fares" : ""}
          </p>
        </div>
        <FlightFilter value={query} onChange={setQuery} />
      </div>

      <div role="group" aria-label="Travel date" className="no-scrollbar mt-6 flex gap-2 overflow-x-auto pb-1">
        {DAYS.map((n) => {
          const iso = localDay(n);
          const d = new Date(`${iso}T00:00:00`);
          const on = iso === search.travelDate;
          return (
            <button
              key={n}
              type="button"
              aria-pressed={on}
              onClick={() => { setAll(false); setSearch((s) => ({ ...s, travelDate: iso })); }}
              className={`min-w-[96px] flex-1 rounded-xl border px-3 py-2.5 text-left transition ${on ? "border-ink bg-ink text-white" : "border-line bg-white hover:border-brand/50"}`}
            >
              <span className={`block text-xs font-semibold ${on ? "text-white/75" : "text-muted"}`}>{n === 1 ? "Tomorrow" : d.toLocaleDateString("en-IN", { weekday: "long" })}</span>
              <span className="block font-display font-extrabold">{d.toLocaleDateString("en-IN", { day: "numeric", month: "short" })}</span>
            </button>
          );
        })}
      </div>

      {error ? <p role="alert" className="mt-5 rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">{error}</p> : null}
      <div className="mt-6">
        {flights === null ? <FlightList>{Array.from({ length: 5 }, (_, i) => <div key={i} className="h-[74px] skeleton rounded-xl" />)}</FlightList> : null}
        {flights && matched.length === 0 && !error ? (
          <p className="rounded-2xl border border-line bg-white p-8 text-center text-muted">{query ? `No flights match "${query}".` : "No flights found for this date. Try another day."}</p>
        ) : null}
        {shown.length ? (
          <FlightList>
            <FlightListHead />
            {shown.map((f, i) => (
              // Phones get the first four, so the page does not turn into a long list before the rest of it.
              <FlightCard key={f.id + i} index={i} flight={f} lowest={f.price === sorted[0].price} onBook={() => book(f, search)} className={i >= 4 && !all && !query ? "max-sm:hidden" : ""} />
            ))}
          </FlightList>
        ) : null}
      </div>

      {flights && !query && matched.length > 4 ? (
        <div className={`mt-6 flex flex-wrap items-center justify-center gap-3 ${matched.length > FIRST ? "" : "sm:hidden"}`}>
          <button type="button" onClick={() => setAll(!all)} className="btn-ghost px-5">{all ? "Show fewer" : `Show all ${matched.length} flights`}</button>
          <Link href={more} className="btn-ghost px-5">Sort and filter <Icon name="arrow" size={16} /></Link>
        </div>
      ) : null}
    </section>
  );
}
