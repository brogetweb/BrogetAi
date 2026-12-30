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
  ["headset", "Real help", "support@brogetai.com"],
];

const steps: [string, string][] = [
  ["Search", "Compare fares across airlines. No sign-up needed to look."],
  ["Create your profile", "Name, mobile and email, just once."],
  ["Book and pay", "Add travellers, check the full price with taxes, pay securely."],
  ["Fly", "Your trip and ticket stay in My trips."],
];

const faqs: [string, string][] = [
  ["Do I need an account to search?", "No. Anyone can search flights and buses and compare fares. You create a free profile only when you are ready to book."],
  ["How do I pay?", "Payments go through Razorpay. You can use UPI, debit or credit cards, net banking and wallets. We never see your card details or UPI PIN."],
  ["Is the price I see the price I pay?", "Yes. The full price, with the convenience fee and GST, is shown before you pay. There are no extra charges at the end."],
  ["Where do I find my ticket?", "Every booking is saved in My trips. Open it any time to see the details and download your e-ticket."],
  ["Can I pick my bus seat?", "Yes. Each bus shows a live seat map with lower and upper decks, so you choose the exact seat you want."],
];

const routes: [string, string][] = [["DEL", "BOM"], ["BOM", "GOI"], ["BLR", "DEL"], ["HYD", "BOM"], ["DEL", "CCU"], ["MAA", "BLR"]];
const cityName: Record<string, string> = Object.fromEntries(airports);

/** The page shows tomorrow's date, so the prerendered copy must not outlive the day. */
export const revalidate = 600;

