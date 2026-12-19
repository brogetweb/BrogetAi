import Link from "next/link";
import type { ReactNode } from "react";
import { Icon } from "@/components/icons";

/** Slim bar at the top of every booking page: where you are going, and the way back. */
export function CheckoutTop({ back, backLabel, title, detail }: { back: string; backLabel: string; title: string; detail: string }) {
  return (
    <div className="border-b border-line bg-white">
      <div className="mx-auto flex max-w-6xl items-center gap-3 px-4 py-3">
        <Link href={back} aria-label={backLabel} title={backLabel} className="grid h-10 w-10 shrink-0 place-items-center rounded-xl border border-line text-muted transition hover:border-brand hover:text-brand"><Icon name="arrow" size={17} className="rotate-180" /></Link>
        <div className="min-w-0">
          <h1 className="truncate text-lg font-extrabold leading-tight sm:text-xl">{title}</h1>
          <p className="truncate text-[13px] text-muted">{detail}</p>
        </div>
      </div>
    </div>
  );
}

/** All steps live in one card. Only the current one is open. */
export function Steps({ children }: { children: ReactNode }) {
  return <ol className="divide-y divide-line overflow-hidden rounded-2xl border border-line bg-white shadow-[0_14px_34px_-28px_rgba(11,22,48,.35)]">{children}</ol>;
}

export function Step({ number, title, hint, state, summary, change, aside, children }: { number: number; title: string; hint?: string; state: "done" | "open" | "next"; summary?: string; change?: ReactNode; aside?: ReactNode; children?: ReactNode }) {
  const open = state === "open";
  return (
    <li aria-current={open ? "step" : undefined}>
      <div className={`flex items-center gap-3 px-4 sm:px-5 ${open ? "flex-wrap pb-4 pt-5" : "py-3.5"}`}>
        <span className={`grid h-7 w-7 shrink-0 place-items-center rounded-full text-xs font-bold ${state === "done" ? "bg-emerald-600 text-white" : open ? "bg-brand text-white" : "bg-soft text-muted"}`}>{state === "done" ? <Icon name="check" size={14} strokeWidth={3} /> : number}</span>
        <div className={`min-w-0 flex-1 ${state === "done" ? "sm:flex sm:items-baseline sm:gap-4" : ""}`}>
          <h2 className={open ? "text-lg font-extrabold leading-tight" : `shrink-0 text-sm font-bold sm:w-36 ${state === "next" ? "text-muted" : ""}`}>{title}</h2>
          {open && hint ? <p className="text-[13px] text-muted">{hint}</p> : null}
          {state === "done" && summary ? <p className="truncate text-[13px] text-muted sm:text-sm">{summary}</p> : null}
        </div>
        {state === "done" ? change : open ? aside : null}
      </div>
      {open ? <div className="rise">{children}</div> : null}
    </li>
  );
}

export const changeStyle = "shrink-0 rounded-lg px-2.5 py-1.5 text-[13px] font-bold text-brand transition hover:bg-[#eaf0ff]";

/** Bottom of the open step on large screens. Phones use the pinned bar instead. */
export function StepFooter({ note, children }: { note?: ReactNode; children: ReactNode }) {
  return (
    <div className="hidden items-center justify-between gap-4 border-t border-line bg-soft/60 px-5 py-3.5 lg:flex">
      <div className="min-w-0 text-sm text-muted">{note}</div>
      {children}
    </div>
  );
}

export function SummaryRow({ k, v }: { k: string; v: string }) {
  return (
    <div className="flex justify-between gap-4">
      <dt className="shrink-0 text-muted">{k}</dt>
      <dd className="min-w-0 text-right font-semibold">{v}</dd>
    </div>
  );
}

export function TotalRow({ v }: { v: string }) {
  return <div className="flex items-end justify-between gap-3 border-t border-dashed border-line pt-3"><dt className="font-bold">Total</dt><dd className="font-display text-2xl font-extrabold leading-none">{v}</dd></div>;
}

export function ContactFields({ phone, email, locked = false, onPhone }: { phone: string; email: string; locked?: boolean; onPhone: (value: string) => void }) {
  return (
    <div className="grid gap-x-3 gap-y-4 sm:grid-cols-2">
      <label className="label">Mobile number
        <span className="relative block">
          <span className="pointer-events-none absolute left-3.5 top-1/2 mt-[3px] -translate-y-1/2 text-sm font-semibold text-muted">+91</span>
          <input value={phone} disabled={locked} onChange={(e) => onPhone(e.target.value.replace(/\D/g, "").slice(0, 10))} inputMode="numeric" autoComplete="tel-national" className="field pl-12" />
        </span>
      </label>
      <label className="label">Email<input value={email} disabled className="field bg-soft text-muted" /></label>
    </div>
  );
}
