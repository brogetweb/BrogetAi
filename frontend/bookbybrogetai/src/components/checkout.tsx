import Link from "next/link";
import type { ReactNode } from "react";
import { Icon } from "@/components/icons";

/** Slim bar at the top of every booking page: where you are going, the way back, and how far along you are. */
export function CheckoutTop({ back, backLabel, title, detail, steps, current = 0 }: { back: string; backLabel: string; title: string; detail: string; steps?: string[]; current?: number }) {
  const pct = steps?.length ? Math.round((Math.min(current, steps.length - 1) / (steps.length - 1 || 1)) * 100) : 0;
  return (
    <div className="relative border-b border-line bg-white">
      <div className="mx-auto flex max-w-6xl items-center gap-3 px-4 py-3">
        <Link href={back} aria-label={backLabel} title={backLabel} className="grid h-10 w-10 shrink-0 place-items-center rounded-xl border border-line text-muted transition hover:-translate-x-0.5 hover:border-brand hover:text-brand"><Icon name="arrow" size={17} className="rotate-180" /></Link>
        <div className="min-w-0 flex-1">
          <h1 className="truncate text-lg font-extrabold leading-tight sm:text-xl">{title}</h1>
          <p className="truncate text-[13px] text-muted">{detail}</p>
        </div>
        {steps?.length ? (
          <ol aria-label="Booking progress" className="hidden items-center gap-2 md:flex">
            {steps.map((label, i) => {
              const done = i < current;
              const on = i === current;
              return (
                <li key={label} className="flex items-center gap-2">
                  {i ? <span aria-hidden className={`h-px w-6 transition-colors duration-500 ${done || on ? "bg-brand" : "bg-line"}`} /> : null}
                  <span aria-current={on ? "step" : undefined} className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-bold transition duration-300 ${on ? "bg-brand text-white shadow-[0_8px_18px_-10px_rgba(29,91,255,.9)]" : done ? "bg-emerald-50 text-emerald-700" : "bg-soft text-subtle"}`}>
                    {done ? <Icon name="check" size={12} strokeWidth={3} /> : <span className="tabular-nums">{i + 1}</span>}
                    {label}
                  </span>
                </li>
              );
            })}
          </ol>
        ) : null}
      </div>
      {steps?.length ? (
        <>
          <p className="mx-auto max-w-6xl px-4 pb-2 text-xs font-semibold text-muted md:hidden">Step {Math.min(current, steps.length - 1) + 1} of {steps.length} · <span className="text-ink">{steps[Math.min(current, steps.length - 1)]}</span></p>
          <span aria-hidden className="absolute inset-x-0 bottom-0 h-0.5 bg-line/60">
            <span className="block h-full bg-[linear-gradient(90deg,#3a74ff,#0ea5e9)] transition-[width] duration-700 ease-out" style={{ width: `${Math.max(pct, 6)}%` }} />
          </span>
        </>
      ) : null}
    </div>
  );
}

/** Small reassurance line under the booking steps. */
type TrustItem = [Parameters<typeof Icon>[0]["name"], string];
const defaultTrust: TrustItem[] = [["shield", "Secured by Razorpay"], ["tag", "Taxes included, no hidden fees"], ["suitcase", "E-ticket in My trips"]];

export function TrustRow({ items = defaultTrust }: { items?: TrustItem[] }) {
  return (
    <ul className="mt-4 flex flex-wrap items-center gap-x-5 gap-y-2 px-1 text-xs font-semibold text-muted">
      {items.map(([icon, text]) => <li key={text} className="inline-flex items-center gap-1.5"><Icon name={icon} size={14} className="text-emerald-600" />{text}</li>)}
    </ul>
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
        <span className={`grid h-7 w-7 shrink-0 place-items-center rounded-full text-xs font-bold transition duration-300 ${state === "done" ? "bg-emerald-600 text-white" : open ? "bg-brand text-white ring-4 ring-brand/15" : "bg-soft text-muted"}`}>{state === "done" ? <Icon name="check" size={14} strokeWidth={3} /> : number}</span>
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
