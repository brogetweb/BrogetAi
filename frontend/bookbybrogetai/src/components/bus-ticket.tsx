"use client";

import { useEffect, useRef, useState, type ReactNode } from "react";
import { BusTimes } from "@/components/bus-bits";
import { Icon } from "@/components/icons";
import { inr } from "@/lib/api";
import { cancelBusOrder, downloadBusTicket, getCancelQuote, niceDay, type BusOrder, type CancelQuote, type Stop } from "@/lib/bus";

const good = "bg-emerald-400/15 text-emerald-300 ring-emerald-300/40";
const info = "bg-sky-400/15 text-sky-200 ring-sky-300/40";
const wait = "bg-amber-400/15 text-amber-200 ring-amber-300/40";
const bad = "bg-red-400/15 text-red-200 ring-red-300/40";
const labels: Record<BusOrder["status"], [string, string]> = {
  ticketed: ["Confirmed", good],
  paid: ["Paid, ticketing", info],
  ticketing: ["Paid, ticketing", info],
  review: ["Being checked", wait],
  pending: ["Payment pending", wait],
  expired: ["Hold expired", wait],
  cancelling: ["Cancelling", wait],
  cancelled: ["Cancelled", bad],
  failed: ["Not booked", bad],
};

/** Plain words on where the money is, for every state that is not a simple confirmed ticket. */
function situation(o: BusOrder) {
  const refund = o.refund ? (o.refund.done ? `${inr(o.refund.amount)} has been sent back. Banks take 5 to 7 working days to show it.` : `Your refund of ${inr(o.refund.amount)} is on its way.`) : "";
  if (o.status === "failed") return `The operator could not issue this ticket. ${refund || "No money was taken."}`;
  if (o.status === "cancelled") return `You cancelled this booking. ${refund}`.trim();
  if (o.status === "review") return "We are checking this booking with the operator. Do not pay again. If there is no ticket, you get a full refund.";
  if (o.status === "paid" || o.status === "ticketing") return "Payment received. The operator is issuing your ticket.";
  if (o.status === "expired") return "The seats were not paid for in time and are released.";
  return "";
}

type TicketProps = { order: BusOrder; when: string; highlight?: boolean; busy: boolean; onPay: () => void; onChange: (o: BusOrder) => void };

