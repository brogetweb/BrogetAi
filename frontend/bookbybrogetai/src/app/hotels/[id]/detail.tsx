"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState, type ReactNode } from "react";
import { FacilityChips, HotelPhoto, HotelTestNotice, PhotoPlaceholder, Stars, aboutParts, amenityIcon, rankAmenities, tidyAddress, uniqueFacilities, useHotel, useWorkingPhotos } from "@/components/hotel-bits";
import { Icon, type IconName } from "@/components/icons";
import { inr, localDay } from "@/lib/api";
import { guestsLabel, nightsOf, niceTime, priceStay, shortDay, stayFromParams, stayQuery, type HotelDetail as Detail, type Plan, type StaySearch } from "@/lib/hotels";

export function HotelDetail({ hotelId }: { hotelId: string }) {
  const params = useSearchParams();
  const search = useMemo(() => stayFromParams(params, localDay(0)), [params]);
  const [attempt, setAttempt] = useState(0);
  const loaded = useHotel(params.get("search") ?? "", hotelId, search, attempt);
  const back = `/hotels?${stayQuery(search)}`;

  if (!loaded) {
    return (
      <div role="status" aria-label="Loading hotel" className="mx-auto max-w-6xl px-4 py-6">
        <div className="h-4 w-40 skeleton rounded" />
        <div className="mt-4 h-9 w-96 max-w-full skeleton rounded-lg" />
        <div className="mt-2 h-4 w-72 max-w-full skeleton rounded" />
        <div className="mt-6 grid h-[300px] gap-2 md:h-[420px] md:grid-cols-4 md:grid-rows-2">
          <div className="skeleton rounded-2xl md:col-span-2 md:row-span-2" />
          {[0, 1, 2, 3].map((i) => <div key={i} className="hidden skeleton rounded-2xl md:block" />)}
        </div>
        <div className="mt-8 grid gap-6 lg:grid-cols-[minmax(0,1fr)_320px]"><div className="h-48 skeleton rounded-2xl" /><div className="hidden h-48 skeleton rounded-2xl lg:block" /></div>
      </div>
    );
  }
  if (!loaded.view || !loaded.searchId) {
    return (
      <div className="mx-auto max-w-lg px-4 py-20 text-center">
        <span className="mx-auto grid h-16 w-16 place-items-center rounded-2xl bg-[#eaf0ff] text-brand"><Icon name="hotel" size={30} /></span>
        <h1 className="mt-5 text-2xl font-extrabold">{loaded.gone ? "Rooms not available" : "Rooms could not be loaded"}</h1>
        <p className="mt-2 text-muted">{loaded.error}</p>
        <div className="mt-6 flex justify-center gap-3">
          {loaded.gone ? null : <button type="button" onClick={() => setAttempt((n) => n + 1)} className="btn-primary">Try again</button>}
          <Link href={back} className={loaded.gone ? "btn-primary" : "btn-ghost"}>All hotels in {search.name}</Link>
        </div>
      </div>
    );
  }
  return <View hotel={loaded.view.hotel} environment={loaded.view.environment} search={search} searchId={loaded.searchId} back={back} />;
}

const sections: [string, string][] = [["overview", "Overview"], ["rooms", "Rooms"], ["amenities", "Amenities"], ["policies", "Policies"]];

