import {
  CACHE_MS,
  REQUEST_LIMIT,
  RESPONSE_LIMIT,
  boundedJSON,
  coordinateKey,
  requestCoordinates,
  weatherData,
  type Coordinates,
  type WeatherData,
} from "../shared/weather-contract.js";
export interface CacheEntry {
  data: WeatherData | null;
  retryAt: number;
  retainUntil: number;
}
export interface WeatherCache {
  get(key: string): Promise<CacheEntry | undefined>;
  set(key: string, value: CacheEntry): Promise<void>;
  /** Optional distributed lease. In-process caches rely on the local inflight map. */
  claim?(key: string, leaseMs: number): Promise<boolean>;
}
/** Local bounded cache only. Production must supply distributed cache/single-flight controls. */
export class MemoryWeatherCache implements WeatherCache {
  private values = new Map<string, CacheEntry>();
  async get(key: string) {
    return this.values.get(key);
  }
  async set(key: string, value: CacheEntry) {
    this.values.delete(key);
    this.values.set(key, value);
    if (this.values.size > 256)
      this.values.delete(this.values.keys().next().value!);
  }
}
export type WeatherControls = {
  /** Must verify transport-bound coordinate authorization, not just Origin/CORS. */
  authorize(request: Request, coordinates: Coordinates[]): Promise<boolean>;
  /** Must enforce a cheap request-abuse limit before cache or provider work. */
  allow(request: Request, cost: number): Promise<boolean>;
  /** Must reserve only genuine provider calls, after a cache miss wins its lease. */
  reserveProvider(request: Request, cost: number): Promise<boolean>;
};
export function createWeatherHandler(options: {
  provider: (coordinates: Coordinates) => Promise<WeatherData>;
  controls?: WeatherControls;
  cache?: WeatherCache;
  now?: () => number;
}) {
  const cache: WeatherCache = options.cache ?? new MemoryWeatherCache(),
    now = options.now ?? Date.now;
  const inflight = new Map<string, Promise<WeatherData | null>>();
  let active = 0;
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), {
      status,
      headers: {
        "Content-Type": "application/json",
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
      },
    });
  const retained = (entry: CacheEntry | undefined) =>
    entry && now() < entry.retainUntil ? entry.data : null;
  async function obtain(
    c: Coordinates,
    request: Request,
  ): Promise<WeatherData | null> {
    const key = "v1:en:current-hourly48:" + coordinateKey(c),
      saved = await cache.get(key);
    if (saved && now() < saved.retryAt)
      return now() < saved.retainUntil ? saved.data : null;
    const running = inflight.get(key);
    if (running) return running;
    // Cap total per-instance work; platform controls remain mandatory.
    if (inflight.size >= 64) return null;
    const task = (async () => {
      if (cache.claim && !(await cache.claim(key, 12_000))) {
        for (const delay of [50, 100, 200, 400, 800, 1_600, 3_200, 3_200]) {
          await new Promise((resolve) => setTimeout(resolve, delay));
          const shared = await cache.get(key);
          if (shared && now() < shared.retryAt) return retained(shared);
        }
        return retained(saved);
      }
      while (active >= 4)
        await new Promise((resolve) => setTimeout(resolve, 10));
      active++;
      try {
        if (!(await options.controls!.reserveProvider(request, 1))) {
          const fallback = retained(saved);
          try {
            await cache.set(key, {
              data: fallback,
              retryAt: now() + CACHE_MS,
              retainUntil: fallback ? saved!.retainUntil : now() + CACHE_MS,
            });
          } catch {}
          return fallback;
        }
        const data = weatherData(await options.provider(c));
        try {
          await cache.set(key, {
            data,
            retryAt: now() + CACHE_MS,
            retainUntil: now() + 2 * 3600000,
          });
        } catch {}
        return data;
      } catch {
        const data = retained(saved);
        try {
          await cache.set(key, {
            data,
            retryAt: now() + 60000,
            retainUntil: saved?.retainUntil ?? now(),
          });
        } catch {}
        return data;
      } finally {
        active--;
      }
    })().finally(() => inflight.delete(key));
    inflight.set(key, task);
    return task;
  }
  return async (request: Request): Promise<Response> => {
    if (new URL(request.url).pathname !== "/api/weather")
      return json({ error: "Not found" }, 404);
    if (request.method !== "POST")
      return json({ error: "Method not allowed" }, 405);
    if (
      request.headers.get("content-type")?.split(";")[0] !== "application/json"
    )
      return json({ error: "JSON required" }, 415);
    if (!options.controls) return json({ error: "Weather unavailable" }, 503);
    let coords: Coordinates[];
    try {
      coords = requestCoordinates(await boundedJSON(request, REQUEST_LIMIT));
    } catch {
      return json({ error: "Invalid weather request" }, 400);
    }
    try {
      if (!(await options.controls.authorize(request, coords)))
        return json({ error: "Weather not authorized" }, 403);
      if (!(await options.controls.allow(request, coords.length)))
        return json({ error: "Weather rate limit" }, 429);
      const results = await Promise.all(
        coords.map(async (coordinates) => ({
          coordinates,
          data: await obtain(coordinates, request),
        })),
      );
      const body = { version: 1, results };
      if (
        new TextEncoder().encode(JSON.stringify(body)).length > RESPONSE_LIMIT
      )
        return json({ error: "Weather unavailable" }, 502);
      return json(body);
    } catch {
      return json({ error: "Weather unavailable" }, 503);
    }
  };
}
