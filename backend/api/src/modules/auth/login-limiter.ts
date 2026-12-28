import { HttpException, HttpStatus } from '@nestjs/common';

const MAX_FAILURES = 10;
const WINDOW_MS = 15 * 60 * 1000;
const MAX_KEYS = 20_000;

/**
 * Slows password guessing: after 10 wrong passwords for one account in 15 minutes, that account's
 * login is paused until the window ends. Kept in memory, so a restart clears it (fine for one server).
 */
export class LoginLimiter {
  private readonly failures = new Map<string, { count: number; until: number }>();

  assertAllowed(key: string) {
    const row = this.failures.get(key);
    if (row && row.until > Date.now() && row.count >= MAX_FAILURES) {
      throw new HttpException('Too many wrong attempts. Please try again in 15 minutes.', HttpStatus.TOO_MANY_REQUESTS);
    }
  }

  fail(key: string) {
    const now = Date.now();
    const row = this.failures.get(key);
    const count = row && row.until > now ? row.count + 1 : 1;
    this.failures.set(key, { count, until: now + WINDOW_MS });
    if (this.failures.size > MAX_KEYS) {
      for (const [k, v] of this.failures) if (v.until <= now) this.failures.delete(k);
      if (this.failures.size > MAX_KEYS) this.failures.delete(this.failures.keys().next().value as string);
    }
  }

  clear(key: string) {
    this.failures.delete(key);
  }
}