function View({ hotel: h, environment, search, searchId, back }: { hotel: Detail; environment: "uat" | "production"; search: StaySearch; searchId: string; back: string }) {
  const nights = nightsOf(search);
  const photos = useWorkingPhotos(h.photos.length ? h.photos : [h.photo]);
  const [viewer, setViewer] = useState<number | null>(null);
  const [moreAbout, setMoreAbout] = useState(false);
  const [allAmenities, setAllAmenities] = useState(false);
  const cheapest = h.plans.reduce<Plan | null>((a, p) => (!a || p.total < a.total ? p : a), null);
  const fromNight = Math.round(priceStay(cheapest?.total ?? h.total).total / nights);
  const groups = useMemo(() => {
    const map = new Map<string, Plan[]>();
    for (const p of h.plans) map.set(p.name, [...(map.get(p.name) ?? []), p]);
    return [...map].map(([name, plans]) => ({ name, plans: plans.sort((a, b) => a.total - b.total) })).sort((a, b) => a.plans[0].total - b.plans[0].total);
  }, [h.plans]);
  const amenities = rankAmenities(uniqueFacilities(h.amenities.length ? h.amenities : h.facilities));
  const about = h.about.map(aboutParts);
  const shownAbout = moreAbout ? about : about.slice(0, 2);
  const checkIn = niceTime(h.checkInTime || "14:00");
  const checkOut = niceTime(h.checkOutTime || "11:00");
  const anyBreakfast = h.plans.some((p) => p.breakfast);

  return (
    <div className="pb-16">
      <div className="mx-auto max-w-6xl px-4 pt-6">
        <Link href={back} className="inline-flex items-center gap-1.5 text-sm font-semibold text-muted hover:text-brand"><Icon name="arrow" size={15} className="rotate-180" /> All hotels in {search.name}</Link>
        <div className="mt-3 flex flex-wrap items-start justify-between gap-4">
          <div className="min-w-0">
            <div className="flex items-center gap-2"><Stars count={h.stars} />{h.stars ? <span className="text-xs font-semibold text-muted">{h.stars} star hotel</span> : null}</div>
            <h1 className="mt-1 text-[28px] font-extrabold leading-tight md:text-4xl">{h.name}</h1>
            <p className="mt-1.5 flex items-start gap-1.5 text-muted"><Icon name="pin" size={17} className="mt-0.5 shrink-0 text-brand" />{tidyAddress(h.address || h.city)}</p>
          </div>
          <div className="hidden text-right md:block">
            <p className="text-xs font-semibold text-muted">Rooms from</p>
            <p className="font-display text-3xl font-extrabold">{inr(fromNight)}<span className="text-sm font-semibold text-muted"> /night</span></p>
            <a href="#rooms" className="btn-sun mt-2 px-6">See rooms</a>
          </div>
        </div>

        <div className="mt-5"><Gallery photos={photos} name={h.name} open={setViewer} /></div>
        <div className="mt-4"><HotelTestNotice environment={environment} /></div>
      </div>

      <nav aria-label="Sections" className="sticky top-[64px] z-30 mt-6 border-y border-line bg-white/95 backdrop-blur sm:top-[70px]">
        <div className="no-scrollbar mx-auto flex max-w-6xl gap-1 overflow-x-auto px-4">
          {sections.map(([id, label]) => <a key={id} href={`#${id}`} className="shrink-0 border-b-[3px] border-transparent px-3 py-3.5 text-sm font-bold text-muted transition hover:border-brand hover:text-ink">{label}</a>)}
        </div>
      </nav>

      <div className="mx-auto max-w-6xl px-4">
        <div id="overview" className="grid scroll-mt-36 gap-6 pt-8 lg:grid-cols-[minmax(0,1fr)_320px]">
          <div className="min-w-0 space-y-6">
            <ul className="grid grid-cols-2 gap-3 sm:grid-cols-4">
              <Fact icon="clock" k="Check-in from" v={checkIn} />
              <Fact icon="clock" k="Check-out by" v={checkOut} />
              <Fact icon="coffee" k="Meals" v={anyBreakfast ? "Breakfast" : "Room only"} />
              <Fact icon="bed" k="Room types" v={`${groups.length} on sale`} />
            </ul>
            {h.facilities.length ? <div><p className="mb-2 text-sm font-bold">Popular facilities</p><FacilityChips items={h.facilities} max={8} size="md" /></div> : null}
            <section className="rounded-2xl border border-line bg-white p-5 sm:p-6">
              <h2 className="text-xl font-extrabold">About this stay</h2>
              {about.length ? (
                <div className="mt-3 space-y-3">
                  {shownAbout.map((p, i) => <p key={i} className={`leading-7 text-muted ${!moreAbout && i === shownAbout.length - 1 && about.length > 2 ? "line-clamp-3" : ""}`}>{p.title ? <b className="text-ink">{p.title}. </b> : null}{p.text}</p>)}
                </div>
              ) : (
                <p className="mt-3 text-muted">The hotel has not shared a description.</p>
              )}
              {about.length > 2 ? <button type="button" onClick={() => setMoreAbout(!moreAbout)} className="mt-3 text-sm font-bold text-brand hover:underline">{moreAbout ? "Show less" : "Read more"}</button> : null}
            </section>
          </div>

          <aside className="hidden h-fit rounded-2xl border border-line bg-white p-5 shadow-[0_18px_40px_-30px_rgba(11,22,48,.5)] lg:sticky lg:top-[140px] lg:block">
            <p className="text-xs font-semibold text-muted">Rooms from</p>
            <p className="font-display text-3xl font-extrabold">{inr(fromNight)}<span className="text-sm font-semibold text-muted"> /night</span></p>
            <p className="text-xs text-subtle">{inr(Math.round(priceStay(cheapest?.total ?? h.total).total))} for {nights} night{nights > 1 ? "s" : ""}, taxes and fees included</p>
            <dl className="mt-4 grid grid-cols-2 overflow-hidden rounded-xl border border-line text-sm">
              <div className="border-r border-line p-3"><dt className="text-xs font-semibold text-muted">Check-in</dt><dd className="mt-0.5 font-bold">{shortDay(search.checkIn)}</dd></div>
              <div className="p-3"><dt className="text-xs font-semibold text-muted">Check-out</dt><dd className="mt-0.5 font-bold">{shortDay(search.checkOut)}</dd></div>
              <div className="col-span-2 border-t border-line p-3"><dt className="text-xs font-semibold text-muted">Guests</dt><dd className="mt-0.5 font-bold">{guestsLabel(search)}</dd></div>
            </dl>
            <Link href={back} className="mt-2 inline-block text-xs font-bold text-brand hover:underline">Change dates or guests</Link>
            <a href="#rooms" className="btn-sun mt-4 w-full">Choose a room</a>
            <ul className="mt-4 space-y-2 text-xs font-semibold text-muted">
              <li className="flex items-center gap-2"><Icon name="tag" size={14} className="text-emerald-600" />Taxes included, no hidden charges</li>
              <li className="flex items-center gap-2"><Icon name="shield" size={14} className="text-emerald-600" />Secure payment by Razorpay</li>
              <li className="flex items-center gap-2"><Icon name="suitcase" size={14} className="text-emerald-600" />Booking voucher in My trips</li>
            </ul>
          </aside>
        </div>

        <section id="rooms" className="scroll-mt-36 pt-12">
          <div className="flex flex-wrap items-end justify-between gap-2">
            <div>
              <h2 className="text-2xl font-extrabold">Choose your room</h2>
              <p className="mt-1 text-sm text-muted">{shortDay(search.checkIn)} to {shortDay(search.checkOut)} · {nights} night{nights > 1 ? "s" : ""} · {guestsLabel(search)}</p>
            </div>
            <Link href={back} className="text-sm font-bold text-brand hover:underline">Change search</Link>
          </div>
          <div className="mt-5 space-y-5">
            {groups.map((g) => <RoomGroup key={g.name} name={g.name} plans={g.plans} best={cheapest?.id ?? ""} hotel={h} search={search} searchId={searchId} />)}
          </div>
        </section>

        <section id="amenities" className="scroll-mt-36 pt-12">
          <h2 className="text-2xl font-extrabold">Amenities</h2>
          {amenities.length ? (
            <>
              <ul className="mt-4 grid gap-x-6 gap-y-3 rounded-2xl border border-line bg-white p-5 sm:grid-cols-2 sm:p-6 lg:grid-cols-3">
                {(allAmenities ? amenities : amenities.slice(0, 12)).map((a) => <li key={a} className="flex items-start gap-2.5 text-[15px] font-medium"><Icon name={amenityIcon(a)} size={18} className="mt-0.5 shrink-0 text-brand" />{a}</li>)}
              </ul>
              {amenities.length > 12 ? <button type="button" onClick={() => setAllAmenities(!allAmenities)} className="btn-ghost mt-3">{allAmenities ? "Show fewer" : `Show all ${amenities.length} amenities`}</button> : null}
            </>
          ) : (
            <p className="mt-3 text-muted">The hotel has not shared its amenities.</p>
          )}
        </section>

        <section id="policies" className="scroll-mt-36 pt-12">
          <h2 className="text-2xl font-extrabold">Good to know</h2>
          <div className="mt-4 grid gap-4 md:grid-cols-2">
            <Policy icon="clock" title="Check-in and check-out">Check-in from <b className="text-ink">{checkIn}</b>. Check-out by <b className="text-ink">{checkOut}</b>. Early check-in or late check-out depends on the hotel.</Policy>
            <Policy icon="users" title="ID at check-in">Every adult needs a government photo ID, such as Aadhaar, passport, driving licence or voter ID. Names must match the booking.</Policy>
            <Policy icon="calendar" title="Cancellation">Rules differ by room and are shown with each room. If you cancel, any hotel charge is taken from the refund. Our convenience fee is not refunded.</Policy>
            <Policy icon="tag" title="Price">Room prices include the hotel&apos;s taxes. Our convenience fee and GST on it are shown before you pay.</Policy>
          </div>
          {h.importantInfo ? <p className="mt-4 whitespace-pre-line rounded-2xl border border-amber-200 bg-amber-50 p-5 text-sm leading-6 text-amber-950">{h.importantInfo}</p> : null}
        </section>
      </div>

      <div className="fixed inset-x-0 bottom-0 z-30 border-t border-line bg-white/95 px-4 pb-[max(.75rem,env(safe-area-inset-bottom))] pt-3 backdrop-blur md:hidden">
        <div className="flex items-center justify-between gap-3">
          <div><p className="text-xs font-semibold text-muted">Rooms from</p><p className="font-display text-xl font-extrabold">{inr(fromNight)}<span className="text-xs font-semibold text-muted"> /night</span></p></div>
          <a href="#rooms" className="btn-sun px-6 py-3">See rooms</a>
        </div>
      </div>

      {viewer !== null && photos?.length ? <Viewer photos={photos} start={viewer} name={h.name} close={() => setViewer(null)} /> : null}
    </div>
  );
}

