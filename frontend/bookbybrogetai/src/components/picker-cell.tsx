"use client";

import { useEffect, useId, useMemo, useRef, useState, type KeyboardEvent } from "react";

/** `words` are extra spellings that should also match, e.g. "Bangalore" for Bengaluru. */
export type PickerOption = { value: string; title: string; tag?: string; words?: string };

/** Best matches first: exact code, then names starting with the text, then anything containing it. */
function filterOptions(options: PickerOption[], text: string) {
  const q = text.trim().toLowerCase();
  if (!q) return options;
  const rank = (o: PickerOption) => {
    if (o.value.toLowerCase() === q) return 0;
    const names = `${o.title} ${o.words ?? ""}`.toLowerCase();
    if (names.startsWith(q)) return 1;
    if (names.includes(` ${q}`) || names.includes(`(${q}`)) return 2;
    return names.includes(q) || o.value.toLowerCase().startsWith(q) ? 3 : 9;
  };
  return options.map((o) => [rank(o), o] as const).filter(([r]) => r < 9).sort((a, b) => a[0] - b[0]).map(([, o]) => o);
}

/** Search bar tile with a list that always opens below it. `searchable` tiles can be typed into. */
export function PickerCell({ label, hint, value, options, onChange, searchable = false, compact, className = "", onType, selectedTitle, emptyText }: {
  label: string;
  hint: string;
  value: string;
  options: PickerOption[];
  onChange: (value: string) => void;
  searchable?: boolean;
  compact: boolean;
  className?: string;
  /** For long lists: the parent loads matching `options` for the typed text, so they are shown as given. */
  onType?: (text: string) => void;
  /** Title of the chosen value when it may not be in `options`. */
  selectedTitle?: string;
  emptyText?: string;
}) {
  const id = useId();
  const input = useRef<HTMLInputElement>(null);
  const list = useRef<HTMLUListElement>(null);
  const [open, setOpen] = useState(false);
  const [text, setText] = useState("");
  const [active, setActive] = useState(0);
  const selected = options.find((o) => o.value === value);
  const shown = useMemo(() => (onType ? options : filterOptions(options, text)), [options, text, onType]);

  // Keep the list on screen, and the highlighted row inside the list.
  useEffect(() => {
    if (open) list.current?.scrollIntoView({ block: "nearest", behavior: "smooth" });
  }, [open]);
  useEffect(() => {
    const ul = list.current;
    const row = ul?.children[active] as HTMLElement | undefined;
    if (!open || !ul || !row) return;
    if (row.offsetTop < ul.scrollTop) ul.scrollTop = row.offsetTop;
    else if (row.offsetTop + row.offsetHeight > ul.scrollTop + ul.clientHeight) ul.scrollTop = row.offsetTop + row.offsetHeight - ul.clientHeight;
  }, [active, open]);

  function show() {
    if (open) return;
    setText("");
    onType?.("");
    setActive(Math.max(0, options.findIndex((o) => o.value === value)));
    setOpen(true);
  }

  function choose(option?: PickerOption) {
    if (option) onChange(option.value);
    setOpen(false);
    setText("");
  }

  function onKeyDown(event: KeyboardEvent) {
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault();
      if (!open) return show();
      const step = event.key === "ArrowDown" ? 1 : -1;
      setActive((i) => (shown.length ? (i + step + shown.length) % shown.length : 0));
    } else if (event.key === "Enter" && open) {
      event.preventDefault();
      choose(shown[active]);
    } else if (event.key === "Enter" || (event.key === " " && !searchable)) {
      event.preventDefault();
      if (open) choose(shown[active]);
      else show();
    } else if (event.key === "Escape") {
      setOpen(false);
      setText("");
    }
  }

  return (
    <div className={`relative bg-white transition hover:bg-soft focus-within:bg-white focus-within:shadow-[inset_0_0_0_2px_var(--color-brand)] ${open ? "z-20" : "focus-within:z-[1]"} ${className}`}>
      <label htmlFor={id} onMouseDown={(e) => { if (open && e.target !== input.current) { e.preventDefault(); } }} className={`block h-full cursor-pointer ${compact ? "px-4 py-2.5" : "px-5 py-4"}`}>
        <span className="block text-xs font-semibold text-muted">{label}</span>
        <input
          ref={input}
          id={id}
          type="text"
          role="combobox"
          aria-expanded={open}
          aria-controls={`${id}-list`}
          aria-autocomplete={searchable ? "list" : "none"}
          aria-activedescendant={open && shown[active] ? `${id}-${shown[active].value}` : undefined}
          autoComplete="off"
          spellCheck={false}
          readOnly={!searchable}
          value={open && searchable ? text : (selectedTitle ?? selected?.title ?? value)}
          placeholder={open && searchable ? "Type a city" : undefined}
          onClick={show}
          onChange={(e) => { setText(e.target.value); onType?.(e.target.value); setActive(0); setOpen(true); }}
          onKeyDown={onKeyDown}
          onBlur={() => { setOpen(false); setText(""); }}
          className={`block w-full cursor-pointer truncate border-0 bg-transparent p-0 font-display font-extrabold tracking-tight text-ink outline-none placeholder:font-bold placeholder:text-subtle ${searchable ? "focus:cursor-text" : ""} ${compact ? "text-base" : "mt-0.5 h-7 text-[22px] leading-7"}`}
        />
        {compact ? null : <span className="block truncate text-xs text-muted">{hint}</span>}
      </label>

      {open ? (
        <ul
          ref={list}
          id={`${id}-list`}
          role="listbox"
          aria-label={label}
          className="pop absolute left-0 top-full z-30 mt-2 max-h-[300px] w-full scroll-mb-4 overflow-y-auto overscroll-contain rounded-xl border border-line bg-white p-1.5 shadow-[0_24px_50px_-18px_rgba(11,22,48,.45)] sm:min-w-[240px]"
        >
          {shown.map((o, i) => (
            <li
              key={o.value}
              id={`${id}-${o.value}`}
              role="option"
              aria-selected={o.value === value}
              onMouseDown={(e) => e.preventDefault()}
              onMouseMove={() => setActive(i)}
              onClick={() => choose(o)}
              className={`flex cursor-pointer items-center justify-between gap-3 rounded-lg px-3 py-2.5 text-[15px] font-semibold transition-colors ${i === active ? "bg-[#eaf0ff]" : ""} ${o.value === value ? "text-brand" : "text-ink"}`}
            >
              <span className="truncate">{o.title}</span>
              {o.tag ? <span className="shrink-0 text-xs font-bold text-muted">{o.tag}</span> : null}
            </li>
          ))}
          {shown.length === 0 ? <li className="px-3 py-3 text-sm text-muted">{emptyText ?? `No city found for "${text}".`}</li> : null}
        </ul>
      ) : null}
    </div>
  );
}
