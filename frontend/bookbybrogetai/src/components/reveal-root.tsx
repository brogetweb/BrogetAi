"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";

/**
 * Fades in every element marked `data-reveal` once it reaches the screen.
 * A scroll check (not only IntersectionObserver) makes sure a fast flick never leaves a section hidden:
 * anything at or above the bottom of the screen is shown.
 */
export function RevealRoot() {
  const path = usePathname();
  useEffect(() => {
    const root = document.documentElement;
    let last = 0;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const check = () => {
      last = Date.now();
      clearTimeout(timer);
      timer = undefined;
      const limit = window.innerHeight * 0.94;
      document.querySelectorAll<HTMLElement>("[data-reveal]:not(.in)").forEach((el) => {
        if (el.getBoundingClientRect().top < limit) el.classList.add("in");
      });
    };
    // Runs at most every 80 ms while scrolling, plus once after scrolling stops.
    const schedule = () => {
      if (Date.now() - last > 80) check();
      else if (!timer) timer = setTimeout(check, 90);
    };
    // First paint: show what is already on screen before hiding the rest, so nothing flashes.
    document.querySelectorAll<HTMLElement>("[data-reveal]:not(.in)").forEach((el) => {
      if (el.getBoundingClientRect().top < window.innerHeight) el.classList.add("in");
    });
    root.classList.add("reveal-ready");
    window.addEventListener("scroll", schedule, { passive: true });
    window.addEventListener("resize", schedule);
    const mo = new MutationObserver(schedule);
    mo.observe(document.body, { childList: true, subtree: true });
    const safety = setInterval(check, 1200);
    return () => {
      clearTimeout(timer);
      window.removeEventListener("scroll", schedule);
      window.removeEventListener("resize", schedule);
      mo.disconnect();
      clearInterval(safety);
    };
  }, [path]);
  return null;
}
