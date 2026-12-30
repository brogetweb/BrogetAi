import Image, { type StaticImageData } from "next/image";
import Link from "next/link";
import { HomeTop } from "@/components/home-top";
import { Icon, type IconName } from "@/components/icons";
import { airports } from "@/lib/api";
import busPhoto from "../../public/images/bus.jpg";
import hotelPhoto from "../../public/images/hotel.jpg";
import runwayPhoto from "../../public/images/runway.jpg";
import cloudsPhoto from "../../public/images/sunset-clouds.jpg";

const trust: [IconName, string, string][] = [
  ["lock", "Secure payments", "UPI, cards and net banking"],
  ["tag", "No hidden charges", "Full price before you pay"],
  ["suitcase", "Trips in one place", "Every booking in My trips"],
  ["headset", "Real help", "A person replies to every mail"],
];

const steps: [string, string][] = [
  ["Search", "Compare fares across airlines. No sign-up needed to look."],
  ["Create your profile", "Name, mobile and email, just once."],
  ["Book and pay", "Add travellers, check the full price with taxes, pay securely."],
  ["Travel", "Tickets and hotel vouchers stay in My trips."],
];

const faqs: [string, string][] = [
  ["Do I need an account to search?", "No. Anyone can search flights and buses and compare fares. You create a free profile only when you are ready to book."],
  ["How do I pay?", "Payments go through Razorpay. You can use UPI, debit or credit cards, net banking and wallets. We never see your card details or UPI PIN."],
  ["Is the price I see the price I pay?", "Yes. The full price, with the convenience fee and GST, is shown before you pay. There are no extra charges at the end."],
  ["Where do I find my ticket?", "Every booking is saved in My trips. Open it any time to see the details and download your e-ticket."],
  ["Can I pick my bus seat?", "Yes. Each bus shows a live seat map with lower and upper decks, so you choose the exact seat you want."],
  ["Can I cancel a hotel booking?", "Yes, from My trips. Any charge set by the hotel is taken from the refund. Our convenience fee is not refunded."],
];

const routes: [string, string][] = [["DEL", "BOM"], ["BOM", "GOI"], ["BLR", "DEL"], ["HYD", "BOM"], ["DEL", "CCU"], ["MAA", "BLR"]];
const cityName: Record<string, string> = Object.fromEntries(airports);
const stays: [string, string][] = [["Goa", "Goa,Goa,India"], ["Mumbai", "Mumbai,Maharashtra,India"], ["Jaipur", "Jaipur,Rajasthan,India"], ["Udaipur", "Udaipur,Rajasthan,India"], ["Bengaluru", "Bengaluru,Karnataka,India"], ["New Delhi", "New delhi,Delhi,India"]];
const busRoutes: [string, string, string, string][] = [["4", "Mumbai", "51", "Pune"], ["3", "Hyderabad", "7", "Bangalore"], ["51", "Pune", "102", "Goa"], ["7", "Bangalore", "6", "Chennai"], ["344", "Delhi", "241", "Jaipur"], ["242", "Ahmedabad", "4", "Mumbai"]];
/** Tomorrow in India; the page is rebuilt every ten minutes, so this stays right. */
const tomorrow = () => new Date(Date.now() + 5.5 * 3_600_000 + 86_400_000).toISOString().slice(0, 10);

/** The page shows tomorrow's date, so the prerendered copy must not outlive the day. */
export const revalidate = 600;

