"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";

/**
 * Watches every element marked `data-reveal` and fades it in when it scrolls into view.
 * Elements already on screen are shown at once, so the first paint never flashes.
 */
export function RevealRoot() {
  const path = usePathname();
  useEffect(() => {
    const root = document.documentElement;
    if (!("IntersectionObserver" in window)) return;
    const seen = new WeakSet<Element>();
    const io = new IntersectionObserver(
      (entries) => {
        for (const e of entries) {
          if (!e.isIntersecting) continue;
          e.target.classList.add("in");
          io.unobserve(e.target);
        }
      },
      { rootMargin: "0px 0px -8% 0px", threshold: 0.08 },
    );
    const scan = () => {
      document.querySelectorAll("[data-reveal]:not(.in)").forEach((el) => {
        if (seen.has(el)) return;
        seen.add(el);
        const box = el.getBoundingClientRect();
        if (!root.classList.contains("reveal-ready") && box.top < window.innerHeight && box.bottom > 0) el.classList.add("in");
        else io.observe(el);
      });
    };
    scan();
    root.classList.add("reveal-ready");
    const mo = new MutationObserver(scan);
    mo.observe(document.body, { childList: true, subtree: true });
    return () => {
      io.disconnect();
      mo.disconnect();
    };
  }, [path]);
  return null;
}
