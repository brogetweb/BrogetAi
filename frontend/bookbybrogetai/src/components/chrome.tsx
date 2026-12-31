"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { AuthDrawer, openAuth } from "@/components/auth-drawer";
import { session, type Traveller } from "@/lib/api";
import { setHomeTab, useHomeTab } from "@/lib/home-tab";
import { Icon, type IconName } from "@/components/icons";

export function useTraveller() {
  const [user, setUser] = useState<Traveller | null>(null);
  const [ready, setReady] = useState(false);
  useEffect(() => {
    const sync = () => {
      setUser(session.token() ? session.user() : null);
      setReady(true);
    };
    sync();
    window.addEventListener("bbb-auth", sync);
    window.addEventListener("storage", sync);
    return () => {
      window.removeEventListener("bbb-auth", sync);
      window.removeEventListener("storage", sync);
    };
  }, []);
  return { user, ready };
}

/** Book by Broget AI app mark (B1): the same art as the favicon and app icon. */
export function LogoMark({ size = 36, className = "" }: { size?: number; className?: string }) {
  return (
    <svg width={size} height={size} viewBox="0 0 512 512" aria-hidden="true" className={`shrink-0 rounded-[22%] ${className}`}>
      <defs>
        <linearGradient id="b1-mark-g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="512" y2="512">
          <stop offset="0" stopColor="#0B1F3A" />
          <stop offset="1" stopColor="#0066FF" />
        </linearGradient>
      </defs>
      <rect width="512" height="512" rx="116" fill="url(#b1-mark-g)" />
      <path d="M176 128H276C326 128 356 154 356 194C356 220 342 240 320 250C350 259 368 282 368 314C368 360 332 384 276 384H176ZM228 172V234H268C288 234 300 223 300 203C300 183 288 172 268 172ZM228 276V340H274C296 340 310 328 310 308C310 288 296 276 274 276Z" fill="#fff" fillRule="evenodd" transform="translate(0 -14)" />
      <path d="M104 404C196 446 330 420 420 318" stroke="#FF7A00" strokeWidth="26" fill="none" strokeLinecap="round" />
    </svg>
  );
}

export function Logo({ light = false }: { light?: boolean }) {
  return (
    <Link href="/" className="group flex items-center gap-2.5">
      <LogoMark className="shadow-[0_8px_18px_-8px_rgba(0,102,255,.8)] transition duration-300 group-hover:-rotate-6 group-hover:scale-105" />
      <span className={`font-display text-base font-extrabold leading-none sm:text-lg ${light ? "text-white" : "text-ink"}`}>
        Book<span className="text-brand">by</span>Broget<span className={light ? "text-white/60" : "text-subtle"}> AI</span>
      </span>
    </Link>
  );
}

export function Header() {
  const { user } = useTraveller();
  const path = usePathname();
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const homeTab = useHomeTab();
  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 8);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);
  // On the home page the highlight follows the search tab that is open.
  const here = path === "/" && homeTab !== "flights" ? `/${homeTab}` : path;
  const active = (href: string) => (href === "/" ? here === "/" || here.startsWith("/flights") || here.startsWith("/book") : here.startsWith(href));
  return (
    <header className={`sticky top-0 z-40 border-b bg-white/90 backdrop-blur-xl transition-shadow duration-300 ${scrolled ? "border-line shadow-[0_10px_30px_-22px_rgba(11,22,48,.45)]" : "border-line/80"}`}>
      <div className="mx-auto flex h-[64px] max-w-6xl items-center gap-3 px-4 sm:h-[70px] sm:gap-6">
        <Logo />
        <nav aria-label="Main" className="mx-auto hidden items-center gap-1 rounded-2xl border border-line/70 bg-soft/70 p-1 lg:flex">
          {NAV.map((item) => {
            const on = active(item.href);
            return (
              <Link key={item.href} href={item.href} onClick={() => item.href === "/" && setHomeTab("flights")} aria-current={on ? "page" : undefined} className={`flex items-center gap-2 rounded-xl py-1.5 pl-1.5 pr-3.5 text-sm font-bold transition ${on ? `bg-white shadow-[0_6px_16px_-10px_rgba(11,22,48,.45)] ${item.text}` : "text-muted hover:bg-white/70 hover:text-ink"}`}>
                <span className={`grid h-7 w-7 place-items-center rounded-lg transition ${on ? `${item.tint} ${item.text}` : "text-subtle"}`}><Icon name={item.icon} size={16} /></span>
                {item.label}
                {item.soon ? <span className="rounded-full bg-sun/12 px-1.5 py-0.5 text-[9px] font-extrabold uppercase tracking-wide text-sun">Soon</span> : null}
              </Link>
            );
          })}
        </nav>
        <div className="ml-auto flex items-center gap-2 lg:ml-0">
          {user ? (
            <div className="relative">
              <button type="button" onClick={() => setOpen((v) => !v)} className="flex items-center gap-2 rounded-xl border border-line bg-white py-1 pl-1 pr-3 text-sm font-semibold hover:bg-soft">
                <span className="grid h-8 w-8 place-items-center rounded-lg bg-[linear-gradient(140deg,#3a74ff,#0ea5e9)] text-xs font-bold text-white">{(user.name || user.email || "U").slice(0, 1).toUpperCase()}</span>
                <span className="hidden max-w-[120px] truncate sm:block">{(user.name || user.email || "").split(" ")[0]}</span>
              </button>
              {open ? (
                <>
                  <button type="button" aria-label="Close menu" className="fixed inset-0 cursor-default" onClick={() => setOpen(false)} />
                  <div className="card pop absolute right-0 z-10 mt-2 w-56 p-2">
                    <p className="truncate px-3 pb-2 pt-1 text-xs text-subtle">{user.email}</p>
                    <Link href="/profile" onClick={() => setOpen(false)} className="block rounded-lg px-3 py-2 text-sm font-semibold hover:bg-soft">My profile</Link>
                    <Link href="/trips" onClick={() => setOpen(false)} className="block rounded-lg px-3 py-2 text-sm font-semibold hover:bg-soft">My trips</Link>
                    <button type="button" onClick={() => { session.clear(); setOpen(false); router.push("/"); }} className="block w-full rounded-lg px-3 py-2 text-left text-sm font-semibold text-red-600 hover:bg-red-50">Log out</button>
                  </div>
                </>
              ) : null}
            </div>
          ) : (
            <>
              <button type="button" onClick={() => openAuth("login")} className="btn-ghost hidden sm:inline-flex">Log in</button>
              <button type="button" onClick={() => openAuth("register")} className="btn-primary px-3 text-xs sm:px-4 sm:text-sm">Create profile</button>
            </>
          )}
        </div>
      </div>
      <AuthDrawer />
      <nav aria-label="Main mobile" className="grid grid-cols-4 gap-1 px-3 pb-2.5 lg:hidden">
        {NAV.map((item) => {
          const on = active(item.href);
          return (
            <Link key={item.href} href={item.href} onClick={() => item.href === "/" && setHomeTab("flights")} aria-current={on ? "page" : undefined} className={`relative flex flex-col items-center gap-0.5 rounded-xl py-1.5 text-[11.5px] font-bold transition ${on ? `${item.tint} ${item.text}` : "text-muted active:bg-soft"}`}>
              <Icon name={item.icon} size={19} />
              <span className="whitespace-nowrap">{item.label}</span>
              {item.soon ? <span aria-hidden className="absolute right-[18%] top-1 h-1.5 w-1.5 rounded-full bg-sun" /> : null}
            </Link>
          );
        })}
      </nav>
    </header>
  );
}

