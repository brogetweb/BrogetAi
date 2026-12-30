"use client";

import Image, { type StaticImageData } from "next/image";
import Link from "next/link";
import { useEffect, useState, type ReactNode } from "react";
import busPhoto from "../../public/images/bus.jpg";
import wingPhoto from "../../public/images/hero-wing.jpg";
import hotelPhoto from "../../public/images/hotel.jpg";
import { BusesNow } from "@/components/available-buses";
import { HeroDeal } from "@/components/hero-deal";
import { HomeFlights } from "@/components/home-flights";
import { HomeSearch } from "@/components/home-search";
import { HotelPhoto, HotelTestNotice, Stars } from "@/components/hotel-bits";
import { Icon } from "@/components/icons";
import { inr, localDay } from "@/lib/api";
import { useHomeTab, type Product } from "@/lib/home-tab";
import { nightsOf, priceStay, searchHotels, stayFromParams, stayQuery, type HotelSearchResult } from "@/lib/hotels";

const heroes: Record<Product, { photo: StaticImageData; focus: string; title: string; copy: string }> = {
  flights: { photo: wingPhoto, focus: "object-[70%_40%]", title: "Fly anywhere in India at honest fares.", copy: "Compare every major airline in one search, pick the time that suits you and see the full price before you pay." },
  hotels: { photo: hotelPhoto, focus: "object-center", title: "Find a stay that feels right.", copy: "Compare rooms, photos and prices in cities across India, and see the full price before you pay." },
  bus: { photo: busPhoto, focus: "object-center", title: "Bus tickets across India, seat by seat.", copy: "Search 18,000 cities and towns, compare operators and pick your exact seat on the map." },
};

/** Hero, search and list on the home page. Everything here follows the chosen tab. */
export function HomeTop({ trust, flightsOnly }: { trust: ReactNode; flightsOnly: ReactNode }) {
  const tab = useHomeTab();
  const hero = heroes[tab];
  // Photos stay mounted once seen, so switching tabs cross-fades instead of blinking.
  const [seen, setSeen] = useState<Product[]>([tab]);
  if (!seen.includes(tab)) setSeen([...seen, tab]);
  return (
    <>
      <section className="relative isolate overflow-hidden bg-ink text-white">
        {seen.map((t) => (
          <Image
            key={t}
            src={heroes[t].photo}
            alt=""
            fill
            priority={t === "flights"}
            loading={t === "flights" ? undefined : "eager"}
            placeholder="blur"
            sizes="100vw"
            className={`-z-10 object-cover transition-opacity duration-700 ease-out ${heroes[t].focus} ${t === tab ? "kenburns opacity-100" : "opacity-0"}`}
          />
        ))}
        <div aria-hidden className="absolute inset-0 -z-10 bg-[linear-gradient(90deg,rgba(8,18,44,.9)_0%,rgba(8,18,44,.68)_42%,rgba(8,18,44,.12)_78%)] max-sm:bg-[linear-gradient(180deg,rgba(8,18,44,.82),rgba(8,18,44,.6))]" />
        <div aria-hidden className="pointer-events-none absolute -left-24 top-10 -z-10 h-72 w-72 rounded-full bg-brand/30 blur-3xl" />
        <div className="mx-auto max-w-6xl px-4 pb-40 pt-14 sm:pb-28 md:pt-24 lg:pb-24">
          <div key={tab}>
            <p className="rise inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-3 py-1 text-xs font-bold uppercase tracking-wider text-white/85 backdrop-blur">
              <span className="h-1.5 w-1.5 rounded-full bg-sun" />{badges[tab]}
            </p>
            <h1 className="rise mt-5 max-w-3xl text-balance text-[42px] font-extrabold leading-[1.04] [--d:60ms] sm:text-6xl md:min-h-[2.08em] md:text-[68px]">{hero.title}</h1>
            <p className="rise mt-5 max-w-lg text-base leading-7 text-white/85 [--d:140ms] md:text-lg">{hero.copy}</p>
            <div className="rise mt-8 min-h-7 [--d:220ms]">
              {tab === "flights" ? <HeroDeal /> : (
                <Link href={tab === "bus" ? "/bus" : "/hotels"} className="group inline-flex items-center gap-3 border-l-2 border-sun pl-4 text-sm font-medium text-white/85 hover:text-white sm:text-base">
                  {tab === "bus" ? "See all buses" : "See hotels in Goa"}<Icon name="arrow" size={18} className="transition group-hover:translate-x-1" />
                </Link>
              )}
            </div>
          </div>
        </div>
      </section>

      <div className="relative z-10 mx-auto -mt-32 max-w-6xl px-4 sm:-mt-20 lg:-mt-16"><HomeSearch /></div>
      {trust}
      <div key={tab} className="fade-in">
        {tab === "flights" ? <><HomeFlights />{flightsOnly}</> : tab === "bus" ? <BusesNow /> : <HomeHotels />}
      </div>
    </>
  );
}

const badges: Record<Product, string> = { flights: "Live fares from every major airline", hotels: "Hotels across India", bus: "18,000+ cities and towns" };

function HomeHotels() {
  const [stay] = useState(() => stayFromParams(new URLSearchParams(), localDay(0)));
  const [found, setFound] = useState<HotelSearchResult | null | false>(null);
  useEffect(() => {
    let live = true;
    searchHotels(stay).then((r) => live && setFound(r), () => live && setFound(false));
    return () => {
      live = false;
    };
  }, [stay]);
  const nights = nightsOf(stay);
  // Nothing to show is better than an error box on the home page.
  if (found === false || (found && !found.hotels.length)) return null;
  return (
    <section className="mx-auto max-w-6xl px-4 pt-14">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <h2 className="text-2xl font-extrabold sm:text-3xl">Hotels in {stay.name}</h2>
        <Link href={`/hotels?${stayQuery(stay)}`} className="inline-flex items-center gap-1.5 text-sm font-bold text-brand hover:underline">See all hotels <Icon name="arrow" size={15} /></Link>
      </div>
      {found ? <div className="mt-4"><HotelTestNotice environment={found.environment} /></div> : null}
      <ul className="mt-5 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {found === null
          ? [0, 1, 2].map((i) => <li key={i} className="h-[300px] skeleton rounded-2xl" />)
          : found.hotels.slice(0, 6).map((h, i) => (
              <li key={h.id} className="rise" style={{ "--d": `${i * 60}ms` } as React.CSSProperties}>
                <Link href={`/hotels/${encodeURIComponent(h.id)}?search=${encodeURIComponent(found.searchId)}&${stayQuery(stay)}`} className="lift group flex h-full flex-col overflow-hidden rounded-2xl border border-line bg-white hover:border-brand/50">
                  <span className="relative block aspect-[16/9] overflow-hidden bg-soft"><HotelPhoto src={h.photo} seed={h.id} className="absolute inset-0 transition duration-700 group-hover:scale-105" /></span>
                  <span className="flex flex-1 items-end justify-between gap-3 p-4">
                    <span className="min-w-0 self-start">
                      <Stars count={h.stars} />
                      <span className="mt-1 block font-display font-extrabold">{h.name}</span>
                      <span className="line-clamp-1 block text-xs text-muted">{h.address || h.city}</span>
                    </span>
                    <span className="shrink-0 text-right"><b className="block font-display text-xl font-extrabold">{inr(Math.round(priceStay(h.total).total / nights))}</b><span className="text-xs text-muted">per night</span></span>
                  </span>
                </Link>
              </li>
            ))}
      </ul>
    </section>
  );
}
