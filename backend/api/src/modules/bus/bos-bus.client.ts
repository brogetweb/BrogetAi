import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { randomUUID } from 'crypto';
import { appendFile, mkdir } from 'fs/promises';
import { join } from 'path';
import { generateBosClientSecret } from '../flights/bos-client-secret';
import { mockBusApi } from './bus-mock';

export type BusMethod =
  | 'BusCityList'
  | 'BusSearch'
  | 'BusSeatMap'
  | 'BusTempBooking'
  | 'BusAddMoney'
  | 'BusTicketing'
  | 'BusRequery'
  | 'BusCancellationCharges'
  | 'BusCancellation'
  | 'BusHistory';

/** mock: sample data, no network. uat: BOS test server, tickets are not real. production: real tickets and real money. */
export type BusEnvironment = 'mock' | 'uat' | 'production';

/**
 * `rejected`: BOS answered and said no, so nothing happened.
 * `unknown`: timeout, network error or unreadable answer. The call may have gone through.
 */
export type BusResult =
  | { ok: true; data: Record<string, unknown> }
  | { ok: false; kind: 'rejected' | 'unknown'; message: string };

const UAT_HOST = 'travel.bospay.co.in';

/** BOS / AO Pay Bus API V1. Separate registration (BOS_BUS_*) from flights and CIBIL. */
@Injectable()
export class BosBusClient {
  private readonly logger = new Logger(BosBusClient.name);

  constructor(private readonly config: ConfigService) {}

  environment(): BusEnvironment {
    const mock = (this.read('BOS_BUS_MOCK') || 'true').toLowerCase();
    if (['true', '1', 'yes'].includes(mock)) return 'mock';
    return new URL(this.baseUrl()).hostname.toLowerCase() === UAT_HOST ? 'uat' : 'production';
  }

  registrationId() {
    return this.read('BOS_BUS_REGISTRATION_ID') || 'AOP-1007';
  }

  baseUrl() {
    return (this.read('BOS_BUS_BASE_URL') || `https://${UAT_HOST}/api/V1/Bus/Travel`).replace(/\/+$/, '');
  }

  ipAddress() {
    return this.read('BOS_BUS_IP_ADDRESS') || this.read('BOS_FLIGHT_IP_ADDRESS');
  }

  publicKeyConfigured() {
    return Boolean(this.publicKey());
  }

  /** `quiet` skips the request log, for background checks that would only fill the disk. */
  async call(method: BusMethod, body: Record<string, unknown> = {}, timeoutMs = 45_000, quiet = false): Promise<BusResult> {
    const request = {
      ...body,
      iP_Address: this.ipAddress(),
      request_Id: `BB${Date.now()}${randomUUID().replace(/-/g, '').slice(0, 10)}`,
      imeI_Number: this.read('BOS_BUS_IMEI') || '353535353535353',
      registrationID: this.registrationId(),
    };
    if (this.environment() === 'mock') return readResult(mockBusApi(method, request));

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
      return { ok: false, kind: 'unknown', message: 'Bus provider could not be reached. Please try again.' };
    }

    let json: unknown;
    try {
      json = JSON.parse(text);
    } catch {
      this.logger.warn(`BOS ${method} unreadable answer (HTTP ${httpStatus}): ${text.slice(0, 160)}`);
      await this.log({ url, request, httpStatus, error: text.slice(0, 500), ms: Date.now() - started });
      return { ok: false, kind: 'unknown', message: 'Bus provider returned an invalid answer. Please try again.' };
    }
    if (!quiet) await this.log({ url, request, httpStatus, response: json, ms: Date.now() - started });
    if (httpStatus >= 500) return { ok: false, kind: 'unknown', message: `Bus provider error (${httpStatus}).` };
    const result = readResult(json);
    if (!result.ok && !quiet) this.logger.warn(`BOS ${method} refused: ${result.message}`);
    return result;
  }

  private headers() {
    const id = this.registrationId();
    const secret = this.read('BOS_BUS_CLIENT_SECRET') || generateBosClientSecret(id);
    const headers: Record<string, string> = {
      'Content-Type': 'application/json',
      RegistrationID: id,
      'X-REGISTRATION-ID': id,
      ClientSecret: secret,
      'X-CLIENT-SECRET': secret,
    };
    const key = this.publicKey().replace(/\s+/g, '');
    if (key) {
      headers.PublicKey = key;
      headers['X-PUBLIC-KEY'] = key;
    }
    return headers;
  }

  /** Same server key pair as flights unless BOS asks for a separate one. */
  private publicKey() {
    return (this.read('BOS_BUS_PUBLIC_KEY') || this.read('BOS_FLIGHT_PUBLIC_KEY')).replace(/\\n/g, '\n').trim();
  }

  /** Request/response file that BOS asks for after UAT. Passenger details are masked, secrets are never written. */
  private async log(entry: { url: string; request: Record<string, unknown>; httpStatus: number; response?: unknown; error?: string; ms: number }) {
    try {
      const dir = this.read('BOS_BUS_LOG_DIR') || join(process.cwd(), 'logs');
      await mkdir(dir, { recursive: true });
      const text = JSON.stringify(entry.response ?? null);
      const line = JSON.stringify({
        at: new Date().toISOString(),
        url: entry.url,
        ms: entry.ms,
        httpStatus: entry.httpStatus,
        request: mask(entry.request),
        response: text.length > 60_000 ? `${JSON.stringify(mask(entry.response)).slice(0, 60_000)}… (${text.length} characters)` : mask(entry.response),
        error: entry.error,
      });
      await appendFile(join(dir, `bos-bus-${new Date().toISOString().slice(0, 10)}.log`), `${line}\n`, 'utf8');
    } catch (error) {
      this.logger.warn(`Could not write bus API log: ${String(error)}`);
    }
  }

  private read(key: string) {
    return this.config.get<string>(key)?.trim() ?? '';
  }
}

/** Success is `response_Header.error_Code === "0000"`. `statuss` is "FALSE" on some documented successes, so it is not used. */
export function readResult(json: unknown): BusResult {
  if (!json || typeof json !== 'object') return { ok: false, kind: 'unknown', message: 'Bus provider returned an empty answer.' };
  const data = json as Record<string, unknown>;
  const header = (data.response_Header ?? {}) as Record<string, unknown>;
  if (String(header.error_Code ?? '') === '0000') return { ok: true, data };
  const message = [header.error_Desc, data.message, data.description].map((v) => (typeof v === 'string' ? v.trim() : '')).find(Boolean);
  return { ok: false, kind: 'rejected', message: message || 'Bus provider refused the request.' };
}

const PRIVATE = /^(customer_?mobile|passenger_?mobile|passenger_?email|customer_?email|customer_?name|pax_?name|dob|id_?number)$/i;

function mask(value: unknown, key = ''): unknown {
  if (Array.isArray(value)) return value.map((v) => mask(v));
  if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, mask(v, k)]));
  if (!PRIVATE.test(key) || value == null || value === '') return value;
  const text = String(value);
  return `${text.slice(0, 2)}${'X'.repeat(Math.max(2, text.length - 2))}`;
}
