"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState, type FormEvent } from "react";
import { useRequireAuth } from "@/components/chrome";
import { CheckoutTop, ContactFields, Step, StepFooter, Steps, SummaryRow, TotalRow, TrustRow, changeStyle } from "@/components/checkout";
import { AirlineBadge } from "@/components/flight-card";
import { Icon } from "@/components/icons";
import { MobileBar } from "@/components/mobile-bar";
import { checkout, cityOf, demoPay, digitsPhone, inr, picked, quote, sectorOf, trips, type Order, type Quote, type Traveller } from "@/lib/api";
import { payWithRazorpay } from "@/lib/razorpay";

type Pax = { title: string; fullName: string };
type Phase = "form" | "paying" | "dismissed" | "pending" | "demo";

const cabins: Record<string, string> = { "0": "Economy", "3": "Premium economy", "1": "Business", "2": "First" };
const methods = ["UPI", "Cards", "Net banking", "Wallets"];

export default function BookPage() {
  const { user } = useRequireAuth();
  if (!user) return <p className="p-10 text-center text-muted">Loading…</p>;
  return <Booking key={user.id} user={user} />;
}

function Booking({ user }: { user: Traveller }) {
  const router = useRouter();
  const [pick] = useState(() => picked.get());
  const [pax, setPax] = useState<Pax[]>(() =>
    Array.from({ length: pick?.search.adults ?? 0 }, (_, i) => ({ title: i === 0 && user.gender === "Female" ? "Ms" : "Mr", fullName: i === 0 ? user.name : "" })),
  );
  const [phone, setPhone] = useState(user.phone);
  const [price, setPrice] = useState<Quote | null>(null);
  const [order, setOrder] = useState<Order | null>(null);
  const [phase, setPhase] = useState<Phase>("form");
  const [reviewed, setReviewed] = useState(false);
  const [error, setError] = useState("");

  useEffect(() => {
    if (!pick) return;
    quote(pick.flight.price * pick.search.adults, sectorOf(pick.flight.fromCode, pick.flight.toCode))
      .then(setPrice)
      .catch((e) => setError(e instanceof Error ? e.message : "Could not price this flight."));
  }, [pick]);

  async function openPayment(o: Order) {
    setPhase("paying");
    setError("");
    try {
      const outcome = await payWithRazorpay(o, { ...user, phone: digitsPhone(phone) });
      if (outcome.kind === "paid") return router.push(`/trips?new=${o.requestId}`);
      setPhase(outcome.kind === "pending" ? "pending" : "dismissed");
    } catch (e) {
      setError(e instanceof Error ? e.message : "Could not open the payment window.");
      setPhase("dismissed");
    }
  }

  function show(payment: boolean) {
    setError("");
    setReviewed(payment);
    window.scrollTo({ top: 0 });
  }

  async function submit(event: FormEvent) {
    event.preventDefault();
    if (!pick) return;
    if (order?.razorpay) return openPayment(order);
    if (pax.some((p) => p.fullName.trim().length < 2)) return setError("Enter every traveller's full name as on their ID.");
    if (!/^[6-9]\d{9}$/.test(phone)) return setError("Enter a valid 10-digit mobile number.");
    if (!reviewed) return show(true);
    setPhase("paying");
    setError("");
    const f = pick.flight;
    try {
      const res = await checkout({
        netFare: f.price * pick.search.adults,
        sector: sectorOf(f.fromCode, f.toCode),
        payMobile: digitsPhone(phone),
        flight: { id: f.id, airline: f.airlineName, airlineCode: f.airlineCode, flightCode: [f.airlineCode, f.flightNumber].filter(Boolean).join(" "), fromCode: f.fromCode, toCode: f.toCode, date: pick.search.travelDate, depart: f.depart, arrive: f.arrive, duration: f.duration, cabin: pick.search.cabin },
        passengers: pax.map((p, i) => ({ fullName: p.fullName.trim(), title: p.title, ...(i === 0 ? { email: user.email, phone: digitsPhone(phone) } : {}) })),
      });
      trips.add(res.requestId);
      setOrder(res);
      if (res.razorpay) return openPayment(res);
      const url = res.paymentUrl || res.checkoutUrl;
      if (url) {
        window.location.href = url;
        return;
      }
      setPhase("demo");
    } catch (e) {
      setError(e instanceof Error ? e.message : "Could not start the booking.");
      setPhase("form");
    }
  }

  async function confirmDemo() {
    if (!order) return;
    setPhase("paying");
    try {
      await demoPay(order.requestId);
      router.push(`/trips?new=${order.requestId}`);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Payment failed.");
      setPhase("demo");
    }
  }

  if (!pick) {
    return (
      <div className="mx-auto max-w-lg px-4 py-20 text-center">
        <span className="mx-auto grid h-16 w-16 place-items-center rounded-2xl bg-[#eef4ff] text-brand"><Icon name="plane" size={28} /></span>
        <h1 className="mt-5 text-2xl font-extrabold">No flight selected</h1>
        <p className="mt-2 text-muted">Search and pick a flight first.</p>
        <Link href="/" className="btn-primary mt-6">Search flights</Link>
      </div>
    );
  }

  const f = pick.flight;
  const adults = pick.search.adults;
  const locked = Boolean(order);
  const busy = phase === "paying";
  const paying = reviewed || locked;
  const date = new Date(pick.search.travelDate).toLocaleDateString("en-IN", { weekday: "short", day: "numeric", month: "short", year: "numeric" });
  const people = `${adults} adult${adults > 1 ? "s" : ""}`;
  const payLabel = busy ? "Opening secure payment…" : !price ? "Pricing…" : paying ? `Pay ${inr(order?.total ?? price.total)}` : "Continue";
  const back = `/flights?from=${f.fromCode}&to=${f.toCode}&date=${pick.search.travelDate}&adults=${adults}&cabin=${pick.search.cabin}`;
  const footer = (
    <>
      {error ? <p role="alert" className="mx-4 mb-4 rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700 sm:mx-5">{error}</p> : null}
      {phase !== "demo" ? (
        <StepFooter note={price ? <><b className="text-ink">{people}</b> · {inr(price.total)}</> : null}>
          <button type="submit" form="booking" disabled={busy || !price} className="btn-sun shrink-0 px-8 py-3">{payLabel}</button>
        </StepFooter>
      ) : null}
    </>
  );

  return (
    <div className="pb-32 lg:pb-12">
      <CheckoutTop back={back} backLabel="All flights" title={`${cityOf(f.fromCode)} to ${cityOf(f.toCode)}`} detail={`${date} · ${f.depart} · ${f.airlineName}`} steps={["Flight", "Travellers", "Payment"]} current={paying ? 2 : 1} />

      <div className="mx-auto grid max-w-6xl gap-5 px-4 pt-5 lg:grid-cols-[minmax(0,1fr)_320px]">
        <div className="min-w-0">
        <div className="rise mb-4 flex items-center gap-3 rounded-2xl border border-line bg-white p-3.5 shadow-[0_14px_34px_-28px_rgba(11,22,48,.35)] lg:hidden">
          <AirlineBadge code={f.airlineCode} />
          <div className="min-w-0 flex-1">
            <p className="flex items-center gap-2 font-display text-base font-extrabold"><span>{f.depart}</span><span className="h-px w-5 bg-brand/30" /><Icon name="plane" size={13} className="rotate-45 text-brand" /><span className="h-px w-5 bg-brand/30" /><span>{f.arrive}</span></p>
            <p className="truncate text-xs text-muted">{f.fromCode} to {f.toCode} · {f.airlineName} {f.flightNumber} · {f.stops ? `${f.stops} stop` : "Non-stop"}</p>
          </div>
          <a href="#fare" className="shrink-0 text-right"><span className="block text-[11px] text-muted">Total</span><span className="block font-display font-extrabold">{price ? inr(price.total) : "…"}</span></a>
        </div>
        <form id="booking" onSubmit={submit} noValidate className="min-w-0">
          <Steps>
            <Step number={1} title="Flight" state="done" summary={`${f.airlineName} ${f.airlineCode} ${f.flightNumber}, ${f.depart} to ${f.arrive}`} change={locked ? null : <Link href={back} aria-label="Change flight" className={changeStyle}>Change</Link>} />
            <Step
              number={2}
              title="Travellers"
              hint="Names exactly as on the government ID. They cannot be changed after booking."
              state={paying ? "done" : "open"}
              summary={pax.map((p) => `${p.title} ${p.fullName.trim()}`).join(", ")}
              change={locked || busy ? null : <button type="button" onClick={() => show(false)} aria-label="Change travellers" className={changeStyle}>Change</button>}
            >
              <div className="divide-y divide-line border-t border-line">
                {pax.map((p, i) => (
                  <div key={i} className="grid gap-x-3 gap-y-2 px-4 py-4 sm:grid-cols-[170px_minmax(0,1fr)] sm:px-5">
                    <div role="group" aria-label={`Title, adult ${i + 1}`}>
                      <span className="label flex items-center gap-2"><span className="grid h-5 w-5 place-items-center rounded-full bg-[#eaf0ff] text-[11px] font-extrabold text-brand">{i + 1}</span>Adult {i + 1}{i === 0 ? <span className="font-normal text-subtle">(you)</span> : null}</span>
                      <div className="mt-1.5 grid grid-cols-3 gap-1 rounded-xl bg-soft p-1">
                        {["Mr", "Ms", "Mrs"].map((t) => (
                          <button key={t} type="button" aria-pressed={p.title === t} onClick={() => setPax(pax.map((x, j) => (j === i ? { ...x, title: t } : x)))} className={`rounded-lg py-2.5 text-sm font-semibold transition ${p.title === t ? "bg-white text-brand shadow-sm" : "text-muted hover:text-ink"}`}>{t}</button>
                        ))}
                      </div>
                    </div>
                    <label className="label">Full name
                      <input value={p.fullName} onChange={(e) => setPax(pax.map((x, j) => (j === i ? { ...x, fullName: e.target.value } : x)))} autoComplete={i === 0 ? "name" : "off"} placeholder="First and last name" className="field" />
                    </label>
                  </div>
                ))}
                <div className="px-4 py-4 sm:px-5">
                  <p className="mb-3 text-sm font-bold">Contact <span className="font-normal text-muted">for the e-ticket and updates</span></p>
                  <ContactFields phone={phone} email={user.email} onPhone={setPhone} />
                </div>
              </div>
              {footer}
            </Step>
            <Step number={3} title="Payment" hint="You pay securely through Razorpay. We never see your card or UPI PIN." state={paying ? "open" : "next"}>
              <div className="px-4 pb-5 sm:px-5">
                <div className="flex flex-wrap gap-2">
                  {methods.map((m) => <span key={m} className="rounded-lg border border-line bg-soft/60 px-3 py-1.5 text-xs font-bold text-ink">{m}</span>)}
                </div>
                {order?.razorpay?.testMode ? (
                  <p className="mt-4 flex items-start gap-2 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">
                    <Icon name="alert" size={16} className="mt-0.5 shrink-0" />
                    <span><b>Test mode.</b> No real money is charged. In the Razorpay window use UPI ID <b>success@razorpay</b> or a Razorpay test card.</span>
                  </p>
                ) : null}
                {phase === "dismissed" ? <Note tone="amber" title="Payment not completed" text={`Your booking ${order?.requestId ?? ""} is saved. No money was taken. Tap Pay to try again.`} /> : null}
                {phase === "pending" ? <Note tone="blue" title="Confirming your payment" text="Razorpay has not confirmed it yet. Check My trips in a minute, your ticket appears there once it is confirmed." /> : null}
                {phase === "demo" && order ? (
                  <div className="mt-4 rounded-xl border border-amber-200 bg-amber-50 p-4">
                    <p className="font-bold text-amber-900">Booking created · {order.requestId}</p>
                    <p className="mt-1 text-sm text-amber-800">{order.message || "Online payment is not switched on yet. Confirm to complete this booking in demo mode."}</p>
                    <button type="button" onClick={() => void confirmDemo()} disabled={busy} className="btn-primary mt-3">Confirm booking</button>
                  </div>
                ) : null}
              </div>
              {footer}
            </Step>
          </Steps>
        </form>
        <TrustRow />
        </div>

        <aside id="fare" className="h-fit scroll-mt-24 overflow-hidden rounded-2xl border border-line bg-white shadow-[0_14px_34px_-28px_rgba(11,22,48,.35)] lg:sticky lg:top-24">
          <div aria-hidden className="h-1.5 bg-[linear-gradient(90deg,#3a74ff,#0ea5e9,#ff8a3d)]" />
          <div className="p-4">
            <div className="flex items-center gap-3">
              <AirlineBadge code={f.airlineCode} />
              <div className="min-w-0">
                <h2 className="text-[15px] font-extrabold leading-tight">{f.airlineName}</h2>
                <p className="mt-0.5 text-xs text-muted">{f.airlineCode} {f.flightNumber} · {cabins[pick.search.cabin] ?? "Economy"}</p>
              </div>
            </div>
            <div className="mt-4 flex items-center gap-3">
              <div><p className="font-display text-lg font-extrabold leading-tight">{f.depart}</p><p className="text-xs font-semibold text-muted">{f.fromCode}</p></div>
              <div className="min-w-0 flex-1 text-center text-[11px] font-semibold text-muted">
                {f.duration}
                <span aria-hidden className="my-1 flex items-center gap-1 text-brand"><span className="h-px flex-1 bg-brand/25" /><Icon name="plane" size={13} className="rotate-45" /><span className="h-px flex-1 bg-brand/25" /></span>
                {f.stops ? `${f.stops} stop${f.stops > 1 ? "s" : ""}` : "Non-stop"}
              </div>
              <div className="text-right"><p className="font-display text-lg font-extrabold leading-tight">{f.arrive}</p><p className="text-xs font-semibold text-muted">{f.toCode}</p></div>
            </div>
            <dl className="mt-3 space-y-2 border-t border-line pt-3 text-[13px]">
              <SummaryRow k="Cabin bag" v={f.cabinBaggage || "7 kg"} />
              <SummaryRow k="Check-in bag" v={f.checkInBaggage || "15 kg"} />
              <SummaryRow k="Cancellation" v={f.refundable ? "Refundable" : "Non-refundable"} />
            </dl>
            {price ? (
              <dl className="mt-3 space-y-2 border-t border-line pt-3 text-[13px]">
                <SummaryRow k={`Airfare (${adults} × ${inr(f.price)})`} v={inr(price.netFare)} />
                <SummaryRow k="Convenience fee" v={inr(price.markup)} />
                <SummaryRow k="GST" v={inr(price.gst)} />
                <TotalRow v={inr(price.total)} />
              </dl>
            ) : (
              <div className="mt-3 h-28 skeleton rounded-xl" />
            )}
          </div>
          <p className="flex items-center gap-2 border-t border-line bg-soft/60 px-4 py-3 text-xs text-muted"><Icon name="shield" size={14} className="shrink-0 text-emerald-600" />Secured by Razorpay. Taxes included.</p>
        </aside>
      </div>

      {phase !== "demo" ? (
        <MobileBar>
          <div className="flex items-center justify-between gap-3">
            <div className="min-w-0">
              <p className="truncate text-[11px] font-semibold text-muted">Total for {adults} adult{adults > 1 ? "s" : ""}</p>
              <p className="truncate font-display text-xl font-extrabold">{price ? inr(price.total) : "…"}</p>
            </div>
            <button type="submit" form="booking" disabled={busy || !price} className="btn-sun shrink-0 px-6 py-3">{busy ? "Opening…" : paying ? "Pay now" : "Continue"}</button>
          </div>
        </MobileBar>
      ) : null}
    </div>
  );
}

function Note({ tone, title, text }: { tone: "amber" | "blue"; title: string; text: string }) {
  const cls = tone === "amber" ? "border-amber-200 bg-amber-50 text-amber-900" : "border-blue-200 bg-blue-50 text-brand-dark";
  return (
    <div className={`mt-4 rounded-xl border px-4 py-3 text-sm ${cls}`}>
      <p className="font-bold">{title}</p>
      <p className="mt-0.5 opacity-90">{text}</p>
    </div>
  );
}
