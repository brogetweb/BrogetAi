"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState } from "react";
import { BusTestNotice, BusTimes } from "@/components/bus-bits";
import { BusSearchForm } from "@/components/bus-search-form";
import { Icon } from "@/components/icons";
import { inr, localDay } from "@/lib/api";
import { busQuery, clock, niceDay, readBusQuery, searchBuses, type Bus, type BusQuery, type BusSearch } from "@/lib/bus";

const popular: [string, string, string, string][] = [
  ["4", "Mumbai", "51", "Pune"],
  ["51", "Pune", "102", "Goa"],
  ["1097", "Sangli", "4", "Mumbai"],
  ["673", "Kolhapur", "51", "Pune"],
  ["7", "Bangalore", "3", "Hyderabad"],
  ["6", "Chennai", "7", "Bangalore"],
  ["344", "Delhi", "241", "Jaipur"],
  ["242", "Ahmedabad", "4", "Mumbai"],
];

const kinds: [string, (b: Bus) => boolean][] = [
  ["AC", (b) => b.ac],
  ["Non AC", (b) => !b.ac],
  ["Sleeper", (b) => b.sleeper],
  ["Seater", (b) => b.seater],
];
const times: [string, number, number][] = [
  ["Before 10 AM", 0, 600],
  ["10 AM to 5 PM", 600, 1020],
  ["5 PM to 11 PM", 1020, 1380],
  ["After 11 PM", 1380, 1440],
];
const sorts = { depart: "Departure", price: "Lowest fare", fast: "Fastest" };
type Sort = keyof typeof sorts;

export function BusResults() {
  const params = useSearchParams();
  const query = useMemo(() => readBusQuery(params, localDay(0)), [params]);
  if (!query) return <BusStart />;
  return <Results key={busQuery(query)} query={query} />;
}

function BusStart() {
  return (
    <div className="mx-auto max-w-6xl px-4 pb-12 pt-8 sm:pt-12">
      <h1 className="text-3xl font-extrabold sm:text-4xl">Bus tickets</h1>
      <p className="mt-2 max-w-xl text-muted">Search buses between cities and towns across India, then pick your exact seat on the map.</p>
      <div className="mt-6"><BusSearchForm /></div>
      <h2 className="mt-12 text-xl font-extrabold">Popular routes</h2>
      <ul className="mt-4 grid gap-x-8 sm:grid-cols-2 lg:grid-cols-4">
        {popular.map(([from, fromName, to, toName]) => (
          <li key={from + to} className="border-b border-line">
            <Link href={`/bus?${busQuery({ from: { id: from, name: fromName }, to: { id: to, name: toName }, date: localDay(1) })}`} className="flex items-center justify-between gap-3 py-3.5 font-semibold hover:text-brand">
              {fromName} to {toName}
              <Icon name="arrow" size={16} className="shrink-0 text-brand" />
            </Link>
          </li>
        ))}
      </ul>
    </div>
  );
}

