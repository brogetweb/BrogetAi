"use client";

import Image from "next/image";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useMemo, useState } from "react";
import { SampleNotice, Stars } from "@/components/hotel-bits";
import { Icon } from "@/components/icons";
import { inr, localDay } from "@/lib/api";
import { guestsLabel, shortDay, stayFromParams, stayQuery, stayTotal, type Hotel } from "@/lib/hotels";

export function HotelDetail({ hotel: h }: { hotel: Hotel }) {
  const params = useSearchParams();
  const search = useMemo(() => ({ ...stayFromParams(params, localDay(0)), city: h.city }), [params, h.city]);
  const [photo, setPhoto] = useState(0);
  const query = stayQuery(search);
  const perRoom = Math.ceil(search.adults / search.rooms);

  return (
    <div className="mx-auto max-w-6xl px-4 py-6">
      <Link href={`/hotels?${query}`} className="inline-flex items-center gap-1.5 text-sm font-semibold text-muted hover:text-brand"><Icon name="arrow" size={15} className="rotate-180" /> All hotels in {h.city}</Link>
      <div className="mt-3 flex flex-wrap items-end justify-between gap-4">
        <div>
          <Stars count={h.stars} />
          <h1 className="mt-1 text-3xl font-extrabold md:text-4xl">{h.name}</h1>
          <p className="mt-1 text-muted">{h.area}, {h.city}</p>
        </div>
        <a href="#rooms" className="btn-sun px-6 py-3">Rooms from {inr(h.price)}</a>
      </div>

      <div className="mt-6 grid gap-3 md:grid-cols-[minmax(0,1fr)_150px]">
        <div className="relative aspect-[4/3] overflow-hidden rounded-3xl bg-soft md:aspect-auto md:h-[460px]">
          <Image key={h.photos[photo]} src={h.photos[photo]} alt={`${h.name}, photo ${photo + 1}`} fill priority sizes="(min-width: 768px) 980px, 100vw" className="object-cover" />
        </div>
        <div className="no-scrollbar flex gap-3 overflow-x-auto md:grid md:h-[460px] md:grid-rows-5">
          {h.photos.map((src, i) => (
            <button key={src} type="button" aria-label={`Show photo ${i + 1}`} aria-pressed={i === photo} onClick={() => setPhoto(i)} className={`relative h-16 w-24 shrink-0 overflow-hidden rounded-xl border-[3px] md:h-auto md:w-auto ${i === photo ? "border-brand" : "border-transparent"}`}>
              <Image src={src} alt="" fill sizes="150px" className="rounded-lg object-cover" />
            </button>
          ))}
        </div>
      </div>

      <div className="mt-5"><SampleNotice /></div>

      <div className="mt-10 grid gap-8 md:grid-cols-2">
        <section>
          <h2 className="text-2xl font-extrabold">About this stay</h2>
          <p className="mt-3 leading-7 text-muted">{h.about}</p>
          <p className="mt-3 text-sm text-muted">Check-in from <b className="text-ink">2:00 pm</b>, check-out by <b className="text-ink">11:00 am</b>. Government photo ID needed for every adult.</p>
        </section>
        <section>
          <h2 className="text-2xl font-extrabold">Amenities</h2>
          <ul className="mt-3 grid grid-cols-2 gap-y-2.5">
            {h.amenities.map((a) => <li key={a} className="flex items-center gap-2 font-medium"><Icon name="check" size={17} strokeWidth={2.4} className="text-emerald-600" />{a}</li>)}
          </ul>
        </section>
      </div>

      <section id="rooms" className="scroll-mt-24 pt-12">
        <h2 className="text-2xl font-extrabold">Choose your room</h2>
        <p className="mt-1 text-sm text-muted">{shortDay(search.checkIn)} to {shortDay(search.checkOut)}, {guestsLabel(search)}. <Link href={`/hotels?${query}`} className="font-bold text-brand hover:underline">Change</Link></p>
        <div className="mt-5 space-y-4">
          {h.rooms.map((r) => (
            <article key={r.id} className="grid overflow-hidden rounded-2xl border border-line bg-white sm:grid-cols-[220px_minmax(0,1fr)]">
              <div className="relative min-h-[170px]"><Image src={r.photo} alt="" fill sizes="(min-width: 640px) 220px, 100vw" className="object-cover" /></div>
              <div className="flex flex-col gap-4 p-5 md:flex-row md:justify-between">
                <div>
                  <h3 className="text-xl font-extrabold">{r.name}</h3>
                  <p className="mt-1 text-sm text-muted">{r.bed}, {r.size}, sleeps {r.sleeps}</p>
                  <ul className="mt-3 space-y-1.5 text-sm font-semibold">
                    <li className={r.breakfast ? "text-emerald-700" : "text-muted"}>{r.breakfast ? "Breakfast included" : "Room only"}</li>
                    <li className={r.freeCancellation ? "text-emerald-700" : "text-muted"}>{r.freeCancellation ? "Free cancellation" : "Non-refundable"}</li>
                  </ul>
                </div>
                <div className="flex shrink-0 items-end justify-between gap-4 md:flex-col md:justify-end md:text-right">
                  <div>
                    <p className="font-display text-2xl font-extrabold">{inr(r.price)}</p>
                    <p className="text-xs text-muted">per night, plus taxes</p>
                    <p className="text-xs text-muted">{inr(stayTotal(r, search).total)} total with taxes</p>
                  </div>
                  {r.sleeps >= perRoom ? (
                    <Link href={`/hotels/book?hotel=${h.id}&room=${r.id}&${query}`} aria-label={`Select ${r.name}`} className="btn-primary px-6">Select</Link>
                  ) : (
                    <span className="max-w-[140px] text-sm font-semibold text-muted">Too small for {perRoom} adults</span>
                  )}
                </div>
              </div>
            </article>
          ))}
        </div>
      </section>
    </div>
  );
}