/** Main sections. Each product has its own accent so it is easy to tell where you are. */
const NAV: { href: string; label: string; icon: IconName; text: string; tint: string; soon?: boolean }[] = [
  { href: "/", label: "Flights", icon: "plane", text: "text-brand", tint: "bg-[#eaf0ff]" },
  { href: "/hotels", label: "Hotels", icon: "hotel", text: "text-[#7c3aed]", tint: "bg-[#f1eaff]" },
  { href: "/bus", label: "Bus", icon: "bus", text: "text-[#059669]", tint: "bg-[#e6f7f0]" },
  { href: "/trips", label: "My trips", icon: "suitcase", text: "text-[#c2410c]", tint: "bg-[#fff1e8]" },
];

export function Footer() {
  const year = new Date().getFullYear();
  return (
    <footer className="mt-16 bg-ink text-white/60">
      <div className="mx-auto grid max-w-6xl grid-cols-2 gap-x-6 gap-y-10 px-5 py-12 md:grid-cols-[1.6fr_1fr_1fr] md:px-4">
        <div className="col-span-2 md:col-span-1">
          <Logo light />
          <p className="mt-4 max-w-sm text-sm leading-6">Flights, buses and hotels. Create your profile once, then book in a few taps and keep every trip in one place.</p>
          <div className="mt-5 flex flex-wrap gap-2 text-xs font-semibold text-white/80">
            <span className="inline-flex items-center gap-1.5 rounded-full bg-white/8 px-3 py-1.5"><Icon name="shield" size={13} className="text-emerald-400" />Payments by Razorpay</span>
            <span className="inline-flex items-center gap-1.5 rounded-full bg-white/8 px-3 py-1.5"><Icon name="bolt" size={13} className="text-sky-400" />Instant e-tickets</span>
          </div>
        </div>
        <FooterLinks title="Book" links={[["/", "Search flights"], ["/bus", "Bus tickets"], ["/hotels", "Hotels"], ["/trips", "My trips"], ["/profile", "My profile"]]} />
        <FooterLinks title="Company" links={[["https://www.brogetai.com", "Broget AI"], ["https://www.brogetai.com/terms", "Terms"], ["https://www.brogetai.com/privacy", "Privacy"]]} />
      </div>
      <div className="border-t border-white/10">
        <div className="mx-auto flex max-w-6xl flex-col items-center gap-2 px-5 py-5 text-xs sm:flex-row sm:justify-between md:px-4">
          <p>© {year} Broget AI Private Limited</p>
          <p className="text-white/40">Made in India</p>
        </div>
      </div>
    </footer>
  );
}

function FooterLinks({ title, links }: { title: string; links: [string, string][] }) {
  return (
    <div className="text-sm">
      <p className="font-display font-bold text-white">{title}</p>
      <ul className="mt-3 space-y-2.5">
        {links.map(([href, label]) => (
          <li key={href}>{href.startsWith("http") ? <a href={href} className="transition hover:text-white">{label}</a> : <Link href={href} className="transition hover:text-white">{label}</Link>}</li>
        ))}
      </ul>
    </div>
  );
}

/** Sends signed-out users to log in, then back here. */
export function useRequireAuth() {
  const { user, ready } = useTraveller();
  const router = useRouter();
  const path = usePathname();
  useEffect(() => {
    if (ready && !user) router.replace(`/login?next=${encodeURIComponent(path)}`);
  }, [ready, user, router, path]);
  return { user, ready };
}