function Gallery({ photos, name, open }: { photos: string[] | null; name: string; open: (i: number) => void }) {
  if (!photos) return <div className="h-[260px] skeleton rounded-3xl md:h-[420px]" />;
  if (!photos.length) return <div className="h-40 overflow-hidden rounded-3xl border border-line md:h-48"><PhotoPlaceholder big label={`${name}, no photos yet`} /></div>;
  if (photos.length < 3) {
    return (
      <button type="button" onClick={() => open(0)} className="relative block h-[260px] w-full overflow-hidden rounded-3xl bg-soft md:h-[420px]">
        <HotelPhoto src={photos[0]} alt={name} eager className="absolute inset-0" />
        {photos.length > 1 ? <span className="absolute bottom-3 right-3 inline-flex items-center gap-1.5 rounded-full bg-white/95 px-3 py-1.5 text-xs font-bold text-ink shadow"><Icon name="image" size={14} />{photos.length} photos</span> : null}
      </button>
    );
  }
  const tiles = photos.slice(1, 5);
  return (
    <div className="relative grid h-[260px] gap-2 md:h-[420px] md:grid-cols-4 md:grid-rows-2">
      <button type="button" onClick={() => open(0)} aria-label="Open photo 1" className="relative overflow-hidden rounded-3xl bg-soft md:col-span-2 md:row-span-2 md:rounded-r-lg">
        <HotelPhoto src={photos[0]} alt={name} eager className="absolute inset-0 transition duration-500 hover:scale-105" />
      </button>
      {tiles.map((src, i) => (
        <button key={src} type="button" onClick={() => open(i + 1)} aria-label={`Open photo ${i + 2}`} className={`relative hidden overflow-hidden rounded-lg bg-soft md:block ${i === 1 ? "rounded-tr-3xl" : ""} ${i === tiles.length - 1 && tiles.length === 4 ? "rounded-br-3xl" : ""}`}>
          <HotelPhoto src={src} className="absolute inset-0 transition duration-500 hover:scale-105" />
        </button>
      ))}
      <button type="button" onClick={() => open(0)} className="absolute bottom-3 right-3 inline-flex items-center gap-1.5 rounded-full bg-white/95 px-3.5 py-2 text-xs font-bold text-ink shadow-lg hover:bg-white"><Icon name="image" size={14} />Show all {photos.length} photos</button>
    </div>
  );
}