function Results({ query }: { query: BusQuery }) {
  const [data, setData] = useState<BusSearch | null>(null);
  const [error, setError] = useState("");
  const [attempt, setAttempt] = useState(0);
  const [picked, setPicked] = useState<string[]>([]);
  const [time, setTime] = useState("");
  const [sort, setSort] = useState<Sort>("depart");

  useEffect(() => {
    let live = true;
    searchBuses(query.from.id, query.to.id, query.date).then(
      (r) => live && setData(r),
      (e) => live && setError(e instanceof Error ? e.message : "Buses could not be loaded."),
    );
    return () => {
      live = false;
    };
  }, [query, attempt]);

  const shown = useMemo(() => {
    const slot = times.find(([name]) => name === time);
    const list = (data?.buses ?? []).filter((b) => kinds.every(([name, test]) => !picked.includes(name) || test(b)) && (!slot || (clock(b.depart) >= slot[1] && clock(b.depart) < slot[2])));
    return list.sort((a, b) => (sort === "price" ? a.fromPrice - b.fromPrice : sort === "fast" ? (a.durationMinutes || 9999) - (b.durationMinutes || 9999) : 0) || clock(a.depart) - clock(b.depart));
  }, [data, picked, time, sort]);

  const toggle = (name: string) => setPicked((p) => (p.includes(name) ? p.filter((x) => x !== name) : [...p.filter((x) => !(name === "AC" && x === "Non AC") && !(name === "Non AC" && x === "AC")), name]));
  const from = data?.from.name ?? query.from.name;
  const to = data?.to.name ?? query.to.name;
  const filtered = picked.length > 0 || time !== "";

  return (
    <div className="mx-auto max-w-6xl px-4 pb-12 pt-5">
      <BusSearchForm initial={query} compact />
      <div className="mt-6 flex flex-wrap items-end justify-between gap-3">
        <div>
          <h1 className="text-2xl font-extrabold">{from} to {to}</h1>
          <p className="text-sm text-muted">{niceDay(query.date)}{data ? ` · ${filtered ? `${shown.length} of ${data.buses.length}` : data.buses.length} bus${data.buses.length === 1 ? "" : "es"}` : ""}</p>
        </div>
        {data && data.buses.length > 1 ? (
          <div className="flex items-center gap-1 rounded-xl bg-[#e9eef7] p-1" role="group" aria-label="Sort by">
            {(Object.keys(sorts) as Sort[]).map((s) => <button key={s} type="button" aria-pressed={sort === s} onClick={() => setSort(s)} className={`rounded-lg px-3 py-1.5 text-xs font-bold sm:text-sm ${sort === s ? "bg-white text-ink shadow-sm" : "text-muted hover:text-ink"}`}>{sorts[s]}</button>)}
          </div>
        ) : null}
      </div>

      {data ? <div className="mt-4 empty:hidden"><BusTestNotice environment={data.environment} /></div> : null}

      {data && data.buses.length > 0 ? (
        <div className="no-scrollbar -mx-4 mt-4 flex gap-2 overflow-x-auto px-4 sm:mx-0 sm:flex-wrap sm:px-0">
          {kinds.map(([name]) => <Chip key={name} on={picked.includes(name)} onClick={() => toggle(name)}>{name}</Chip>)}
          <span aria-hidden className="mx-1 w-px shrink-0 bg-line" />
          {times.map(([name]) => <Chip key={name} on={time === name} onClick={() => setTime(time === name ? "" : name)}>{name}</Chip>)}
        </div>
      ) : null}

      <div className="mt-4 space-y-2">
        {error ? (
          <Message title="Buses could not be loaded" text={error}><button type="button" onClick={() => { setError(""); setAttempt((n) => n + 1); }} className="btn-primary mt-5">Try again</button></Message>
        ) : !data ? (
          <div role="status" aria-label="Searching buses" className="space-y-2">{[0, 1, 2, 3, 4].map((i) => <div key={i} className="h-[104px] animate-pulse rounded-xl border border-line bg-white"><div className="m-5 h-4 w-40 rounded bg-soft" /><div className="mx-5 h-4 w-64 max-w-[70%] rounded bg-soft" /></div>)}</div>
        ) : data.buses.length === 0 ? (
          <Message title="No buses on this day" text={`No operator is selling seats from ${from} to ${to} on this date. Try another date or a bigger city nearby.`} />
        ) : shown.length === 0 ? (
          <Message title="No bus matches these filters" text="Remove a filter to see more buses."><button type="button" onClick={() => { setPicked([]); setTime(""); }} className="btn-ghost mt-5">Clear filters</button></Message>
        ) : (
          shown.map((b) => <BusRow key={b.id} bus={b} href={`/bus/book?${busQuery({ ...query, from: data.from, to: data.to })}&search=${data.searchId}&bus=${b.id}`} />)
        )}
      </div>
    </div>
  );
}

function BusRow({ bus: b, href }: { bus: Bus; href: string }) {
  const few = b.seatsLeft <= 8;
  return (
    <article className="grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-4 gap-y-3 rounded-xl border border-line bg-white px-4 py-4 transition hover:border-brand/50 hover:shadow-[0_14px_30px_-20px_rgba(11,22,48,.45)] md:grid-cols-[minmax(0,1.35fr)_minmax(0,1.45fr)_minmax(0,.9fr)_auto] md:gap-6 md:px-5">
      <div className="min-w-0">
        <h2 className="truncate text-base font-extrabold">{b.operator}</h2>
        <p className="line-clamp-2 text-xs text-muted">{b.type}</p>
      </div>
      <div className="col-span-2 row-start-2 pb-2 md:col-span-1 md:row-start-auto md:pb-0"><BusTimes depart={b.depart} arrive={b.arrive} minutes={b.durationMinutes} /></div>
      <div className="col-start-2 row-start-1 text-right md:col-start-auto md:row-start-auto">
        <p className="text-[11px] text-muted">from</p>
        <p className="font-display text-xl font-extrabold leading-tight">{inr(b.fromPrice)}</p>
      </div>
      <div className="col-span-2 flex items-center justify-between gap-4 md:col-span-1 md:w-[112px] md:flex-col md:items-stretch md:gap-1.5">
        <p className={`text-xs font-semibold md:order-2 md:text-center ${few ? "text-[#b4530f]" : "text-muted"}`}>{b.seatsLeft} seat{b.seatsLeft === 1 ? "" : "s"} left</p>
        <Link href={href} prefetch={false} aria-label={`Select seats, ${b.operator}`} className="btn-primary px-3 py-2 text-sm">Select seats</Link>
      </div>
    </article>
  );
}

function Chip({ on, onClick, children }: { on: boolean; onClick: () => void; children: string }) {
  return <button type="button" aria-pressed={on} onClick={onClick} className={`shrink-0 rounded-full border px-3.5 py-1.5 text-[13px] font-bold transition ${on ? "border-brand bg-[#eaf0ff] text-brand" : "border-line bg-white text-muted hover:text-ink"}`}>{children}</button>;
}

function Message({ title, text, children }: { title: string; text: string; children?: React.ReactNode }) {
  return (
    <div className="rounded-2xl border border-dashed border-line bg-white px-6 py-14 text-center">
      <Icon name="bus" size={32} className="mx-auto text-brand" />
      <p className="mt-4 font-display text-xl font-extrabold">{title}</p>
      <p className="mx-auto mt-1 max-w-md text-sm text-muted">{text}</p>
      {children}
    </div>
  );
}
