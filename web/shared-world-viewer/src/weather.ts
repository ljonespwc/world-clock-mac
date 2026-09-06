/** Provisional captured-weather seam; never part of .meridianworld v1. */
export interface WeatherCopyResult {
  reading: string;
  context: string;
  conditionCode?: string;
}
export interface CapturedWeather {
  capturedAt: string;
  entries: { entryID: string; celsius: number; condition: string }[];
}
export function validateWeather(
  value: unknown,
  ids: string[],
): CapturedWeather {
  const v = value as CapturedWeather;
  if (
    !v ||
    typeof v !== "object" ||
    Object.keys(v).sort().join() !== "capturedAt,entries" ||
    typeof v.capturedAt !== "string" ||
    !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{3})?Z$/.test(v.capturedAt) ||
    !Number.isFinite(Date.parse(v.capturedAt)) ||
    !Array.isArray(v.entries) ||
    v.entries.length > 64
  )
    throw new Error("Invalid captured weather.");
  const seen = new Set<string>();
  for (const e of v.entries) {
    if (
      !e ||
      Object.keys(e).sort().join() !== "celsius,condition,entryID" ||
      !ids.includes(e.entryID) ||
      seen.has(e.entryID) ||
      !Number.isFinite(e.celsius) ||
      e.celsius < -100 ||
      e.celsius > 70 ||
      typeof e.condition !== "string" ||
      !e.condition.trim() ||
      e.condition.length > 80 ||
      /[\u0000-\u001f]/.test(e.condition)
    )
      throw new Error("Invalid captured weather.");
    seen.add(e.entryID);
  }
  return v;
}
export function weatherCopy(
  weather: CapturedWeather | undefined,
  id: string,
  now: number,
  units: string,
): WeatherCopyResult {
  const entry = weather?.entries.find((e) => e.entryID === id);
  if (!entry || !weather)
    return {
      reading: "Weather not shared",
      context: "Time and daylight are calculated here.",
    };
  const temperature =
    units === "imperial"
      ? Math.round((entry.celsius * 9) / 5 + 32) + "°F"
      : Math.round(entry.celsius) + "°C";
  const stale = now - Date.parse(weather.capturedAt) > 3 * 3600000;
  return {
    conditionCode: entry.condition,
    reading: temperature + " · " + entry.condition,
    context:
      (stale ? "Stale snapshot · " : "Captured · ") +
      new Date(weather.capturedAt)
        .toISOString()
        .replace("T", " ")
        .replace(/:\d\d(?:\.\d+)?Z$/, " UTC") +
      " · Not live or forecast",
  };
}
