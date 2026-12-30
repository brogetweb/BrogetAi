"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState, type FormEvent } from "react";
import { openAuth } from "@/components/auth-drawer";
import { BusPhoto, BusTestNotice, BusTimes } from "@/components/bus-bits";
import { CheckoutTop, ContactFields, Step, StepFooter, Steps, SummaryRow, TotalRow, changeStyle } from "@/components/checkout";
import { useTraveller } from "@/components/chrome";
import { Icon } from "@/components/icons";
import { MobileBar } from "@/components/mobile-bar";
import { SeatLegend, SeatMap } from "@/components/seat-map";
import { digitsPhone, inr, localDay } from "@/lib/api";
import { MAX_SEATS, busQuery, confirmTestBooking, getSeatMap, holdSeats, niceDay, priceSeats, readBusQuery, verifyBusPayment, type BusOrder, type Passenger, type Seat, type SeatMap as SeatMapData, type Stop } from "@/lib/bus";
import { openRazorpay } from "@/lib/razorpay";

type Person = { name: string; age: string; gender: "" | "male" | "female"; dob: string; idType: string; idNumber: string };
type Draft = { seats: string[]; boarding: string; dropping: string; people: Record<string, Person>; mobile: string; atPassengers?: boolean };

const blank: Person = { name: "", age: "", gender: "", dob: "", idType: "4", idNumber: "" };
/** 0 seats, 1 boarding and drop, 2 passengers, 3 payment */
type StepId = 0 | 1 | 2 | 3;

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
        <div className="h-8 w-64 skeleton rounded-lg" />
        <div className="mt-6 grid gap-5 lg:grid-cols-[minmax(0,1fr)_320px]">
          <div className="h-[460px] skeleton rounded-2xl" />
          <div className="hidden h-72 skeleton rounded-2xl lg:block" />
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
  const { user, ready } = useTraveller();
  const { bus } = map;
  const storeKey = draftKey(searchId, busId);
  const [draft, setDraft] = useState<Draft>(
    () => readDraft(storeKey, map) ?? { seats: [], boarding: bus.boarding.length === 1 ? bus.boarding[0].id : "", dropping: bus.dropping.length === 1 ? bus.dropping[0].id : "", people: {}, mobile: "" },
  );
  const hasStops = bus.boarding.length > 0 || bus.dropping.length > 0;
  const stopsChosen = (d: Draft) => (!bus.boarding.length || bus.boarding.some((s) => s.id === d.boarding)) && (!bus.dropping.length || bus.dropping.some((s) => s.id === d.dropping));
  // Coming back after log in continues at the passengers instead of starting over.
  const [step, setStep] = useState<StepId>(() => (draft.seats.length && draft.atPassengers && stopsChosen(draft) ? 2 : 0));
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

  function go(next: StepId) {
    setError(null);
    setStep(next);
    setDraft((d) => ({ ...d, atPassengers: next === 2 }));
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
    go(2);
    if (!user) signIn();
  }

  function next() {
    if (step === 0) return hasStops ? go(1) : toPassengers();
    if (step === 1) return toPassengers();
    if (step === 2) return signIn();
    if (order) void pay(order);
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
      go(3);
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

  const askLogin = step === 2 && ready && !user;
  const label = busy
    ? "Please wait…"
    : step === 0
      ? seats.length ? "Continue" : "Pick a seat"
      : step === 1
        ? "Continue"
        : step === 2
          ? askLogin ? "Log in to continue" : "Hold seats"
          : order?.testBooking ? "Confirm test booking" : `Pay ${inr(price.total)}`;
  const actionButton = (extra: string) =>
    step === 2 && !askLogin ? (
      <button type="submit" form="bus-people" disabled={busy || !user} className={`btn-sun ${extra}`}>{label}</button>
    ) : (
      <button type="button" onClick={next} disabled={busy || !seats.length} className={`btn-sun ${extra}`}>{label}</button>
    );
  const problem = error ? (
    <div role="alert" className="rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">
      {error.text}
      {error.stale ? <button type="button" onClick={refresh} className="ml-2 underline underline-offset-2">Show seats again</button> : null}
    </div>
  ) : null;
  const footer = (
    <>
      {problem ? <div className="hidden px-5 pb-4 lg:block">{problem}</div> : null}
      <StepFooter note={seats.length ? <><b className="text-ink">{seatWord(draft.seats)}</b> · {inr(price.total)}</> : "Tap a free seat to select it"}>{actionButton("shrink-0 px-8 py-3")}</StepFooter>
    </>
  );
  const stateOf = (id: StepId) => (id < step ? "done" : id === step ? "open" : "next");
  // Once the seats are on hold the details can no longer be edited.
  const change = (id: StepId, what: string) => (order ? null : <button type="button" onClick={() => go(id)} aria-label={`Change ${what}`} className={changeStyle}>Change</button>);
  const shift = hasStops ? 0 : 1;

  return (
    <div className="pb-32 lg:pb-12">
      <CheckoutTop back={back} backLabel="All buses" title={`${map.from.name} to ${map.to.name}`} detail={`${niceDay(map.date)} · ${bus.depart} · ${bus.operator}`} steps={hasStops ? ["Seats", "Boarding", "Passengers", "Payment"] : ["Seats", "Passengers", "Payment"]} current={hasStops ? step : Math.max(0, step - 1)} />

      <div className="mx-auto grid max-w-6xl gap-5 px-4 pt-5 lg:grid-cols-[minmax(0,1fr)_320px]">
        <div className="min-w-0 space-y-4">
          <BusTestNotice environment={map.environment} />
          <Steps>
            <Step number={1} title="Select seats" state={stateOf(0)} summary={seatWord(draft.seats)} change={change(0, "seats")} aside={<SeatLegend />}>
              <div className="px-4 pb-5 sm:px-5"><SeatMap seats={map.seats} selected={draft.seats} onToggle={toggle} /></div>
              {footer}
            </Step>
            {hasStops ? (
              <Step number={2} title="Boarding and drop" hint="Where you get on and where you get off." state={stateOf(1)} summary={[boarding, dropping].filter((s): s is Stop => Boolean(s)).map((s) => `${s.name}, ${s.time}`).join("  to  ")} change={change(1, "boarding and drop")}>
                <div className="grid border-t border-line max-md:divide-y md:grid-cols-2 md:divide-x divide-line">
                  <StopList title="Boarding point" stops={bus.boarding} value={draft.boarding} onChange={(id) => { setError(null); setDraft((d) => ({ ...d, boarding: id })); }} />
                  <StopList title="Dropping point" stops={bus.dropping} value={draft.dropping} onChange={(id) => { setError(null); setDraft((d) => ({ ...d, dropping: id })); }} />
                </div>
                {footer}
              </Step>
            ) : null}
            <Step number={3 - shift} title="Passengers" hint={askLogin ? undefined : "Names as on the government ID they will carry."} state={stateOf(2)} summary={(order?.passengers ?? []).map((p) => p.name).join(", ")}>
              {askLogin ? (
                <p className="px-4 pb-5 text-sm text-muted sm:px-5">Log in or create a profile to add passengers. Your seats and stops stay selected.</p>
              ) : (
                <form id="bus-people" onSubmit={(e) => void hold(e)} noValidate className="divide-y divide-line border-t border-line">
                  {seats.map((seat, i) => <PersonFields key={seat.number} seat={seat} person={person(seat, i)} need={map.need} lead={i === 0} onChange={(c) => { setError(null); setPerson(seat, i, c); }} />)}
                  <div className="px-4 py-4 sm:px-5">
                    <p className="mb-3 text-sm font-bold">Contact <span className="font-normal text-muted">for the ticket and the day of travel</span></p>
                    <ContactFields phone={mobile} email={user?.email ?? ""} onPhone={(value) => setDraft((d) => ({ ...d, mobile: value }))} />
                  </div>
                </form>
              )}
              {footer}
            </Step>
            <Step number={4 - shift} title={step === 3 ? "Your seats are on hold" : "Payment"} state={stateOf(3)} aside={order?.holdUntil ? <HoldTimer until={order.holdUntil} /> : null}>
              {order ? (
                <div className="px-4 pb-5 sm:px-5">
                  <p className="text-sm text-muted">{order.testBooking ? "This is a test booking. Confirm it to see the ticket. No money is taken." : "Pay now to confirm them. You pay securely through Razorpay with UPI, card, net banking or wallet."}</p>
                  <ul className="mt-4 divide-y divide-line rounded-xl border border-line px-4">
                    {order.passengers.map((p) => (
                      <li key={p.seat} className="flex items-center justify-between gap-3 py-2.5 text-sm">
                        <span className="min-w-0 truncate"><b>{p.title} {p.name}</b>, {p.age}</span>
                        <span className="shrink-0 font-semibold">Seat {p.seat}</span>
                      </li>
                    ))}
                  </ul>
                  {payNote ? <p role="status" className="mt-4 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">{payNote}</p> : null}
                </div>
              ) : null}
              {footer}
            </Step>
          </Steps>
        </div>

        <aside className="h-fit overflow-hidden rounded-2xl border border-line bg-white lg:sticky lg:top-24">
          <div className="p-4">
            <div className="flex items-center gap-3">
              <BusPhoto bus={bus} sizes="64px" className="h-12 w-16 shrink-0 rounded-lg" />
              <div className="min-w-0">
                <h2 className="text-[15px] font-extrabold leading-tight">{bus.operator}</h2>
                <p className="mt-0.5 text-xs text-muted">{bus.type}</p>
              </div>
            </div>
            <div className="mt-4 pb-3"><BusTimes depart={bus.depart} arrive={bus.arrive} minutes={bus.durationMinutes} /></div>
            <dl className="mt-2 space-y-2 border-t border-line pt-3 text-[13px]">
              {boarding ? <SummaryRow k="Board" v={`${boarding.name}, ${boarding.time}`} /> : null}
              {dropping ? <SummaryRow k="Drop" v={`${dropping.name}, ${dropping.time}`} /> : null}
              <SummaryRow k={seats.length > 1 ? "Seats" : "Seat"} v={draft.seats.join(", ") || "None yet"} />
            </dl>
            {seats.length ? (
              <dl className="mt-3 space-y-2 border-t border-line pt-3 text-[13px]">
                <SummaryRow k="Bus fare" v={inr(price.fare)} />
                <SummaryRow k="Convenience fee" v={inr(price.fee)} />
                <SummaryRow k="GST" v={inr(price.gst)} />
                <TotalRow v={inr(price.total)} />
              </dl>
            ) : null}
          </div>
          {bus.policy ? <CancelPolicy text={bus.policy} /> : null}
        </aside>
      </div>

      <MobileBar>
        {problem ? <div className="mb-3">{problem}</div> : null}
        <div className="flex items-center justify-between gap-3">
          <div className="min-w-0">
            <p className="truncate text-xs font-semibold text-muted">{seatWord(draft.seats) || "No seat picked"}</p>
            <p className="truncate font-display text-xl font-extrabold">{inr(price.total)}</p>
          </div>
          {actionButton("shrink-0 px-5 py-3")}
        </div>
      </MobileBar>
    </div>
  );
}

