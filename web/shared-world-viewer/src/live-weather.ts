import {
  CACHE_MS,
  RESPONSE_LIMIT,
  boundedJSON,
  coordinateKey,
  requestCoordinates,
  weatherResponse,
  type Coordinates,
  type WeatherData,
  type WeatherResponse,
} from "../shared/weather-contract";
import type { WeatherCopyResult } from "./weather";
export type LiveWeather = {
  status: "disabled" | "loading" | "ready" | "unavailable";
  response?: WeatherResponse;
};
export class WeatherClient {
  state: LiveWeather;
  private pending?: Promise<void>;
  private nextFetch = 0;
  private controller?: AbortController;
  readonly coordinates: Coordinates[];
  constructor(
    private endpoint: string | null,
    values: Coordinates[],
    private changed: () => void,
    private fetcher: typeof fetch = fetch,
    private now = Date.now,
    private snapshotAuthorization = false,
  ) {
    this.coordinates = requestCoordinates({ version: 1, coordinates: values });
    this.state = { status: endpoint ? "loading" : "disabled" };
  }
  refresh(): Promise<void> {
    if (!this.endpoint || this.now() < this.nextFetch) return Promise.resolve();
    if (this.pending) return this.pending;
    this.controller = new AbortController();
    const timeout = setTimeout(() => this.controller?.abort(), 140000);
    this.pending = (async () => {
      try {
        const fetcher = this.fetcher;
        const response = await fetcher(this.endpoint!, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: this.snapshotAuthorization
            ? undefined
            : JSON.stringify({ version: 1, coordinates: this.coordinates }),
          credentials: "omit",
          referrerPolicy: "no-referrer",
          redirect: "error",
          cache: "no-store",
          signal: this.controller!.signal,
        });
        if (!response.ok) throw Error("Weather unavailable");
        this.state = {
          status: "ready",
          response: weatherResponse(
            await boundedJSON(response, RESPONSE_LIMIT),
            this.coordinates,
          ),
        };
      } catch {
        this.state = { status: "unavailable", response: this.state.response };
      } finally {
        this.nextFetch = this.now() + CACHE_MS;
        clearTimeout(timeout);
        this.pending = undefined;
        this.changed();
      }
    })();
    return this.pending;
  }
  dispose() {
    this.controller?.abort();
  }
}
export function liveWeatherCopy(
  state: LiveWeather,
  c: Coordinates,
  instant: number,
  now: number,
  live: boolean,
  units: string,
): WeatherCopyResult {
  if (state.status === "disabled")
    return {
      reading: "Weather not shared",
      context: "Live weather is disabled.",
    };
  const data = state.response?.results.find(
    (r) => coordinateKey(r.coordinates) === coordinateKey(c),
  )?.data;
  if (!data)
    return state.status === "loading"
      ? { reading: "Loading weather…", context: "Time and daylight are ready." }
      : {
          reading: "Weather unavailable",
          context: "Time and daylight remain available.",
        };
  const current = live || Math.abs(instant - now) < 60000;
  // Never reinterpret provider hourly data as historical observations.
  const selected = current
    ? data.current
    : instant >= now
      ? data.hourly.find(
          (h) =>
            instant >= Date.parse(h.time) &&
            instant < Date.parse(h.time) + 3600000,
        )
      : undefined;
  if (!selected)
    return {
      reading: "Weather out of range",
      context:
        "No weather for this selected time. Past weather is not available.",
    };
  const metadata = current ? data.currentMetadata : data.hourlyMetadata;
  const stale =
    state.status === "unavailable" ||
    now >= Date.parse(metadata.expireTime) ||
    now - Date.parse(data.fetchedAt) >= CACHE_MS ||
    Date.parse(data.fetchedAt) > now + 60000 ||
    (current && Math.abs(now - Date.parse(selected.time)) > 3600000);
  const temperature =
    units === "imperial"
      ? Math.round((selected.celsius * 9) / 5 + 32) + "°F"
      : Math.round(selected.celsius) + "°C";
  const time = new Date(selected.time)
    .toISOString()
    .replace("T", " ")
    .replace(/:\d\d\.\d{3}Z$/, " UTC");
  return {
    conditionCode: selected.condition,
    reading:
      temperature +
      " · " +
      selected.condition.replace(/([a-z])([A-Z])/g, "$1 $2"),
    context:
      (stale ? "Stale · " : "") +
      (current ? "Current · Observed " : "Forecast · Valid ") +
      time,
  };
}
export function legalURLs(state: LiveWeather): string[] {
  return [
    ...new Set(
      state.response?.results.flatMap((r) =>
        r.data
          ? [
              r.data.currentMetadata.attributionURL,
              r.data.hourlyMetadata.attributionURL,
            ]
          : [],
      ) ?? [],
    ),
  ];
}
