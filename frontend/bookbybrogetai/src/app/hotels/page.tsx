import type { Metadata } from "next";
import { Suspense } from "react";
import { HotelResults } from "./results";

export const metadata: Metadata = { title: "Hotels", description: "Preview of hotel booking on Book by Broget AI.", robots: { index: false } };

export default function HotelsPage() {
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading hotels…</p>}>
      <HotelResults />
    </Suspense>
  );
}
