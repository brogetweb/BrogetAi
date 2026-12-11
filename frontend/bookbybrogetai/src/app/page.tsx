import Image, { type StaticImageData } from "next/image";
import Link from "next/link";
import { HeroDeal } from "@/components/hero-deal";
import { HomeFlights } from "@/components/home-flights";
import { HomeSearch } from "@/components/home-search";
import { Icon, type IconName } from "@/components/icons";
import busPhoto from "../../public/images/bus.jpg";
import wingPhoto from "../../public/images/hero-wing.jpg";
import hotelPhoto from "../../public/images/hotel.jpg";
import runwayPhoto from "../../public/images/runway.jpg";
import cloudsPhoto from "../../public/images/sunset-clouds.jpg";

const trust: [IconName, string, string][] = [
  ["lock", "Secure payments", "UPI, cards and net banking"],
  ["tag", "No hidden charges", "Full price before you pay"],
  ["suitcase", "Trips in one place", "Every booking in My trips"],
  ["headset", "Real help", "support@brogetai.com"],
];

const steps: [string, string][] = [
  ["Search", "Compare fares across airlines. No sign-up needed to look."],
  ["Create your profile", "Name, mobile and email, just once."],
  ["Book and pay", "Add travellers, check the full price with taxes, pay securely."],
  ["Fly", "Your trip and ticket stay in My trips."],
];

/** The page shows tomorrow's date, so the prerendered copy must not outlive the day. */
export const revalidate = 600;

