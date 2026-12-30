"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { Suspense, useEffect, useMemo, useState } from "react";
import { useRequireAuth } from "@/components/chrome";
import { BoardingPass, PastTicket } from "@/components/boarding-pass";
import { BusTicket, PastBusTicket } from "@/components/bus-ticket";
import { HotelVoucher, PastHotelVoucher } from "@/components/hotel-voucher";
import { Icon } from "@/components/icons";
import { cityOf, downloadTicket, getOrder, inr, localDay, trips, type Order } from "@/lib/api";
import { clock, confirmTestBooking, getBusOrder, listBusOrders, verifyBusPayment, type BusOrder } from "@/lib/bus";
import { confirmTestHotel, getHotelOrder, listHotelOrders, verifyHotelPayment, type HotelOrder } from "@/lib/hotels";
import { openRazorpay, payWithRazorpay } from "@/lib/razorpay";

type Tab = "upcoming" | "completed";

const today = () => localDay(0);
const flightOf = (o: Order) => (o.flight || {}) as Record<string, string>;
const isUpcoming = (o: Order) => (flightOf(o).date || "") >= today() && o.status !== "failed";
const isUpcomingBus = (o: BusOrder) => o.trip.date >= today() && !["failed", "cancelled", "expired"].includes(o.status);
// A stay counts as upcoming until the check-out day.
const isUpcomingHotel = (o: HotelOrder) => o.stay.checkOut >= today() && !["failed", "cancelled", "expired"].includes(o.status);
const WAITING = ["paid", "ticketing", "review", "cancelling"];

/** Flights, buses and hotels in one list, sorted by travel time. */
type Trip = { id: string; at: string; upcoming: boolean; route: string; date: string } & ({ kind: "flight"; order: Order } | { kind: "bus"; order: BusOrder } | { kind: "hotel"; order: HotelOrder });
const flightTrip = (o: Order): Trip => {
  const f = flightOf(o);
  return { kind: "flight", order: o, id: o.requestId, date: f.date || "", at: `${f.date || ""} ${f.depart || ""}`, upcoming: isUpcoming(o), route: `${cityOf(f.fromCode)} to ${cityOf(f.toCode)}` };
};
const busTrip = (o: BusOrder): Trip => {
  const minutes = clock(o.trip.depart);
  const time = `${String(Math.floor(minutes / 60)).padStart(2, "0")}:${String(minutes % 60).padStart(2, "0")}`;
  return { kind: "bus", order: o, id: o.requestId, date: o.trip.date, at: `${o.trip.date} ${time}`, upcoming: isUpcomingBus(o), route: `${o.trip.fromCity} to ${o.trip.toCity}` };
};
const hotelTrip = (o: HotelOrder): Trip => ({ kind: "hotel", order: o, id: o.requestId, date: o.stay.checkIn, at: `${o.stay.checkIn} 14:00`, upcoming: isUpcomingHotel(o), route: `Stay at ${o.stay.hotelName}` });
const dayDiff = (date: string) => Math.round((new Date(`${date}T00:00:00`).getTime() - new Date(`${today()}T00:00:00`).getTime()) / 86_400_000);

export default function TripsPage() {
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading…</p>}>
      <Trips />
    </Suspense>
  );
}

