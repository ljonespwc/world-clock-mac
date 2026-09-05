import type { Entry } from "./document";
import { zoned } from "./time";
const rad = Math.PI / 180;
export function vector(latitude: number, longitude: number): number[] {
  const p = latitude * rad,
    l = longitude * rad;
  return [Math.cos(p) * Math.sin(l), Math.sin(p), Math.cos(p) * Math.cos(l)];
}
// Native SunPosition's deterministic J2000 approximation, shared by lighting and almanac.
export function sunDirection(ms: number) {
  const d = ms / 86400000 + 2440587.5 - 2451545;
  const a = ((357.528 + 0.9856003 * d) % 360) * rad;
  const l =
    (((280.46 + 0.9856474 * d) % 360) +
      1.915 * Math.sin(a) +
      0.02 * Math.sin(2 * a)) *
    rad;
  const o = (23.439 - 0.0000004 * d) * rad;
  const ra = Math.atan2(Math.cos(o) * Math.sin(l), Math.cos(l));
  const dec = Math.asin(Math.sin(o) * Math.sin(l));
  const c = d / 36525;
  const lng =
    ra -
    ((280.46061837 +
      360.98564736629 * d +
      0.000387933 * c * c -
      (c * c * c) / 38710000) %
      360) *
      rad;
  return [
    Math.cos(dec) * Math.sin(lng),
    Math.sin(dec),
    Math.cos(dec) * Math.cos(lng),
  ];
}
export function altitude(ms: number, e: Entry) {
  const v = vector(e.coordinates.latitude, e.coordinates.longitude),
    s = sunDirection(ms);
  return v.reduce((sum, x, i) => sum + x * s[i], 0) - Math.sin(-0.833 * rad);
}
export interface SolarDay {
  start: number;
  end: number;
  startsLight: boolean;
  condition: "regular" | "polarDay" | "polarNight";
  events: { kind: "Sunrise" | "Sunset"; ms: number }[];
  ranges: [number, number][];
}
const cache = new Map<string, SolarDay>();
export function fraction(ms: number, zone: string) {
  const z = zoned(ms, zone);
  return (z.hour * 3600 + z.minute * 60 + z.second) / 86400;
}
export function solarDay(ms: number, e: Entry): SolarDay {
  const z = zoned(ms, e.timeZoneIdentifier),
    key = JSON.stringify([
      e.coordinates,
      e.timeZoneIdentifier,
      z.toPlainDate().toString(),
    ]);
  const found = cache.get(key);
  if (found) return found;
  const start = z.startOfDay().epochMilliseconds,
    end = z.startOfDay().add({ days: 1 }).epochMilliseconds;
  const startsLight = altitude(start, e) >= 0;
  const events: SolarDay["events"] = [];
  for (let a = start; a < end; a += 600000) {
    const b = Math.min(a + 600000, end);
    const rising = altitude(a, e) < 0;
    if (rising === altitude(b, e) < 0) continue;
    let low = a,
      high = b;
    for (let i = 0; i < 28; i++) {
      const mid = (low + high) / 2;
      if (altitude(mid, e) >= 0 === rising) high = mid;
      else low = mid;
    }
    events.push({
      kind: rising ? "Sunrise" : "Sunset",
      ms: Math.round((low + high) / 2),
    });
  }
  const ranges: [number, number][] = [];
  let begin = startsLight ? 0 : null;
  for (const event of events) {
    const f = fraction(event.ms, e.timeZoneIdentifier);
    if (event.kind === "Sunrise") begin = f;
    else if (begin !== null) {
      ranges.push([begin, f]);
      begin = null;
    }
  }
  if (begin !== null) ranges.push([begin, 1]);
  const result: SolarDay = {
    start,
    end,
    startsLight,
    events,
    ranges,
    condition: events.length
      ? "regular"
      : startsLight
        ? "polarDay"
        : "polarNight",
  };
  if (cache.size > 512) cache.clear();
  cache.set(key, result);
  return result;
}
export function transition(ms: number, e: Entry, day = solarDay(ms, e)) {
  if (day.condition === "polarDay") return "Sun above the horizon all day";
  if (day.condition === "polarNight") return "Sun below the horizon all day";
  const next =
    day.events.find((v) => v.ms > ms) ??
    solarDay(day.end, e).events.find((v) => v.ms > ms);
  if (!next) return "Next daylight transition unavailable";
  const min = Math.max(1, Math.ceil((next.ms - ms) / 60000));
  return (
    next.kind +
    " in " +
    (Math.floor(min / 60) ? Math.floor(min / 60) + " hr " : "") +
    (min % 60 ? (min % 60) + " min" : "")
  ).trim();
}
export function moonPhase(ms: number) {
  const age = ((((ms / 1000 - 947182440) / 86400 / 29.530588853) % 1) + 1) % 1;
  return [
    "New moon",
    "Waxing crescent",
    "First quarter",
    "Waxing gibbous",
    "Full moon",
    "Waning gibbous",
    "Last quarter",
    "Waning crescent",
  ][Math.floor(age * 8 + 0.5) % 8];
}
