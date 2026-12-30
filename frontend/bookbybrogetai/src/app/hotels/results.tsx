"use client";

import { SearchSummary } from "@/components/search-summary";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState, type ReactNode } from "react";
import { FacilityChips, HotelPhoto, HotelTestNotice, Stars, amenityIcon, tidyAddress, uniqueFacilities } from "@/components/hotel-bits";
import { HotelSearchForm } from "@/components/hotel-search-form";
import { Icon } from "@/components/icons";
import { inr, localDay } from "@/lib/api";
import { getHotel, guestsLabel, nightsOf, niceTime, priceStay, searchHotels, shortDay, stayFromParams, stayQuery, type HotelCard, type HotelSearchResult, type StaySearch } from "@/lib/hotels";

type Sort = "low" | "high" | "stars";
const sorts: [Sort, string][] = [["low", "Lowest price"], ["high", "Highest price"], ["stars", "Star rating"]];
/** Upper limits per night, all inclusive. */
const budgets: [number, number, string][] = [[0, 3000, "Under ₹3,000"], [3000, 6000, "₹3,000 to ₹6,000"], [6000, 10000, "₹6,000 to ₹10,000"], [10000, Infinity, "Over ₹10,000"]];
const PAGE = 20;

/** What the traveller really pays for one night, all rooms, with taxes and our fee. */
const nightly = (h: HotelCard, s: StaySearch) => priceStay(h.total).total / nightsOf(s);
const facilityKey = (f: string) => f.toLowerCase().replace(/[^a-z]/g, "").replace(/^free/, "");

type Filters = { budgets: number[]; stars: number[]; facilities: string[]; name: string };
const none: Filters = { budgets: [], stars: [], facilities: [], name: "" };
const toggle = <T,>(list: T[], v: T) => (list.includes(v) ? list.filter((x) => x !== v) : [...list, v]);

function matches(h: HotelCard, f: Filters, s: StaySearch, skip?: keyof Filters) {
  const q = f.name.trim().toLowerCase();
  const night = nightly(h, s);
  const keys = h.facilities.map(facilityKey);
  return (
    (skip === "budgets" || !f.budgets.length || f.budgets.some((i) => night >= budgets[i][0] && night < budgets[i][1])) &&
    (skip === "stars" || !f.stars.length || f.stars.includes(h.stars)) &&
    (skip === "facilities" || f.facilities.every((k) => keys.includes(k))) &&
    (skip === "name" || !q || `${h.name} ${h.area} ${h.address}`.toLowerCase().includes(q))
  );
}