function Trips() {
  const { user } = useRequireAuth();
  const params = useSearchParams();
  const fresh = params.get("new") || "";
  const [orders, setOrders] = useState<Order[] | null>(null);
  const [buses, setBuses] = useState<BusOrder[] | null>(null);
  const [hotels, setHotels] = useState<HotelOrder[] | null>(null);
  const [chosenTab, setTab] = useState<Tab | null>(null);
  const [busy, setBusy] = useState("");
  const [error, setError] = useState("");

  useEffect(() => {
    if (!user) return;
    Promise.allSettled(trips.list().map((id) => getOrder(id))).then((rows) => setOrders(rows.flatMap((r) => (r.status === "fulfilled" ? [r.value] : []))));
    listBusOrders().then(setBuses, () => {
      setBuses([]);
      setError("Your bus bookings could not be loaded. Please refresh the page.");
    });
    listHotelOrders().then(setHotels, () => {
      setHotels([]);
      setError("Your hotel bookings could not be loaded. Please refresh the page.");
    });
  }, [user]);

  // A hotel booking that is still being confirmed updates by itself.
  useEffect(() => {
    const waiting = (hotels ?? []).filter((h) => WAITING.includes(h.status));
    if (!waiting.length) return;
    const id = setTimeout(() => {
      void Promise.allSettled(waiting.map((h) => getHotelOrder(h.requestId))).then((rows) => {
        const next = new Map(rows.flatMap((r) => (r.status === "fulfilled" ? [[r.value.requestId, r.value] as const] : [])));
        setHotels((list) => (list ?? []).map((h) => next.get(h.requestId) ?? h));
      });
    }, 8000);
    return () => clearTimeout(id);
  }, [hotels]);

  // A bus ticket that is still being issued updates by itself.
  useEffect(() => {
    const waiting = (buses ?? []).filter((b) => ["paid", "ticketing", "review", "cancelling"].includes(b.status));
    if (!waiting.length) return;
    const id = setTimeout(() => {
      void Promise.allSettled(waiting.map((b) => getBusOrder(b.requestId))).then((rows) => {
        const next = new Map(rows.flatMap((r) => (r.status === "fulfilled" ? [[r.value.requestId, r.value] as const] : [])));
        setBuses((list) => (list ?? []).map((b) => next.get(b.requestId) ?? b));
      });
    }, 8000);
    return () => clearTimeout(id);
  }, [buses]);

  const ready = orders !== null && buses !== null && hotels !== null;
  const groups = useMemo(() => {
    const all = [...(orders ?? []).map(flightTrip), ...(buses ?? []).map(busTrip), ...(hotels ?? []).map(hotelTrip)];
    return { upcoming: all.filter((t) => t.upcoming).sort((x, y) => x.at.localeCompare(y.at)), completed: all.filter((t) => !t.upcoming).sort((x, y) => y.at.localeCompare(x.at)) };
  }, [orders, buses, hotels]);
  const freshOrder = orders?.find((o) => o.requestId === fresh) ?? buses?.find((o) => o.requestId === fresh) ?? hotels?.find((o) => o.requestId === fresh);
  // A new booking that did not work out is in the second tab, so open that one first.
  const tab: Tab = chosenTab ?? (groups.completed.some((t) => t.id === fresh) ? "completed" : "upcoming");
  const updateBus = (next: BusOrder) => setBuses((rows) => (rows ?? []).map((r) => (r.requestId === next.requestId ? next : r)));
  const updateHotel = (next: HotelOrder) => setHotels((rows) => (rows ?? []).map((r) => (r.requestId === next.requestId ? next : r)));

  async function ticket(o: Order) {
    setBusy(o.requestId);
    setError("");
    try {
      await downloadTicket(o);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Could not download the ticket.");
    } finally {
      setBusy("");
    }
  }

  async function payNow(o: Order) {
    if (!user) return;
    setBusy(o.requestId);
    setError("");
    try {
      const outcome = await payWithRazorpay(o, user);
      const next = outcome.kind === "paid" ? outcome.order : await getOrder(o.requestId).catch(() => o);
      setOrders((rows) => (rows ?? []).map((r) => (r.requestId === o.requestId ? next : r)));
      if (outcome.kind === "dismissed") setError("Payment not completed. No money was taken.");
    } catch (e) {
      setError(e instanceof Error ? e.message : "Could not open the payment window.");
    } finally {
      setBusy("");
    }
  }

  async function payBus(o: BusOrder) {
    if (!user) return;
    setBusy(o.requestId);
    setError("");
    try {
      if (!o.razorpay) return updateBus(await confirmTestBooking(o.requestId));
      const outcome = await openRazorpay(o, { ...user, phone: o.travellerPhone || user.phone }, `Bus ${o.trip.fromCity} to ${o.trip.toCity}`, verifyBusPayment);
      updateBus(outcome.kind === "paid" ? outcome.order : await getBusOrder(o.requestId).catch(() => o));
      if (outcome.kind === "dismissed") setError("Payment not completed. No money was taken.");
    } catch (e) {
      setError(e instanceof Error ? e.message : "The booking could not be completed.");
      updateBus(await getBusOrder(o.requestId).catch(() => o));
    } finally {
      setBusy("");
    }
  }

  async function payHotel(o: HotelOrder) {
    if (!user) return;
    setBusy(o.requestId);
    setError("");
    try {
      if (!o.razorpay) return updateHotel(await confirmTestHotel(o.requestId));
      const outcome = await openRazorpay(o, { ...user, phone: o.travellerPhone || user.phone }, `Hotel ${o.stay.hotelName}`.slice(0, 250), verifyHotelPayment);
      updateHotel(outcome.kind === "paid" ? outcome.order : await getHotelOrder(o.requestId).catch(() => o));
      if (outcome.kind === "dismissed") setError("Payment not completed. No money was taken.");
    } catch (e) {
      setError(e instanceof Error ? e.message : "The booking could not be completed.");
      updateHotel(await getHotelOrder(o.requestId).catch(() => o));
    } finally {
      setBusy("");
    }
  }

  if (!user) return <p className="p-10 text-center text-muted">Loading…</p>;
  const shown = groups[tab];
  const next = groups.upcoming[0];

  return (
    <div className="pb-12">
      <div className="border-b border-line bg-white">
        <div className="mx-auto max-w-5xl px-4 py-6">
          <div className="flex flex-wrap items-center justify-between gap-4">
            <div>
              <h1 className="text-3xl font-extrabold">My trips</h1>
              <p className="mt-1 text-sm text-muted">
                {!ready ? "Loading your bookings…" : next ? `Next trip: ${next.route}, ${whenLabel(next.date).toLowerCase()}.` : "Your flights, buses, hotels, tickets and payments in one place."}
              </p>
            </div>
            <Link href="/" className="btn-primary"><Icon name="plane" size={16} /> Book a flight</Link>
          </div>
          <div role="tablist" className="mt-5 inline-grid grid-cols-2 gap-1 rounded-xl bg-soft p-1">
            {([["upcoming", "Upcoming"], ["completed", "Completed"]] as [Tab, string][]).map(([id, label]) => (
              <button key={id} type="button" role="tab" aria-selected={tab === id} onClick={() => setTab(id)} className={`flex items-center justify-center gap-2 rounded-lg px-4 py-2 text-sm font-bold transition sm:px-6 ${tab === id ? "bg-white text-ink shadow-sm" : "text-muted hover:text-ink"}`}>
                {label}
                <span className={`rounded-full px-2 py-0.5 text-[11px] ${tab === id ? "bg-brand text-white" : "bg-white text-muted"}`}>{ready ? groups[id].length : "…"}</span>
              </button>
            ))}
          </div>
        </div>
      </div>

      <div className="mx-auto max-w-5xl px-4 pt-6">
        {freshOrder && (freshOrder.status === "ticketed" || freshOrder.status === "paid") ? (
          <div className="rise mb-5 flex items-start gap-3 rounded-2xl border border-emerald-200 bg-emerald-50 px-5 py-4">
            <span className="grid h-9 w-9 shrink-0 place-items-center rounded-full bg-emerald-500 text-white"><Icon name="check" size={18} strokeWidth={3} /></span>
            <div>
              {"voucher" in freshOrder ? (
                <>
                  <p className="font-bold text-emerald-900">Booking confirmed{freshOrder.voucher ? `, voucher ${freshOrder.voucher}` : ""}</p>
                  <p className="text-sm text-emerald-800">{freshOrder.testBooking ? "This is a test booking, so the voucher below is not valid for a stay." : "Your hotel voucher is below. Show it at check-in with a photo ID."}</p>
                </>
              ) : (
                <>
                  <p className="font-bold text-emerald-900">Booking confirmed{freshOrder.pnr ? `, PNR ${freshOrder.pnr}` : ""}</p>
                  <p className="text-sm text-emerald-800">{"testBooking" in freshOrder && freshOrder.testBooking ? "This is a test booking, so the ticket below is not valid for travel." : "Your e-ticket is ready below. We have also saved it to your trips."}</p>
                </>
              )}
            </div>
          </div>
        ) : null}
        {error ? <p role="alert" className="mb-4 rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">{error}</p> : null}

        {!ready ? (
          <div className="space-y-3">{[0, 1].map((i) => <div key={i} className="h-36 skeleton rounded-2xl" />)}</div>
        ) : shown.length === 0 ? (
          <Empty tab={tab} />
        ) : tab === "upcoming" ? (
          <div className="space-y-6">
            {shown.map((t) =>
              t.kind === "bus" ? (
                <BusTicket key={t.id} order={t.order} when={whenLabel(t.date)} highlight={t.id === fresh} busy={busy === t.id} onPay={() => void payBus(t.order)} onChange={updateBus} />
              ) : t.kind === "hotel" ? (
                <HotelVoucher key={t.id} order={t.order} when={whenLabel(t.date)} highlight={t.id === fresh} busy={busy === t.id} onPay={() => void payHotel(t.order)} onChange={updateHotel} />
              ) : (
                <UpcomingTrip key={t.id} o={t.order} highlight={t.id === fresh} busy={busy === t.id} onTicket={() => void ticket(t.order)} onPay={() => void payNow(t.order)} />
              ),
            )}
          </div>
        ) : (
          <div className="space-y-3">
            {shown.map((t) => (t.kind === "bus" ? <PastBusTicket key={t.id} order={t.order} onTicketError={setError} /> : t.kind === "hotel" ? <PastHotelVoucher key={t.id} order={t.order} /> : <PastTrip key={t.id} o={t.order} busy={busy === t.id} onTicket={() => void ticket(t.order)} />))}
          </div>
        )}
      </div>
    </div>
  );
}

