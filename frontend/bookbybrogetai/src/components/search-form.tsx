"use client";

import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";
import { PickerCell, type PickerOption } from "@/components/picker-cell";
import { airportWords, airports, localDay } from "@/lib/api";

const cities: PickerOption[] = airports.map(([code, city]) => ({ value: code, title: city, tag: code, words: airportWords[code] }));
const cabins: PickerOption[] = [["0", "Economy"], ["3", "Premium"], ["1", "Business"], ["2", "First"]].map(([value, title]) => ({ value, title }));
const travellers: PickerOption[] = [1, 2, 3, 4, 5, 6].map((n) => ({ value: String(n), title: `${n} adult${n > 1 ? "s" : ""}` }));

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
  return (
    <form onSubmit={submit} className={`relative rounded-2xl border border-line bg-line ${compact ? "z-20 shadow-[0_10px_30px_-22px_rgba(11,22,48,.4)]" : "shadow-[0_30px_60px_-28px_rgba(11,22,48,.45)]"}`}>
      {/* The form can't clip its corners (the lists open past its edge), so the corner tiles are rounded instead. */}
      <div className="grid grid-cols-2 gap-px lg:grid-cols-[1.25fr_1.25fr_1.05fr_.85fr_1.1fr_auto]">
        <div className="relative col-span-2 grid sm:col-span-1">
          <PickerCell label="From" value={from} hint={`${from} airport`} options={cities} onChange={setFrom} searchable compact={compact} className={`rounded-tr-[15px] sm:rounded-tr-none lg:rounded-bl-[15px] ${compact ? "rounded-tl-[15px]" : ""}`} />
          <button type="button" aria-label="Swap cities" onClick={() => { setFrom(to); setTo(from); }} className="absolute -bottom-5 right-5 z-[2] grid h-10 w-10 place-items-center rounded-full border border-line bg-white text-brand shadow-sm transition hover:border-brand hover:bg-brand hover:text-white sm:-right-5 sm:bottom-auto sm:top-1/2 sm:-translate-y-1/2">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" className="rotate-90 sm:rotate-0"><path d="M4 8h15l-4-4M20 16H5l4 4" /></svg>
          </button>
        </div>
        <PickerCell label="To" value={to} hint={`${to} airport`} options={cities} onChange={setTo} searchable compact={compact} className="col-span-2 sm:col-span-1 sm:rounded-tr-[15px] sm:pl-3 lg:rounded-tr-none" />
        <div className={`relative bg-white transition hover:bg-soft focus-within:z-[1] focus-within:shadow-[inset_0_0_0_2px_var(--color-brand)] ${compact ? "px-4 py-2.5" : "px-5 py-4"}`}>
          <p className="text-xs font-semibold text-muted">Departure</p>
          <p className={`truncate font-display font-extrabold tracking-tight text-ink ${compact ? "text-base" : "mt-0.5 text-[22px] leading-7"}`}>{day.toLocaleDateString("en-IN", { day: "numeric", month: "short" })}</p>
          {compact ? null : <p className="truncate text-xs text-muted">{day.toLocaleDateString("en-IN", { weekday: "long" })}</p>}
          {/* The native date input sits invisibly on top, so its picker and keyboard entry keep working. */}
          <input
            type="date"
            aria-label="Departure date"
            value={date}
            min={localDay(0)}
            onChange={(e) => e.target.value && setDate(e.target.value)}
            onClick={(e) => { try { e.currentTarget.showPicker(); } catch { /* older browsers open their own picker */ } }}
            className="absolute inset-0 h-full w-full cursor-pointer opacity-0"
            required
          />
        </div>
        <PickerCell label="Travellers" value={String(adults)} hint="12 years and above" options={travellers} onChange={(v) => setAdults(Number(v))} compact={compact} />
        <PickerCell label="Class" value={cabin} hint="Cabin class" options={cabins} onChange={setCabin} compact={compact} className="col-span-2 sm:col-span-1 sm:rounded-bl-[15px] lg:rounded-bl-none" />
        <div className={`col-span-2 grid rounded-b-[15px] bg-white sm:col-span-1 sm:rounded-bl-none lg:rounded-tr-[15px] ${compact ? "p-2" : "p-3"}`}>
          <button type="submit" className={`btn-sun px-7 ${compact ? "min-h-11" : "min-h-14 text-base"}`}>Search{compact ? "" : " flights"}</button>
        </div>
      </div>
      {error ? <p role="alert" className="rounded-b-[15px] border-t border-line bg-red-50 px-5 py-3 text-sm font-semibold text-red-700">{error}</p> : null}
    </form>
  );
}
