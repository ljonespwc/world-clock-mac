import { createHmac } from "node:crypto";
import type { ShareControls } from "./share-handler.js";

type Operation = "read" | "create" | "weather";

const POLICY: Record<
  Operation,
  { windowMs: number; clientLimit: number; globalLimit: number }
> = {
  create: { windowMs: 60_000, clientLimit: 10, globalLimit: 100 },
  read: { windowMs: 60_000, clientLimit: 600, globalLimit: 5_000 },
  weather: { windowMs: 60_000, clientLimit: 30, globalLimit: 5_000 },
};

export class SupabaseRateControls implements ShareControls {
  constructor(
    private readonly baseURL: string,
    private readonly serviceKey: string,
    private readonly secret: string,
    private readonly now: () => number = Date.now,
    private readonly fetcher: typeof fetch = fetch,
  ) {}

  private hash(value: string) {
    return createHmac("sha256", this.secret).update(value).digest("hex");
  }

  private identity(request: Request) {
    const value =
      request.headers.get("x-vercel-forwarded-for") ??
      request.headers.get("x-real-ip") ??
      "unknown";
    return value.split(",", 1)[0].trim().slice(0, 128) || "unknown";
  }

  private async reserve(key: string, cost: number, limit: number, until: Date) {
    try {
      const response = await this.fetcher(
        this.baseURL + "/rest/v1/rpc/reserve_shared_world_request",
        {
          method: "POST",
          headers: {
            apikey: this.serviceKey,
            Authorization: `Bearer ${this.serviceKey}`,
            "Content-Type": "application/json",
            "Cache-Control": "no-store",
          },
          body: JSON.stringify({
            p_bucket_key: this.hash(key),
            p_cost: cost,
            p_limit: limit,
            p_expires_at: until.toISOString(),
          }),
          redirect: "error",
          signal: AbortSignal.timeout(5_000),
        },
      );
      return response.ok && (await response.json()) === true;
    } catch {
      return false;
    }
  }

  async allow(
    request: Request,
    operation: Operation,
    cost: number,
  ): Promise<boolean> {
    if (!Number.isInteger(cost) || cost < 1 || cost > 64) return false;
    const policy = POLICY[operation];
    const now = this.now();
    const window = Math.floor(now / policy.windowMs);
    const until = new Date((window + 1) * policy.windowMs);
    const prefix = `${operation}:${window}`;
    if (
      !(await this.reserve(
        `${prefix}:client:${this.identity(request)}`,
        cost,
        policy.clientLimit,
        until,
      ))
    )
      return false;
    return this.reserve(`${prefix}:global`, cost, policy.globalLimit, until);
  }

  async reserveWeatherProvider(cost: number): Promise<boolean> {
    if (!Number.isInteger(cost) || cost < 1 || cost > 64) return false;
    const now = this.now();
    const windowMs = 86_400_000;
    const window = Math.floor(now / windowMs);
    return this.reserve(
      `weather-provider:${window}:global`,
      cost,
      5_000,
      new Date((window + 1) * windowMs),
    );
  }
}
