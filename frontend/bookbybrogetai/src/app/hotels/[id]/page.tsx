import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { getHotel } from "@/lib/hotels";
import { HotelDetail } from "./detail";

type Props = { params: Promise<{ id: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const hotel = await getHotel((await params).id);
  return { title: hotel ? `${hotel.name}, ${hotel.city}` : "Hotel not found", robots: { index: false } };
}

export default async function HotelPage({ params }: Props) {
  const hotel = await getHotel((await params).id);
  if (!hotel) notFound();
  return (
    <Suspense fallback={<p className="p-10 text-center text-muted">Loading hotel…</p>}>
      <HotelDetail hotel={hotel} />
    </Suspense>
  );
}
