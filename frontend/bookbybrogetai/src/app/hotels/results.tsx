"use client";

import { SearchSummary } from "@/components/search-summary";
import Image from "next/image";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState, type ReactNode } from "react";
import { SampleNotice, Stars } from "@/components/hotel-bits";
import { HotelSearchForm } from "@/components/hotel-search-form";
import { Icon } from "@/components/icons";
import { inr, localDay } from "@/lib/api";
import { guestsLabel, nightsOf, searchHotels, shortDay, stayFromParams, stayQuery, type Hotel, type StaySearch } from "@/lib/hotels";

type Sort = "low" | "high" | "stars";
const budgets: [number, string][] = [[0, "Any price"], [4000, "Under ₹4,000"], [7500, "Under ₹7,500"]];

export function HotelResults() {
  const params = useSearchParams();
  const search = useMemo(() => stayFromParams(params, localDay(0)), [params]);
  const [result, setResult] = useState<{ search: StaySearch; hotels: Hotel[]; error: string } | null>(null);
  const [sort, setSort] = useState<Sort>("low");
  const [budget, setBudget] = useState(0);
  const [stars, setStars] = useState(0);
  const [pool, setPool] = useState(false);
  const [showFilters, setShowFilters] = useState(false);

  useEffect(() => {
    let live = true;
    searchHotels(search)
      .then((hotels) => live && setResult({ search, hotels, error: "" }))
      .catch(() => live && setResult({ search, hotels: [], error: "Could not load hotels. Please try again." }));
    return () => {
      live = false;
    };
  }, [search]);

  const hotels = result?.search === search ? result.hotels : null;
  const shown = useMemo(
    () =>
      (hotels ?? [])
        .filter((h) => (!budget || h.price <= budget) && (!stars || h.stars === stars) && (!pool || h.amenities.includes("Pool")))
        .sort((a, b) => (sort === "low" ? a.price - b.price : sort === "high" ? b.price - a.price : b.stars - a.stars || a.price - b.price)),
    [hotels, budget, stars, pool, sort],
  );
  const nights = nightsOf(search);
  const active = [budget, stars, pool].filter(Boolean).length;
  const reset = () => {
    setBudget(0);
    setStars(0);
    setPool(false);
  };

  return (
    <div className="mx-auto max-w-6xl px-4 py-6">
      <SearchSummary icon="hotel" from={`Hotels in ${search.city}`} detail={`${shortDay(search.checkIn)} to ${shortDay(search.checkOut)}, ${nights} night${nights > 1 ? "s" : ""}, ${guestsLabel(search)}`}>
        <HotelSearchForm key={stayQuery(search)} compact initial={search} />
      </SearchSummary>
      <div className="mt-4"><SampleNotice /></div>

      <div className="mt-7 flex flex-wrap items-end justify-between gap-3">
        <div>
          <h1 className="text-3xl font-extrabold">Hotels in {search.city}</h1>
          <p className="mt-1 text-sm text-muted">{shortDay(search.checkIn)} to {shortDay(search.checkOut)}, {nights} night{nights > 1 ? "s" : ""}, {guestsLabel(search)}</p>
        </div>
        <label className="flex items-center gap-2 text-sm font-semibold text-muted">Sort by
          <select value={sort} onChange={(e) => setSort(e.target.value as Sort)} className="rounded-xl border border-line bg-white px-3 py-2.5 font-bold text-ink outline-none focus:border-brand">
            <option value="low">Price, low to high</option>
            <option value="high">Price, high to low</option>
            <option value="stars">Star rating</option>
          </select>
        </label>
      </div>

      <div className="mt-6 grid gap-6 lg:grid-cols-[220px_minmax(0,1fr)]">
        <button type="button" aria-expanded={showFilters} onClick={() => setShowFilters(!showFilters)} className="btn-ghost justify-self-start lg:hidden">{showFilters ? "Hide filters" : `Filters${active ? ` (${active})` : ""}`}</button>
        <aside aria-label="Filters" className={`${showFilters ? "flex" : "hidden"} flex-wrap gap-x-8 gap-y-5 lg:sticky lg:top-24 lg:flex lg:h-fit lg:flex-col`}>
          <Filter title="Price per night">{budgets.map(([v, l]) => <Choice key={v} on={budget === v} onClick={() => setBudget(v)}>{l}</Choice>)}</Filter>
          <Filter title="Star rating">{[0, 5, 4, 3].map((v) => <Choice key={v} on={stars === v} onClick={() => setStars(v)}>{v ? `${v} star` : "Any"}</Choice>)}</Filter>
          <Filter title="Amenities"><Choice on={pool} onClick={() => setPool(!pool)}>Pool</Choice></Filter>
          {active ? <button type="button" onClick={reset} className="self-start text-sm font-bold text-brand hover:underline">Clear filters</button> : null}
        </aside>

        <div className="space-y-4">
          {result?.error ? <p role="alert" className="rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">{result.error}</p> : null}
          {hotels === null ? [0, 1, 2].map((i) => <div key={i} className="h-[210px] skeleton rounded-2xl" />) : null}
          {hotels && !shown.length && !result?.error ? (
            <div className="rounded-2xl border border-line bg-white p-10 text-center">
              <p className="font-bold">No hotels match these filters.</p>
              <button type="button" onClick={reset} className="btn-ghost mt-4">Clear filters</button>
            </div>
          ) : null}
          {shown.map((h) => <HotelRow key={h.id} hotel={h} search={search} />)}
        </div>
      </div>
    </div>
  );
}

