"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState, type FormEvent, type ReactNode } from "react";
import { openAuth } from "@/components/auth-drawer";
import { BusTestNotice, BusTimes } from "@/components/bus-bits";
import { useTraveller } from "@/components/chrome";
import { Icon } from "@/components/icons";
import { SeatLegend, SeatMap } from "@/components/seat-map";
import { digitsPhone, inr, localDay } from "@/lib/api";
import { MAX_SEATS, busQuery, confirmTestBooking, getSeatMap, holdSeats, niceDay, priceSeats, readBusQuery, verifyBusPayment, type BusOrder, type Passenger, type Seat, type SeatMap as SeatMapData, type Stop } from "@/lib/bus";
import { openRazorpay } from "@/lib/razorpay";

type Person = { name: string; age: string; gender: "" | "male" | "female"; dob: string; idType: string; idNumber: string };
type Draft = { seats: string[]; boarding: string; dropping: string; people: Record<string, Person>; mobile: string };

const blank: Person = { name: "", age: "", gender: "", dob: "", idType: "4", idNumber: "" };
const steps = ["Seats", "Passengers", "Payment"];

export function BusBooking() {
  const params = useSearchParams();
  const searchId = params.get("search") ?? "";
  const busId = params.get("bus") ?? "";
  const query = useMemo(() => readBusQuery(params, localDay(0)), [params]);
  const [loaded, setLoaded] = useState<{ key: string; data?: SeatMapData; error?: string; old?: boolean } | null>(null);
  const [attempt, setAttempt] = useState(0);
  const key = `${searchId}|${busId}|${attempt}`;

  useEffect(() => {
    if (!searchId || !busId) return;
    let live = true;
    getSeatMap(searchId, busId).then(
      (data) => live && setLoaded({ key, data }),
      (e: Error & { status?: number }) => live && setLoaded({ key, error: e.message, old: e.status === 410 || e.status === 409 }),
    );
    return () => {
      live = false;
    };
  }, [searchId, busId, key]);

  const back = query ? `/bus?${busQuery(query)}` : "/bus";
  if (!searchId || !busId) return <Stopped title="No bus selected" text="Search and pick a bus first." back="/bus" />;
  if (loaded?.key !== key) {
    return (
      <div role="status" aria-label="Loading seats" className="mx-auto max-w-6xl px-4 py-8">
        <div className="h-8 w-64 animate-pulse rounded-lg bg-[#e9eef7]" />
        <div className="mt-6 grid gap-6 lg:grid-cols-[minmax(0,1fr)_360px]">
          <div className="h-[560px] animate-pulse rounded-2xl border border-line bg-white" />
          <div className="hidden h-72 animate-pulse rounded-2xl border border-line bg-white lg:block" />
        </div>
      </div>
    );
  }
  if (!loaded.data) return <Stopped title={loaded.old ? "Please search again" : "Seats could not be loaded"} text={loaded.error ?? ""} back={back} retry={loaded.old ? undefined : () => setAttempt((n) => n + 1)} />;
  return <Booking key={key} map={loaded.data} searchId={searchId} busId={busId} back={back} refresh={() => setAttempt((n) => n + 1)} />;
}

function Stopped({ title, text, back, retry }: { title: string; text: string; back: string; retry?: () => void }) {
  return (
    <div className="mx-auto max-w-lg px-4 py-20 text-center">
      <Icon name="bus" size={36} className="mx-auto text-brand" />
      <h1 className="mt-4 text-2xl font-extrabold">{title}</h1>
      <p className="mt-2 text-muted">{text}</p>
      <div className="mt-6 flex justify-center gap-3">
        {retry ? <button type="button" onClick={retry} className="btn-primary">Try again</button> : null}
        <Link href={back} className={retry ? "btn-ghost" : "btn-primary"}>See all buses</Link>
      </div>
    </div>
  );
}

