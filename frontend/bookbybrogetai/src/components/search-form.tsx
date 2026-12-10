"use client";

import { useRouter } from "next/navigation";
import { useState, type FormEvent, type ReactNode } from "react";
import { airports, cityOf, localDay } from "@/lib/api";

const cabins: [string, string][] = [["0", "Economy"], ["3", "Premium economy"], ["1", "Business"], ["2", "First"]];

const overlay = "absolute inset-0 h-full w-full cursor-pointer opacity-0";

/** One tile of the search bar. The real control sits invisibly on top, so native pickers and keyboards keep working. */
function Cell({ label, value, hint, compact, className = "", children }: { label: string; value: string; hint: string; compact: boolean; className?: string; children: ReactNode }) {
  return (
    <div className={`relative bg-white transition focus-within:z-[1] focus-within:shadow-[inset_0_0_0_2px_var(--color-brand)] hover:bg-soft ${compact ? "px-4 py-2.5" : "px-5 py-4"} ${className}`}>
      <p className="text-xs font-semibold text-muted">{label}</p>
      <p className={`truncate font-display font-extrabold tracking-tight text-ink ${compact ? "text-base" : "mt-0.5 text-[22px] leading-7"}`}>{value}</p>
      {compact ? null : <p className="truncate text-xs text-muted">{hint}</p>}
      {children}
    </div>
  );
}

export function SearchForm({ initial, compact = false }: { initial?: { from?: string; to?: string; date?: string; adults?: number; cabin?: string }; compact?: boolean }) {
  const router = useRouter();
  const [from, setFrom] = useState(initial?.from || "DEL");
  const [to, setTo] = useState(initial?.to || "BOM");
  const [date, setDate] = useState(initial?.date || localDay(1));
  const [adults, setAdults] = useState(initial?.adults || 1);
  const [cabin, setCabin] = useState(initial?.cabin || "0");
  const [error, setError] = useState("");

  function submit(event: FormEvent) {
    event.preventDefault();
    if (from === to) return setError("From and To can't be the same city.");
    setError("");
    router.push(`/flights?from=${from}&to=${to}&date=${date}&adults=${adults}&cabin=${cabin}`);
  }

  const day = new Date(`${date}T00:00:00`);
  const cities = airports.map(([code, city]) => <option key={code} value={code}>{city} ({code})</option>);
  return (
    <form onSubmit={submit} className={`overflow-hidden rounded-2xl border border-line bg-line ${compact ? "shadow-[0_10px_30px_-22px_rgba(11,22,48,.4)]" : "shadow-[0_30px_60px_-28px_rgba(11,22,48,.45)]"}`}>
      <div className="grid grid-cols-2 gap-px lg:grid-cols-[1.25fr_1.25fr_1.05fr_.85fr_1.1fr_auto]">
        <div className="relative col-span-2 grid sm:col-span-1">
          <Cell label="From" value={cityOf(from)} hint={`${from} airport`} compact={compact} className="pr-12">
            <select aria-label="From" value={from} onChange={(e) => setFrom(e.target.value)} className={overlay}>{cities}</select>
          </Cell>
          <button type="button" aria-label="Swap cities" onClick={() => { setFrom(to); setTo(from); }} className="absolute -bottom-5 right-5 z-[2] grid h-10 w-10 place-items-center rounded-full border border-line bg-white text-brand shadow-sm transition hover:border-brand hover:bg-brand hover:text-white sm:-right-5 sm:bottom-auto sm:top-1/2 sm:-translate-y-1/2">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" className="rotate-90 sm:rotate-0"><path d="M4 8h15l-4-4M20 16H5l4 4" /></svg>
          </button>
        </div>
        <Cell label="To" value={cityOf(to)} hint={`${to} airport`} compact={compact} className="col-span-2 sm:col-span-1 sm:pl-8">
          <select aria-label="To" value={to} onChange={(e) => setTo(e.target.value)} className={overlay}>{cities}</select>
        </Cell>
        <Cell label="Departure" value={day.toLocaleDateString("en-IN", { day: "numeric", month: "short" })} hint={day.toLocaleDateString("en-IN", { weekday: "long" })} compact={compact}>
          <input
            type="date"
            aria-label="Departure date"
            value={date}
            min={localDay(0)}
            onChange={(e) => e.target.value && setDate(e.target.value)}
            onClick={(e) => { try { e.currentTarget.showPicker(); } catch { /* older browsers open their own picker */ } }}
            className={overlay}
            required
          />
        </Cell>
        <Cell label="Travellers" value={`${adults} adult${adults > 1 ? "s" : ""}`} hint="12 years and above" compact={compact}>
          <select aria-label="Travellers" value={adults} onChange={(e) => setAdults(Number(e.target.value))} className={overlay}>
            {[1, 2, 3, 4, 5, 6].map((n) => <option key={n} value={n}>{n} adult{n > 1 ? "s" : ""}</option>)}
          </select>
        </Cell>
        <Cell label="Class" value={cabins.find(([c]) => c === cabin)?.[1].replace(" economy", "") ?? "Economy"} hint={cabin === "3" ? "Premium economy" : "Cabin class"} compact={compact} className="col-span-2 sm:col-span-1">
          <select aria-label="Class" value={cabin} onChange={(e) => setCabin(e.target.value)} className={overlay}>
            {cabins.map(([c, l]) => <option key={c} value={c}>{l}</option>)}
          </select>
        </Cell>
        <div className={`col-span-2 grid bg-white sm:col-span-1 ${compact ? "p-2" : "p-3"}`}>
          <button type="submit" className={`btn-sun px-7 ${compact ? "min-h-11" : "min-h-14 text-base"}`}>Search{compact ? "" : " flights"}</button>
        </div>
      </div>
      {error ? <p role="alert" className="border-t border-line bg-red-50 px-5 py-3 text-sm font-semibold text-red-700">{error}</p> : null}
    </form>
  );
}