export default function Home() {
  return (
    <>
      <HomeTop
        trust={
          <ul className="mx-auto grid max-w-6xl grid-cols-2 gap-2.5 px-4 pt-6 sm:gap-4 sm:pt-8 lg:grid-cols-4">
            {trust.map(([icon, title, copy], i) => (
              <li key={title} data-reveal style={{ "--d": `${i * 70}ms` } as React.CSSProperties}>
                <div className="group flex h-full items-center gap-2.5 rounded-2xl border border-line bg-white p-3 transition duration-300 hover:-translate-y-0.5 hover:border-brand/40 hover:shadow-[0_18px_36px_-24px_rgba(11,22,48,.45)] sm:gap-3 sm:p-4">
                <span className="grid h-9 w-9 shrink-0 place-items-center rounded-xl bg-[#eaf0ff] text-brand transition duration-300 group-hover:scale-110 group-hover:bg-brand group-hover:text-white sm:h-11 sm:w-11"><Icon name={icon} size={20} strokeWidth={1.8} /></span>
                <span className="min-w-0">
                  <span className="block text-[13px] font-bold leading-tight sm:text-sm">{title}</span>
                  <span className="mt-0.5 block break-words text-[11px] leading-snug text-muted sm:text-xs">{copy}</span>
                </span>
                </div>
              </li>
            ))}
          </ul>
        }
        flightsOnly={
          <>
            <section className="mx-auto grid max-w-6xl items-center gap-8 px-4 pt-14 md:grid-cols-2 md:gap-12 md:pt-20">
              <div data-reveal className="group relative aspect-[16/10] overflow-hidden rounded-3xl md:aspect-[5/5] md:max-h-[460px] md:w-full">
                <Image src={runwayPhoto} alt="Aircraft taxiing in front of an airport terminal" fill placeholder="blur" sizes="(min-width: 768px) 540px, 100vw" className="object-cover transition duration-[1.2s] group-hover:scale-105" />
                <div className="float absolute bottom-5 left-5 flex items-center gap-3 rounded-2xl bg-white/95 px-4 py-3 text-ink shadow-[0_20px_40px_-20px_rgba(11,22,48,.6)] backdrop-blur">
                  <span className="grid h-10 w-10 place-items-center rounded-xl bg-emerald-50 text-emerald-600"><Icon name="check" size={20} strokeWidth={2.4} /></span>
                  <span><span className="block text-sm font-bold">E-ticket in My trips</span><span className="block text-xs text-muted">Download any time</span></span>
                </div>
              </div>
              <div>
                <h2 data-reveal className="text-3xl font-extrabold md:text-4xl">Book in four easy steps</h2>
                <ol className="mt-6">
                  {steps.map(([title, copy], i) => (
                    <li key={title} data-reveal style={{ "--d": `${i * 90}ms` } as React.CSSProperties} className="group relative flex gap-4 pb-6 last:pb-0">
                      {i < steps.length - 1 ? <span aria-hidden className="absolute bottom-0 left-5 top-10 w-px bg-[linear-gradient(180deg,rgba(29,91,255,.45),rgba(29,91,255,.1))]" /> : null}
                      <span className="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-[linear-gradient(140deg,#3a74ff,#1d5bff)] font-display font-extrabold text-white shadow-[0_10px_20px_-10px_rgba(29,91,255,.9)] transition duration-300 group-hover:scale-110">{i + 1}</span>
                      <div className="pt-1">
                        <p className="font-display text-xl font-extrabold">{title}</p>
                        <p className="mt-1 leading-6 text-muted">{copy}</p>
                      </div>
                    </li>
                  ))}
                </ol>
              </div>
            </section>
          </>
        }
      />

      <section className="mx-auto max-w-6xl px-4 pt-14 md:pt-20">
        <div data-reveal className="flex flex-wrap items-end justify-between gap-2">
          <div>
            <p className="text-xs font-bold uppercase tracking-wider text-brand">Popular right now</p>
            <h2 className="mt-2 text-3xl font-extrabold md:text-4xl">Where India is going</h2>
          </div>
          <p className="max-w-sm text-sm text-muted">One tap shows live fares, rooms and seats.</p>
        </div>
        <div className="mt-6 grid gap-4 lg:grid-cols-3">
          <Explore icon="plane" title="Flights" links={routes.map(([from, to]) => ({ href: `/flights?from=${from}&to=${to}&adults=1&cabin=0`, label: <>{cityName[from]}<Icon name="arrow" size={14} className="shrink-0 text-subtle" />{cityName[to]}</>, note: `${from} to ${to}` }))} />
          <Explore icon="hotel" title="Hotels" links={stays.map(([name, label]) => ({ href: `/hotels?${new URLSearchParams({ place: label, name })}`, label: <>Hotels in {name}</>, note: label.split(",")[1] }))} />
          <Explore icon="bus" title="Buses" links={busRoutes.map(([from, fromName, to, toName]) => ({ href: `/bus?${new URLSearchParams({ from, to, date: tomorrow(), fromName, toName })}`, label: <>{fromName}<Icon name="arrow" size={14} className="shrink-0 text-subtle" />{toName}</>, note: "Pick your seat" }))} />
        </div>
      </section>

      <section className="mx-auto max-w-6xl px-4 pt-14 md:pt-20">
        <h2 data-reveal className="text-3xl font-extrabold md:text-4xl">Flights, hotels and buses in one place</h2>
        <div data-reveal className="mt-6 grid gap-4 md:h-[400px] md:grid-cols-[1.5fr_1fr] md:grid-rows-2">
          <PhotoLink href="/flights?from=DEL&to=BOM&adults=1&cabin=0" photo={cloudsPhoto} title="Flights" copy="Fares from every major airline, in India and abroad." action="Search flights" large />
          <PhotoLink href="/hotels" photo={hotelPhoto} title="Hotels" copy="Compare rooms and prices in cities across India." action="Find a stay" />
          <PhotoLink href="/bus" photo={busPhoto} title="Bus" copy="Pick your seat on the map, across 18,000 cities and towns." action="Book a bus" />
        </div>
      </section>

      <section className="mx-auto grid max-w-6xl gap-6 px-4 pt-14 md:grid-cols-[.8fr_1.2fr] md:gap-12 md:pt-20">
        <div data-reveal>
          <p className="text-xs font-bold uppercase tracking-wider text-brand">Questions</p>
          <h2 className="mt-2 text-3xl font-extrabold md:text-4xl">Good to know</h2>
          <p className="mt-3 max-w-sm text-muted">Still stuck? Write to <a href="mailto:support@brogetai.com" className="font-semibold text-brand hover:underline">support@brogetai.com</a> and a real person will reply.</p>
        </div>
        <div className="space-y-3">
          {faqs.map(([q, a], i) => (
            <details key={q} data-reveal style={{ "--d": `${i * 60}ms` } as React.CSSProperties} className="group rounded-2xl border border-line bg-white transition-shadow open:shadow-[0_18px_36px_-26px_rgba(11,22,48,.45)]">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-4 px-5 py-4 font-display text-[15px] font-extrabold [&::-webkit-details-marker]:hidden">
                {q}
                <span className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-soft text-brand transition duration-300 group-open:rotate-45 group-open:bg-brand group-open:text-white">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14" /></svg>
                </span>
              </summary>
              <p className="rise px-5 pb-5 text-sm leading-6 text-muted">{a}</p>
            </details>
          ))}
        </div>
      </section>

      <section className="relative isolate -mb-16 mt-14 overflow-hidden bg-ink text-white md:mt-20">
        <Image src={cloudsPhoto} alt="" fill sizes="100vw" className="-z-10 object-cover object-[50%_62%]" />
        <div aria-hidden className="absolute inset-0 -z-10 bg-[linear-gradient(90deg,rgba(8,18,44,.88),rgba(8,18,44,.45))]" />
        <div data-reveal className="mx-auto max-w-6xl px-4 py-14 md:py-20">
          <p className="font-display text-4xl font-extrabold tracking-tight md:text-5xl">Ready when you are.</p>
          <p className="mt-3 max-w-md text-lg text-white/85">Create your free profile once. Every booking after that is quicker.</p>
          <div className="mt-8 flex flex-wrap gap-3">
            <Link href="/register" className="group btn-sun px-7 py-3.5">Create profile<Icon name="arrow" size={18} className="transition group-hover:translate-x-1" /></Link>
            <Link href="/hotels" className="btn border border-white/30 bg-white/10 px-7 py-3.5 text-white backdrop-blur hover:bg-white/20">Find a hotel</Link>
          </div>
        </div>
      </section>
    </>
  );
}

