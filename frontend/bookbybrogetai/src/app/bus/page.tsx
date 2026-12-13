import type { Metadata } from "next";
import { Suspense } from "react";
import { BusResults } from "./results";

export const metadata: Metadata = { title: "Bus tickets", description: "Search intercity buses and pick your seat on the map.", robots: { index: false } };

export default function BusPage() {
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading buses…</p>}>
      <BusResults />
    </Suspense>
  );
}
