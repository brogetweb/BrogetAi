import { Icon } from "@/components/icons";
import { HOTELS_ARE_SAMPLES } from "@/lib/hotels";

export function Stars({ count }: { count: number }) {
  return (
    <span role="img" aria-label={`${count} star hotel`} className="inline-flex gap-0.5 text-[#e08a00]">
      {Array.from({ length: count }, (_, i) => (
        <svg key={i} width="14" height="14" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="m12 2.6 2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.4l-5.9 3.2 1.2-6.5L2.5 9.5l6.6-.9z" /></svg>
      ))}
    </span>
  );
}

/** Shown on every hotel screen until a real hotel supplier is connected. */
export function SampleNotice() {
  if (!HOTELS_ARE_SAMPLES) return null;
  return (
    <p className="flex items-start gap-2.5 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">
      <Icon name="alert" size={17} className="mt-0.5 shrink-0" />
      <span><b>Preview.</b> These are sample hotels and prices to show how booking will work. Real hotels open soon, and nothing is charged here.</span>
    </p>
  );
}