export function BusTicket({ order: o, when, highlight = false, busy, onPay, onChange }: TicketProps) {
  const [label, tone] = labels[o.status];
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const [cancelOpen, setCancelOpen] = useState(false);
  const t = o.trip;
  const note = situation(o);
  const many = o.passengers.length > 1;

  async function download() {
    setLoading(true);
    setError("");
    try {
      await downloadBusTicket(o);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Could not download the ticket.");
    } finally {
      setLoading(false);
    }
  }

  return (
    <article className={`rise relative flex flex-col drop-shadow-[0_14px_22px_rgba(11,22,48,.12)] md:flex-row ${highlight ? "rounded-[22px] ring-4 ring-emerald-200" : ""}`}>
      <div className="min-w-0 flex-1 overflow-hidden rounded-t-2xl bg-white md:rounded-l-2xl md:rounded-tr-none">
        <div className="flex items-center justify-between gap-3 bg-[linear-gradient(120deg,#0b1630,#123a8f_60%,#1d5bff)] px-5 py-3 text-white">
          <div className="flex min-w-0 items-center gap-3">
            <Icon name="bus" size={20} className="shrink-0" />
            <div className="min-w-0">
              <p className="truncate text-sm font-bold">{t.operator}</p>
              <p className="truncate text-xs text-white/70">{t.type}</p>
            </div>
          </div>
          <div className="flex shrink-0 items-center gap-2">
            {when ? <span className="hidden rounded-full bg-sun px-2.5 py-0.5 text-[11px] font-extrabold text-ink sm:inline">{when}</span> : null}
            <span className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold ring-1 ${tone}`}>{label}</span>
          </div>
        </div>
        <div className="px-5 pb-5 pt-4">
          {o.testBooking ? <p className="mb-3 rounded-lg bg-amber-50 px-3 py-2 text-xs font-bold text-amber-900">Test booking. Not valid for travel, no money was taken.</p> : null}
          <div className="flex items-baseline justify-between gap-4 font-display text-xl font-extrabold sm:text-2xl">
            <p className="min-w-0 truncate">{t.fromCity}</p>
            <p className="min-w-0 truncate text-right">{t.toCity}</p>
          </div>
          <div className="mt-1 pb-4"><BusTimes depart={t.depart} arrive={t.arrive} minutes={t.durationMinutes} /></div>
          <div className="grid gap-x-6 gap-y-4 border-t border-line pt-4 sm:grid-cols-2">
            <Place title="Boarding" stop={t.boarding} />
            <Place title="Dropping" stop={t.dropping} />
            <Info title="Date">{niceDay(t.date)}</Info>
            <Info title={many ? "Passengers" : "Passenger"}>{o.passengers.map((p) => `${p.name} (${p.seat})`).join(", ")}</Info>
          </div>
          {note ? <p className="mt-4 rounded-xl bg-soft px-4 py-3 text-sm">{note}</p> : null}
        </div>
      </div>

      <div className="relative h-0 md:h-auto md:w-0">
        <span aria-hidden className="absolute -left-3 -top-3 h-6 w-6 rounded-full bg-[#f6f8fc]" />
        <span aria-hidden className="absolute -right-3 -top-3 h-6 w-6 rounded-full bg-[#f6f8fc] md:-bottom-3 md:left-[-12px] md:right-auto md:top-auto" />
        <span aria-hidden className="absolute inset-x-4 top-0 border-t-2 border-dashed border-line md:inset-x-auto md:inset-y-4 md:left-0 md:top-4 md:border-l-2 md:border-t-0" />
      </div>

      <div className="flex flex-col gap-4 rounded-b-2xl bg-white p-5 md:w-64 md:rounded-r-2xl md:rounded-bl-none">
        <div>
          <p className="text-xs font-semibold text-muted">{o.pnr ? "PNR" : "Booking ID"}</p>
          <p className="break-all font-mono text-lg font-extrabold">{o.pnr || o.requestId}</p>
        </div>
        <div className="flex justify-between gap-3">
          <div className="min-w-0">
            <p className="text-xs font-semibold text-muted">{many ? "Seats" : "Seat"}</p>
            <p className="font-display font-extrabold">{o.passengers.map((p) => p.seat).join(", ")}</p>
          </div>
          <div className="shrink-0 text-right">
            <p className="text-xs font-semibold text-muted">{o.testBooking ? "Not charged" : o.status === "pending" ? "To pay" : "Total"}</p>
            <p className="font-display font-extrabold">{inr(o.total)}</p>
          </div>
        </div>
        <div className="mt-auto space-y-2">
          {o.status === "ticketed" ? (
            <>
              <button type="button" onClick={() => void download()} disabled={loading} className="btn-primary w-full"><Icon name="arrow" size={15} className="rotate-90" />{loading ? "Preparing…" : "Download ticket"}</button>
              <button type="button" onClick={() => setCancelOpen(true)} className="btn-ghost w-full">Cancel booking</button>
            </>
          ) : o.status === "pending" ? (
            <button type="button" onClick={onPay} disabled={busy} className="btn-sun w-full">{busy ? "Please wait…" : o.testBooking ? "Confirm test booking" : `Pay ${inr(o.total)}`}</button>
          ) : null}
          {error ? <p role="alert" className="text-xs font-semibold text-red-700">{error}</p> : null}
        </div>
      </div>
      {cancelOpen ? <CancelDialog order={o} onClose={() => setCancelOpen(false)} onDone={(next) => { setCancelOpen(false); onChange(next); }} /> : null}
    </article>
  );
}

/** Slim strip for past, cancelled and failed bus bookings. */
export function PastBusTicket({ order: o, onTicketError }: { order: BusOrder; onTicketError: (text: string) => void }) {
  const t = o.trip;
  const done = o.status === "ticketed";
  const note = situation(o);
  return (
    <article className="flex flex-wrap items-center justify-between gap-x-4 gap-y-3 rounded-xl bg-white px-4 py-3 shadow-[0_8px_18px_-12px_rgba(11,22,48,.25)]">
      <div className="min-w-0 flex-1">
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
          <Icon name="bus" size={17} className="shrink-0 text-muted" />
          <p className="font-display text-base font-extrabold text-muted sm:text-lg">{t.fromCity} to {t.toCity}</p>
          <span className={`rounded-full px-2 py-0.5 text-[11px] font-bold ring-1 ${done ? "bg-soft text-muted ring-line" : "bg-red-50 text-red-700 ring-red-200"}`}>{done ? "Completed" : labels[o.status][0]}</span>
          {o.testBooking ? <span className="rounded-full bg-amber-50 px-2 py-0.5 text-[11px] font-bold text-amber-900 ring-1 ring-amber-200">Test</span> : null}
        </div>
        <p className="mt-1 text-xs text-muted">{niceDay(t.date)} · {t.operator} · Seat{o.passengers.length > 1 ? "s" : ""} {o.passengers.map((p) => p.seat).join(", ")} · {inr(o.total)}</p>
        {note ? <p className="mt-1 text-xs font-semibold text-ink">{note}</p> : null}
      </div>
      {done ? <button type="button" onClick={() => void downloadBusTicket(o).catch((e) => onTicketError(e instanceof Error ? e.message : "Could not download the ticket."))} className="btn-ghost px-3 py-2 text-xs">Ticket</button> : null}
    </article>
  );
}

function Info({ title, children }: { title: string; children: ReactNode }) {
  return (
    <div className="min-w-0">
      <p className="text-xs font-semibold text-muted">{title}</p>
      <p className="mt-0.5 text-sm font-bold">{children}</p>
    </div>
  );
}

function Place({ title, stop }: { title: string; stop?: Stop }) {
  if (!stop) return null;
  return (
    <div className="min-w-0">
      <p className="text-xs font-semibold text-muted">{title}</p>
      <p className="mt-0.5 text-sm font-bold">{stop.name}, {stop.time}</p>
      <p className="text-xs text-muted">{[stop.address === stop.name ? "" : stop.address, stop.landmark].filter(Boolean).join(", ")}</p>
      {stop.contact ? <a href={`tel:${stop.contact.replace(/[^\d+]/g, "")}`} className="text-xs font-semibold text-brand">{stop.contact}</a> : null}
    </div>
  );
}

function CancelDialog({ order, onClose, onDone }: { order: BusOrder; onClose: () => void; onDone: (o: BusOrder) => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [attempt, setAttempt] = useState(0);
  const [quote, setQuote] = useState<CancelQuote | null>(null);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    if (dialog.current && !dialog.current.open) dialog.current.showModal();
  }, []);
  useEffect(() => {
    let live = true;
    getCancelQuote(order.requestId).then(
      (q) => live && setQuote(q),
      (e) => live && setError(e instanceof Error ? e.message : "Could not check the charges."),
    );
    return () => {
      live = false;
    };
  }, [order.requestId, attempt]);

  function again() {
    setError("");
    setQuote(null);
    setAttempt((n) => n + 1);
  }

  async function confirm() {
    if (!quote) return;
    setBusy(true);
    setError("");
    try {
      onDone(await cancelBusOrder(order.requestId, quote.refund));
    } catch (e) {
      setError(e instanceof Error ? e.message : "The booking could not be cancelled.");
      setBusy(false);
    }
  }

  return (
    <dialog ref={dialog} onClose={onClose} onCancel={(e) => busy && e.preventDefault()} aria-labelledby="cancel-title" className="m-auto w-[min(440px,calc(100vw-32px))] rounded-2xl bg-white p-6 text-ink shadow-2xl backdrop:bg-ink/55">
      <h2 id="cancel-title" className="text-xl font-extrabold">Cancel this booking?</h2>
      <p className="mt-1 text-sm text-muted">{order.trip.fromCity} to {order.trip.toCity}, {niceDay(order.trip.date)}. All seats in this booking are cancelled.</p>
      {quote ? (
        <dl className="mt-5 space-y-2 text-sm">
          <Line k="Total" v={inr(quote.paid)} />
          <Line k="Operator charge" v={`minus ${inr(quote.charge)}`} />
          <Line k="Convenience fee and GST" v={`minus ${inr(quote.fee)}`} />
          <div className="flex items-end justify-between gap-3 border-t border-dashed border-line pt-3">
            <dt className="font-bold">You get back</dt>
            <dd className="font-display text-2xl font-extrabold">{inr(quote.refund)}</dd>
          </div>
          {order.testBooking ? <p className="pt-1 text-xs text-muted">Test booking: nothing was charged, so nothing is refunded.</p> : null}
        </dl>
      ) : error ? null : (
        <p role="status" className="mt-5 text-sm text-muted">Checking the charges with the operator…</p>
      )}
      {error ? <p role="alert" className="mt-4 rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">{error} <button type="button" onClick={again} className="underline underline-offset-2">Check again</button></p> : null}
      <div className="mt-6 grid grid-cols-2 gap-3">
        <button type="button" onClick={onClose} disabled={busy} className="btn-ghost">Keep booking</button>
        <button type="button" onClick={() => void confirm()} disabled={!quote || busy} className="btn bg-red-600 text-white hover:bg-red-700">{busy ? "Cancelling…" : "Cancel booking"}</button>
      </div>
    </dialog>
  );
}

function Line({ k, v }: { k: string; v: string }) {
  return (
    <div className="flex justify-between gap-4">
      <dt className="text-muted">{k}</dt>
      <dd className="shrink-0 font-semibold">{v}</dd>
    </div>
  );
}
