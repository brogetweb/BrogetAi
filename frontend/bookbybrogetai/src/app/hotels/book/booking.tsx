"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState, type FormEvent } from "react";
import { openAuth } from "@/components/auth-drawer";
import { CheckoutTop, ContactFields, Step, StepFooter, Steps, SummaryRow, TotalRow, TrustRow } from "@/components/checkout";
import { useTraveller } from "@/components/chrome";
import { HotelPhoto, HotelTestNotice, Stars, tidyAddress, useHotel } from "@/components/hotel-bits";
import { Icon } from "@/components/icons";
import { MobileBar } from "@/components/mobile-bar";
import { digitsPhone, inr, localDay } from "@/lib/api";
import { confirmTestHotel, guestsLabel, holdRoom, niceTime, priceStay, roomsOf, shortDay, stayFromParams, stayQuery, verifyHotelPayment, type Guest, type HotelDetail, type HotelOrder, type Plan, type StaySearch } from "@/lib/hotels";
import { openRazorpay } from "@/lib/razorpay";

/** `leadTyped` stays false until the first guest is edited, so the profile name can fill it in. */
type Draft = { rooms: Guest[][]; leadTyped?: boolean; mobile: string; address: string; pinCode: string; pan: string; requests: string };
const NAME = /^[A-Za-z][A-Za-z .']{0,39}$/;
/** One tap requests, the way the big travel sites offer them. The hotel decides on arrival. */
const QUICK_REQUESTS = ["Early check-in", "Late check-out", "High floor", "Quiet room", "Non-smoking room", "Twin beds"];
const hotelTrust: Parameters<typeof TrustRow>[0]["items"] = [["shield", "Secured by Razorpay"], ["tag", "Hotel taxes included"], ["suitcase", "Voucher in My trips"]];

export function HotelBooking() {
  const params = useSearchParams();
  const stay = useMemo(() => stayFromParams(params, localDay(0)), [params]);
  const hotelId = params.get("hotel") ?? "";
  const planId = params.get("plan") ?? "";
  const [attempt, setAttempt] = useState(0);
  const loaded = useHotel(params.get("search") ?? "", hotelId, stay, attempt);
  const back = hotelId ? `/hotels/${encodeURIComponent(hotelId)}?${loaded?.searchId ? `search=${encodeURIComponent(loaded.searchId)}&` : ""}${stayQuery(stay)}#rooms` : "/hotels";

  if (!hotelId || !planId) return <Stopped title="No room selected" text="Pick a hotel and a room first." back="/hotels" />;
  if (!loaded) {
    return (
      <div role="status" aria-label="Loading room" className="mx-auto max-w-6xl px-4 py-8">
        <div className="h-8 w-64 skeleton rounded-lg" />
        <div className="mt-6 grid gap-5 lg:grid-cols-[minmax(0,1fr)_340px]">
          <div className="h-[420px] skeleton rounded-2xl" />
          <div className="hidden h-72 skeleton rounded-2xl lg:block" />
        </div>
      </div>
    );
  }
  const plan = loaded.view?.hotel.plans.find((p) => p.id === planId);
  if (!loaded.view || !loaded.searchId || !plan) {
    return <Stopped title={loaded.gone || (loaded.view && !plan) ? "Room not available" : "Room could not be loaded"} text={loaded.error ?? "This room is not available any more. Please pick another room."} back={back} retry={loaded.gone || loaded.view ? undefined : () => setAttempt((n) => n + 1)} />;
  }
  return <Booking key={`${loaded.searchId}|${plan.id}`} hotel={loaded.view.hotel} plan={plan} environment={loaded.view.environment} stay={stay} searchId={loaded.searchId} back={back} refresh={() => setAttempt((n) => n + 1)} />;
}

function Stopped({ title, text, back, retry }: { title: string; text: string; back: string; retry?: () => void }) {
  return (
    <div className="mx-auto max-w-lg px-4 py-20 text-center">
      <Icon name="hotel" size={36} className="mx-auto text-brand" />
      <h1 className="mt-4 text-2xl font-extrabold">{title}</h1>
      <p className="mt-2 text-muted">{text}</p>
      <div className="mt-6 flex justify-center gap-3">
        {retry ? <button type="button" onClick={retry} className="btn-primary">Try again</button> : null}
        <Link href={back} className={retry ? "btn-ghost" : "btn-primary"}>See rooms</Link>
      </div>
    </div>
  );
}

/** Keeps the typed guest names while the visitor signs in. */
const draftKey = (searchId: string, hotelId: string, planId: string) => `bb:hotel:${searchId}:${hotelId}:${planId}`;

function readDraft(key: string, stay: StaySearch): Draft | null {
  try {
    const d = JSON.parse(sessionStorage.getItem(key) || "null") as Draft | null;
    const shape = roomsOf(stay);
    if (!d || d.rooms.length !== shape.length || d.rooms.some((r, i) => r.length !== shape[i].adults)) return null;
    return d;
  } catch {
    return null;
  }
}

function Booking({ hotel, plan, environment, stay, searchId, back, refresh }: { hotel: HotelDetail; plan: Plan; environment: "uat" | "production"; stay: StaySearch; searchId: string; back: string; refresh: () => void }) {
  const router = useRouter();
  const { user, ready } = useTraveller();
  const storeKey = draftKey(searchId, hotel.id, plan.id);
  const [draft, setDraft] = useState<Draft>(
    () => readDraft(storeKey, stay) ?? { rooms: roomsOf(stay).map((r) => Array.from({ length: r.adults }, () => ({ title: "Mr" as const, firstName: "", lastName: "" }))), mobile: "", address: "", pinCode: "", pan: "", requests: "" },
  );
  const [order, setOrder] = useState<HotelOrder | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<{ text: string; stale?: boolean } | null>(null);
  const [payNote, setPayNote] = useState("");

  useEffect(() => {
    try {
      sessionStorage.setItem(storeKey, JSON.stringify(draft));
    } catch {
      // Private mode: the form still works, it just is not kept.
    }
  }, [draft, storeKey]);

  // The first guest comes from the profile until it is edited, so most people only type the others.
  const profileLead = useMemo<Guest | null>(() => {
    const parts = (user?.name ?? "").trim().split(/\s+/).filter(Boolean);
    return parts.length ? { title: user?.gender === "Female" ? "Ms" : "Mr", firstName: parts[0], lastName: parts.slice(1).join(" ") } : null;
  }, [user]);
  const guestAt = (room: number, i: number): Guest => (room === 0 && i === 0 && !draft.leadTyped && profileLead ? profileLead : draft.rooms[room][i]);

  const nights = stay.checkOut > stay.checkIn ? Math.round((Date.parse(stay.checkOut) - Date.parse(stay.checkIn)) / 86_400_000) : 1;
  const price = order ? { fare: order.netFare, fee: order.markup, gst: order.gst, total: order.total } : priceStay(plan.total);
  const mobile = draft.mobile || digitsPhone(user?.phone ?? "");
  const signIn = () => openAuth("login", `${window.location.pathname}${window.location.search}`);
  const step = order ? 1 : 0;
  const askLogin = ready && !user;

  // Requests travel as one line, "Early check-in; High floor; arriving late", so the server field stays the same.
  const parts = draft.requests.split(";").map((x) => x.trim()).filter(Boolean);
  const picked = parts.filter((x) => QUICK_REQUESTS.includes(x));
  const note = parts.filter((x) => !QUICK_REQUESTS.includes(x)).join("; ");
  const writeRequests = (list: string[], text: string) => setDraft((d) => ({ ...d, requests: [...list, text.replace(/;/g, ",")].filter((x) => x.trim()).join("; ").slice(0, 300) }));
  const toggleRequest = (r: string) => writeRequests(picked.includes(r) ? picked.filter((x) => x !== r) : QUICK_REQUESTS.filter((x) => x === r || picked.includes(x)), note);
  const setNote = (text: string) => writeRequests(picked, text);

  const setGuest = (room: number, i: number, change: Partial<Guest>) => {
    setError(null);
    const current = guestAt(room, i);
    const lead = room === 0 && i === 0;
    setDraft((d) => ({ ...d, leadTyped: d.leadTyped || lead, rooms: d.rooms.map((r, ri) => (ri !== room ? r : r.map((g, gi) => (gi === i ? { ...current, ...change } : g)))) }));
  };

  async function hold(event: FormEvent) {
    event.preventDefault();
    if (!user) return signIn();
    const rooms = draft.rooms.map((r, ri) => ({ adults: r.map((_, gi) => guestAt(ri, gi)).map((g) => ({ title: g.title, firstName: g.firstName.trim().replace(/\s+/g, " "), lastName: g.lastName.trim().replace(/\s+/g, " ") })) }));
    for (const [ri, r] of rooms.entries()) {
      for (const [gi, g] of r.adults.entries()) {
        const who = `Room ${ri + 1}, guest ${gi + 1}`;
        if (!NAME.test(g.firstName)) return setError({ text: `${who}: enter the first name in English letters.` });
        if (!NAME.test(g.lastName)) return setError({ text: `${who}: enter the last name in English letters. Use a dot if there is none.` });
      }
    }
    if (!/^[6-9]\d{9}$/.test(mobile)) return setError({ text: "Enter a valid 10-digit mobile number." });
    if (draft.address.trim().length < 3) return setError({ text: "Enter your address." });
    if (!/^[1-9]\d{5}$/.test(draft.pinCode)) return setError({ text: "Enter a valid 6-digit PIN code." });
    if (draft.pan && !/^[A-Z]{5}\d{4}[A-Z]$/.test(draft.pan)) return setError({ text: "Enter a valid PAN, or leave it empty." });
    setBusy(true);
    setError(null);
    try {
      const held = await holdRoom({
        searchId,
        hotelId: hotel.id,
        planId: plan.id,
        rooms,
        mobile,
        address: draft.address.trim(),
        pinCode: draft.pinCode,
        ...(draft.pan ? { pan: draft.pan } : {}),
        ...(draft.requests.trim() ? { requests: draft.requests.trim() } : {}),
        expectedFare: plan.total,
      });
      setOrder(held);
      window.scrollTo({ top: 0 });
      if (held.razorpay) await pay(held);
    } catch (e) {
      const status = (e as { status?: number }).status;
      if (status === 401) signIn();
      setError({ text: e instanceof Error ? e.message : "The room could not be held.", stale: status === 409 || status === 410 });
    } finally {
      setBusy(false);
    }
  }

  function finish(o: HotelOrder) {
    sessionStorage.removeItem(storeKey);
    router.push(`/trips?new=${o.requestId}`);
  }

  async function pay(o: HotelOrder) {
    if (!user) return;
    setBusy(true);
    setPayNote("");
    setError(null);
    try {
      if (!o.razorpay) return finish(await confirmTestHotel(o.requestId));
      const outcome = await openRazorpay(o, { ...user, phone: mobile }, `Hotel ${hotel.name}`.slice(0, 250), verifyHotelPayment);
      if (outcome.kind === "paid") return finish(outcome.order);
      setPayNote(
        outcome.kind === "dismissed"
          ? "Payment not completed. No money was taken. Pay before the hold time is over to keep this room."
          : "We are confirming your payment. Please check My trips in a minute before paying again.",
      );
    } catch (e) {
      setError({ text: e instanceof Error ? e.message : "The booking could not be completed.", stale: (e as { status?: number }).status === 409 });
    } finally {
      setBusy(false);
    }
  }

  const label = busy ? "Please wait…" : step === 0 ? (askLogin ? "Log in to continue" : "Continue to payment") : order?.testBooking ? "Confirm test booking" : `Pay ${inr(price.total)}`;
  const actionButton = (extra: string) =>
    step === 0 ? (
      askLogin ? (
        <button type="button" onClick={signIn} className={`btn-sun ${extra}`}>{label}</button>
      ) : (
        <button type="submit" form="hotel-guests" disabled={busy || !user} className={`btn-sun ${extra}`}>{label}</button>
      )
    ) : (
      <button type="button" onClick={() => order && void pay(order)} disabled={busy || !order?.holdUntil} className={`btn-sun ${extra}`}>{label}</button>
    );
  const problem = error ? (
    <div role="alert" className="rounded-xl bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">
      {error.text}
      {error.stale ? <button type="button" onClick={refresh} className="ml-2 underline underline-offset-2">Check the room again</button> : null}
    </div>
  ) : null;
  const footer = (
    <>
      {problem ? <div className="hidden px-5 pb-4 lg:block">{problem}</div> : null}
      <StepFooter note={<><b className="text-ink">{guestsLabel(stay)}</b> · {inr(price.total)}</>}>{actionButton("shrink-0 px-8 py-3")}</StepFooter>
    </>
  );
  const guestNames = (order?.guests ?? []).map((g) => `${g.title} ${g.firstName} ${g.lastName}`).join(", ");

  return (
    <div className="pb-32 lg:pb-12">
      <CheckoutTop back={back} backLabel="Change room" title={hotel.name} detail={`${shortDay(stay.checkIn)} to ${shortDay(stay.checkOut)} · ${guestsLabel(stay)}`} steps={["Guests", "Payment"]} current={step} />

      <div className="mx-auto grid max-w-6xl gap-5 px-4 pt-5 lg:grid-cols-[minmax(0,1fr)_340px]">
        <div className="min-w-0 space-y-4">
          <HotelTestNotice environment={environment} />
          <Steps>
            <Step number={1} title="Guests" hint={askLogin ? undefined : "Names as on the photo ID shown at check-in."} state={step === 0 ? "open" : "done"} summary={guestNames}>
              {askLogin ? (
                <p className="px-4 pb-5 text-sm text-muted sm:px-5">Log in or create a profile to add guests. Your room stays selected.</p>
              ) : (
                <form id="hotel-guests" onSubmit={(e) => void hold(e)} noValidate className="divide-y divide-line border-t border-line">
                  {draft.rooms.map((room, ri) => (
                    <div key={ri} role="group" aria-label={`Room ${ri + 1}`} className="px-4 py-4 sm:px-5">
                      <p className="mb-2.5 flex items-center gap-2 text-sm font-bold"><Icon name="bed" size={16} className="text-brand" />Room {ri + 1}{plan.rooms[ri] && plan.rooms.length > 1 ? <span className="font-normal text-muted">, {plan.rooms[ri]}</span> : null}</p>
                      <div className="space-y-3">
                        {room.map((_, gi) => guestAt(ri, gi)).map((g, gi) => (
                          <div key={gi}>
                          {room.length > 1 || ri === 0 ? <p className="mb-1.5 text-xs font-semibold text-muted">{ri === 0 && gi === 0 ? <span className="rounded-full bg-[#eaf0ff] px-2 py-0.5 font-bold text-brand">Lead guest</span> : `Guest ${gi + 1}`}</p> : null}
                          <div className="grid grid-cols-[86px_minmax(0,1fr)] gap-3 sm:grid-cols-[86px_minmax(0,1fr)_minmax(0,1fr)]">
                            <label className="label">Title
                              <select value={g.title} onChange={(e) => setGuest(ri, gi, { title: e.target.value as Guest["title"] })} className="field">
                                <option>Mr</option>
                                <option>Ms</option>
                                <option>Mrs</option>
                              </select>
                            </label>
                            <label className="label">First name<input value={g.firstName} onChange={(e) => setGuest(ri, gi, { firstName: e.target.value })} autoComplete={ri === 0 && gi === 0 ? "given-name" : "off"} maxLength={40} className="field" /></label>
                            <label className="label col-span-2 sm:col-span-1">Last name<input value={g.lastName} onChange={(e) => setGuest(ri, gi, { lastName: e.target.value })} autoComplete={ri === 0 && gi === 0 ? "family-name" : "off"} maxLength={40} className="field" /></label>
                          </div>
                          </div>
                        ))}
                      </div>
                    </div>
                  ))}
                  <div className="space-y-4 px-4 py-4 sm:px-5">
                    <p className="text-sm font-bold">Contact <span className="font-normal text-muted">for the booking voucher and the hotel</span></p>
                    <ContactFields phone={mobile} email={user?.email ?? ""} onPhone={(value) => setDraft((d) => ({ ...d, mobile: value }))} />
                    <div className="grid gap-3 sm:grid-cols-[minmax(0,1fr)_150px]">
                      <label className="label">Your address<input value={draft.address} onChange={(e) => setDraft((d) => ({ ...d, address: e.target.value.slice(0, 160) }))} autoComplete="street-address" className="field" /></label>
                      <label className="label">PIN code<input value={draft.pinCode} onChange={(e) => setDraft((d) => ({ ...d, pinCode: e.target.value.replace(/\D/g, "").slice(0, 6) }))} inputMode="numeric" autoComplete="postal-code" className="field" /></label>
                    </div>
                    <label className="label sm:max-w-[220px]">PAN <span className="font-normal text-muted">(optional, for GST invoice)</span><input value={draft.pan} onChange={(e) => setDraft((d) => ({ ...d, pan: e.target.value.replace(/[^A-Za-z0-9]/g, "").toUpperCase().slice(0, 10) }))} autoComplete="off" className="field" /></label>
                  </div>
                  <div className="space-y-3 px-4 py-4 sm:px-5">
                    <p className="text-sm font-bold">Special requests <span className="font-normal text-muted">(optional, subject to availability)</span></p>
                    <div className="flex flex-wrap gap-2">
                      {QUICK_REQUESTS.map((r) => {
                        const on = picked.includes(r);
                        return (
                          <button key={r} type="button" aria-pressed={on} onClick={() => toggleRequest(r)} className={`inline-flex items-center gap-1.5 rounded-full border px-3 py-1.5 text-[13px] font-semibold transition ${on ? "border-brand bg-[#eaf0ff] text-brand" : "border-line bg-white text-ink hover:border-brand/50"}`}>
                            {on ? <Icon name="check" size={13} strokeWidth={3} /> : null}{r}
                          </button>
                        );
                      })}
                    </div>
                    <label className="label">Anything else for the hotel<input value={note} onChange={(e) => setNote(e.target.value)} placeholder="For example, arriving late at night" className="field" /></label>
                  </div>
                </form>
              )}
              {step === 0 ? footer : null}
            </Step>
            <Step number={2} title={order ? "Your room is on hold" : "Payment"} state={step === 1 ? "open" : "next"} aside={order?.holdUntil ? <HoldTimer until={order.holdUntil} /> : null}>
              {order ? (
                <div className="px-4 pb-5 sm:px-5">
                  <p className="text-sm text-muted">{order.testBooking ? "This is a test booking. Confirm it to see the voucher. No money is taken." : "Pay now to confirm it. You pay securely through Razorpay with UPI, card, net banking or wallet."}</p>
                  {payNote ? <p role="status" className="mt-4 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">{payNote}</p> : null}
                </div>
              ) : null}
              {step === 1 ? footer : null}
            </Step>
          </Steps>
          <TrustRow items={hotelTrust} />
        </div>

        <aside className="h-fit overflow-hidden rounded-2xl border border-line bg-white lg:sticky lg:top-24">
          <div className="relative h-36 bg-soft">
            <HotelPhoto src={hotel.photo} seed={hotel.id} className="absolute inset-0" />
            <span className="absolute bottom-3 left-3 inline-flex items-center gap-1.5 rounded-full bg-white/95 px-2.5 py-1 text-xs font-bold text-ink shadow"><Icon name="calendar" size={13} className="text-brand" />{nights} night{nights > 1 ? "s" : ""}</span>
          </div>
          <div className="p-4">
            <Stars count={hotel.stars} />
            <h2 className="mt-1 text-[15px] font-extrabold leading-tight">{hotel.name}</h2>
            <p className="mt-0.5 line-clamp-2 text-xs text-muted">{tidyAddress(hotel.address || hotel.city)}</p>
            <dl className="mt-3 space-y-2 border-t border-line pt-3 text-[13px]">
              <SummaryRow k="Check-in" v={`${shortDay(stay.checkIn)}, ${niceTime(hotel.checkInTime || "14:00")}`} />
              <SummaryRow k="Check-out" v={`${shortDay(stay.checkOut)}, ${niceTime(hotel.checkOutTime || "11:00")}`} />
              <SummaryRow k="Room" v={plan.name} />
              <SummaryRow k="Meals" v={plan.breakfast ? "Breakfast included" : "Room only"} />
            </dl>
            <dl className="mt-3 space-y-2 border-t border-line pt-3 text-[13px]">
              <SummaryRow k={`Room, ${nights} night${nights > 1 ? "s" : ""}${stay.rooms > 1 ? `, ${stay.rooms} rooms` : ""}`} v={inr(price.fare)} />
              <SummaryRow k="Convenience fee" v={inr(price.fee)} />
              <SummaryRow k="GST on fee" v={inr(price.gst)} />
              <TotalRow v={inr(price.total)} />
            </dl>
            <p className="mt-3 text-xs text-muted">The room price includes the hotel&apos;s taxes.</p>
          </div>
          <div className="border-t border-line px-4 py-3">
            <p className="text-[13px] font-bold">Good to know</p>
            <ul className="mt-2 space-y-1.5 text-xs text-muted">
              <li className="flex gap-2"><Icon name="users" size={14} className="mt-px shrink-0 text-brand" />Carry a government photo ID for every adult. Names must match.</li>
              <li className="flex gap-2"><Icon name="clock" size={14} className="mt-px shrink-0 text-brand" />Your room is held for 10 minutes once guest details are saved.</li>
              <li className="flex gap-2"><Icon name="suitcase" size={14} className="mt-px shrink-0 text-brand" />The voucher is shown in My trips right after payment.</li>
            </ul>
          </div>
          {plan.policy.length ? (
            <details className="group border-t border-line bg-soft/60 px-4 py-3">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-3 text-[13px] font-bold [&::-webkit-details-marker]:hidden">Cancellation rules<Icon name="arrow" size={16} className="rotate-90 text-brand transition group-open:-rotate-90" /></summary>
              <ul className="mt-2.5 space-y-1.5 text-[13px] text-muted">{plan.policy.map((r, i) => <li key={i}>{r}</li>)}</ul>
            </details>
          ) : null}
        </aside>
      </div>

      <MobileBar>
        {problem ? <div className="mb-3">{problem}</div> : null}
        <div className="flex items-center justify-between gap-3">
          <div className="min-w-0">
            <p className="truncate text-xs font-semibold text-muted">{guestsLabel(stay)}, {nights} night{nights > 1 ? "s" : ""}</p>
            <p className="truncate font-display text-xl font-extrabold">{inr(price.total)}</p>
          </div>
          {actionButton("shrink-0 px-5 py-3")}
        </div>
      </MobileBar>
    </div>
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
