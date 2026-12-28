"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { BusPhoto, BusTestNotice, BusTimes } from "@/components/bus-bits";
import { inr } from "@/lib/api";
import { availableBuses, busQuery, niceDay, type AvailableBuses, type BusSummary } from "@/lib/bus";

/** Ready-made list for the home page. */
export function BusesNow() {
  const data = useAvailable();
  if (data === null || (data && !data.checking && !data.routes.length)) {
    return <p className="mx-auto max-w-6xl px-4 pt-14 text-center text-muted">Search a route above to see its buses.</p>;
  }
  return <AvailableNow data={data} />;
}

/** undefined while loading, null when it failed. Asks again while the server is still checking routes. */
export function useAvailable() {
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

export function AvailableNow({ data }: { data: AvailableBuses | undefined }) {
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
          ? buses.map((b, i) => <li key={b.id} className="rise" style={{ "--d": `${Math.min(i, 9) * 60}ms` } as React.CSSProperties}><BusCard bus={b} href={`/bus/book?${busQuery(route)}&search=${route.searchId}&bus=${b.id}`} /></li>)
          : [0, 1, 2].map((i) => <li key={i} className="h-[330px] skeleton rounded-2xl" />)}
      </ul>
      {route && !all && route.buses.length > FIRST_CARDS ? (
        <div className="mt-6 text-center"><button type="button" onClick={() => setAll(true)} className="btn-ghost">Show all {route.buses.length} buses</button></div>
      ) : null}
    </section>
  );
}

function BusCard({ bus: b, href }: { bus: BusSummary; href: string }) {
  return (
    <article className="lift group flex h-full flex-col overflow-hidden rounded-2xl border border-line bg-white hover:border-brand/50">
      <div className="relative overflow-hidden">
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

export function Chip({ on, onClick, children }: { on: boolean; onClick: () => void; children: string }) {
  return <button type="button" aria-pressed={on} onClick={onClick} className={`shrink-0 rounded-full border px-3.5 py-1.5 text-[13px] font-bold transition ${on ? "border-brand bg-[#eaf0ff] text-brand" : "border-line bg-white text-muted hover:text-ink"}`}>{children}</button>;
}
