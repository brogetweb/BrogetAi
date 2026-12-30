"use client";

import { useEffect, useRef, useState, type ReactNode } from "react";
import { HotelPhoto, Stars } from "@/components/hotel-bits";
import { Icon } from "@/components/icons";
import { inr } from "@/lib/api";
import { cancelHotelOrder, niceTime, shortDay, type HotelOrder } from "@/lib/hotels";

const good = "bg-emerald-400/15 text-emerald-300 ring-emerald-300/40";
const info = "bg-sky-400/15 text-sky-200 ring-sky-300/40";
const wait = "bg-amber-400/15 text-amber-200 ring-amber-300/40";
const bad = "bg-red-400/15 text-red-200 ring-red-300/40";
const labels: Record<HotelOrder["status"], [string, string]> = {
  ticketed: ["Confirmed", good],
  paid: ["Paid, confirming", info],
  ticketing: ["Paid, confirming", info],
  review: ["Being checked", wait],
  pending: ["Payment pending", wait],
  expired: ["Hold expired", wait],
  cancelling: ["Cancelling", wait],
  cancelled: ["Cancelled", bad],
  failed: ["Not booked", bad],
};

/** Plain words on where the money is, for every state that is not a simple confirmed stay. */
function situation(o: HotelOrder) {
  const refund = o.refund ? (o.refund.done ? `${inr(o.refund.amount)} has been sent back. Banks take 5 to 7 working days to show it.` : `Your refund of ${inr(o.refund.amount)} is on its way.`) : "";
  if (o.status === "failed") return `The hotel could not confirm this booking. ${refund || "No money was taken."}`;
  if (o.status === "cancelled") return `You cancelled this booking. ${refund || (o.testBooking ? "" : "The hotel kept the full amount as its cancellation charge.")}`.trim();
  if (o.status === "review") return "We are checking this booking with the hotel. Do not pay again. If there is no booking, you get a full refund.";
  if (o.status === "paid" || o.status === "ticketing") return "Payment received. The hotel is confirming your room.";
  if (o.status === "expired") return "The room was not paid for in time and is released.";
  return "";
}

const nightsWord = (n: number) => `${n} night${n > 1 ? "s" : ""}`;

type VoucherProps = { order: HotelOrder; when: string; highlight?: boolean; busy: boolean; onPay: () => void; onChange: (o: HotelOrder) => void };