function HotelRow({ hotel: h, search }: { hotel: Hotel; search: StaySearch }) {
  const nights = nightsOf(search);
  return (
    <article className="group relative grid overflow-hidden rounded-2xl border border-line bg-white transition hover:border-brand/50 hover:shadow-[0_18px_36px_-24px_rgba(11,22,48,.5)] sm:grid-cols-[260px_minmax(0,1fr)]">
      <div className="relative min-h-[200px] overflow-hidden">
        <Image src={h.photos[0]} alt="" fill sizes="(min-width: 640px) 260px, 100vw" className="object-cover transition duration-500 group-hover:scale-105 motion-reduce:transition-none" />
      </div>
      <div className="flex flex-col gap-4 p-5 md:flex-row md:justify-between">
        <div className="min-w-0">
          <Stars count={h.stars} />
          <h2 className="mt-1 text-xl font-extrabold"><Link href={`/hotels/${h.id}?${stayQuery(search)}`} className="after:absolute after:inset-0">{h.name}</Link></h2>
          <p className="text-sm text-muted">{h.area}, {h.city}</p>
          <p className="mt-3 text-sm text-ink">{h.amenities.slice(0, 4).join(" · ")}</p>
          {h.rooms[0].freeCancellation ? <p className="mt-2 flex items-center gap-1.5 text-sm font-semibold text-emerald-700"><Icon name="check" size={15} strokeWidth={2.4} />Free cancellation</p> : null}
        </div>
        <div className="flex shrink-0 items-end justify-between gap-4 md:flex-col md:justify-end md:text-right">
          <div>
            <p className="font-display text-2xl font-extrabold">{inr(h.price)}</p>
            <p className="text-xs text-muted">per night, plus taxes</p>
            <p className="text-xs text-muted">{inr(h.price * nights * search.rooms)} for {nights} night{nights > 1 ? "s" : ""}{search.rooms > 1 ? `, ${search.rooms} rooms` : ""}</p>
          </div>
          <span aria-hidden className="btn-primary whitespace-nowrap">View rooms</span>
        </div>
      </div>
    </article>
  );
}

function Filter({ title, children }: { title: string; children: ReactNode }) {
  return (
    <div role="group" aria-label={title}>
      <p className="mb-2 text-sm font-bold">{title}</p>
      <div className="flex flex-wrap gap-2">{children}</div>
    </div>
  );
}

function Choice({ on, onClick, children }: { on: boolean; onClick: () => void; children: ReactNode }) {
  return <button type="button" aria-pressed={on} onClick={onClick} className={`rounded-lg border px-3 py-1.5 text-sm font-semibold transition ${on ? "border-ink bg-ink text-white" : "border-line bg-white text-ink hover:border-brand/50"}`}>{children}</button>;
}