function whenLabel(date?: string) {
  if (!date) return "";
  const d = dayDiff(date);
  if (d === 0) return "Today";
  if (d === 1) return "Tomorrow";
  if (d > 1 && d < 30) return `In ${d} days`;
  return new Date(`${date}T00:00:00`).toLocaleDateString("en-IN", { day: "numeric", month: "short" });
}

function UpcomingTrip({ o, highlight, busy, onTicket, onPay }: { o: Order; highlight: boolean; busy: boolean; onTicket: () => void; onPay: () => void }) {
  const link = o.status === "pending" && !o.razorpay ? o.paymentUrl || o.checkoutUrl : "";
  const action =
    o.status === "ticketed" || o.status === "paid" ? (
      <button type="button" onClick={onTicket} disabled={busy} className="btn-primary w-full py-2.5 text-sm"><Icon name="arrow" size={15} className="rotate-90" />{busy ? "Preparing…" : "Download e-ticket"}</button>
    ) : o.status === "pending" && o.razorpay ? (
      <button type="button" onClick={onPay} disabled={busy} className="btn-sun w-full py-2.5 text-sm">{busy ? "Opening…" : `Pay ${inr(o.total)}`}</button>
    ) : link ? (
      <a href={link} className="btn-sun w-full py-2.5 text-sm">Pay now</a>
    ) : null;
  return <BoardingPass order={o} when={whenLabel(flightOf(o).date)} highlight={highlight} action={action} />;
}

