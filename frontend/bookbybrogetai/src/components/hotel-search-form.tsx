"use client";

import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";
import { DateCell } from "@/components/date-cell";
import { PickerCell, type PickerOption } from "@/components/picker-cell";
import { localDay } from "@/lib/api";
import { addDays, guestsLabel, hotelCities, stayQuery, type StaySearch } from "@/lib/hotels";

const parties: PickerOption[] = [[1, 1], [1, 2], [1, 3], [2, 2], [2, 4], [3, 6], [4, 8]].map(([rooms, adults]) => ({
  value: `${rooms}-${adults}`,
  title: guestsLabel({ rooms, adults }),
}));

/** Hotel search bar: same tiles as the flight search. */
export function HotelSearchForm({ initial, compact = false }: { initial?: StaySearch; compact?: boolean }) {
  const router = useRouter();
  const [stay, setStay] = useState<StaySearch>(() => initial ?? { city: "Goa", checkIn: localDay(7), checkOut: localDay(9), rooms: 1, adults: 2 });
  const party = `${stay.rooms}-${stay.adults}`;
  const options = parties.some((o) => o.value === party) ? parties : [...parties, { value: party, title: guestsLabel(stay) }];

  function submit(event: FormEvent) {
    event.preventDefault();
    router.push(`/hotels?${stayQuery(stay)}`);
  }

  function setCheckIn(checkIn: string) {
    setStay((s) => ({ ...s, checkIn, checkOut: s.checkOut > checkIn && s.checkOut <= addDays(checkIn, 30) ? s.checkOut : addDays(checkIn, 1) }));
  }

  function setParty(value: string) {
    const [rooms, adults] = value.split("-").map(Number);
    setStay((s) => ({ ...s, rooms, adults }));
  }

  return (
    <form onSubmit={submit} className={`relative rounded-2xl border border-line bg-line ${compact ? "z-20 shadow-[0_10px_30px_-22px_rgba(11,22,48,.4)]" : "shadow-[0_30px_60px_-28px_rgba(11,22,48,.45)]"}`}>
      <div className="grid grid-cols-2 gap-px lg:grid-cols-[1.3fr_1fr_1fr_1.45fr_auto]">
        <PickerCell label="City" value={stay.city} hint="India" options={hotelCities} onChange={(city) => setStay((s) => ({ ...s, city }))} searchable compact={compact} className="col-span-2 rounded-t-[15px] lg:col-span-1 lg:rounded-tr-none lg:rounded-bl-[15px]" />
        <DateCell label="Check-in" value={stay.checkIn} min={localDay(0)} onChange={setCheckIn} compact={compact} />
        <DateCell label="Check-out" value={stay.checkOut} min={addDays(stay.checkIn, 1)} max={addDays(stay.checkIn, 30)} onChange={(checkOut) => setStay((s) => ({ ...s, checkOut: checkOut > s.checkIn ? checkOut : addDays(s.checkIn, 1) }))} compact={compact} />
        <PickerCell label="Rooms and guests" value={party} hint="Adults, 12 and above" options={options} onChange={setParty} compact={compact} className="col-span-2 sm:col-span-1 sm:rounded-bl-[15px] lg:rounded-bl-none" />
        <div className={`col-span-2 grid rounded-b-[15px] bg-white sm:col-span-1 sm:rounded-bl-none lg:rounded-tr-[15px] ${compact ? "p-2" : "p-3"}`}>
          <button type="submit" className={`group btn-sun px-7 ${compact ? "min-h-11" : "min-h-14 text-base"}`}>Search{compact ? "" : " hotels"}<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" className="transition group-hover:translate-x-1"><path d="M5 12h14M13 6l6 6-6 6" /></svg></button>
        </div>
      </div>
    </form>
  );
}
