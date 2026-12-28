"use client";

import { useState, type ReactNode } from "react";
import { Icon, type IconName } from "@/components/icons";

/**
 * On results pages phones see one tidy line (route, date, people) with an Edit button,
 * instead of a tall form that pushes the results off screen. Large screens always see the form.
 */
export function SearchSummary({ icon, from, to, detail, children }: { icon: IconName; from: string; to?: string; detail: string; children: ReactNode }) {
  const [open, setOpen] = useState(false);
  return (
    <>
      <div className="lg:hidden">
        <button
          type="button"
          onClick={() => setOpen((v) => !v)}
          aria-expanded={open}
          className="flex w-full items-center gap-3 rounded-2xl border border-line bg-white p-3 text-left shadow-[0_10px_30px_-22px_rgba(11,22,48,.45)] transition active:scale-[.99]"
        >
          <span className="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-[#eaf0ff] text-brand"><Icon name={icon} size={19} /></span>
          <span className="min-w-0 flex-1">
            <span className="flex items-center gap-1.5 font-display text-[15px] font-extrabold">
              <span className="truncate">{from}</span>
              {to ? <><Icon name="arrow" size={14} className="shrink-0 text-subtle" /><span className="truncate">{to}</span></> : null}
            </span>
            <span className="block truncate text-xs font-medium text-muted">{detail}</span>
          </span>
          <span className={`inline-flex shrink-0 items-center gap-1 rounded-lg px-2.5 py-1.5 text-xs font-bold transition ${open ? "bg-ink text-white" : "bg-soft text-brand"}`}>
            {open ? <><Icon name="close" size={13} strokeWidth={2.4} />Close</> : <><Icon name="edit" size={13} />Edit</>}
          </span>
        </button>
        {open ? <div className="pop mt-3">{children}</div> : null}
      </div>
      <div className="hidden lg:block">{children}</div>
    </>
  );
}
