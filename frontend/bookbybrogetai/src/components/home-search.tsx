"use client";

import { useState } from "react";
import { BusSearchForm } from "@/components/bus-search-form";
import { HotelSearchForm } from "@/components/hotel-search-form";
import { SearchForm } from "@/components/search-form";

type Product = "flights" | "hotels" | "bus";

const tabs: { id: Product; label: string; soon?: boolean; accent: string; icon: React.ReactNode }[] = [
  { id: "flights", label: "Flights", accent: "bg-[#eaf0ff] text-brand", icon: <path d="M21 16v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0V9l-8 5v2l8-2.5V19l-2 1.5V22l3.5-1 3.5 1v-1.5L13 19v-5.5z" /> },
  { id: "hotels", label: "Hotels", soon: true, accent: "bg-[#f1eaff] text-[#7c3aed]", icon: <path d="M3 21V7l9-4 9 4v14M9 21v-5h6v5M8 10h.01M12 10h.01M16 10h.01M8 13h.01M16 13h.01" /> },
  { id: "bus", label: "Bus", accent: "bg-[#e6f7f0] text-[#059669]", icon: <path d="M6 17h12M5 17V6a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v11M5 11h14M7 20v-3M17 20v-3M8 14h.01M16 14h.01" /> },
];

/** Product switcher on the home hero: Flights and Bus live, Hotels as a preview. */
export function HomeSearch() {
  const [tab, setTab] = useState<Product>("flights");
  return (
    <div>
      <div role="tablist" aria-label="What do you want to book?" className="no-scrollbar flex gap-1 overflow-x-auto">
        {tabs.map((t) => {
          const active = tab === t.id;
          return (
            <button
              key={t.id}
              type="button"
              role="tab"
              aria-selected={active}
              onClick={() => setTab(t.id)}
              className={`relative flex shrink-0 items-center gap-2 rounded-t-2xl py-2.5 pl-2.5 pr-4 text-sm font-bold transition sm:pr-6 ${active ? "bg-white text-ink" : "bg-ink/45 text-white/90 backdrop-blur-sm hover:bg-ink/60 hover:text-white"}`}
            >
              <span className={`grid h-8 w-8 place-items-center rounded-xl transition ${active ? t.accent : "bg-white/12"}`}>
              <svg width="17" height="17" viewBox="0 0 24 24" fill={t.id === "flights" ? "currentColor" : "none"} stroke={t.id === "flights" ? "none" : "currentColor"} strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">{t.icon}</svg>
              </span>
              {t.label}
              {t.soon ? <span className={`hidden rounded-full px-2 py-0.5 text-[10px] font-extrabold uppercase tracking-wide sm:inline ${active ? "bg-sun/15 text-sun" : "bg-white/15 text-white"}`}>Soon</span> : null}
            </button>
          );
        })}
      </div>
      {tab === "flights" ? (
        <div className="[&>form]:rounded-tl-none">
          <SearchForm />
        </div>
      ) : tab === "hotels" ? (
        <div className="[&>form]:rounded-tl-none">
          <HotelSearchForm />
        </div>
      ) : (
        <div className="[&>form]:rounded-tl-none">
          <BusSearchForm />
        </div>
      )}
    </div>
  );
}