export default function Home() {
  return (
    <>
      <section className="relative isolate bg-ink text-white">
        <Image src={wingPhoto} alt="" fill priority placeholder="blur" sizes="100vw" className="-z-10 object-cover object-[70%_40%]" />
        <div aria-hidden className="absolute inset-0 -z-10 bg-[linear-gradient(90deg,rgba(8,18,44,.9)_0%,rgba(8,18,44,.68)_42%,rgba(8,18,44,.12)_78%)] max-sm:bg-[linear-gradient(180deg,rgba(8,18,44,.82),rgba(8,18,44,.6))]" />
        <div className="mx-auto max-w-6xl px-4 pb-40 pt-14 sm:pb-28 md:pt-24 lg:pb-24">
          <h1 className="max-w-3xl text-balance text-[42px] font-extrabold leading-[1.04] sm:text-6xl md:text-[68px]">Fly anywhere in India at honest fares.</h1>
          <p className="mt-5 max-w-lg text-base leading-7 text-white/85 md:text-lg">Compare every major airline in one search, pick the time that suits you and see the full price before you pay.</p>
          <div className="mt-8"><HeroDeal /></div>
        </div>
      </section>

      <div className="relative z-10 mx-auto -mt-32 max-w-6xl px-4 sm:-mt-20 lg:-mt-16"><HomeSearch /></div>

      <ul className="mx-auto grid max-w-6xl grid-cols-2 gap-x-6 gap-y-6 px-4 pt-10 lg:grid-cols-4">
        {trust.map(([icon, title, copy]) => (
          <li key={title} className="flex flex-col gap-2 sm:flex-row sm:items-center sm:gap-3">
            <Icon name={icon} size={26} strokeWidth={1.7} className="shrink-0 text-brand" />
            <span className="min-w-0">
              <span className="block text-sm font-bold">{title}</span>
              <span className="block break-words text-xs text-muted">{copy}</span>
            </span>
          </li>
        ))}
      </ul>

      <HomeFlights />

      <section className="mx-auto max-w-6xl px-4 pt-20 md:pt-28">
        <h2 className="text-3xl font-extrabold md:text-4xl">Book more than flights</h2>
        <div className="mt-8 grid gap-4 md:h-[440px] md:grid-cols-[1.5fr_1fr] md:grid-rows-2">
          <PhotoLink href="/flights?from=DEL&to=BOM&adults=1&cabin=0" photo={cloudsPhoto} title="Flights" copy="Fares from every major airline, in India and abroad." action="Search flights" large />
          <PhotoLink href="/hotels" photo={hotelPhoto} title="Hotels" copy="Stays across India with the same profile." action="See the preview" />
          <PhotoLink href="/bus" photo={busPhoto} title="Bus" copy="Pick your seat on the map, from 5,900 cities and towns." action="See the preview" />
        </div>
      </section>

      <section className="mx-auto grid max-w-6xl items-center gap-10 px-4 pt-20 md:grid-cols-2 md:gap-16 md:pt-28">
        <div className="relative aspect-[4/3] overflow-hidden rounded-3xl md:aspect-[4/5] md:max-h-[540px] md:w-full">
          <Image src={runwayPhoto} alt="Aircraft taxiing in front of an airport terminal" fill placeholder="blur" sizes="(min-width: 768px) 540px, 100vw" className="object-cover" />
        </div>
        <div>
          <h2 className="text-3xl font-extrabold md:text-4xl">Four steps to take off</h2>
          <ol className="mt-8">
            {steps.map(([title, copy], i) => (
              <li key={title} className="relative flex gap-5 pb-8 last:pb-0">
                {i < steps.length - 1 ? <span aria-hidden className="absolute bottom-0 left-5 top-10 w-px bg-brand/25" /> : null}
                <span className="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-brand font-display font-extrabold text-white">{i + 1}</span>
                <div className="pt-1">
                  <p className="font-display text-xl font-extrabold">{title}</p>
                  <p className="mt-1 leading-6 text-muted">{copy}</p>
                </div>
              </li>
            ))}
          </ol>
        </div>
      </section>

      <section className="relative isolate -mb-16 mt-20 overflow-hidden bg-ink text-white md:mt-28">
        <Image src={cloudsPhoto} alt="" fill sizes="100vw" className="-z-10 object-cover object-[50%_62%]" />
        <div aria-hidden className="absolute inset-0 -z-10 bg-[linear-gradient(90deg,rgba(8,18,44,.88),rgba(8,18,44,.45))]" />
        <div className="mx-auto max-w-6xl px-4 py-20 md:py-28">
          <p className="font-display text-4xl font-extrabold tracking-tight md:text-5xl">Ready when you are.</p>
          <p className="mt-3 max-w-md text-lg text-white/85">Create your free profile once. Every booking after that is quicker.</p>
          <div className="mt-8 flex flex-wrap gap-3">
            <Link href="/register" className="btn-sun px-7 py-3.5">Create profile</Link>
            <Link href="/flights?from=DEL&to=BOM&adults=1&cabin=0" className="btn border border-white/40 px-7 py-3.5 text-white hover:bg-white/10">Browse flights</Link>
          </div>
        </div>
      </section>
    </>
  );
}

function PhotoLink({ href, photo, title, copy, action, large = false }: { href: string; photo: StaticImageData; title: string; copy: string; action: string; large?: boolean }) {
  return (
    <Link href={href} className={`group relative isolate flex min-h-[200px] flex-col justify-end overflow-hidden rounded-3xl p-6 text-white ${large ? "min-h-[280px] md:row-span-2 md:p-8" : "md:min-h-0"}`}>
      <Image src={photo} alt="" fill placeholder="blur" sizes={large ? "(min-width: 768px) 660px, 100vw" : "(min-width: 768px) 440px, 100vw"} className="-z-20 object-cover transition duration-500 group-hover:scale-105 motion-reduce:transition-none" />
      <span aria-hidden className="absolute inset-0 -z-10 bg-[linear-gradient(0deg,rgba(8,18,44,.88),rgba(8,18,44,.05)_75%)]" />
      <span className={`font-display font-extrabold ${large ? "text-4xl" : "text-2xl"}`}>{title}</span>
      <span className="mt-1 text-sm text-white/85">{copy}</span>
      <span className="mt-3 inline-flex items-center gap-2 text-sm font-bold">{action}{large ? <Icon name="arrow" size={16} className="transition group-hover:translate-x-1" /> : null}</span>
    </Link>
  );
}