function Viewer({ photos, start, name, close }: { photos: string[]; start: number; name: string; close: () => void }) {
  const [i, setI] = useState(start);
  const go = (d: number) => setI((n) => (n + d + photos.length) % photos.length);
  useEffect(() => {
    const key = (e: KeyboardEvent) => (e.key === "Escape" ? close() : e.key === "ArrowLeft" ? go(-1) : e.key === "ArrowRight" ? go(1) : null);
    document.addEventListener("keydown", key);
    document.body.style.overflow = "hidden";
    return () => {
      document.removeEventListener("keydown", key);
      document.body.style.overflow = "";
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);
  return (
    <div role="dialog" aria-modal="true" aria-label={`${name} photos`} className="fade-in fixed inset-0 z-50 flex flex-col bg-ink/95">
      <div className="flex items-center justify-between px-4 py-3 text-white">
        <p className="truncate text-sm font-bold">{name}</p>
        <div className="flex items-center gap-3"><span className="text-sm tabular-nums text-white/70">{i + 1} / {photos.length}</span><button type="button" onClick={close} aria-label="Close photos" className="grid h-10 w-10 place-items-center rounded-full bg-white/10 hover:bg-white/20"><Icon name="close" size={18} strokeWidth={2.4} /></button></div>
      </div>
      <div className="relative flex-1">
        <HotelPhoto key={photos[i]} src={photos[i]} alt={`${name}, photo ${i + 1}`} eager className="absolute inset-0 !object-contain" />
        {photos.length > 1 ? (
          <>
            <button type="button" aria-label="Previous photo" onClick={() => go(-1)} className="absolute left-3 top-1/2 grid h-12 w-12 -translate-y-1/2 place-items-center rounded-full bg-white/90 text-ink shadow"><Icon name="arrow" size={20} className="rotate-180" /></button>
            <button type="button" aria-label="Next photo" onClick={() => go(1)} className="absolute right-3 top-1/2 grid h-12 w-12 -translate-y-1/2 place-items-center rounded-full bg-white/90 text-ink shadow"><Icon name="arrow" size={20} /></button>
          </>
        ) : null}
      </div>
    </div>
  );
}

function Fact({ icon, k, v }: { icon: IconName; k: string; v: string }) {
  return (
    <li className="flex items-center gap-3 rounded-2xl border border-line bg-white p-3.5">
      <span className="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-[#eaf0ff] text-brand"><Icon name={icon} size={18} /></span>
      <span className="min-w-0"><span className="block text-xs font-semibold text-muted">{k}</span><span className="block truncate text-sm font-extrabold">{v}</span></span>
    </li>
  );
}

function Policy({ icon, title, children }: { icon: IconName; title: string; children: ReactNode }) {
  return (
    <div className="flex gap-3.5 rounded-2xl border border-line bg-white p-5">
      <span className="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-soft text-ink"><Icon name={icon} size={18} /></span>
      <div><p className="font-bold">{title}</p><p className="mt-1 text-sm leading-6 text-muted">{children}</p></div>
    </div>
  );
}

/** Splits "Room, 1 King Bed, Balcony" into the room ("Room, Balcony") and its bed. */
function roomFacts(name: string) {
  const parts = name.split(",").map((s) => s.trim()).filter(Boolean);
  const bed = parts.find((f) => /\bbeds?\b/i.test(f)) ?? "";
  const rest = parts.filter((f) => f !== bed);
  return { title: rest.length ? rest.join(", ") : name, bed };
}

function RoomGroup({ name, plans, best, hotel, search, searchId }: { name: string; plans: Plan[]; best: string; hotel: Detail; search: StaySearch; searchId: string }) {
  const { title, bed } = roomFacts(name);
  const multi = plans[0].rooms.length > 1;
  return (
    <article className="overflow-hidden rounded-2xl border border-line bg-white shadow-[0_14px_34px_-32px_rgba(11,22,48,.5)]">
      <div className="grid md:grid-cols-[240px_minmax(0,1fr)]">
        <div className="border-b border-line p-4 md:border-b-0 md:border-r md:p-5">
          <span className="grid h-11 w-11 place-items-center rounded-xl bg-[#eaf0ff] text-brand"><Icon name="bed" size={22} /></span>
          <h3 className="mt-3 text-lg font-extrabold leading-snug">{title}</h3>
          <ul className="mt-2 space-y-1.5 text-sm text-muted">
            {bed ? <li className="flex items-center gap-2"><Icon name="bed" size={15} className="text-subtle" />{bed}</li> : null}
            <li className="flex items-center gap-2"><Icon name="users" size={15} className="text-subtle" />{guestsLabel(search)}</li>
          </ul>
          {multi ? <ul className="mt-2 text-xs text-muted">{plans[0].rooms.map((r, i) => <li key={i}>Room {i + 1}: {r}</li>)}</ul> : null}
        </div>
        <ul className="divide-y divide-line">
          {plans.map((p, i) => <Option key={p.id} plan={p} index={i} best={p.id === best} hotel={hotel} search={search} searchId={searchId} />)}
        </ul>
      </div>
    </article>
  );
}

function Option({ plan: p, index, best, hotel: h, search, searchId }: { plan: Plan; index: number; best: boolean; hotel: Detail; search: StaySearch; searchId: string }) {
  const nights = nightsOf(search);
  const price = priceStay(p.total);
  const extras = p.inclusions.filter((i) => !/^room only$/i.test(i) && !(p.breakfast && /breakfast/i.test(i)));
  return (
    <li className="flex flex-col gap-4 p-4 sm:flex-row sm:justify-between md:p-5">
      <div className="min-w-0">
        <div className="flex flex-wrap items-center gap-2">
          <p className="text-sm font-extrabold">Option {index + 1}</p>
          {best ? <span className="rounded-full bg-emerald-50 px-2 py-0.5 text-[11px] font-extrabold uppercase tracking-wide text-emerald-700">Best price</span> : null}
        </div>
        <ul className="mt-2 space-y-1.5 text-sm">
          <li className={`flex items-center gap-2 font-semibold ${p.breakfast ? "text-emerald-700" : "text-ink"}`}><Icon name={p.breakfast ? "coffee" : "bed"} size={15} />{p.breakfast ? "Breakfast included" : "Room only, no meals"}</li>
          {extras.slice(0, 4).map((x) => <li key={x} className="flex items-center gap-2 text-muted"><Icon name="check" size={15} strokeWidth={2.4} className="text-emerald-600" />{x}</li>)}
          {p.info ? <li className="flex items-start gap-2 text-muted"><Icon name="info" size={15} className="mt-0.5 shrink-0" />{p.info}</li> : null}
        </ul>
        {p.policy.length ? (
          <details className="mt-2.5 text-sm">
            <summary className="cursor-pointer font-bold text-brand">Cancellation rules</summary>
            <ul className="mt-2 list-disc space-y-1 pl-5 text-muted">{p.policy.map((line, i) => <li key={i}>{line}</li>)}</ul>
          </details>
        ) : (
          <p className="mt-2.5 flex items-center gap-1.5 text-xs text-muted"><Icon name="calendar" size={13} />Cancellation charges as per hotel rules</p>
        )}
      </div>
      <div className="flex shrink-0 items-end justify-between gap-4 sm:w-44 sm:flex-col sm:justify-start sm:text-right">
        <div>
          <p className="font-display text-2xl font-extrabold">{inr(Math.round(price.total / nights))}</p>
          <p className="text-xs font-semibold text-muted">per night{search.rooms > 1 ? `, ${search.rooms} rooms` : ""}</p>
          <p className="mt-0.5 text-xs text-subtle">{inr(Math.round(price.total))} total incl. taxes</p>
        </div>
        <Link href={`/hotels/book?search=${encodeURIComponent(searchId)}&hotel=${encodeURIComponent(h.id)}&plan=${p.id}&${stayQuery(search)}`} aria-label={`Book option ${index + 1}, ${p.name}`} className="btn-primary px-6">Book now</Link>
      </div>
    </li>
  );
}
