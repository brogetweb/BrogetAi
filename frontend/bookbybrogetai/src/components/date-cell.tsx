"use client";

/** Search bar tile for a date. The native input sits invisibly on top, so its picker and keyboard entry keep working. */
export function DateCell({ label, value, min, max, onChange, compact, className = "" }: {
  label: string;
  value: string;
  min?: string;
  max?: string;
  onChange: (value: string) => void;
  compact: boolean;
  className?: string;
}) {
  const day = new Date(`${value}T00:00:00`);
  return (
    <div className={`relative bg-white transition hover:bg-soft focus-within:z-[1] focus-within:shadow-[inset_0_0_0_2px_var(--color-brand)] ${compact ? "px-4 py-2.5" : "px-5 py-4"} ${className}`}>
      <p className="text-xs font-semibold text-muted">{label}</p>
      <p className={`truncate font-display font-extrabold tracking-tight text-ink ${compact ? "text-base" : "mt-0.5 text-[22px] leading-7"}`}>{day.toLocaleDateString("en-IN", { day: "numeric", month: "short" })}</p>
      {compact ? null : <p className="truncate text-xs text-muted">{day.toLocaleDateString("en-IN", { weekday: "long" })}</p>}
      <input
        type="date"
        aria-label={`${label} date`}
        value={value}
        min={min}
        max={max}
        onChange={(e) => e.target.value && onChange(e.target.value)}
        onClick={(e) => { try { e.currentTarget.showPicker(); } catch { /* older browsers open their own picker */ } }}
        className="absolute inset-0 h-full w-full cursor-pointer opacity-0"
        required
      />
    </div>
  );
}