/** Keeps the picked seats while the visitor signs in or completes the profile. */
const draftKey = (searchId: string, busId: string) => `bb:bus:${searchId}:${busId}`;
function readDraft(key: string, map: SeatMapData): Draft | null {
  try {
    const d = JSON.parse(sessionStorage.getItem(key) || "null") as Draft | null;
    if (!d || !Array.isArray(d.seats)) return null;
    return { ...d, seats: d.seats.filter((n) => map.seats.some((s) => s.number === n && s.available)) };
  } catch {
    return null;
  }
}
/** ID numbers stay out of browser storage. */
function saveDraft(key: string, draft: Draft) {
  try {
    const people = Object.fromEntries(Object.entries(draft.people).map(([seat, p]) => [seat, { ...p, idNumber: "" }]));
    sessionStorage.setItem(key, JSON.stringify({ ...draft, people }));
  } catch {
    // Private mode: the draft just isn't kept.
  }
}

function Booking({ map, searchId, busId, back, refresh }: { map: SeatMapData; searchId: string; busId: string; back: string; refresh: () => void }) {
  const router = useRouter();
  const { user } = useTraveller();
  const { bus } = map;
  const storeKey = draftKey(searchId, busId);
  const [draft, setDraft] = useState<Draft>(
    () => readDraft(storeKey, map) ?? { seats: [], boarding: bus.boarding.length === 1 ? bus.boarding[0].id : "", dropping: bus.dropping.length === 1 ? bus.dropping[0].id : "", people: {}, mobile: "" },
  );
  const [step, setStep] = useState(0);
  const [order, setOrder] = useState<BusOrder | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<{ text: string; stale?: boolean } | null>(null);
  const [payNote, setPayNote] = useState("");

  useEffect(() => saveDraft(storeKey, draft), [draft, storeKey]);

  const seats = draft.seats.map((n) => map.seats.find((s) => s.number === n)).filter((s): s is Seat => Boolean(s));
  const price = order ? { fare: order.netFare, fee: order.markup, gst: order.gst, total: order.total } : priceSeats(seats);
  const boarding = bus.boarding.find((s) => s.id === draft.boarding);
  const dropping = bus.dropping.find((s) => s.id === draft.dropping);
  const mobile = draft.mobile || digitsPhone(user?.phone ?? "");
  const signIn = () => openAuth("login", `${window.location.pathname}${window.location.search}`);

  function go(next: number) {
    setError(null);
    setStep(next);
    window.scrollTo({ top: 0 });
  }

  function toggle(seat: Seat) {
    setError(null);
    if (draft.seats.includes(seat.number)) return setDraft((d) => ({ ...d, seats: d.seats.filter((n) => n !== seat.number) }));
    if (draft.seats.length >= MAX_SEATS) return setError({ text: `You can book up to ${MAX_SEATS} seats at a time.` });
    setDraft((d) => ({ ...d, seats: [...d.seats, seat.number] }));
  }

  function toPassengers() {
    if (bus.boarding.length && !boarding) return setError({ text: "Choose a boarding point." });
    if (bus.dropping.length && !dropping) return setError({ text: "Choose a dropping point." });
    if (!user) return signIn();
    go(1);
  }

  function person(seat: Seat, i: number): Person {
    const saved = draft.people[seat.number];
    if (saved || i > 0 || !user) return saved ?? blank;
    return { ...blank, name: user.name, gender: user.gender === "Female" ? "female" : user.gender === "Male" && !seat.ladies ? "male" : "" };
  }
  const setPerson = (seat: Seat, i: number, change: Partial<Person>) => setDraft((d) => ({ ...d, people: { ...d.people, [seat.number]: { ...person(seat, i), ...change } } }));

  async function hold(event: FormEvent) {
    event.preventDefault();
    const passengers: Passenger[] = [];
    for (const [i, seat] of seats.entries()) {
      const p = person(seat, i);
      const name = p.name.trim().replace(/\s+/g, " ");
      const fail = (text: string) => setError({ text: `Seat ${seat.number}: ${text}` });
      if (!/^[A-Za-z][A-Za-z .']{1,59}$/.test(name)) return fail("enter the name in English letters, as on the ID.");
      if (!(Number(p.age) >= 1 && Number(p.age) <= 110)) return fail("enter the age.");
      if (!p.gender) return fail("choose male or female.");
      if (seat.ladies && p.gender !== "female") return fail("this seat is reserved for women.");
      if (map.need.dob && !p.dob) return fail("enter the date of birth.");
      if (map.need.idProof && !/^[A-Za-z0-9]{6,20}$/.test(p.idNumber)) return fail("enter the ID number.");
      passengers.push({
        seat: seat.number,
        name,
        age: Number(p.age),
        gender: p.gender,
        ...(map.need.dob ? { dob: p.dob } : {}),
        ...(map.need.idProof ? { idType: Number(p.idType), idNumber: p.idNumber } : {}),
      });
    }
    if (!/^[6-9]\d{9}$/.test(mobile)) return setError({ text: "Enter a valid 10-digit mobile number." });
    setBusy(true);
    setError(null);
    try {
      const held = await holdSeats({ searchId, busId, boardingId: draft.boarding || undefined, droppingId: draft.dropping || undefined, passengers, mobile, expectedFare: priceSeats(seats).fare });
      setOrder(held);
      go(2);
      if (held.razorpay) await pay(held);
    } catch (e) {
      const status = (e as { status?: number }).status;
      if (status === 401) signIn();
      setError({ text: e instanceof Error ? e.message : "The seats could not be held.", stale: status === 409 || status === 410 });
    } finally {
      setBusy(false);
    }
  }

  function finish(o: BusOrder) {
    sessionStorage.removeItem(storeKey);
    router.push(`/trips?new=${o.requestId}`);
  }

  async function pay(o: BusOrder) {
    if (!user) return;
    setBusy(true);
    setPayNote("");
    setError(null);
    try {
      if (!o.razorpay) return finish(await confirmTestBooking(o.requestId));
      const outcome = await openRazorpay(o, { ...user, phone: mobile }, `Bus ${o.trip.fromCity} to ${o.trip.toCity}`, verifyBusPayment);
      if (outcome.kind === "paid") return finish(outcome.order);
      setPayNote(
        outcome.kind === "dismissed"
          ? "Payment not completed. No money was taken. Pay before the hold time is over to keep these seats."
          : "We are confirming your payment. Please check My trips in a minute before paying again.",
      );
    } catch (e) {
      setError({ text: e instanceof Error ? e.message : "The booking could not be completed.", stale: (e as { status?: number }).status === 409 });
    } finally {
      setBusy(false);
    }
  }

  const label = step === 0 ? (seats.length ? "Continue" : "Pick a seat") : busy ? "Please wait…" : step === 1 ? "Hold seats" : order?.testBooking ? "Confirm test booking" : `Pay ${inr(price.total)}`;
  const actionButton = (extra: string) =>
    step === 1 ? (
      <button type="submit" form="bus-people" disabled={busy} className={`btn-sun ${extra}`}>{label}</button>
    ) : (
      <button type="button" onClick={() => (step === 0 ? toPassengers() : order && void pay(order))} disabled={busy || !seats.length} className={`btn-sun ${extra}`}>{label}</button>
    );
  const problem = error ? (
    <div role="alert" className="rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">
      {error.text}
      {error.stale ? <button type="button" onClick={refresh} className="ml-2 underline underline-offset-2">Show seats again</button> : null}
    </div>
  ) : null;

  return (
    <div className="pb-32 lg:pb-12">
      <div className="border-b border-line bg-white">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-4 px-4 py-4">
          <div className="min-w-0">
            {step === 1 ? (
              <button type="button" onClick={() => go(0)} className="inline-flex items-center gap-1.5 text-sm font-semibold text-muted hover:text-brand"><Icon name="arrow" size={15} className="rotate-180" /> Change seats</button>
            ) : (
              <Link href={back} className="inline-flex items-center gap-1.5 text-sm font-semibold text-muted hover:text-brand"><Icon name="arrow" size={15} className="rotate-180" /> All buses</Link>
            )}
            <h1 className="mt-1 text-2xl font-extrabold">{map.from.name} to {map.to.name}</h1>
            <p className="text-sm text-muted">{niceDay(map.date)}</p>
          </div>
          <ol className="flex items-center gap-2 text-xs font-semibold sm:text-sm">
            {steps.map((name, i) => (
              <li key={name} aria-current={i === step ? "step" : undefined} className="flex items-center gap-2">
                <span className={`grid h-6 w-6 shrink-0 place-items-center rounded-full text-[11px] font-bold ${i < step ? "bg-emerald-600 text-white" : i === step ? "bg-brand text-white ring-4 ring-brand/15" : "bg-soft text-muted"}`}>{i < step ? <Icon name="check" size={12} strokeWidth={3} /> : i + 1}</span>
                <span className={i <= step ? "text-ink" : "text-muted"}>{name}</span>
                {i < 2 ? <span aria-hidden className={`h-px w-5 sm:w-10 ${i < step ? "bg-emerald-400" : "bg-line"}`} /> : null}
              </li>
            ))}
          </ol>
        </div>
      </div>

      <div className="mx-auto grid max-w-6xl gap-6 px-4 pt-6 lg:grid-cols-[minmax(0,1fr)_360px]">
        <div className="min-w-0 space-y-5">
          <BusTestNotice environment={map.environment} />
          {step === 0 ? (
            <>
              <Panel title="Pick your seats" aside={<SeatLegend />}>
                <SeatMap seats={map.seats} selected={draft.seats} onToggle={toggle} />
              </Panel>
              <div className="grid gap-5 md:grid-cols-2">
                <StopList title="Boarding point" stops={bus.boarding} value={draft.boarding} onChange={(id) => { setError(null); setDraft((d) => ({ ...d, boarding: id })); }} />
                <StopList title="Dropping point" stops={bus.dropping} value={draft.dropping} onChange={(id) => { setError(null); setDraft((d) => ({ ...d, dropping: id })); }} />
              </div>
              {bus.policy ? <CancelPolicy text={bus.policy} /> : null}
            </>
          ) : step === 1 ? (
            <form id="bus-people" onSubmit={(e) => void hold(e)} noValidate className="space-y-5">
              <Panel title="Passengers" hint="Enter names as on the government ID they will carry.">
                <div className="-mx-5 -mb-5 divide-y divide-line border-t border-line">
                  {seats.map((seat, i) => <PersonFields key={seat.number} seat={seat} person={person(seat, i)} need={map.need} lead={i === 0} onChange={(change) => { setError(null); setPerson(seat, i, change); }} />)}
                </div>
              </Panel>
              <Panel title="Contact" hint="The operator can call this number on the day of travel.">
                <div className="grid gap-4 sm:grid-cols-2">
                  <label className="label">Mobile number
                    <span className="relative block">
                      <span className="pointer-events-none absolute left-3.5 top-1/2 mt-[3px] -translate-y-1/2 text-sm font-semibold text-muted">+91</span>
                      <input value={mobile} onChange={(e) => setDraft((d) => ({ ...d, mobile: e.target.value.replace(/\D/g, "").slice(0, 10) }))} inputMode="numeric" autoComplete="tel-national" className="field pl-12" />
                    </span>
                  </label>
                  <label className="label">Email<input value={user?.email ?? ""} disabled className="field bg-soft text-muted" /></label>
                </div>
              </Panel>
            </form>
          ) : order ? (
            <Panel title="Your seats are on hold" aside={order.holdUntil ? <HoldTimer until={order.holdUntil} /> : null}>
              <p className="text-sm text-muted">{order.testBooking ? "This is a test booking. Confirm it to see the ticket. No money is taken." : "Pay now to confirm them. You pay securely through Razorpay with UPI, card, net banking or wallet."}</p>
              <ul className="mt-5 divide-y divide-line border-y border-line">
                {order.passengers.map((p) => (
                  <li key={p.seat} className="flex items-center justify-between gap-3 py-3 text-sm">
                    <span className="min-w-0 truncate"><b>{p.title} {p.name}</b>, {p.age}</span>
                    <span className="shrink-0 font-semibold">Seat {p.seat}</span>
                  </li>
                ))}
              </ul>
              {payNote ? <p role="status" className="mt-4 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">{payNote}</p> : null}
            </Panel>
          ) : null}
          <div className="hidden lg:block">{problem}</div>
        </div>

        <aside className="h-fit lg:sticky lg:top-24">
          <section className="rounded-2xl border border-line bg-white p-5">
            <h2 className="text-base font-extrabold">{bus.operator}</h2>
            <p className="text-xs text-muted">{bus.type}</p>
            <div className="mt-4 pb-3"><BusTimes depart={bus.depart} arrive={bus.arrive} minutes={bus.durationMinutes} /></div>
            <dl className="mt-3 space-y-2 border-t border-line pt-4 text-sm">
              {boarding ? <Pair k="Board" v={`${boarding.name}, ${boarding.time}`} /> : null}
              {dropping ? <Pair k="Drop" v={`${dropping.name}, ${dropping.time}`} /> : null}
              <Pair k={seats.length > 1 ? "Seats" : "Seat"} v={draft.seats.join(", ") || "None yet"} />
            </dl>
            {seats.length ? (
              <dl className="mt-4 space-y-2 border-t border-line pt-4 text-sm">
                <Pair k="Bus fare" v={inr(price.fare)} />
                <Pair k="Convenience fee" v={inr(price.fee)} />
                <Pair k="GST" v={inr(price.gst)} />
                <div className="flex items-end justify-between gap-3 border-t border-dashed border-line pt-3"><dt className="font-bold">Total</dt><dd className="font-display text-2xl font-extrabold">{inr(price.total)}</dd></div>
              </dl>
            ) : null}
            {actionButton("mt-5 hidden w-full py-3.5 text-base lg:flex")}
          </section>
        </aside>
      </div>

      <div className="fixed inset-x-0 bottom-0 z-40 border-t border-line bg-white/95 px-4 py-3 backdrop-blur lg:hidden">
        {problem ? <div className="mb-3">{problem}</div> : null}
        <div className="flex items-center justify-between gap-3">
          <div className="min-w-0">
            <p className="truncate text-xs font-semibold text-muted">{seats.length ? `Seat${seats.length > 1 ? "s" : ""} ${draft.seats.join(", ")}` : "No seat picked"}</p>
            <p className="font-display text-xl font-extrabold">{inr(price.total)}</p>
          </div>
          {actionButton("shrink-0 px-5 py-3")}
        </div>
      </div>
    </div>
  );
}

function PersonFields({ seat, person: p, need, lead, onChange }: { seat: Seat; person: Person; need: SeatMapData["need"]; lead: boolean; onChange: (change: Partial<Person>) => void }) {
  return (
    <div role="group" aria-label={`Passenger for seat ${seat.number}`} className="px-5 py-5">
      <p className="mb-3 text-sm font-bold">Seat {seat.number}{seat.ladies ? <span className="ml-2 rounded-full bg-pink-50 px-2 py-0.5 text-[11px] text-pink-800">For women</span> : null}</p>
      <div className="grid grid-cols-[minmax(0,1fr)_84px] gap-3 sm:grid-cols-[minmax(0,1fr)_84px_190px]">
        <label className="label">Full name<input value={p.name} onChange={(e) => onChange({ name: e.target.value })} autoComplete={lead ? "name" : "off"} maxLength={60} className="field" /></label>
        <label className="label">Age<input value={p.age} onChange={(e) => onChange({ age: e.target.value.replace(/\D/g, "").slice(0, 3) })} inputMode="numeric" className="field" /></label>
        <div role="group" aria-label="Gender" className="col-span-2 sm:col-span-1">
          <span className="label">Gender</span>
          <div className="mt-1.5 grid grid-cols-2 gap-1 rounded-xl bg-soft p-1">
            {(["male", "female"] as const).map((g) => (
              <button key={g} type="button" aria-pressed={p.gender === g} disabled={g === "male" && seat.ladies} onClick={() => onChange({ gender: g })} className={`rounded-lg py-2.5 text-sm font-semibold capitalize transition disabled:opacity-40 ${p.gender === g ? "bg-white text-brand shadow-sm" : "text-muted hover:text-ink"}`}>{g}</button>
            ))}
          </div>
        </div>
        {need.dob ? <label className="label col-span-2 sm:col-span-1">Date of birth<input type="date" max={localDay(0)} value={p.dob} onChange={(e) => onChange({ dob: e.target.value })} className="field" /></label> : null}
        {need.idProof ? (
          <div className="col-span-full grid grid-cols-2 gap-3">
            <label className="label">ID type
              <select value={p.idType} onChange={(e) => onChange({ idType: e.target.value })} className="field">
                <option value="4">Aadhaar</option>
                <option value="1">PAN</option>
                <option value="3">Voter ID</option>
                <option value="2">Passport</option>
              </select>
            </label>
            <label className="label">ID number<input value={p.idNumber} onChange={(e) => onChange({ idNumber: e.target.value.replace(/[^A-Za-z0-9]/g, "").toUpperCase().slice(0, 20) })} autoComplete="off" className="field" /></label>
          </div>
        ) : null}
      </div>
    </div>
  );
}

function Panel({ title, hint, aside, children }: { title: string; hint?: string; aside?: ReactNode; children: ReactNode }) {
  return (
    <section className="rounded-2xl border border-line bg-white p-5">
      <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-lg font-extrabold">{title}</h2>
          {hint ? <p className="text-sm text-muted">{hint}</p> : null}
        </div>
        {aside}
      </div>
      {children}
    </section>
  );
}

function StopList({ title, stops, value, onChange }: { title: string; stops: Stop[]; value: string; onChange: (id: string) => void }) {
  if (!stops.length) return null;
  return (
    <div role="radiogroup" aria-label={title} className="min-w-0 rounded-2xl border border-line bg-white p-2">
      <h2 className="px-3 pb-2 pt-3 text-lg font-extrabold">{title}</h2>
      <div className="max-h-[320px] overflow-y-auto">
        {stops.map((s) => (
          <label key={s.id} className={`flex cursor-pointer items-start gap-3 rounded-xl px-3 py-3 transition ${value === s.id ? "bg-[#eaf0ff]" : "hover:bg-soft"}`}>
            <input type="radio" name={title} checked={value === s.id} onChange={() => onChange(s.id)} className="mt-1 h-4 w-4 shrink-0 accent-brand" />
            <span className="min-w-0 flex-1">
              <span className="block text-sm font-bold">{s.name}</span>
              <span className="block text-xs text-muted">{[s.address === s.name ? "" : s.address, s.landmark].filter(Boolean).join(", ")}</span>
            </span>
            <span className="shrink-0 text-sm font-bold">{s.time}</span>
          </label>
        ))}
      </div>
    </div>
  );
}

function CancelPolicy({ text }: { text: string }) {
  const rows = text.split(";").map((r) => r.trim()).filter(Boolean);
  return (
    <details className="group rounded-2xl border border-line bg-white px-5 py-4">
      <summary className="flex cursor-pointer list-none items-center justify-between gap-3 font-display font-extrabold [&::-webkit-details-marker]:hidden">Cancellation charges<Icon name="arrow" size={16} className="rotate-90 text-brand transition group-open:-rotate-90" /></summary>
      <ul className="mt-3 space-y-1.5 text-sm text-muted">{rows.map((r) => <li key={r}>{r.replace(/\s+-\s+(\d+%)$/, ": $1 of the fare")}</li>)}</ul>
    </details>
  );
}

function HoldTimer({ until }: { until: string }) {
  const [left, setLeft] = useState<number | null>(null);
  useEffect(() => {
    const id = setInterval(() => setLeft(Math.max(0, Math.round((Date.parse(until) - Date.now()) / 1000))), 1000);
    return () => clearInterval(id);
  }, [until]);
  if (left === null) return null;
  return <span className={`rounded-full px-3 py-1 text-sm font-bold tabular-nums ${left < 60 ? "bg-red-50 text-red-700" : "bg-amber-50 text-amber-900"}`}>{left ? `Held for ${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}` : "Hold time is over"}</span>;
}

function Pair({ k, v }: { k: string; v: string }) {
  return (
    <div className="flex justify-between gap-4">
      <dt className="shrink-0 text-muted">{k}</dt>
      <dd className="min-w-0 text-right font-semibold">{v}</dd>
    </div>
  );
}
