"use client";

import { useEffect, useState } from "react";
import { cachedFlights, searchFlights, type Flight, type SearchInput } from "@/lib/api";

type State = { key: string; flights: Flight[] | null; error: string; refreshing: boolean };

const keyOf = (s: SearchInput) => `${s.origin}|${s.destination}|${s.travelDate}|${s.adults}|${s.cabin}`;

/**
 * Live flight search with stale-while-revalidate: this browser's last results for the same search
 * show at once (marked `refreshing`), then fresh fares replace them. Pass a memoised `search`.
 */
export function useFlightSearch(search: SearchInput) {
  const key = keyOf(search);
  const [state, setState] = useState<State>({ key: "", flights: null, error: "", refreshing: false });

  useEffect(() => {
    let live = true;
    const k = keyOf(search);
    const cached = cachedFlights(search);
    // Deferred a tick so the cached list paints without a synchronous setState inside the effect.
    void Promise.resolve().then(() => live && setState({ key: k, flights: cached?.flights ?? null, error: "", refreshing: Boolean(cached) }));
    searchFlights(search)
      .then((res) => live && setState({ key: k, flights: res.flights, error: "", refreshing: false }))
      .catch((e: unknown) => {
        if (!live) return;
        const message = e instanceof Error ? e.message : "Could not load flights.";
        // With cached fares on screen a failed refresh stays quiet.
        setState((prev) => (cached ? { ...prev, key: k, refreshing: false } : { key: k, flights: [], error: message, refreshing: false }));
      });
    return () => {
      live = false;
    };
  }, [search]);

  return state.key === key ? state : { key, flights: null, error: "", refreshing: false };
}
