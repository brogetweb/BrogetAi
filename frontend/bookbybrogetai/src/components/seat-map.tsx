"use client";

import type { CSSProperties } from "react";
import { inr } from "@/lib/api";
import type { Seat } from "@/lib/bus";

type Placed = { seat: Seat; along: number; across: number; alongSpan: number; acrossSpan: number };

/**
 * Turns operator grid numbers into rows along the bus (top = front) and positions across it.
 * Operators normally send `column` along the bus; if a map is wider than it is long it is the other way round.
 */
function place(seats: Seat[], alongIsColumn: boolean) {
  const placed: Placed[] = seats.map((seat) =>
    alongIsColumn
      ? { seat, along: seat.column, across: seat.row, alongSpan: seat.length, acrossSpan: seat.width }
      : { seat, along: seat.row, across: seat.column, alongSpan: seat.width, acrossSpan: seat.length },
  );
  const taken = new Set<string>();
  let clash = false;
  for (const p of placed)
    for (let a = 0; a < p.alongSpan; a++)
      for (let c = 0; c < p.acrossSpan; c++) {
        const cell = `${p.along + a}:${p.across + c}`;
        if (taken.has(cell)) clash = true;
        taken.add(cell);
      }
  return { placed, clash };
}

/** Phones show the bus front-up. Large screens lay it on its side (front on the left), so the whole bus fits without scrolling. */
export function SeatMap({ seats, selected, onToggle }: { seats: Seat[]; selected: string[]; onToggle: (seat: Seat) => void }) {
  const decks = (["lower", "upper"] as const).map((deck) => [deck, seats.filter((s) => s.deck === deck)] as const).filter(([, list]) => list.length);
  const alongIsColumn = Math.max(...seats.map((s) => s.column)) >= Math.max(...seats.map((s) => s.row));
  return (
    <div className="flex flex-wrap justify-center gap-4 lg:flex-col lg:flex-nowrap lg:gap-3">
      {decks.map(([deck, list]) => (
        <Deck key={deck} title={decks.length > 1 ? (deck === "lower" ? "Lower deck" : "Upper deck") : ""} front={deck === "lower"} seats={list} alongIsColumn={alongIsColumn} selected={selected} onToggle={onToggle} />
      ))}
    </div>
  );
}

function Deck({ title, front, seats, alongIsColumn, selected, onToggle }: { title: string; front: boolean; seats: Seat[]; alongIsColumn: boolean; selected: string[]; onToggle: (seat: Seat) => void }) {
  const { placed, clash } = place(seats, alongIsColumn);
  const firstAlong = Math.min(...placed.map((p) => p.along));
  const firstAcross = Math.min(...placed.map((p) => p.across));
  const lastAcross = Math.max(...placed.map((p) => p.across + p.acrossSpan - 1));
  const used = new Set(placed.flatMap((p) => Array.from({ length: p.acrossSpan }, (_, i) => p.across + i)));
  // Positions without any seat are the aisle.
  const lanes = Array.from({ length: lastAcross - firstAcross + 1 }, (_, i) => (used.has(firstAcross + i) ? "44px" : "22px"));
  const laneLines = lanes.length + 1;
  return (
    <section aria-label={title || "Seats"} className="rounded-[22px] border-2 border-line bg-soft/60 p-3 lg:flex lg:w-full lg:items-stretch lg:overflow-x-auto lg:rounded-l-[34px]">
      <div className="mb-3 flex h-7 items-center justify-between gap-4 border-b border-line pb-2 text-xs font-bold text-muted lg:mb-0 lg:mr-3 lg:h-auto lg:w-14 lg:shrink-0 lg:flex-col-reverse lg:border-b-0 lg:border-r lg:py-2 lg:pr-3 lg:text-center">
        <span>{title || "Front"}</span>
        {front ? (
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" role="img" aria-label="Driver" className="lg:-rotate-90"><circle cx="12" cy="12" r="9" /><circle cx="12" cy="12" r="2.5" /><path d="M12 14.5V21M9.6 11 3.6 9.2M14.4 11l6-1.8" /></svg>
        ) : null}
      </div>
      {clash ? (
        // The operator sent overlapping positions, so show a plain list instead of a wrong picture.
        <div className="grid max-w-[260px] grid-cols-4 gap-2">{placed.map((p) => <SeatButton key={p.seat.number} seat={p.seat} long={false} on={selected.includes(p.seat.number)} onToggle={onToggle} />)}</div>
      ) : (
        <div
          className="grid auto-rows-[44px] justify-center gap-1.5 [grid-template-columns:var(--lanes)] lg:min-w-0 lg:flex-1 lg:auto-rows-auto lg:justify-start lg:[grid-auto-columns:minmax(36px,50px)] lg:[grid-template-columns:none] lg:[grid-template-rows:var(--lanes-side)]"
          style={{ "--lanes": lanes.join(" "), "--lanes-side": [...lanes].reverse().join(" ") } as CSSProperties}
        >
          {placed.map((p) => {
            const lane = p.across - firstAcross + 1;
            const along = `${p.along - firstAlong + 1} / span ${p.alongSpan}`;
            // Facing left, the right-hand side of the bus is at the top, so the lanes are mirrored.
            const style = { "--along": along, "--lane": `${lane} / span ${p.acrossSpan}`, "--lane-side": `${laneLines - lane - p.acrossSpan + 1} / span ${p.acrossSpan}` } as CSSProperties;
            return (
              <div key={p.seat.number} className="grid [grid-column:var(--lane)] [grid-row:var(--along)] lg:[grid-column:var(--along)] lg:[grid-row:var(--lane-side)]" style={style}>
                <SeatButton seat={p.seat} long={p.alongSpan > 1} on={selected.includes(p.seat.number)} onToggle={onToggle} />
              </div>
            );
          })}
        </div>
      )}
    </section>
  );
}

