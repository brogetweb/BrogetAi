import type { Metadata } from "next";
import { Suspense } from "react";
import { BusBooking } from "./booking";

export const metadata: Metadata = { title: "Select bus seats", robots: { index: false } };

export default function BusBookPage() {
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading seats…</p>}>
      <BusBooking />
    </Suspense>
  );
}
