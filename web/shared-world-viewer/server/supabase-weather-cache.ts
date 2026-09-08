import { createHmac, randomBytes } from "node:crypto";
import { weatherData } from "../shared/weather-contract.js";
import type { CacheEntry, WeatherCache } from "./handler.js";

type CacheRow = {
  payload: unknown;
  retry_at: string;
  retain_until: string;
};

export class SupabaseWeatherCache implements WeatherCache {
  private readonly leases = new Map<string, string>();

  constructor(
    private readonly baseURL: string,
    private readonly serviceKey: string,
    private readonly secret: string,
    private readonly fetcher: typeof fetch = fetch,
    private readonly now: () => number = Date.now,
  ) {}

  private hash(value: string) {
    return createHmac("sha256", this.secret).update(value).digest("hex");
  }

  private headers(extra: Record<string, string> = {}) {
    return {
      apikey: this.serviceKey,
      Authorization: `Bearer ${this.serviceKey}`,
      "Cache-Control": "no-store",
      ...extra,
    };
  }

  async get(key: string): Promise<CacheEntry | undefined> {
    const hashed = this.hash(key);
    const response = await this.fetcher(
      `${this.baseURL}/rest/v1/shared_world_weather_cache?cache_key=eq.${hashed}&select=payload,retry_at,retain_until&limit=1`,
      {
        headers: this.headers(),
        redirect: "error",
        signal: AbortSignal.timeout(5_000),
      },
    );
    if (!response.ok) throw Error("Weather cache unavailable");
    const rows = (await response.json()) as CacheRow[];
    if (!Array.isArray(rows) || rows.length > 1)
      throw Error("Invalid weather cache response");
    if (!rows.length) return undefined;
    const row = rows[0];
    const retryAt = Date.parse(row.retry_at);
    const retainUntil = Date.parse(row.retain_until);
    if (!Number.isFinite(retryAt) || !Number.isFinite(retainUntil))
      throw Error("Invalid weather cache response");
    return {
      data: row.payload === null ? null : weatherData(row.payload),
      retryAt,
      retainUntil,
    };
  }

  async claim(key: string, leaseMs: number): Promise<boolean> {
    if (!Number.isInteger(leaseMs) || leaseMs < 1_000 || leaseMs > 30_000)
      return false;
    const hashed = this.hash(key);
    const token = randomBytes(32).toString("hex");
    const response = await this.fetcher(
      this.baseURL + "/rest/v1/rpc/claim_shared_world_weather_cache",
      {
        method: "POST",
        headers: this.headers({ "Content-Type": "application/json" }),
        body: JSON.stringify({
          p_cache_key: hashed,
          p_lease_token: token,
          p_lease_expires_at: new Date(this.now() + leaseMs).toISOString(),
        }),
        redirect: "error",
        signal: AbortSignal.timeout(5_000),
      },
    );
    if (!response.ok) throw Error("Weather cache unavailable");
    const claimed = (await response.json()) === true;
    if (claimed) this.leases.set(hashed, token);
    return claimed;
  }

  async set(key: string, value: CacheEntry): Promise<void> {
    const hashed = this.hash(key);
    const token = this.leases.get(hashed);
    if (!token) throw Error("Weather cache lease unavailable");
    const response = await this.fetcher(
      `${this.baseURL}/rest/v1/shared_world_weather_cache?cache_key=eq.${hashed}&lease_token=eq.${token}`,
      {
        method: "PATCH",
        headers: this.headers({
          "Content-Type": "application/json",
          Prefer: "return=representation",
        }),
        body: JSON.stringify({
          payload: value.data,
          retry_at: new Date(value.retryAt).toISOString(),
          retain_until: new Date(value.retainUntil).toISOString(),
          lease_token: null,
          lease_until: null,
          updated_at: new Date(this.now()).toISOString(),
        }),
        redirect: "error",
        signal: AbortSignal.timeout(5_000),
      },
    );
    if (!response.ok) throw Error("Weather cache unavailable");
    const rows = (await response.json()) as unknown[];
    if (!Array.isArray(rows) || rows.length !== 1)
      throw Error("Weather cache lease unavailable");
    this.leases.delete(hashed);
  }
}
