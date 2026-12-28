import Image, { type StaticImageData } from "next/image";
import { Icon } from "@/components/icons";
import { clock, longTime, type BusSummary, type Environment } from "@/lib/bus";
import night from "../../public/images/bus.jpg";
import cabin from "../../public/images/buses/cabin.jpg";
import coach from "../../public/images/buses/coach.jpg";
import deck from "../../public/images/buses/double-deck.jpg";
import dusk from "../../public/images/buses/dusk.jpg";

/** The operator sends no pictures, so each bus gets a stock photo that suits its type. It stays the same on every page. */
function photoFor(b: BusSummary): StaticImageData {
  const pool = b.sleeper ? [deck, night] : b.ac ? [coach, night, cabin] : [cabin, dusk, coach];
  let n = 0;
  for (const c of `${b.operator}${b.type}${b.depart}`) n = (n * 31 + c.charCodeAt(0)) >>> 0;
  return pool[n % pool.length];
}

export function BusPhoto({ bus, sizes, className = "" }: { bus: BusSummary; sizes: string; className?: string }) {
  return (
    <div className={`relative overflow-hidden bg-soft ${className}`}>
      <Image src={photoFor(bus)} alt="" fill sizes={sizes} placeholder="blur" className="object-cover transition duration-700 ease-out group-hover:scale-105" />
    </div>
  );
}

/** Shown until real tickets are on sale, so nobody plans a trip around a test. */
export function BusTestNotice({ environment }: { environment: Environment }) {
  if (environment === "production") return null;
  return (
    <p className="flex items-start gap-3 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">
      <Icon name="alert" size={18} className="mt-px shrink-0" />
      <span><b>Preview only.</b> {environment === "mock" ? "These are sample buses, not real ones." : "These buses come from the operator's test system."} No money is taken and tickets are not valid for travel.</span>
    </p>
  );
}

export function BusTimes({ depart, arrive, minutes, large = false }: { depart: string; arrive: string; minutes: number; large?: boolean }) {
  const size = large ? "text-2xl sm:text-3xl" : "text-lg";
  return (
    <div className="flex items-center gap-3">
      <p className={`shrink-0 font-display font-extrabold leading-tight ${size}`}>{depart}</p>
      <div className="min-w-[56px] flex-1 text-center">
        <p className="text-[11px] font-semibold text-muted">{longTime(minutes)}</p>
        <div aria-hidden className="mt-1 flex items-center gap-1 text-brand">
          <span className="h-1.5 w-1.5 shrink-0 rounded-full border border-current" />
          <span className="h-px flex-1 bg-brand/25" />
          <Icon name="bus" size={13} className="shrink-0" />
          <span className="h-px flex-1 bg-brand/25" />
          <span className="h-1.5 w-1.5 shrink-0 rounded-full bg-current" />
        </div>
      </div>
      <p className={`relative shrink-0 font-display font-extrabold leading-tight ${size}`}>
        {arrive}
        {clock(arrive) < clock(depart) ? <span className="absolute right-0 top-full whitespace-nowrap font-sans text-[10px] font-bold text-[#b4530f]">Next day</span> : null}
      </p>
    </div>
  );
}
