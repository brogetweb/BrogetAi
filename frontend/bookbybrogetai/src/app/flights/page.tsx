"use client";

import { useSearchParams } from "next/navigation";
import { Suspense, useEffect, useMemo, useState } from "react";
import { FlightCard, FlightFilter, FlightList, FlightListHead, matchesQuery, useBookFlight } from "@/components/flight-card";
import { SearchForm } from "@/components/search-form";
import { SearchSummary } from "@/components/search-summary";
import { cityOf, localDay, session, type SearchInput } from "@/lib/api";
import { useFlightSearch } from "@/lib/use-flight-search";

export default function FlightsPage() {
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading…</p>}>
      <Results />
    </Suspense>
  );
}

type Sort = "cheap" | "early" | "fast";
const cabinName: Record<string, string> = { "0": "Economy", "3": "Premium", "1": "Business", "2": "First" };

function Results() {
  const params = useSearchParams();
  const book = useBookFlight();
  const search: SearchInput = useMemo(
    () => ({
      origin: params.get("from") || "DEL",
      destination: params.get("to") || "BOM",
      travelDate: params.get("date") || localDay(1),
      adults: Number(params.get("adults") || 1),
      cabin: params.get("cabin") || "0",
    }),
    [params],
  );
  const { flights, error, refreshing } = useFlightSearch(search);
  const [sort, setSort] = useState<Sort>("cheap");
  const [nonstop, setNonstop] = useState(false);
  const [query, setQuery] = useState("");

  const shown = useMemo(() => {
    const mins = (d: string) => {
      const hm = /^(\d{1,3})h?:(\d{1,2})m?$/i.exec(d.trim());
      if (hm) return Number(hm[1]) * 60 + Number(hm[2]);
      return Number(/(\d+)h/.exec(d)?.[1] ?? 0) * 60 + Number(/(\d+)m/.exec(d)?.[1] ?? 0);
    };
    const rows = (flights ?? []).filter((f) => (!nonstop || f.stops === 0) && matchesQuery(f, query));
    return [...rows].sort((a, b) => (sort === "cheap" ? a.price - b.price : sort === "early" ? a.depart.localeCompare(b.depart) : mins(a.duration) - mins(b.duration)));
  }, [flights, sort, nonstop, query]);

  const minPrice = flights?.length ? Math.min(...flights.map((f) => f.price)) : 0;
  const dateLabel = new Date(search.travelDate).toLocaleDateString("en-IN", { weekday: "short", day: "numeric", month: "short" });
  return (
    <div className="mx-auto max-w-6xl px-4 py-6">
      <SearchSummary icon="plane" from={cityOf(search.origin)} to={cityOf(search.destination)} detail={`${dateLabel} · ${search.adults} adult${search.adults > 1 ? "s" : ""} · ${cabinName[search.cabin] ?? "Economy"}`}>
        <SearchForm compact initial={{ from: search.origin, to: search.destination, date: search.travelDate, adults: search.adults, cabin: search.cabin }} />
      </SearchSummary>

      <div className="mt-6 flex flex-wrap items-end justify-between gap-3">
        <div>
          <h1 className="text-2xl font-extrabold">{cityOf(search.origin)} to {cityOf(search.destination)}</h1>
          <p className="text-sm text-muted">{dateLabel} · {search.adults} adult{search.adults > 1 ? "s" : ""} · {flights ? `${shown.length} of ${flights.length} flights` : "searching…"}{refreshing ? <span className="ml-2 inline-flex items-center gap-1.5 text-brand"><span className="h-1.5 w-1.5 animate-pulse rounded-full bg-brand" />Updating fares</span> : null}</p>
        </div>
        <div className="flex w-full flex-wrap items-center gap-2 lg:w-auto">
          <FlightFilter value={query} onChange={setQuery} />
          <label className="chip cursor-pointer select-none">
            <input type="checkbox" checked={nonstop} onChange={(e) => setNonstop(e.target.checked)} className="accent-brand" /> Non-stop only
          </label>
          <div className="inline-flex rounded-xl border border-line bg-white p-1">
            {([["cheap", "Cheapest"], ["early", "Earliest"], ["fast", "Fastest"]] as [Sort, string][]).map(([k, l]) => (
              <button key={k} type="button" onClick={() => setSort(k)} className={`rounded-lg px-3 py-1.5 text-xs font-bold ${sort === k ? "bg-ink text-white" : "text-muted hover:text-ink"}`}>{l}</button>
            ))}
          </div>
        </div>
      </div>

      {!session.token() ? (
        <p className="mt-4 rounded-xl border border-brand/20 bg-[#eef4ff] px-4 py-3 text-sm text-brand-dark">
          You can browse all fares. <b>To book, you&apos;ll create a free profile</b> (takes 30 seconds).
        </p>
      ) : null}
      {error ? <p className="mt-4 rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">{error}</p> : null}

      <div className="mt-5 space-y-3">
        {flights === null ? <SlowNote key={`${search.origin}${search.destination}${search.travelDate}`} /> : null}
        {flights === null ? <FlightList>{Array.from({ length: 4 }, (_, i) => <div key={i} className="h-[66px] skeleton rounded-xl" />)}</FlightList> : null}
        {flights && shown.length === 0 && !error ? (
          <p className="rounded-2xl border border-line bg-white p-10 text-center text-muted">{query ? `No flights match "${query}". Clear the search box to see all flights.` : "No flights for this search. Try another date."}</p>
        ) : null}
        {shown.length ? (
          <FlightList>
            <FlightListHead />
            {shown.map((f, i) => <FlightCard key={f.id + i} index={i} flight={f} lowest={f.price === minPrice} onBook={() => book(f, search)} />)}
          </FlightList>
        ) : null}
      </div>
    </div>
  );
}

/** After a few seconds of waiting, say that the airline system is still working, so nobody thinks it is stuck. */
function SlowNote() {
  const [step, setStep] = useState(0);
  useEffect(() => {
    const timers = [setTimeout(() => setStep(1), 6_000), setTimeout(() => setStep(2), 25_000)];
    return () => timers.forEach(clearTimeout);
  }, []);
  if (!step) return null;
  return (
    <p role="status" className="flex items-center gap-3 rounded-xl border border-brand/15 bg-[#eef4ff] px-4 py-3 text-sm text-brand-dark">
      <span aria-hidden className="h-4 w-4 shrink-0 animate-spin rounded-full border-2 border-brand/25 border-t-brand" />
      {step === 1 ? "Getting live fares from the airlines…" : "The airline system is slow right now. Still searching, this can take up to a minute."}
    </p>
  );
}
