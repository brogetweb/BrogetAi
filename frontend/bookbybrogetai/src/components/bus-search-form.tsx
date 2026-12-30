"use client";

import { useRouter } from "next/navigation";
import { useRef, useState, type FormEvent } from "react";
import { DateCell } from "@/components/date-cell";
import { PickerCell } from "@/components/picker-cell";
import { localDay } from "@/lib/api";
import { busQuery, findCities, searchBuses, type BusQuery, type City } from "@/lib/bus";

/** City tile that searches the operator's full list of cities and towns on our server. */
function BusCityCell({ label, city, onChange, compact, className }: { label: string; city: City; onChange: (city: City) => void; compact: boolean; className?: string }) {
  const [found, setFound] = useState<City[]>([]);
  const [state, setState] = useState<"loading" | "ready" | "error">("loading");
  const latest = useRef("");
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);

  function load(text: string) {
    latest.current = text;
    setState("loading");
    clearTimeout(timer.current);
    timer.current = setTimeout(() => {
      findCities(text).then(
        (cities) => {
          if (latest.current !== text) return;
          setFound(cities);
          setState("ready");
        },
        () => latest.current === text && setState("error"),
      );
    }, text ? 160 : 0);
  }

  return (
    <PickerCell
      label={label}
      value={city.id}
      selectedTitle={city.name}
      hint="City or town"
      options={found.map((c) => ({ value: c.id, title: c.name }))}
      onType={load}
      onChange={(id) => {
        const next = found.find((c) => c.id === id);
        if (next) onChange(next);
      }}
      emptyText={state === "loading" ? "Searching…" : state === "error" ? "Could not load cities. Please try again." : "No city found. Check the spelling."}
      searchable
      compact={compact}
      className={className}
    />
  );
}

export function BusSearchForm({ initial, compact = false }: { initial?: BusQuery; compact?: boolean }) {
  const router = useRouter();
  const [trip, setTrip] = useState<BusQuery>(() => initial ?? { from: { id: "4", name: "Mumbai" }, to: { id: "51", name: "Pune" }, date: localDay(1) });
  const [error, setError] = useState("");

  function submit(event: FormEvent) {
    event.preventDefault();
    if (trip.from.id === trip.to.id) return setError("From and To can't be the same city.");
    setError("");
    // Start loading now; the results page picks up the same request instead of waiting to open first.
    void searchBuses(trip.from.id, trip.to.id, trip.date).catch(() => undefined);
    router.push(`/bus?${busQuery(trip)}`);
  }

  return (
    <form onSubmit={submit} className={`relative rounded-2xl border border-line bg-line ${compact ? "z-20 shadow-[0_10px_30px_-22px_rgba(11,22,48,.4)]" : "shadow-[0_30px_60px_-28px_rgba(11,22,48,.45)]"}`}>
      <div className="grid grid-cols-2 gap-px lg:grid-cols-[1.35fr_1.35fr_1fr_auto]">
        <div className="relative col-span-2 grid sm:col-span-1">
          <BusCityCell label="From" city={trip.from} onChange={(from) => setTrip((t) => ({ ...t, from }))} compact={compact} className="rounded-tl-[15px] rounded-tr-[15px] sm:rounded-tr-none lg:rounded-bl-[15px]" />
          <button type="button" aria-label="Swap cities" onClick={() => setTrip((t) => ({ ...t, from: t.to, to: t.from }))} className="absolute -bottom-5 right-5 z-[2] grid h-10 w-10 place-items-center rounded-full border border-line bg-white text-brand shadow-sm transition duration-300 hover:scale-110 hover:border-brand hover:bg-brand hover:text-white sm:-right-5 sm:bottom-auto sm:top-1/2 sm:-translate-y-1/2">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" className="rotate-90 sm:rotate-0"><path d="M4 8h15l-4-4M20 16H5l4 4" /></svg>
          </button>
        </div>
        <BusCityCell label="To" city={trip.to} onChange={(to) => setTrip((t) => ({ ...t, to }))} compact={compact} className="col-span-2 sm:col-span-1 sm:rounded-tr-[15px] sm:pl-3 lg:rounded-tr-none" />
        <DateCell label="Travel date" value={trip.date} min={localDay(0)} max={localDay(90)} onChange={(date) => setTrip((t) => ({ ...t, date }))} compact={compact} className="col-span-2 sm:col-span-1 sm:rounded-bl-[15px] lg:rounded-bl-none" />
        <div className={`col-span-2 grid rounded-b-[15px] bg-white sm:col-span-1 sm:rounded-bl-none lg:rounded-tr-[15px] ${compact ? "p-2" : "p-3"}`}>
          <button type="submit" className={`group btn-sun px-7 ${compact ? "min-h-11" : "min-h-14 text-base"}`}>Search{compact ? "" : " buses"}<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" className="transition group-hover:translate-x-1"><path d="M5 12h14M13 6l6 6-6 6" /></svg></button>
        </div>
      </div>
      {error ? <p role="alert" className="rounded-b-[15px] border-t border-line bg-red-50 px-5 py-3 text-sm font-semibold text-red-700">{error}</p> : null}
    </form>
  );
}
