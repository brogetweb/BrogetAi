import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { randomUUID } from 'crypto';
import { appendFile, mkdir } from 'fs/promises';
import { join } from 'path';
import { generateBosClientSecret } from '../flights/bos-client-secret';

/** https://readapi.aopay.co.in/HotelSearch and the pages next to it (Hotel API section). */
export type HotelMethod =
  | 'HotelSearchByName'
  | 'HotelSearch'
  | 'HotelSearchMore'
  | 'HotelSearchFilter'
  | 'HotelDetails'
  | 'HotelTempBooking'
  | 'AddPayment'
  | 'HotelTicketing'
  | 'HotelRequery'
  | 'HotelCancellation';

/** uat: BOS test server, bookings are not real. production: real bookings and real money. */
export type HotelEnvironment = 'uat' | 'production';

/**
 * `rejected`: BOS answered and said no, so nothing happened.
 * `unknown`: timeout, network error or unreadable answer. The call may have gone through.
 */
export type HotelResult =
  | { ok: true; data: Record<string, unknown> }
  | { ok: false; kind: 'rejected' | 'unknown'; message: string };

const UAT_HOST = 'travel.bospay.co.in';

/** BOS / AO Pay Hotel API V1. Own registration (BOS_HOTEL_*), same server key pair and IP as flights and buses. */
@Injectable()
export class BosHotelClient {
  private readonly logger = new Logger(BosHotelClient.name);

  constructor(private readonly config: ConfigService) {}

  environment(): HotelEnvironment {
    return new URL(this.baseUrl()).hostname.toLowerCase() === UAT_HOST ? 'uat' : 'production';
  }

  registrationId() {
    return this.read('BOS_HOTEL_REGISTRATION_ID') || 'AOP-1011';
  }

  baseUrl() {
    return (this.read('BOS_HOTEL_BASE_URL') || `https://${UAT_HOST}/api/V1/Hotel/Booking`).replace(/\/+$/, '');
  }

  ipAddress() {
    return this.read('BOS_HOTEL_IP_ADDRESS') || this.read('BOS_FLIGHT_IP_ADDRESS');
  }

  publicKeyConfigured() {
    return Boolean(this.publicKey());
  }

  /** `quiet` skips the request log, for lookups that would only fill the disk. */
  async call(method: HotelMethod, body: Record<string, unknown> = {}, timeoutMs = 60_000, quiet = false): Promise<HotelResult> {
    const request = {
      ...body,
      RegistrationID: this.registrationId(),
      RequestId: `BB${Date.now()}${randomUUID().replace(/-/g, '').slice(0, 10)}`,
      IPAddress: this.ipAddress(),
    };
    const url = `${this.baseUrl()}/${method}`;
    const started = Date.now();
    let httpStatus = 0;
    let text = '';
    try {
      const response = await fetch(url, { method: 'POST', headers: this.headers(), body: JSON.stringify(request), signal: AbortSignal.timeout(timeoutMs) });
      httpStatus = response.status;
      text = await response.text();
    } catch (error) {
      const reason = error instanceof Error ? error.message : 'network error';
      this.logger.warn(`BOS ${method} network error: ${reason}`);
      await this.log({ url, request, httpStatus, error: reason, ms: Date.now() - started });
      return { ok: false, kind: 'unknown', message: 'Hotel provider could not be reached. Please try again.' };
    }

    let json: unknown;
    try {
      json = JSON.parse(text);
    } catch {
      this.logger.warn(`BOS ${method} unreadable answer (HTTP ${httpStatus})`);
      await this.log({ url, request, httpStatus, error: 'Answer is not JSON', ms: Date.now() - started });
      return { ok: false, kind: 'unknown', message: 'Hotel provider returned an invalid answer. Please try again.' };
    }
    if (!quiet) await this.log({ url, request, httpStatus, response: json, ms: Date.now() - started });
    const result = readHotelResult(json, httpStatus);
    if (!result.ok && !quiet) this.logger.warn(`BOS ${method} ${result.kind}: ${result.message}`);
    return result;
  }