function PastTrip({ o, busy, onTicket }: { o: Order; busy: boolean; onTicket: () => void }) {
  const f = flightOf(o);
  const again = `/flights?from=${f.fromCode}&to=${f.toCode}&adults=${o.passengers?.length || 1}&cabin=${f.cabin || "0"}`;
  return (
    <PastTicket
      order={o}
      actions={
        <>
          {o.status === "ticketed" || o.status === "paid" ? <button type="button" onClick={onTicket} disabled={busy} className="btn-ghost flex-1 px-3 py-2 text-xs sm:flex-none">{busy ? "Preparing…" : "E-ticket"}</button> : null}
          <Link href={again} className="btn-ghost flex-1 px-3 py-2 text-xs sm:flex-none">Book again</Link>
        </>
      }
    />
  );
}

function Empty({ tab }: { tab: Tab }) {
  return (
    <div className="rounded-2xl border border-dashed border-line bg-white px-6 py-14 text-center">
      <span className="mx-auto grid h-14 w-14 place-items-center rounded-2xl bg-[#eef4ff] text-brand"><Icon name={tab === "upcoming" ? "plane" : "suitcase"} size={26} /></span>
      <p className="mt-4 font-display text-xl font-extrabold">{tab === "upcoming" ? "No upcoming trips" : "No past trips yet"}</p>
      <p className="mx-auto mt-1 max-w-sm text-sm text-muted">{tab === "upcoming" ? "Book a flight, a bus or a hotel and it shows up here with your ticket and payment status." : "Trips move here after the travel date."}</p>
      {tab === "upcoming" ? <Link href="/" className="btn-primary mt-6">Search flights</Link> : null}
    </div>
  );
}