const seatWord = (list: string[]) => (list.length ? `Seat${list.length > 1 ? "s" : ""} ${list.join(", ")}` : "");

function PersonFields({ seat, person: p, need, lead, onChange }: { seat: Seat; person: Person; need: SeatMapData["need"]; lead: boolean; onChange: (change: Partial<Person>) => void }) {
  return (
    <div role="group" aria-label={`Passenger for seat ${seat.number}`} className="px-4 py-4 sm:px-5">
      <p className="mb-2.5 text-sm font-bold">Seat {seat.number}{seat.ladies ? <span className="ml-2 rounded-full bg-pink-50 px-2 py-0.5 text-[11px] text-pink-800">For women</span> : null}</p>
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

function StopList({ title, stops, value, onChange }: { title: string; stops: Stop[]; value: string; onChange: (id: string) => void }) {
  if (!stops.length) return null;
  return (
    <div role="radiogroup" aria-label={title} className="min-w-0 p-2">
      <h3 className="px-3 pb-1.5 pt-2 text-sm font-bold">{title}</h3>
      <div className="max-h-[264px] overflow-y-auto">
        {stops.map((s) => (
          <label key={s.id} className={`flex cursor-pointer items-start gap-3 rounded-xl px-3 py-2.5 transition ${value === s.id ? "bg-[#eaf0ff]" : "hover:bg-soft"}`}>
            <input type="radio" name={title} checked={value === s.id} onChange={() => onChange(s.id)} className="mt-1 h-4 w-4 shrink-0 accent-brand" />
            <span className="min-w-0 flex-1">
              <span className="block text-sm font-bold">{s.name}</span>
              <span className="block text-xs text-muted">{[s.address === s.name ? "" : s.address, s.landmark].filter((t) => t && !/^n\/?a$/i.test(t.trim())).join(", ")}</span>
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
    <details className="group border-t border-line bg-soft/60 px-4 py-3">
      <summary className="flex cursor-pointer list-none items-center justify-between gap-3 text-[13px] font-bold [&::-webkit-details-marker]:hidden">Cancellation charges<Icon name="arrow" size={16} className="rotate-90 text-brand transition group-open:-rotate-90" /></summary>
      <ul className="mt-2.5 space-y-1.5 text-[13px] text-muted">{rows.map((r) => <li key={r}>{r.replace(/\s+-\s+(\d+%)$/, ": $1 of the fare")}</li>)}</ul>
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