  private headers() {
    const id = this.registrationId();
    const secret = this.read('BOS_HOTEL_CLIENT_SECRET') || generateBosClientSecret(id);
    const key = this.publicKey().replace(/\s+/g, '');
    return {
      'Content-Type': 'application/json',
      RegistrationID: id,
      'X-REGISTRATION-ID': id,
      ClientSecret: secret,
      'X-CLIENT-SECRET': secret,
      ...(key ? { PublicKey: key, 'X-PUBLIC-KEY': key } : {}),
    };
  }

  /** Same server key pair as flights and buses unless BOS asks for a separate one. */
  private publicKey() {
    return (this.read('BOS_HOTEL_PUBLIC_KEY') || this.read('BOS_FLIGHT_PUBLIC_KEY')).replace(/\\n/g, '\n').trim();
  }

  /** Request/response file that BOS asks for after UAT. Guest details are masked, secrets are never written. */
  private async log(entry: { url: string; request: Record<string, unknown>; httpStatus: number; response?: unknown; error?: string; ms: number }) {
    try {
      const dir = this.read('BOS_HOTEL_LOG_DIR') || join(process.cwd(), 'logs');
      await mkdir(dir, { recursive: true });
      const response = maskGuests(entry.response);
      const text = JSON.stringify(response) ?? '';
      const line = JSON.stringify({
        at: new Date().toISOString(),
        ...entry,
        request: maskGuests(entry.request),
        response: text.length > 60_000 ? `${text.slice(0, 60_000)}… (${text.length} characters)` : response,
      });
      await appendFile(join(dir, `bos-hotel-${new Date().toISOString().slice(0, 10)}.log`), `${line}\n`, 'utf8');
    } catch (error) {
      this.logger.warn(`Could not write hotel API log: ${String(error)}`);
    }
  }

  private read(key: string) {
    return this.config.get<string>(key)?.trim() ?? '';
  }
}

/** BOS writes the same field as `Statuss` in some answers and `statuss` in others, with the flag as text. */
export function field(source: Record<string, unknown>, name: string): unknown {
  const key = Object.keys(source).find((k) => k.toLowerCase() === name.toLowerCase());
  return key === undefined ? undefined : source[key];
}

export function readHotelResult(json: unknown, httpStatus = 200): HotelResult {
  if (httpStatus >= 500) return { ok: false, kind: 'unknown', message: `Hotel provider error (${httpStatus}).` };
  if (!json || typeof json !== 'object' || Array.isArray(json)) return { ok: false, kind: 'unknown', message: 'Hotel provider returned an empty answer.' };
  const data = json as Record<string, unknown>;
  const status = String(field(data, 'statuss') ?? '').toLowerCase();
  if (httpStatus < 400 && status === 'true') return { ok: true, data };
  const message = [field(data, 'message'), field(data, 'returnMessage')].find((v): v is string => typeof v === 'string' && Boolean(v.trim()))?.trim();
  // Only a clear "no" counts as refused. Anything else might have gone through.
  if (status === 'false' || httpStatus >= 400) return { ok: false, kind: 'rejected', message: message || 'Hotel provider refused the request.' };
  return { ok: false, kind: 'unknown', message: message || 'Hotel provider returned an unclear answer.' };
}

const PRIVATE = /^(customer|passenger|occupant)_?(name|address|mobile|email|postalcode)$|^(first|last)_?name$|^pan_?number$/i;

export function maskGuests(value: unknown, key = ''): unknown {
  if (Array.isArray(value)) return value.map((v) => maskGuests(v, key));
  if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, maskGuests(v, k)]));
  if (!PRIVATE.test(key) || value == null || value === '') return value;
  const text = String(value);
  return `${text.slice(0, 2)}${'X'.repeat(Math.max(2, text.length - 2))}`;
}
