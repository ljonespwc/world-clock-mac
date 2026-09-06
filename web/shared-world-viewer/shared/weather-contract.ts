/** Public, credential-free wire contract. Weather never enters a World document. */
export const REQUEST_LIMIT = 8192;
export const RESPONSE_LIMIT = 768 * 1024;
export const UPSTREAM_LIMIT = 256 * 1024;
export const CACHE_MS = 25 * 60 * 1000;
export type Coordinates = { latitude: number; longitude: number };
export type Metadata = {
  attributionURL: string;
  readTime: string;
  reportedTime: string;
  expireTime: string;
};
export type Sample = { time: string; celsius: number; condition: string };
export type WeatherData = {
  fetchedAt: string;
  currentMetadata: Metadata;
  hourlyMetadata: Metadata;
  current: Sample;
  hourly: Sample[];
};
export type WeatherResult = {
  coordinates: Coordinates;
  data: WeatherData | null;
};
export type WeatherResponse = { version: 1; results: WeatherResult[] };
export function record(v: unknown): Record<string, unknown> {
  if (!v || typeof v !== "object" || Array.isArray(v))
    throw Error("Invalid weather data");
  return v as Record<string, unknown>;
}
export function exact(v: unknown, fields: string[]) {
  const o = record(v);
  if (Object.keys(o).sort().join() !== [...fields].sort().join())
    throw Error("Invalid weather fields");
  return o;
}
export function coordinates(v: unknown): Coordinates {
  const o = exact(v, ["latitude", "longitude"]);
  if (
    typeof o.latitude !== "number" ||
    !Number.isFinite(o.latitude) ||
    Math.abs(o.latitude) > 90 ||
    typeof o.longitude !== "number" ||
    !Number.isFinite(o.longitude) ||
    Math.abs(o.longitude) > 180
  )
    throw Error("Invalid coordinates");
  return { latitude: o.latitude, longitude: o.longitude };
}
export const coordinateKey = (c: Coordinates) => c.latitude + "," + c.longitude;
export function requestCoordinates(v: unknown): Coordinates[] {
  const o = exact(v, ["version", "coordinates"]);
  if (
    o.version !== 1 ||
    !Array.isArray(o.coordinates) ||
    !o.coordinates.length ||
    o.coordinates.length > 64
  )
    throw Error("Invalid weather request");
  return [
    ...new Map(
      o.coordinates.map((v) => {
        const c = coordinates(v);
        return [coordinateKey(c), c];
      }),
    ).values(),
  ];
}
export function timestamp(v: unknown): string {
  if (
    typeof v !== "string" ||
    v.length > 30 ||
    !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,3})?Z$/.test(v) ||
    !Number.isFinite(Date.parse(v))
  )
    throw Error("Invalid timestamp");
  return v;
}
export function attribution(v: unknown): string {
  if (typeof v !== "string" || v.length > 500)
    throw Error("Invalid attribution");
  const u = new URL(v);
  const approvedPath =
    (["weatherkit.apple.com", "weather-data.apple.com"].includes(u.hostname) &&
      u.pathname === "/legal-attribution.html") ||
    (u.hostname === "developer.apple.com" &&
      u.pathname === "/weatherkit/data-source-attribution/");
  if (
    u.protocol !== "https:" ||
    u.username ||
    u.password ||
    u.port ||
    !approvedPath ||
    u.hash ||
    u.search
  )
    throw Error("Invalid attribution");
  return u.href;
}
export function metadata(v: unknown): Metadata {
  const o = exact(v, [
    "attributionURL",
    "readTime",
    "reportedTime",
    "expireTime",
  ]);
  return {
    attributionURL: attribution(o.attributionURL),
    readTime: timestamp(o.readTime),
    reportedTime: timestamp(o.reportedTime),
    expireTime: timestamp(o.expireTime),
  };
}
export function sample(v: unknown): Sample {
  const o = exact(v, ["time", "celsius", "condition"]);
  if (
    typeof o.celsius !== "number" ||
    !Number.isFinite(o.celsius) ||
    o.celsius < -100 ||
    o.celsius > 70 ||
    typeof o.condition !== "string" ||
    !/^[A-Za-z]{1,60}$/.test(o.condition)
  )
    throw Error("Invalid reading");
  return {
    time: timestamp(o.time),
    celsius: o.celsius,
    condition: o.condition,
  };
}
export function weatherData(v: unknown): WeatherData {
  const o = exact(v, [
    "fetchedAt",
    "currentMetadata",
    "hourlyMetadata",
    "current",
    "hourly",
  ]);
  if (!Array.isArray(o.hourly) || o.hourly.length > 49)
    throw Error("Invalid hourly forecast");
  const hourly = o.hourly.map(sample);
  if (
    hourly.some(
      (s, i) => i > 0 && Date.parse(s.time) <= Date.parse(hourly[i - 1].time),
    )
  )
    throw Error("Unordered forecast");
  return {
    fetchedAt: timestamp(o.fetchedAt),
    currentMetadata: metadata(o.currentMetadata),
    hourlyMetadata: metadata(o.hourlyMetadata),
    current: sample(o.current),
    hourly,
  };
}
export function weatherResponse(
  v: unknown,
  expected: Coordinates[],
): WeatherResponse {
  const o = exact(v, ["version", "results"]);
  if (
    o.version !== 1 ||
    !Array.isArray(o.results) ||
    o.results.length !== expected.length ||
    o.results.length > 64
  )
    throw Error("Invalid weather response");
  const keys = new Set(expected.map(coordinateKey));
  const results = o.results.map((v) => {
    const r = exact(v, ["coordinates", "data"]),
      c = coordinates(r.coordinates);
    if (!keys.delete(coordinateKey(c)))
      throw Error("Unexpected weather location");
    return {
      coordinates: c,
      data: r.data === null ? null : weatherData(r.data),
    };
  });
  return { version: 1, results };
}
export async function boundedJSON(
  message: Request | Response,
  limit: number,
): Promise<unknown> {
  const length = message.headers.get("content-length");
  if (length && (!/^\d+$/.test(length) || Number(length) > limit))
    throw Error("Weather size limit");
  if (!message.body) throw Error("Missing weather body");
  const reader = message.body.getReader(),
    chunks: Uint8Array[] = [];
  let size = 0;
  try {
    for (;;) {
      const { value, done } = await reader.read();
      if (done) break;
      size += value.length;
      if (size > limit) throw Error("Weather size limit");
      chunks.push(value);
    }
  } finally {
    await reader.cancel().catch(() => {});
  }
  const bytes = new Uint8Array(size);
  let offset = 0;
  for (const c of chunks) {
    bytes.set(c, offset);
    offset += c.length;
  }
  return JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes));
}