export function HotelVoucher({ order: o, when, highlight = false, busy, onPay, onChange }: VoucherProps) {
  const [label, tone] = labels[o.status];
  const [cancelOpen, setCancelOpen] = useState(false);
  const s = o.stay;
  const note = situation(o);
  const byRoom = Array.from({ length: s.rooms }, (_, i) => o.guests.filter((g) => g.room === i + 1));

  return (
    <article className={`rise relative flex flex-col drop-shadow-[0_14px_22px_rgba(11,22,48,.12)] md:flex-row ${highlight ? "rounded-[22px] ring-4 ring-emerald-200" : ""}`}>
      <div className="min-w-0 flex-1 overflow-hidden rounded-t-2xl bg-white md:rounded-l-2xl md:rounded-tr-none">
        <div className="flex items-center justify-between gap-3 bg-[linear-gradient(120deg,#0b1630,#123a8f_60%,#1d5bff)] px-5 py-3 text-white">
          <div className="flex min-w-0 items-center gap-3">
            <Icon name="hotel" size={20} className="shrink-0" />
            <div className="min-w-0">
              <p className="truncate text-sm font-bold">{s.hotelName}</p>
              <p className="truncate text-xs text-white/70">{s.city}</p>
            </div>
          </div>
          <div className="flex shrink-0 items-center gap-2">
            {when ? <span className="hidden rounded-full bg-sun px-2.5 py-0.5 text-[11px] font-extrabold text-ink sm:inline">{when}</span> : null}
            <span className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold ring-1 ${tone}`}>{label}</span>
          </div>
        </div>
        <div className="px-5 pb-5 pt-4">
          {o.testBooking ? <p className="mb-3 rounded-lg bg-amber-50 px-3 py-2 text-xs font-bold text-amber-900">Test booking. Not valid for a stay, no money was taken.</p> : null}
          <div className="flex gap-4">
            <div className="relative hidden h-20 w-28 shrink-0 overflow-hidden rounded-xl bg-soft sm:block"><HotelPhoto src={s.photo} seed={s.hotelName} className="absolute inset-0" /></div>
            <div className="min-w-0">
              <Stars count={s.stars} />
              <p className="mt-0.5 font-display text-xl font-extrabold leading-tight">{s.hotelName}</p>
              <p className="mt-0.5 line-clamp-2 text-xs text-muted">{s.address || s.city}</p>
            </div>
          </div>
          <div className="mt-4 grid gap-x-6 gap-y-4 border-t border-line pt-4 sm:grid-cols-2">
            <Info title="Check-in">{shortDay(s.checkIn)}{s.checkInTime ? `, from ${niceTime(s.checkInTime)}` : ""}</Info>
            <Info title="Check-out">{shortDay(s.checkOut)}{s.checkOutTime ? `, by ${niceTime(s.checkOutTime)}` : ""}</Info>
            <Info title="Room">{s.roomName}{s.breakfast ? ", breakfast included" : ""}</Info>
            <Info title="Stay">{nightsWord(s.nights)}, {s.rooms} room{s.rooms > 1 ? "s" : ""}, {s.adults} adult{s.adults > 1 ? "s" : ""}</Info>
            <div className="sm:col-span-2">
              <p className="text-xs font-semibold text-muted">Guests</p>
              <ul className="mt-0.5 space-y-0.5 text-sm font-bold">
                {byRoom.map((guests, i) => <li key={i}>{s.rooms > 1 ? <span className="font-semibold text-muted">Room {i + 1}: </span> : null}{guests.map((g) => `${g.title} ${g.firstName} ${g.lastName}`).join(", ")}</li>)}
              </ul>
            </div>
          </div>
          {note ? <p className="mt-4 rounded-xl bg-soft px-4 py-3 text-sm">{note}</p> : null}
          {o.status === "ticketed" ? <p className="mt-4 text-xs text-muted">Show this voucher number and a government photo ID for every adult at check-in.</p> : null}
        </div>
      </div>

      <div className="relative h-0 md:h-auto md:w-0">
        <span aria-hidden className="absolute -left-3 -top-3 h-6 w-6 rounded-full bg-[#f6f8fc]" />
        <span aria-hidden className="absolute -right-3 -top-3 h-6 w-6 rounded-full bg-[#f6f8fc] md:-bottom-3 md:left-[-12px] md:right-auto md:top-auto" />
        <span aria-hidden className="absolute inset-x-4 top-0 border-t-2 border-dashed border-line md:inset-x-auto md:inset-y-4 md:left-0 md:top-4 md:border-l-2 md:border-t-0" />
      </div>

      <div className="flex flex-col gap-4 rounded-b-2xl bg-white p-5 md:w-64 md:rounded-r-2xl md:rounded-bl-none">
        <div>
          <p className="text-xs font-semibold text-muted">{o.voucher ? "Voucher number" : "Booking ID"}</p>
          <p className="break-all font-mono text-lg font-extrabold">{o.voucher || o.requestId}</p>
        </div>
        <div className="flex justify-between gap-3">
          <div className="min-w-0">
            <p className="text-xs font-semibold text-muted">Nights</p>
            <p className="font-display font-extrabold">{s.nights}</p>
          </div>
          <div className="shrink-0 text-right">
            <p className="text-xs font-semibold text-muted">{o.testBooking ? "Not charged" : o.status === "pending" ? "To pay" : "Total"}</p>
            <p className="font-display font-extrabold">{inr(o.total)}</p>
          </div>
        </div>
        <div className="mt-auto space-y-2">
          {o.status === "ticketed" ? (
            <button type="button" onClick={() => setCancelOpen(true)} className="btn-ghost w-full">Cancel booking</button>
          ) : o.status === "pending" ? (
            <button type="button" onClick={onPay} disabled={busy} className="btn-sun w-full">{busy ? "Please wait…" : o.testBooking ? "Confirm test booking" : `Pay ${inr(o.total)}`}</button>
          ) : null}
        </div>
      </div>
      {cancelOpen ? <CancelDialog order={o} onClose={() => setCancelOpen(false)} onDone={(next) => { setCancelOpen(false); onChange(next); }} /> : null}
    </article>
  );
}

/** Slim strip for past, cancelled and failed hotel bookings. */
export function PastHotelVoucher({ order: o }: { order: HotelOrder }) {
  const s = o.stay;
  const done = o.status === "ticketed";
  const note = situation(o);
  return (
    <article className="flex flex-wrap items-center justify-between gap-x-4 gap-y-3 rounded-xl bg-white px-4 py-3 shadow-[0_8px_18px_-12px_rgba(11,22,48,.25)]">
      <div className="min-w-0 flex-1">
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
          <Icon name="hotel" size={17} className="shrink-0 text-muted" />
          <p className="font-display text-base font-extrabold text-muted sm:text-lg">{s.hotelName}</p>
          <span className={`rounded-full px-2 py-0.5 text-[11px] font-bold ring-1 ${done ? "bg-soft text-muted ring-line" : "bg-red-50 text-red-700 ring-red-200"}`}>{done ? "Completed" : labels[o.status][0]}</span>
          {o.testBooking ? <span className="rounded-full bg-amber-50 px-2 py-0.5 text-[11px] font-bold text-amber-900 ring-1 ring-amber-200">Test</span> : null}
        </div>
        <p className="mt-1 text-xs text-muted">{shortDay(s.checkIn)} to {shortDay(s.checkOut)} · {s.city} · {nightsWord(s.nights)} · {inr(o.total)}{o.voucher ? ` · Voucher ${o.voucher}` : ""}</p>
        {note ? <p className="mt-1 text-xs font-semibold text-ink">{note}</p> : null}
      </div>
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

/** The hotel's charge is only known once BOS cancels, so the traveller sees the rules and what is never refunded. */
function CancelDialog({ order, onClose, onDone }: { order: HotelOrder; onClose: () => void; onDone: (o: HotelOrder) => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const s = order.stay;

  useEffect(() => {
    if (dialog.current && !dialog.current.open) dialog.current.showModal();
  }, []);

  async function confirm() {
    setBusy(true);
    setError("");
    try {
      onDone(await cancelHotelOrder(order.requestId));
    } catch (e) {
      setError(e instanceof Error ? e.message : "The booking could not be cancelled.");
      setBusy(false);
    }
  }

  return (
    <dialog ref={dialog} onClose={onClose} onCancel={(e) => busy && e.preventDefault()} aria-labelledby="hotel-cancel-title" className="m-auto w-[min(460px,calc(100vw-32px))] rounded-2xl bg-white p-6 text-ink shadow-2xl backdrop:bg-ink/55">
      <h2 id="hotel-cancel-title" className="text-xl font-extrabold">Cancel this booking?</h2>
      <p className="mt-1 text-sm text-muted">{s.hotelName}, {shortDay(s.checkIn)} to {shortDay(s.checkOut)}. All rooms in this booking are cancelled.</p>
      {s.policy.length ? (
        <div className="mt-4 rounded-xl bg-soft p-4 text-sm">
          <p className="font-bold">Hotel cancellation rules</p>
          <ul className="mt-1.5 list-disc space-y-1 pl-5 text-muted">{s.policy.map((r, i) => <li key={i}>{r}</li>)}</ul>
        </div>
      ) : null}
      <ul className="mt-4 space-y-2 text-sm text-muted">
        <li>The hotel decides its cancellation charge. You get back the room price minus that charge.</li>
        <li>The convenience fee of {inr(order.markup + order.gst)} is not refunded.</li>
        <li>Refunds reach your account in 5 to 7 working days.</li>
      </ul>
      {order.testBooking ? <p className="mt-3 text-xs text-muted">Test booking: nothing was charged, so nothing is refunded.</p> : null}
      {error ? <p role="alert" className="mt-4 rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">{error}</p> : null}
      <div className="mt-6 grid grid-cols-2 gap-3">
        <button type="button" onClick={onClose} disabled={busy} className="btn-ghost">Keep booking</button>
        <button type="button" onClick={() => void confirm()} disabled={busy} className="btn bg-red-600 text-white hover:bg-red-700">{busy ? "Cancelling…" : "Cancel booking"}</button>
      </div>
    </dialog>
  );
}
