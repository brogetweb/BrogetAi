import type { Metadata } from "next";
import { Suspense } from "react";
import { HotelDetail } from "./detail";

export const metadata: Metadata = { title: "Hotel rooms", robots: { index: false } };

type Props = { params: Promise<{ id: string }> };

export default async function HotelPage({ params }: Props) {
  const { id } = await params;
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading hotel…</p>}>
      <HotelDetail hotelId={decodeURIComponent(id)} />
    </Suspense>
  );
}