export function HotelResults() {
  const params = useSearchParams();
  const search = useMemo(() => stayFromParams(params, localDay(0)), [params]);
  const [attempt, setAttempt] = useState(0);
  const [result, setResult] = useState<{ key: string; data?: HotelSearchResult; error?: string } | null>(null);
  const [sort, setSort] = useState<Sort>("low");
  const [filters, setFilters] = useState<Filters>(none);
  const [shownCount, setShownCount] = useState(PAGE);
  const [drawer, setDrawer] = useState(false);
  const key = `${stayQuery(search)}|${attempt}`;

  useEffect(() => {
    let live = true;
    searchHotels(search).then(
      (data) => live && setResult({ key, data }),
      (e: Error) => live && setResult({ key, error: e.message || "Could not load hotels. Please try again." }),
    );
    return () => {
      live = false;
    };
  }, [search, key]);

  useEffect(() => {
    if (!drawer) return;
    const close = (e: KeyboardEvent) => e.key === "Escape" && setDrawer(false);
    document.addEventListener("keydown", close);
    document.body.style.overflow = "hidden";
    return () => {
      document.removeEventListener("keydown", close);
      document.body.style.overflow = "";
    };
  }, [drawer]);

  const current = result?.key === key ? result : null;
  const hotels = current?.data?.hotels ?? null;
  const matching = useMemo(
    () => (hotels ?? []).filter((h) => matches(h, filters, search)).sort((a, b) => (sort === "low" ? a.total - b.total : sort === "high" ? b.total - a.total : b.stars - a.stars || a.total - b.total)),
    [hotels, filters, sort, search],
  );
  const cheapest = useMemo(() => (hotels?.length ? hotels.reduce((a, b) => (b.total < a.total ? b : a)).id : ""), [hotels]);
  const nights = nightsOf(search);
  const active = filters.budgets.length + filters.stars.length + filters.facilities.length + (filters.name.trim() ? 1 : 0);
  const change = (f: Partial<Filters>) => {
    setFilters((old) => ({ ...old, ...f }));
    setShownCount(PAGE);
  };
  const reset = () => change(none);

  const panel = hotels ? <FilterPanel hotels={hotels} filters={filters} search={search} change={change} /> : null;
  const chips: [string, () => void][] = [
    ...(filters.name.trim() ? [[`"${filters.name.trim()}"`, () => change({ name: "" })] as [string, () => void]] : []),
    ...filters.budgets.map((i) => [budgets[i][2], () => change({ budgets: toggle(filters.budgets, i) })] as [string, () => void]),
    ...filters.stars.map((v) => [`${v} star`, () => change({ stars: toggle(filters.stars, v) })] as [string, () => void]),
    ...filters.facilities.map((k) => [hotels?.flatMap((h) => h.facilities).find((f) => facilityKey(f) === k) ?? k, () => change({ facilities: toggle(filters.facilities, k) })] as [string, () => void]),
  ];

  return (
    <div className="mx-auto max-w-6xl px-4 py-6">
      <SearchSummary icon="hotel" from={`Hotels in ${search.name}`} detail={`${shortDay(search.checkIn)} to ${shortDay(search.checkOut)}, ${nights} night${nights > 1 ? "s" : ""}, ${guestsLabel(search)}`}>
        <HotelSearchForm key={stayQuery(search)} compact initial={search} />
      </SearchSummary>
      {current?.data ? <div className="mt-4"><HotelTestNotice environment={current.data.environment} /></div> : null}

      <div className="mt-7 grid gap-6 lg:grid-cols-[250px_minmax(0,1fr)]">
        <aside aria-label="Filters" className="hidden lg:block">
          <div className="sticky top-24 rounded-2xl border border-line bg-white p-5 shadow-[0_14px_34px_-30px_rgba(11,22,48,.4)]">
            <div className="mb-4 flex items-center justify-between">
              <p className="flex items-center gap-2 font-display text-base font-extrabold"><Icon name="sliders" size={17} className="text-brand" />Filters</p>
              {active ? <button type="button" onClick={reset} className="text-xs font-bold text-brand hover:underline">Clear all</button> : null}
            </div>
            {panel ?? <div className="space-y-4">{[0, 1, 2].map((i) => <div key={i} className="h-20 skeleton rounded-xl" />)}</div>}
          </div>
        </aside>

        <div className="min-w-0">
          <div className="flex flex-wrap items-end justify-between gap-3">
            <div>
              <h1 className="text-2xl font-extrabold md:text-3xl">Hotels in {search.name}</h1>
              <p className="mt-1 text-sm text-muted">
                {hotels ? <><b className="text-ink">{matching.length}</b> of {hotels.length} propert{hotels.length === 1 ? "y" : "ies"} · </> : null}
                Prices for {nights} night{nights > 1 ? "s" : ""}, {guestsLabel(search)}, taxes included
              </p>
            </div>
          </div>

          <div className="mt-4 flex items-center gap-2">
            <div role="tablist" aria-label="Sort hotels" className="no-scrollbar flex min-w-0 flex-1 gap-1 overflow-x-auto rounded-xl border border-line bg-white p-1">
              {sorts.map(([v, l]) => (
                <button key={v} type="button" role="tab" aria-selected={sort === v} onClick={() => setSort(v)} className={`shrink-0 rounded-lg px-3.5 py-2 text-sm font-bold transition sm:flex-1 ${sort === v ? "bg-ink text-white shadow" : "text-muted hover:bg-soft hover:text-ink"}`}>{l}</button>
              ))}
            </div>
            <button type="button" onClick={() => setDrawer(true)} disabled={!hotels} className="inline-flex shrink-0 items-center gap-2 rounded-xl border border-line bg-white px-3.5 py-2.5 text-sm font-bold text-ink lg:hidden">
              <Icon name="sliders" size={16} className="text-brand" />Filters{active ? <span className="grid h-5 min-w-5 place-items-center rounded-full bg-brand px-1 text-[11px] text-white">{active}</span> : null}
            </button>
          </div>

          {chips.length ? (
            <div className="mt-3 flex flex-wrap items-center gap-2">
              {chips.map(([label, remove]) => (
                <button key={label} type="button" onClick={remove} aria-label={`Remove filter ${label}`} className="inline-flex items-center gap-1.5 rounded-full bg-[#eaf0ff] px-3 py-1.5 text-xs font-bold text-brand transition hover:bg-[#dbe5ff]">
                  {label}<Icon name="close" size={12} strokeWidth={2.6} />
                </button>
              ))}
              <button type="button" onClick={reset} className="px-1 text-xs font-bold text-muted hover:text-ink">Clear all</button>
            </div>
          ) : null}

          <div className="mt-4 space-y-4">
            {current?.error ? (
              <div role="alert" className="rounded-2xl border border-red-200 bg-red-50 p-8 text-center">
                <Icon name="alert" size={28} className="mx-auto text-red-600" />
                <p className="mt-3 font-semibold text-red-700">{current.error}</p>
                <button type="button" onClick={() => setAttempt((n) => n + 1)} className="btn-primary mt-4">Try again</button>
              </div>
            ) : null}
            {!current ? (
              <>
                <p role="status" className="flex items-center gap-2 text-sm font-semibold text-muted"><span className="h-2 w-2 animate-pulse rounded-full bg-brand" />Finding the best stays in {search.name}…</p>
                {[0, 1, 2].map((i) => (
                  <div key={i} className="grid overflow-hidden rounded-2xl border border-line bg-white sm:grid-cols-[250px_minmax(0,1fr)]">
                    <div className="h-48 skeleton sm:h-[210px]" />
                    <div className="space-y-3 p-5"><div className="h-4 w-20 skeleton rounded" /><div className="h-6 w-2/3 skeleton rounded" /><div className="h-4 w-1/2 skeleton rounded" /><div className="h-7 w-3/4 skeleton rounded-full" /></div>
                  </div>
                ))}
              </>
            ) : null}
            {hotels && !hotels.length ? (
              <Empty title={`No hotels are available in ${search.name} for these dates.`} text="Try other dates or a nearby city." />
            ) : null}
            {hotels?.length && !matching.length ? (
              <Empty title="No hotels match these filters." text="Remove a filter to see more stays." action={<button type="button" onClick={reset} className="btn-ghost mt-4">Clear filters</button>} />
            ) : null}
            {current?.data ? matching.slice(0, shownCount).map((h, i) => <HotelRow key={h.id} hotel={h} search={search} searchId={current.data!.searchId} best={h.id === cheapest} eager={i < 2} />) : null}
            {matching.length > shownCount ? (
              <button type="button" onClick={() => setShownCount((n) => n + PAGE)} className="btn-ghost w-full">Show {Math.min(PAGE, matching.length - shownCount)} more hotels</button>
            ) : null}
          </div>
        </div>
      </div>

      {drawer && panel ? (
        <div role="dialog" aria-modal="true" aria-label="Filters" className="fixed inset-0 z-50 lg:hidden">
          <button type="button" aria-label="Close filters" onClick={() => setDrawer(false)} className="fade-in absolute inset-0 bg-ink/50" />
          <div className="pop absolute inset-x-0 bottom-0 flex max-h-[88vh] flex-col rounded-t-3xl bg-white">
            <div className="flex items-center justify-between border-b border-line px-5 py-4">
              <p className="font-display text-lg font-extrabold">Filters</p>
              <button type="button" onClick={() => setDrawer(false)} aria-label="Close" className="grid h-9 w-9 place-items-center rounded-full bg-soft"><Icon name="close" size={16} strokeWidth={2.4} /></button>
            </div>
            <div className="overflow-y-auto px-5 py-5">{panel}</div>
            <div className="flex gap-3 border-t border-line px-5 pb-[max(1rem,env(safe-area-inset-bottom))] pt-4">
              <button type="button" onClick={reset} className="btn-ghost flex-1">Clear all</button>
              <button type="button" onClick={() => setDrawer(false)} className="btn-primary flex-[2]">Show {matching.length} hotel{matching.length === 1 ? "" : "s"}</button>
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}

function Empty({ title, text, action }: { title: string; text: string; action?: ReactNode }) {
  return (
    <div className="rounded-2xl border border-line bg-white px-6 py-12 text-center">
      <span className="mx-auto grid h-14 w-14 place-items-center rounded-2xl bg-[#eaf0ff] text-brand"><Icon name="hotel" size={26} /></span>
      <p className="mt-4 font-display text-lg font-extrabold">{title}</p>
      <p className="mt-1 text-sm text-muted">{text}</p>
      {action}
    </div>
  );
}

function FilterPanel({ hotels, filters, search, change }: { hotels: HotelCard[]; filters: Filters; search: StaySearch; change: (f: Partial<Filters>) => void }) {
  // Each count assumes the other filters stay as they are, like the big travel sites do.
  const pool = (skip: keyof Filters) => hotels.filter((h) => matches(h, filters, search, skip));
  const byBudget = pool("budgets");
  const byStars = pool("stars");
  const byFacility = pool("facilities");
  const starValues = [...new Set(hotels.map((h) => h.stars).filter(Boolean))].sort((a, b) => b - a);
  const facilityCounts = new Map<string, { label: string; n: number }>();
  for (const h of hotels) for (const f of uniqueFacilities(h.facilities)) facilityCounts.set(facilityKey(f), { label: facilityCounts.get(facilityKey(f))?.label ?? f, n: 0 });
  for (const h of byFacility) for (const f of uniqueFacilities(h.facilities)) facilityCounts.get(facilityKey(f))!.n += 1;
  const facilities = [...facilityCounts].sort((a, b) => b[1].n - a[1].n).slice(0, 8);

  return (
    <div className="space-y-6">
      <div>
        <label className="mb-2 block text-sm font-bold" htmlFor="hotel-name">Hotel name or area</label>
        <div className="relative">
          <Icon name="pin" size={16} className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-subtle" />
          <input id="hotel-name" value={filters.name} onChange={(e) => change({ name: e.target.value })} placeholder="e.g. Panjim, Baga" className="field pl-9" />
        </div>
      </div>
      <Group title="Price per night">
        {budgets.map(([lo, hi, l], i) => <Check key={l} on={filters.budgets.includes(i)} onClick={() => change({ budgets: toggle(filters.budgets, i) })} count={byBudget.filter((h) => nightly(h, search) >= lo && nightly(h, search) < hi).length}>{l}</Check>)}
      </Group>
      {starValues.length ? (
        <Group title="Star rating">
          <div className="flex flex-wrap gap-2">
            {starValues.map((v) => {
              const n = byStars.filter((h) => h.stars === v).length;
              const on = filters.stars.includes(v);
              return (
                <button key={v} type="button" aria-pressed={on} onClick={() => change({ stars: toggle(filters.stars, v) })} disabled={!n && !on} className={`inline-flex items-center gap-1 rounded-xl border px-3 py-2 text-sm font-bold transition disabled:opacity-40 ${on ? "border-ink bg-ink text-white" : "border-line bg-white text-ink hover:border-brand/50"}`}>
                  {v}<svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor" className={on ? "text-white" : "text-[#e08a00]"} aria-hidden="true"><path d="m12 2.6 2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.4l-5.9 3.2 1.2-6.5L2.5 9.5l6.6-.9z" /></svg>
                  <span className={`text-xs font-semibold ${on ? "text-white/70" : "text-subtle"}`}>({n})</span>
                </button>
              );
            })}
          </div>
        </Group>
      ) : null}
      {facilities.length ? (
        <Group title="Facilities">
          {facilities.map(([k, { label, n }]) => <Check key={k} on={filters.facilities.includes(k)} onClick={() => change({ facilities: toggle(filters.facilities, k) })} count={n} icon={amenityIcon(label)}>{label}</Check>)}
        </Group>
      ) : null}
    </div>
  );
}

function Group({ title, children }: { title: string; children: ReactNode }) {
  return (
    <div role="group" aria-label={title} className="border-t border-line pt-5 first:border-0 first:pt-0">
      <p className="mb-2.5 text-sm font-bold">{title}</p>
      <div className="space-y-1">{children}</div>
    </div>
  );
}

function Check({ on, onClick, count, icon, children }: { on: boolean; onClick: () => void; count: number; icon?: Parameters<typeof Icon>[0]["name"]; children: ReactNode }) {
  return (
    <button type="button" role="checkbox" aria-checked={on} onClick={onClick} disabled={!count && !on} className="flex w-full items-center gap-2.5 rounded-lg px-1 py-1.5 text-left text-sm font-medium text-ink transition hover:bg-soft disabled:opacity-40">
      <span className={`grid h-[18px] w-[18px] shrink-0 place-items-center rounded-[5px] border-[1.5px] transition ${on ? "border-brand bg-brand text-white" : "border-[#c4cde0] bg-white"}`}>{on ? <Icon name="check" size={12} strokeWidth={3.2} /> : null}</span>
      {icon ? <Icon name={icon} size={15} className="shrink-0 text-muted" /> : null}
      <span className="min-w-0 flex-1 truncate">{children}</span>
      <span className="text-xs font-semibold text-subtle">{count}</span>
    </button>
  );
}

function HotelRow({ hotel: h, search, searchId, best, eager }: { hotel: HotelCard; search: StaySearch; searchId: string; best: boolean; eager: boolean }) {
  const nights = nightsOf(search);
  const total = priceStay(h.total).total;
  const href = `/hotels/${encodeURIComponent(h.id)}?search=${encodeURIComponent(searchId)}&${stayQuery(search)}`;
  // Rooms load while the pointer is on the card, so the hotel page usually opens with them ready.
  const warm = () => void getHotel(searchId, h.id).catch(() => undefined);
  return (
    <article onMouseEnter={warm} onTouchStart={warm} onFocus={warm} className="group relative grid overflow-hidden rounded-2xl border border-line bg-white shadow-[0_14px_34px_-32px_rgba(11,22,48,.5)] transition duration-300 hover:-translate-y-0.5 hover:border-brand/40 hover:shadow-[0_22px_44px_-26px_rgba(11,22,48,.45)] motion-reduce:transition-none sm:grid-cols-[250px_minmax(0,1fr)]">
      <div className="relative h-48 overflow-hidden bg-soft sm:h-auto sm:min-h-[210px]">
        <HotelPhoto src={h.photo} alt="" eager={eager} className="absolute inset-0 transition duration-500 group-hover:scale-105 motion-reduce:transition-none" />
        {best ? <span className="absolute left-3 top-3 rounded-full bg-emerald-600 px-2.5 py-1 text-[11px] font-extrabold uppercase tracking-wide text-white shadow">Lowest price</span> : null}
      </div>
      <div className="flex min-w-0 flex-col gap-4 p-4 sm:p-5 md:flex-row md:justify-between">
        <div className="min-w-0 flex-1">
          <div className="flex items-center gap-2">
            <Stars count={h.stars} />
            {h.stars ? <span className="text-xs font-semibold text-muted">{h.stars} star hotel</span> : <span className="text-xs font-semibold text-muted">Hotel</span>}
          </div>
          <h2 className="mt-1 text-lg font-extrabold leading-snug md:text-xl"><Link href={href} className="after:absolute after:inset-0 group-hover:text-brand">{h.name}</Link></h2>
          <p className="mt-1 flex items-start gap-1.5 text-sm text-muted"><Icon name="pin" size={15} className="mt-0.5 shrink-0 text-subtle" /><span className="line-clamp-2">{tidyAddress(h.address || h.city)}</span></p>
          <div className="mt-3"><FacilityChips items={h.facilities} max={4} /></div>
          {h.checkInTime ? <p className="mt-3 flex items-center gap-1.5 text-xs font-medium text-muted"><Icon name="clock" size={13} />Check-in {niceTime(h.checkInTime)} · Check-out {niceTime(h.checkOutTime || "11:00")}</p> : null}
        </div>
        <div className="flex shrink-0 items-end justify-between gap-4 border-t border-line pt-4 md:w-44 md:flex-col md:justify-end md:border-0 md:pt-0 md:text-right">
          <div>
            <p className="font-display text-2xl font-extrabold">{inr(Math.round(total / nights))}</p>
            <p className="text-xs font-semibold text-muted">per night{search.rooms > 1 ? `, ${search.rooms} rooms` : ""}</p>
            <p className="mt-0.5 text-xs text-subtle">{inr(Math.round(total))} total incl. taxes</p>
          </div>
          <span aria-hidden className="btn-primary whitespace-nowrap px-5">See rooms</span>
        </div>
      </div>
    </article>
  );
}
