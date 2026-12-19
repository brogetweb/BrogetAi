import { useSyncExternalStore } from "react";

export type Product = "flights" | "hotels" | "bus";

let current: Product = "flights";
const listeners = new Set<() => void>();

/** Which product is open on the home page. Shared so the header highlights the same one. */
export function setHomeTab(next: Product) {
  current = next;
  listeners.forEach((l) => l());
}

export function useHomeTab(): Product {
  return useSyncExternalStore(
    (l) => {
      listeners.add(l);
      return () => listeners.delete(l);
    },
    () => current,
    () => "flights",
  );
}
