"use client";

import Image from "next/image";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState } from "react";
import busPhoto from "../../../public/images/bus.jpg";
import { BusPhoto, BusTestNotice, BusTimes } from "@/components/bus-bits";
import { BusSearchForm } from "@/components/bus-search-form";
import { Icon, type IconName } from "@/components/icons";
import { inr, localDay } from "@/lib/api";
import { availableBuses, busQuery, clock, niceDay, readBusQuery, searchBuses, type AvailableBuses, type Bus, type BusQuery, type BusSearch, type BusSummary } from "@/lib/bus";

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

const perks: [IconName, string, string][] = [
  ["bus", "Live seat map", "See every free seat and pick yours"],
  ["lock", "Secure payment", "UPI, cards and net banking via Razorpay"],
  ["suitcase", "E-ticket in My trips", "Download your ticket any time"],
  ["shield", "Easy cancellation", "Cancel online and get the refund back"],
];

function BusStart() {
  const available = useAvailable();
  const live = available?.environment === "production";
  const nothing = available === null || (!available?.checking && available?.routes.length === 0);
  return (
    <div className="pb-12">
      <section className="relative isolate overflow-hidden bg-ink">
        <Image src={busPhoto} alt="" fill priority placeholder="blur" sizes="100vw" className="-z-10 object-cover opacity-45" />
        <div aria-hidden className="absolute inset-0 -z-10 bg-gradient-to-b from-ink/30 via-ink/55 to-ink/90" />
        <div className="mx-auto max-w-6xl px-4 pb-36 pt-10 text-white sm:pb-32 sm:pt-16">
          <p className="inline-flex items-center gap-2 rounded-full bg-white/12 px-3 py-1 text-xs font-bold backdrop-blur-sm">
            <span className={`h-2 w-2 rounded-full ${live ? "bg-emerald-400" : "bg-amber-400"}`} /> {live ? "Bus booking is live" : "Preview: real tickets coming soon"}
          </p>
          <h1 className="mt-4 max-w-2xl text-4xl font-extrabold leading-tight sm:text-5xl">Bus tickets across India</h1>
          <p className="mt-3 max-w-xl text-white/80">Search buses between 18,000 cities and towns, compare operators, then pick your exact seat on the map.</p>
        </div>
      </section>

      <div className="relative z-10 mx-auto -mt-28 max-w-6xl px-4 sm:-mt-20"><BusSearchForm /></div>

      <ul className="mx-auto grid max-w-6xl grid-cols-2 gap-x-6 gap-y-6 px-4 pt-10 lg:grid-cols-4">
        {perks.map(([icon, title, copy]) => (
          <li key={title} className="flex flex-col gap-2 sm:flex-row sm:items-center sm:gap-3">
            <Icon name={icon} size={26} strokeWidth={1.7} className="shrink-0 text-brand" />
            <span className="min-w-0">
              <span className="block text-sm font-bold">{title}</span>
              <span className="block break-words text-xs text-muted">{copy}</span>
            </span>
          </li>
        ))}
      </ul>

      {nothing ? null : <AvailableNow data={available} />}

      <section className={`mx-auto max-w-6xl px-4 pt-14 ${nothing ? "" : "hidden"}`}>
        <h2 className="text-2xl font-extrabold sm:text-3xl">Popular routes</h2>
        <p className="mt-1 text-sm text-muted">Tap a route to see tomorrow&apos;s buses.</p>
        <ul className="mt-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {popular.map(([from, fromName, to, toName]) => (
            <li key={from + to}>
              <Link
                href={`/bus?${busQuery({ from: { id: from, name: fromName }, to: { id: to, name: toName }, date: localDay(1) })}`}
                className="group flex items-center gap-3 rounded-xl border border-line bg-white px-4 py-3.5 transition hover:border-brand/50 hover:shadow-[0_14px_30px_-20px_rgba(11,22,48,.45)]"
              >
                <span className="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-[#eaf0ff] text-brand"><Icon name="bus" size={19} /></span>
                <span className="min-w-0 flex-1">
                  <span className="block truncate font-bold">{fromName}</span>
                  <span className="block truncate text-sm text-muted">to {toName}</span>
                </span>
                <Icon name="arrow" size={16} className="shrink-0 text-brand transition group-hover:translate-x-0.5" />
              </Link>
            </li>
          ))}
        </ul>
      </section>
    </div>
  );
}

/** undefined while loading, null when it failed. Asks again while the server is still checking routes. */
function useAvailable() {
  const [data, setData] = useState<AvailableBuses | null | undefined>(undefined);
  useEffect(() => {
    let timer: ReturnType<typeof setTimeout> | undefined;
    let live = true;
    let asked = 0;
    const load = () =>
      availableBuses().then(
        (r) => {
          if (!live) return;
          asked += 1;
          const more = r.checking && asked < 20;
          setData({ ...r, checking: more });
          if (more) timer = setTimeout(load, 2500);
        },
        () => live && setData((old) => old ?? null),
      );
    void load();
    return () => {
      live = false;
      clearTimeout(timer);
    };
  }, []);
  return data;
}

