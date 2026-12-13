import type { Metadata } from "next";
import { Suspense } from "react";
import { HotelBooking } from "./booking";

export const metadata: Metadata = { title: "Review your stay", robots: { index: false } };

export default function HotelBookPage() {
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading…</p>}>
      <HotelBooking />
    </Suspense>
  );
}
