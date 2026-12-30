"use client";

import { useRouter } from "next/navigation";
import { useRef, useState, type FormEvent } from "react";
import { DateCell } from "@/components/date-cell";
import { PickerCell, type PickerOption } from "@/components/picker-cell";
import { localDay } from "@/lib/api";
import { addDays, findPlaces, searchHotels, guestsLabel, popularPlaces, stayQuery, type Place, type StaySearch } from "@/lib/hotels";

const parties: PickerOption[] = [[1, 1], [1, 2], [1, 3], [2, 2], [2, 3], [2, 4], [3, 6], [4, 8]].map(([rooms, adults]) => ({
  value: `${rooms}-${adults}`,
  title: guestsLabel({ rooms, adults }),
}));

/** City tile that looks up the supplier's own list of Indian cities on our server. */
function PlaceCell({ stay, onChange, compact, className }: { stay: StaySearch; onChange: (place: Place) => void; compact: boolean; className?: string }) {
  const [found, setFound] = useState<Place[]>(popularPlaces);
  const [state, setState] = useState<"loading" | "ready" | "error">("ready");
  const latest = useRef("");
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);

  function load(text: string) {
    latest.current = text;
    clearTimeout(timer.current);
    if (text.trim().length < 2) {
      setFound(popularPlaces);
      setState("ready");
      return;
    }
    setState("loading");
    timer.current = setTimeout(() => {
      findPlaces(text).then(
        (places) => {
          if (latest.current !== text) return;
          setFound(places);
          setState("ready");
        },
        () => latest.current === text && setState("error"),
      );
    }, 220);
  }

  return (
    <PickerCell
      label="City"
      value={stay.place}
      selectedTitle={stay.name}
      hint="India"
      options={found.map((p) => ({ value: p.label, title: p.name, tag: p.region }))}
      onType={load}
      onChange={(label) => {
        const next = found.find((p) => p.label === label);
        if (next) onChange(next);
      }}
      emptyText={state === "loading" ? "Searching…" : state === "error" ? "Could not load cities. Please try again." : "No city found. Check the spelling."}
      searchable
      compact={compact}
      className={className}
    />
  );
}

/** Hotel search bar: same tiles as the flight search. */
export function HotelSearchForm({ initial, compact = false }: { initial?: StaySearch; compact?: boolean }) {
  const router = useRouter();
  const [stay, setStay] = useState<StaySearch>(() => initial ?? { place: popularPlaces[0].label, name: popularPlaces[0].name, checkIn: localDay(7), checkOut: localDay(9), rooms: 1, adults: 2 });
  const party = `${stay.rooms}-${stay.adults}`;
  const options = parties.some((o) => o.value === party) ? parties : [...parties, { value: party, title: guestsLabel(stay) }];

  function submit(event: FormEvent) {
    event.preventDefault();
    // Start loading now; the results page picks up the same request instead of waiting to open first.
    void searchHotels(stay).catch(() => undefined);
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
        <PlaceCell stay={stay} onChange={(p) => setStay((s) => ({ ...s, place: p.label, name: p.name }))} compact={compact} className="col-span-2 rounded-t-[15px] lg:col-span-1 lg:rounded-tr-none lg:rounded-bl-[15px]" />
        <DateCell label="Check-in" value={stay.checkIn} min={localDay(0)} max={localDay(360)} onChange={setCheckIn} compact={compact} />
        <DateCell label="Check-out" value={stay.checkOut} min={addDays(stay.checkIn, 1)} max={addDays(stay.checkIn, 30)} onChange={(checkOut) => setStay((s) => ({ ...s, checkOut: checkOut > s.checkIn ? checkOut : addDays(s.checkIn, 1) }))} compact={compact} />
        <PickerCell label="Rooms and guests" value={party} hint="Adults, 12 and above" options={options} onChange={setParty} compact={compact} className="col-span-2 sm:col-span-1 sm:rounded-bl-[15px] lg:rounded-bl-none" />
        <div className={`col-span-2 grid rounded-b-[15px] bg-white sm:col-span-1 sm:rounded-bl-none lg:rounded-tr-[15px] ${compact ? "p-2" : "p-3"}`}>
          <button type="submit" className={`group btn-sun px-7 ${compact ? "min-h-11" : "min-h-14 text-base"}`}>Search{compact ? "" : " hotels"}<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" className="transition group-hover:translate-x-1"><path d="M5 12h14M13 6l6 6-6 6" /></svg></button>
        </div>
      </div>
    </form>
  );
}
