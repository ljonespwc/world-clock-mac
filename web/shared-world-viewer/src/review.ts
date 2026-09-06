import type { WorldDocument } from "./document";
export const REVIEW_NOW = Date.parse("2026-09-04T18:34:00Z");
const id = (n: number) =>
  "A1000000-0000-4000-8000-" + String(n).padStart(12, "0");
export function fixture(name = "five"): WorldDocument {
  const places = [
    ["Vancouver", "America/Vancouver", 49.2827, -123.1207, "Lance"],
    ["New York", "America/New_York", 40.7128, -74.006, "Maya"],
    ["London", "Europe/London", 51.5074, -0.1278, "Mum"],
    ["Tokyo", "Asia/Tokyo", 35.6762, 139.6503, "Kenji"],
    ["Sydney", "Australia/Sydney", -33.8688, 151.2093, "Ava"],
  ];
  if (name === "boundaries")
    places.splice(
      0,
      5,
      ["Kiritimati", "Pacific/Kiritimati", 1.8721, -157.4278, "Tomorrow"],
      ["Pago Pago", "Pacific/Pago_Pago", -14.2756, -170.702, "Yesterday"],
      ["Tromsø", "Europe/Oslo", 69.6492, 18.9553, "Polar circle"],
      ["Kathmandu", "Asia/Kathmandu", 27.7172, 85.324, "Quarter hour"],
      [
        "Lord Howe Island",
        "Australia/Lord_Howe",
        -31.55,
        159.08,
        "Half-hour DST",
      ],
    );
  const entries = Array.from({ length: name === "dense" ? 64 : 5 }, (_, i) => {
    const p = places[i % places.length];
    return {
      id: id(i + 101),
      city: String(p[0]),
      timeZoneIdentifier: String(p[1]),
      coordinates: { latitude: Number(p[2]), longitude: Number(p[3]) },
      order: i,
      personLabel: String(p[4]) + (i >= 5 ? " " + (i + 1) : ""),
    };
  });
  const doc: WorldDocument = {
    format: "com.lancejones.meridian.world",
    version: 1,
    world: {
      id: id(1),
      name: "Five Places Across the Day",
      entries,
      homeEntryID: entries[0].id,
      viewPreferences: {
        clockFormat: "twelveHour",
        units: "metric",
        offsetMode: "relativeToHome",
        lastUsedView: "list",
      },
    },
  };
  if (name === "dense") doc.world.name = "Around the World · 64 People";
  if (name === "long") {
    doc.world.name =
      "The people we come home to, wherever in the world that happens to be";
    for (const e of entries) {
      e.personLabel =
        "Alexandra and Christopher — the whole family at the far end of the world";
      e.city =
        "A very long but valid city name that remains fully readable at every screen size";
    }
  }
  if (name === "24h" || name === "boundaries") {
    doc.world.viewPreferences.clockFormat = "twentyFourHour";
    doc.world.viewPreferences.offsetMode = "utc";
  }
  return doc;
}
export const reviewNames = [
  "five",
  "dense",
  "long",
  "24h",
  "boundaries",
  "weather",
  "stale",
  "no-weather",
  "malformed",
  "version",
  "format",
  "oversized",
  "duplicate-id",
  "duplicate-order",
  "home",
  "timezone",
  "coordinates",
] as const;
export function fixtureBytes(name: string) {
  const doc = fixture(name);
  if (name === "malformed") return new TextEncoder().encode("{bad json");
  if (name === "oversized") return new Uint8Array(262145);
  if (name === "version") doc.version = 2;
  if (name === "format") doc.format = "other";
  if (name === "duplicate-id")
    doc.world.entries[1].id = doc.world.entries[0].id;
  if (name === "duplicate-order") doc.world.entries[1].order = 0;
  if (name === "home") doc.world.homeEntryID = id(999);
  if (name === "timezone")
    doc.world.entries[0].timeZoneIdentifier = "Mars/Olympus_Mons";
  if (name === "coordinates") doc.world.entries[0].coordinates.latitude = 91;
  return new TextEncoder().encode(JSON.stringify(doc, null, 2));
}
