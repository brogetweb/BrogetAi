"use client";

import Link from "next/link";
import { useMemo, useState } from "react";
import { Icon } from "@/components/icons";
import { cityOf, inr, localDay, type Flight, type SearchInput } from "@/lib/api";
import { useFlightSearch } from "@/lib/use-flight-search";

/** Hero line with tomorrow's lowest live fare on the home route. */
export function HeroDeal() {
  const [search] = useState<SearchInput>(() => ({ origin: "DEL", destination: "BOM", travelDate: localDay(1), adults: 1, cabin: "0" }));
  const { flights } = useFlightSearch(search);
  const best = useMemo(() => (flights ?? []).reduce<Flight | null>((a, f) => (!a || f.price < a.price ? f : a), null), [flights]);

  return (
    <Link
      href={`/flights?from=${search.origin}&to=${search.destination}&date=${search.travelDate}&adults=1&cabin=0`}
      className="group inline-flex max-w-full items-center gap-3 border-l-2 border-sun pl-4 text-sm font-medium text-white/85 hover:text-white sm:text-base"
    >
      <span>
        {cityOf(search.origin)} to {cityOf(search.destination)} tomorrow{" "}
        {best ? <>from <b className="font-display text-lg font-extrabold text-white">{inr(best.price)}</b></> : flights ? "" : <span className="ml-1 inline-block h-4 w-24 animate-pulse rounded bg-white/25 align-middle" />}
      </span>
      <Icon name="arrow" size={18} className="shrink-0 transition group-hover:translate-x-1" />
    </Link>
  );
}