function SeatButton({ seat, long, on, onToggle }: { seat: Seat; long: boolean; on: boolean; onToggle: (seat: Seat) => void }) {
  const kind = seat.length > 1 || seat.width > 1 ? "sleeper" : "seat";
  const tone = !seat.available
    ? "cursor-not-allowed border-line bg-[#e3e8f1] text-subtle"
    : on
      ? "border-brand bg-brand text-white shadow-[0_8px_16px_-8px_rgba(29,91,255,.9)]"
      : seat.ladies
        ? "border-pink-400 bg-pink-50 text-pink-900 hover:bg-pink-100"
        : "border-[#9db4e8] bg-white text-ink hover:border-brand hover:bg-[#eef4ff]";
  return (
    <button
      type="button"
      disabled={!seat.available}
      aria-pressed={on}
      aria-label={`${kind === "sleeper" ? "Sleeper" : "Seat"} ${seat.number}, ${seat.available ? `${inr(seat.price)}${seat.ladies ? ", for women" : ""}` : "booked"}`}
      onClick={() => onToggle(seat)}
      className={`relative flex min-h-[44px] flex-col items-center justify-center rounded-lg border-[1.5px] leading-none transition ${tone}`}
    >
      <span className="text-[11px] font-bold">{seat.number}</span>
      {seat.available ? <span className={`mt-1 text-[9.5px] font-semibold ${on ? "text-white/90" : "opacity-75"}`}>₹{Math.round(seat.price)}</span> : null}
      {/* Pillow on a berth, seat edge on a chair */}
      <span aria-hidden className={`absolute bottom-1 rounded-full ${long ? "h-1.5 w-7" : "h-1 w-6"} ${!seat.available ? "bg-[#cdd5e3]" : on ? "bg-white/45" : seat.ladies ? "bg-pink-200" : "bg-[#d5e0fa]"}`} />
    </button>
  );
}

export function SeatLegend() {
  const items = [
    ["Available", "border-[#9db4e8] bg-white"],
    ["Selected", "border-brand bg-brand"],
    ["For women", "border-pink-400 bg-pink-50"],
    ["Booked", "border-line bg-[#e3e8f1]"],
  ];
  return (
    <ul className="flex flex-wrap gap-x-4 gap-y-1.5 text-xs font-semibold text-muted">
      {items.map(([name, tone]) => <li key={name} className="flex items-center gap-1.5"><span aria-hidden className={`h-3.5 w-3.5 rounded border-[1.5px] ${tone}`} />{name}</li>)}
    </ul>
  );
}