export default function Home() {
  return (
    <>
      <HomeTop
        trust={
          <ul className="mx-auto grid max-w-6xl grid-cols-2 gap-3 px-4 pt-10 sm:gap-4 lg:grid-cols-4">
            {trust.map(([icon, title, copy], i) => (
              <li key={title} data-reveal style={{ "--d": `${i * 70}ms` } as React.CSSProperties}>
                <div className="group flex h-full flex-col gap-3 rounded-2xl border border-line bg-white p-4 transition duration-300 hover:-translate-y-0.5 hover:border-brand/40 hover:shadow-[0_18px_36px_-24px_rgba(11,22,48,.45)] sm:flex-row sm:items-center">
                <span className="grid h-11 w-11 shrink-0 place-items-center rounded-xl bg-[#eaf0ff] text-brand transition duration-300 group-hover:scale-110 group-hover:bg-brand group-hover:text-white"><Icon name={icon} size={22} strokeWidth={1.8} /></span>
                <span className="min-w-0">
                  <span className="block text-sm font-bold">{title}</span>
                  <span className="block break-words text-xs text-muted">{copy}</span>
                </span>
                </div>
              </li>
            ))}
          </ul>
        }
        flightsOnly={
          <>
            <section className="mx-auto max-w-6xl px-4 pt-20 md:pt-24">
              <div data-reveal className="flex flex-wrap items-end justify-between gap-3">
                <div>
                  <p className="text-xs font-bold uppercase tracking-wider text-brand">Popular routes</p>
                  <h2 className="mt-2 text-3xl font-extrabold md:text-4xl">Where India is flying</h2>
                </div>
                <p className="max-w-sm text-sm text-muted">Tap a route to see live fares for the coming days.</p>
              </div>
              <ul className="mt-8 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                {routes.map(([from, to], i) => (
                  <li key={from + to} data-reveal style={{ "--d": `${(i % 3) * 70}ms` } as React.CSSProperties}>
                    <Link href={`/flights?from=${from}&to=${to}&adults=1&cabin=0`} className="lift group flex items-center gap-4 rounded-2xl border border-line bg-white p-4 hover:border-brand/40">
                      <span className="grid h-12 w-12 shrink-0 place-items-center rounded-xl bg-[linear-gradient(140deg,#eaf0ff,#e0f4ff)] text-brand transition duration-300 group-hover:bg-[linear-gradient(140deg,#3a74ff,#0ea5e9)] group-hover:text-white">
                        <Icon name="plane" size={22} className="transition duration-500 group-hover:-translate-y-0.5 group-hover:translate-x-0.5" />
                      </span>
                      <span className="min-w-0 flex-1">
                        <span className="flex items-center gap-2 font-display text-lg font-extrabold">
                          <span className="truncate">{cityName[from]}</span>
                          <Icon name="arrow" size={16} className="shrink-0 text-subtle" />
                          <span className="truncate">{cityName[to]}</span>
                        </span>
                        <span className="block text-xs font-semibold text-muted">{from} to {to} · See fares</span>
                      </span>
                      <Icon name="arrow" size={18} className="shrink-0 text-brand opacity-0 transition duration-300 group-hover:translate-x-1 group-hover:opacity-100" />
                    </Link>
                  </li>
                ))}
              </ul>
            </section>

            <section className="mx-auto grid max-w-6xl items-center gap-10 px-4 pt-20 md:grid-cols-2 md:gap-16 md:pt-28">
              <div data-reveal className="group relative aspect-[4/3] overflow-hidden rounded-3xl md:aspect-[4/5] md:max-h-[540px] md:w-full">
                <Image src={runwayPhoto} alt="Aircraft taxiing in front of an airport terminal" fill placeholder="blur" sizes="(min-width: 768px) 540px, 100vw" className="object-cover transition duration-[1.2s] group-hover:scale-105" />
                <div className="float absolute bottom-5 left-5 flex items-center gap-3 rounded-2xl bg-white/95 px-4 py-3 text-ink shadow-[0_20px_40px_-20px_rgba(11,22,48,.6)] backdrop-blur">
                  <span className="grid h-10 w-10 place-items-center rounded-xl bg-emerald-50 text-emerald-600"><Icon name="check" size={20} strokeWidth={2.4} /></span>
                  <span><span className="block text-sm font-bold">E-ticket in My trips</span><span className="block text-xs text-muted">Download any time</span></span>
                </div>
              </div>
              <div>
                <h2 data-reveal className="text-3xl font-extrabold md:text-4xl">Four steps to take off</h2>
                <ol className="mt-8">
                  {steps.map(([title, copy], i) => (
                    <li key={title} data-reveal style={{ "--d": `${i * 90}ms` } as React.CSSProperties} className="group relative flex gap-5 pb-8 last:pb-0">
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

      <section className="mx-auto max-w-6xl px-4 pt-20 md:pt-28">
        <h2 data-reveal className="text-3xl font-extrabold md:text-4xl">Flights, hotels and buses in one place</h2>
        <div data-reveal className="mt-8 grid gap-4 md:h-[440px] md:grid-cols-[1.5fr_1fr] md:grid-rows-2">
          <PhotoLink href="/flights?from=DEL&to=BOM&adults=1&cabin=0" photo={cloudsPhoto} title="Flights" copy="Fares from every major airline, in India and abroad." action="Search flights" large />
          <PhotoLink href="/hotels" photo={hotelPhoto} title="Hotels" copy="Stays across India with the same profile." action="See the preview" />
          <PhotoLink href="/bus" photo={busPhoto} title="Bus" copy="Pick your seat on the map, across 18,000 cities and towns." action="Book a bus" />
        </div>
      </section>

      <section className="mx-auto grid max-w-6xl gap-8 px-4 pt-20 md:grid-cols-[.8fr_1.2fr] md:gap-14 md:pt-28">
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

      <section className="relative isolate -mb-16 mt-20 overflow-hidden bg-ink text-white md:mt-28">
        <Image src={cloudsPhoto} alt="" fill sizes="100vw" className="-z-10 object-cover object-[50%_62%]" />
        <div aria-hidden className="absolute inset-0 -z-10 bg-[linear-gradient(90deg,rgba(8,18,44,.88),rgba(8,18,44,.45))]" />
        <div data-reveal className="mx-auto max-w-6xl px-4 py-20 md:py-28">
          <p className="font-display text-4xl font-extrabold tracking-tight md:text-5xl">Ready when you are.</p>
          <p className="mt-3 max-w-md text-lg text-white/85">Create your free profile once. Every booking after that is quicker.</p>
          <div className="mt-8 flex flex-wrap gap-3">
            <Link href="/register" className="group btn-sun px-7 py-3.5">Create profile<Icon name="arrow" size={18} className="transition group-hover:translate-x-1" /></Link>
            <Link href="/bus" className="btn border border-white/30 bg-white/10 px-7 py-3.5 text-white backdrop-blur hover:bg-white/20">Book a bus</Link>
          </div>
        </div>
      </section>
    </>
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
