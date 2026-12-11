/** "10:27 PM", "5:00 AM" or "22:27" to minutes after midnight. Unreadable text gives -1. */
export function readClock(value: unknown) {
  const m = /^\s*(\d{1,2}):(\d{2})(?::\d{2})?\s*(am|pm)?\s*$/i.exec(String(value ?? ''));
  if (!m) return -1;
  let hour = Number(m[1]) % 24;
  const half = m[3]?.toLowerCase();
  if (half === 'pm' && hour < 12) hour += 12;
  if (half === 'am' && hour === 12) hour = 0;
  return hour * 60 + Number(m[2]);
}

/** Minutes after midnight to "10:27 PM" (wraps past midnight). */
export function toClock(minutes: number) {
  const m = ((Math.round(minutes) % 1440) + 1440) % 1440;
  const hour = Math.floor(m / 60);
  return `${hour % 12 || 12}:${String(m % 60).padStart(2, '0')} ${hour < 12 ? 'AM' : 'PM'}`;
}

/** Calendar day (YYYY-MM-DD) and minutes after midnight in India, whatever the server time zone is. */
export function indiaNow() {
  const now = new Date(Date.now() + 5.5 * 3_600_000);
  return { date: now.toISOString().slice(0, 10), minutes: now.getUTCHours() * 60 + now.getUTCMinutes() };
}

/** "2026-12-25" to the MM/DD/YYYY form BOS uses. */
export function bosDate(date: string) {
  const [year, month, day] = date.split('-');
  return `${month}/${day}/${year}`;
}