const FIRST_CARDS = 9;

function AvailableNow({ data }: { data: AvailableBuses | undefined }) {
  const [choice, setChoice] = useState("");
  const [all, setAll] = useState(false);
  const routes = data?.routes ?? [];
  const keyOf = (r: { from: { id: string }; to: { id: string } }) => `${r.from.id}-${r.to.id}`;
  const route = routes.find((r) => keyOf(r) === choice) ?? routes[0];
  const buses = route ? (all ? route.buses : route.buses.slice(0, FIRST_CARDS)) : [];
  return (
    <section className="mx-auto max-w-6xl px-4 pt-14" aria-labelledby="available-now">
      <h2 id="available-now" className="text-2xl font-extrabold sm:text-3xl">Buses available now</h2>
      <p className="mt-1 text-sm text-muted">{route ? `${route.from.name} to ${route.to.name}, ${niceDay(route.date)}. Bus photos are for illustration.` : "Checking which buses have seats…"}</p>
      {data && route ? <div className="mt-4 empty:hidden"><BusTestNotice environment={data.environment} /></div> : null}
      {route ? (
        <div className="no-scrollbar -mx-4 mt-4 flex gap-2 overflow-x-auto px-4 sm:mx-0 sm:flex-wrap sm:px-0">
          {routes.map((r) => <Chip key={keyOf(r)} on={r === route} onClick={() => { setChoice(keyOf(r)); setAll(false); }}>{`${r.from.name} to ${r.to.name} (${r.buses.length})`}</Chip>)}
        </div>
      ) : null}
      <ul className="mt-5 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {route
          ? buses.map((b) => <li key={b.id}><BusCard bus={b} href={`/bus/book?${busQuery(route)}&search=${route.searchId}&bus=${b.id}`} /></li>)
          : [0, 1, 2].map((i) => <li key={i} className="h-[330px] animate-pulse rounded-2xl border border-line bg-white" />)}
      </ul>
      {route && !all && route.buses.length > FIRST_CARDS ? (
        <div className="mt-6 text-center"><button type="button" onClick={() => setAll(true)} className="btn-ghost">Show all {route.buses.length} buses</button></div>
      ) : null}
    </section>
  );
}

function BusCard({ bus: b, href }: { bus: BusSummary; href: string }) {
  return (
    <article className="flex h-full flex-col overflow-hidden rounded-2xl border border-line bg-white transition hover:border-brand/50 hover:shadow-[0_18px_36px_-22px_rgba(11,22,48,.5)]">
      <div className="relative">
        <BusPhoto bus={b} sizes="(min-width: 1024px) 360px, (min-width: 640px) 50vw, 100vw" className="aspect-[16/9]" />
        <span className="absolute left-3 top-3 rounded-full bg-white/95 px-2.5 py-1 text-[11px] font-bold text-ink">{b.ac ? "AC" : "Non AC"} · {b.sleeper ? (b.seater ? "Seater and sleeper" : "Sleeper") : "Seater"}</span>
      </div>
      <div className="flex flex-1 flex-col gap-4 p-4">
        <div className="min-w-0">
          <h3 className="truncate text-base font-extrabold">{b.operator}</h3>
          <p className="truncate text-xs text-muted">{b.type}</p>
        </div>
        <BusTimes depart={b.depart} arrive={b.arrive} minutes={b.durationMinutes} />
        <div className="mt-auto flex items-end justify-between gap-3 border-t border-line pt-3">
          <div>
            <p className="text-[11px] text-muted">from</p>
            <p className="font-display text-xl font-extrabold leading-tight">{inr(b.fromPrice)}</p>
            <p className={`text-xs font-semibold ${b.seatsLeft <= 8 ? "text-[#b4530f]" : "text-muted"}`}>{b.seatsLeft} seat{b.seatsLeft === 1 ? "" : "s"} left</p>
          </div>
          <Link href={href} prefetch={false} aria-label={`Select seats, ${b.operator}, ${b.depart}`} className="btn-primary px-4 py-2.5 text-sm">Select seats</Link>
        </div>
      </div>
    </article>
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
      <div className="flex min-w-0 items-center gap-3">
        <BusPhoto bus={b} sizes="96px" className="h-14 w-[76px] shrink-0 rounded-lg md:h-16 md:w-24" />
        <div className="min-w-0">
          <h2 className="truncate text-base font-extrabold">{b.operator}</h2>
          <p className="line-clamp-2 text-xs text-muted">{b.type}</p>
        </div>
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
