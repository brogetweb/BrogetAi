"use client";

import { useEffect, useState, useSyncExternalStore, type ReactNode } from "react";
import { createPortal } from "react-dom";

const noop = () => () => {};

/**
 * The pay bar pinned to the bottom of the screen on phones and tablets.
 * It is rendered straight into <body>, so no parent layout or animation can unpin it,
 * it clears the iPhone home bar, and it steps aside while the keyboard is open
 * so it never covers the field being typed in.
 */
export function MobileBar({ children }: { children: ReactNode }) {
  const mounted = useSyncExternalStore(noop, () => true, () => false);
  const [typing, setTyping] = useState(false);

  useEffect(() => {
    const isField = (el: EventTarget | null) => el instanceof HTMLElement && el.matches("input:not([type=checkbox]):not([type=radio]):not([type=button]), textarea, select, [contenteditable=true]");
    const onIn = (e: FocusEvent) => setTyping(isField(e.target));
    const onOut = (e: FocusEvent) => setTyping(isField(e.relatedTarget));
    document.addEventListener("focusin", onIn);
    document.addEventListener("focusout", onOut);
    return () => {
      document.removeEventListener("focusin", onIn);
      document.removeEventListener("focusout", onOut);
    };
  }, []);

  if (!mounted) return null;
  return createPortal(
    <div
      className={`fixed inset-x-0 bottom-0 z-40 border-t border-line bg-white/95 px-4 pt-3 shadow-[0_-10px_30px_-18px_rgba(11,22,48,.35)] backdrop-blur transition-transform duration-200 lg:hidden ${typing ? "pointer-events-none translate-y-full" : ""}`}
      style={{ paddingBottom: "max(0.75rem, env(safe-area-inset-bottom))" }}
    >
      <div className="mx-auto max-w-6xl">{children}</div>
    </div>,
    document.body,
  );
}
