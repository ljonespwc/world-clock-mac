import { Temporal } from "@js-temporal/polyfill";
import type { Entry, World } from "./document";
const HOUR = 3600000;
export const DAY = HOUR * 24;
export const zoned = (ms: number, zone: string) =>
  Temporal.Instant.fromEpochMilliseconds(Math.trunc(ms)).toZonedDateTimeISO(
    zone,
  );
export function civilInstant(anchor: number, zone: string, fraction: number) {
  const d = zoned(anchor, zone).toPlainDate();
  const minutes = Math.round(Math.min(1, Math.max(0, fraction)) * 1440);
  const date = minutes === 1440 ? d.add({ days: 1 }) : d;
  return date
    .toPlainDateTime({
      hour: Math.floor((minutes % 1440) / 60),
      minute: minutes % 60,
    })
    .toZonedDateTime(zone, { disambiguation: "compatible" }).epochMilliseconds;
}
export function relativeDay(ms: number, zone: string, reference: string) {
  const days = zoned(ms, reference)
    .toPlainDate()
    .until(zoned(ms, zone).toPlainDate()).days;
  return days === 0
    ? "Today"
    : days === 1
      ? "Tomorrow"
      : days === -1
        ? "Yesterday"
        : days > 0
          ? days + " days ahead"
          : -days + " days behind";
}
export function offset(
  ms: number,
  zone: string,
  reference: string,
  mode: string,
) {
  const minutes =
    (zoned(ms, zone).offsetNanoseconds -
      (mode === "utc" ? 0 : zoned(ms, reference).offsetNanoseconds)) /
    60e9;
  if (mode === "utc" && minutes === 0) return "UTC";
  const n = Math.abs(minutes);
  return (
    (mode === "utc" ? "UTC" : "") +
    (minutes < 0 ? "−" : "+") +
    Math.floor(n / 60) +
    (n % 60 ? ":" + String(n % 60).padStart(2, "0") : "") +
    (mode === "utc" ? "" : "h")
  );
}
const formatters = new Map<string, Intl.DateTimeFormat>();
function formatter(
  zone: string,
  options: Intl.DateTimeFormatOptions,
  locale?: string,
) {
  const key = JSON.stringify([zone, options, locale]);
  let f = formatters.get(key);
  if (!f) {
    f = new Intl.DateTimeFormat(locale, { timeZone: zone, ...options });
    formatters.set(key, f);
  }
  return f;
}
export function clock(
  ms: number,
  zone: string,
  preference: string,
  locale?: string,
) {
  const parts = formatter(
    zone,
    {
      hour: "numeric",
      minute: "2-digit",
      ...(preference === "system"
        ? {}
        : preference === "twelveHour"
          ? { hour12: true }
          : { hourCycle: "h23" as const }),
    },
    locale,
  ).formatToParts(ms);
  return {
    digits: parts
      .filter((p) => p.type !== "dayPeriod")
      .map((p) => p.value)
      .join("")
      .trim(),
    period: parts.find((p) => p.type === "dayPeriod")?.value ?? "",
  };
}
export const dateLabel = (ms: number, zone: string) =>
  formatter(
    zone,
    { weekday: "long", year: "numeric", month: "long", day: "numeric" },
    "en",
  ).format(ms);
export function abbreviation(ms: number, zone: string) {
  const short = formatter(zone, { timeZoneName: "short" }, "en-CA")
    .formatToParts(ms)
    .find((p) => p.type === "timeZoneName")!.value;
  if (!/^(GMT|UTC)[+−-]/.test(short)) return short;
  const long = formatter(zone, { timeZoneName: "long" }, "en-CA")
    .formatToParts(ms)
    .find((p) => p.type === "timeZoneName")!.value;
  const initials = long
    .split(/[^A-Za-z]+/)
    .map((s) => s[0] ?? "")
    .join("");
  return /^[A-Z]{2,6}$/.test(initials) ? initials : short;
}
export function distance(now: number, selected: number) {
  const delta = selected - now;
  const absolute = Math.abs(delta);
  if (absolute < 30000) return "At now";
  const [scale, unit] =
    absolute < 90 * 60000
      ? [60000, "minute"]
      : absolute < 36 * HOUR
        ? [HOUR, "hour"]
        : [DAY, "day"];
  const value = Math.round(absolute / Number(scale));
  return (
    value +
    " " +
    unit +
    (value === 1 ? "" : "s") +
    " " +
    (delta < 0 ? "ago" : "from now")
  );
}
export class SelectedInstant {
  selected: number;
  mode: "live" | "exploring" = "live";
  constructor(private now: () => number = Date.now) {
    this.selected = now();
  }
  explore(ms: number) {
    if (!Number.isFinite(ms)) return;
    this.selected = Math.max(
      Date.UTC(1900, 0, 1),
      Math.min(Date.UTC(2100, 11, 31, 23, 59), ms),
    );
    this.mode = "exploring";
  }
  returnToNow() {
    this.mode = "live";
    this.selected = this.now();
  }
  tick() {
    if (this.mode === "live") this.selected = this.now();
  }
}
export function reading(ms: number, e: Entry, w: World, reference: Entry) {
  return {
    clock: clock(ms, e.timeZoneIdentifier, w.viewPreferences.clockFormat),
    date: dateLabel(ms, e.timeZoneIdentifier),
    relative: relativeDay(
      ms,
      e.timeZoneIdentifier,
      reference.timeZoneIdentifier,
    ),
    offset: offset(
      ms,
      e.timeZoneIdentifier,
      reference.timeZoneIdentifier,
      w.viewPreferences.offsetMode,
    ),
    zone: abbreviation(ms, e.timeZoneIdentifier),
  };
}