function Explore({ icon, title, links }: { icon: IconName; title: string; links: { href: string; label: React.ReactNode; note: string }[] }) {
  return (
    <div data-reveal className="rounded-2xl border border-line bg-white p-2 shadow-[0_14px_34px_-32px_rgba(11,22,48,.5)]">
      <p className="flex items-center gap-2.5 px-3 pb-2 pt-3 font-display text-lg font-extrabold">
        <span className="grid h-9 w-9 place-items-center rounded-xl bg-[linear-gradient(140deg,#eaf0ff,#e0f4ff)] text-brand"><Icon name={icon} size={18} /></span>
        {title}
      </p>
      <ul>
        {links.map((l) => (
          <li key={l.href}>
            <Link href={l.href} className="group flex items-center gap-3 rounded-xl px-3 py-2.5 transition hover:bg-soft">
              <span className="min-w-0 flex-1">
                <span className="flex items-center gap-1.5 truncate text-[15px] font-bold">{l.label}</span>
                <span className="block text-xs text-muted">{l.note}</span>
              </span>
              <Icon name="arrow" size={16} className="shrink-0 text-subtle transition group-hover:translate-x-1 group-hover:text-brand" />
            </Link>
          </li>
        ))}
      </ul>
    </div>
  );
}

function PhotoLink({ href, photo, title, copy, action, large = false }: { href: string; photo: StaticImageData; title: string; copy: string; action: string; large?: boolean }) {
  return (
    <Link href={href} className={`group relative isolate flex min-h-[200px] flex-col justify-end overflow-hidden rounded-3xl p-6 text-white transition duration-500 hover:shadow-[0_30px_60px_-30px_rgba(11,22,48,.7)] ${large ? "min-h-[280px] md:row-span-2 md:p-8" : "md:min-h-0"}`}>
      <Image src={photo} alt="" fill placeholder="blur" sizes={large ? "(min-width: 768px) 660px, 100vw" : "(min-width: 768px) 440px, 100vw"} className="-z-20 object-cover transition duration-[1.2s] ease-out group-hover:scale-110 motion-reduce:transition-none" />
      <span aria-hidden className="absolute inset-0 -z-10 bg-[linear-gradient(0deg,rgba(8,18,44,.88),rgba(8,18,44,.05)_75%)]" />
      <span className={`font-display font-extrabold ${large ? "text-4xl" : "text-2xl"}`}>{title}</span>
      <span className="mt-1 text-sm text-white/85">{copy}</span>
      <span className="mt-3 inline-flex items-center gap-2 text-sm font-bold">{action}<Icon name="arrow" size={16} className="transition group-hover:translate-x-1" /></span>
    </Link>
  );
}
