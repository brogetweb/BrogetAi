"use client";

import Image from "next/image";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useMemo, useState } from "react";
import { useTraveller } from "@/components/chrome";
import { SampleNotice, Stars } from "@/components/hotel-bits";
import { Icon } from "@/components/icons";
import { digitsPhone, inr, localDay } from "@/lib/api";
import { getHotel, guestsLabel, shortDay, stayFromParams, stayQuery, stayTotal, type Hotel } from "@/lib/hotels";

/** Review page. Payment stays off until a hotel supplier is connected (see lib/hotels.ts). */
export function HotelBooking() {
  const params = useSearchParams();
  const { user } = useTraveller();
  const hotelId = params.get("hotel") ?? "";
  const [loaded, setLoaded] = useState<{ id: string; hotel: Hotel | null } | null>(null);
  const [guest, setGuest] = useState<{ name?: string; phone?: string; email?: string }>({});
  const stay = useMemo(() => stayFromParams(params, localDay(0)), [params]);

  useEffect(() => {
    let live = true;
    getHotel(hotelId)
      .then((hotel) => live && setLoaded({ id: hotelId, hotel }))
      .catch(() => live && setLoaded({ id: hotelId, hotel: null }));
    return () => {
      live = false;
    };
  }, [hotelId]);

  if (loaded?.id !== hotelId) return <p className="p-10 text-center text-muted">Loading…</p>;
  const hotel = loaded.hotel;
  const room = hotel?.rooms.find((r) => r.id === params.get("room"));
  if (!hotel || !room) {
    return (
      <div className="mx-auto max-w-lg px-4 py-20 text-center">
        <Icon name="hotel" size={36} className="mx-auto text-brand" />
        <h1 className="mt-4 text-2xl font-extrabold">No room selected</h1>
        <p className="mt-2 text-muted">Pick a hotel and a room first.</p>
        <Link href="/hotels" className="btn-primary mt-6">Search hotels</Link>
      </div>
    );
  }

  const search = { ...stay, city: hotel.city };
  const total = stayTotal(room, search);
  return (
    <div className="mx-auto max-w-6xl px-4 py-6">
      <Link href={`/hotels/${hotel.id}?${stayQuery(search)}#rooms`} className="inline-flex items-center gap-1.5 text-sm font-semibold text-muted hover:text-brand"><Icon name="arrow" size={15} className="rotate-180" /> Change room</Link>
      <h1 className="mt-2 text-3xl font-extrabold">Review your stay</h1>
      <div className="mt-5"><SampleNotice /></div>

      <div className="mt-6 grid gap-6 lg:grid-cols-[minmax(0,1fr)_360px]">
        <div className="space-y-5">
          <section className="grid overflow-hidden rounded-2xl border border-line bg-white sm:grid-cols-[220px_minmax(0,1fr)]">
            <div className="relative min-h-[180px]"><Image src={hotel.photos[0]} alt="" fill sizes="(min-width: 640px) 220px, 100vw" className="object-cover" /></div>
            <div className="p-5">
              <Stars count={hotel.stars} />
              <h2 className="mt-1 text-xl font-extrabold">{hotel.name}</h2>
              <p className="text-sm text-muted">{hotel.area}, {hotel.city}</p>
              <dl className="mt-4 grid grid-cols-2 gap-4 text-sm sm:grid-cols-3">
                <div><dt className="text-muted">Check-in</dt><dd className="font-bold">{shortDay(search.checkIn)}</dd><dd className="text-xs text-muted">from 2:00 pm</dd></div>
                <div><dt className="text-muted">Check-out</dt><dd className="font-bold">{shortDay(search.checkOut)}</dd><dd className="text-xs text-muted">by 11:00 am</dd></div>
                <div><dt className="text-muted">Guests</dt><dd className="font-bold">{guestsLabel(search)}</dd></div>
              </dl>
              <p className="mt-4 border-t border-line pt-4 text-sm"><b>{room.name}</b><span className="text-muted">. {room.bed}, {room.size}. {room.breakfast ? "Breakfast included" : "Room only"}. {room.freeCancellation ? "Free cancellation" : "Non-refundable"}.</span></p>
            </div>
          </section>

          <section className="rounded-2xl border border-line bg-white p-5">
            <h2 className="text-lg font-extrabold">Main guest</h2>
            <p className="text-sm text-muted">Name as on the photo ID shown at check-in.</p>
            <div className="mt-4 grid gap-4 sm:grid-cols-2">
              <label className="label sm:col-span-2">Full name<input value={guest.name ?? user?.name ?? ""} onChange={(e) => setGuest({ ...guest, name: e.target.value })} autoComplete="name" className="field" /></label>
              <label className="label">Mobile number<input value={guest.phone ?? digitsPhone(user?.phone ?? "")} onChange={(e) => setGuest({ ...guest, phone: e.target.value.replace(/\D/g, "").slice(0, 10) })} inputMode="numeric" autoComplete="tel-national" className="field" /></label>
              <label className="label">Email<input type="email" value={guest.email ?? user?.email ?? ""} onChange={(e) => setGuest({ ...guest, email: e.target.value })} autoComplete="email" className="field" /></label>
            </div>
          </section>
        </div>

        <aside className="h-fit rounded-2xl border border-line bg-white p-5 lg:sticky lg:top-24">
          <h2 className="text-lg font-extrabold">Price summary</h2>
          <dl className="mt-4 space-y-2.5 text-sm">
            <div className="flex justify-between gap-3"><dt className="text-muted">{inr(room.price)} × {total.nights} night{total.nights > 1 ? "s" : ""}{search.rooms > 1 ? ` × ${search.rooms} rooms` : ""}</dt><dd className="font-semibold">{inr(total.base)}</dd></div>
            <div className="flex justify-between gap-3"><dt className="text-muted">GST ({total.rate}%)</dt><dd className="font-semibold">{inr(total.gst)}</dd></div>
            <div className="flex items-end justify-between gap-3 border-t border-dashed border-line pt-3"><dt className="font-bold">Total</dt><dd className="font-display text-2xl font-extrabold">{inr(total.total)}</dd></div>
          </dl>
          <button type="button" disabled className="btn mt-5 w-full bg-line py-3.5 text-base text-muted">Booking opens soon</button>
          <p className="mt-3 text-center text-xs text-muted">Need a flight now? <Link href="/" className="font-bold text-brand hover:underline">Search flights</Link></p>
        </aside>
      </div>
    </div>
  );
}
