import { decodeDocument, type WorldDocument } from "./document.js";

// Public homepage example, separate from development fixtures and their fixed clock.
// These five locations also work with the approved local WeatherKit preview.
export function exampleWorld() {
  const locations = [
    ["Alex", "Vancouver", "America/Vancouver", 49.2827, -123.1207],
    ["Sam", "New York", "America/New_York", 40.7128, -74.006],
    ["Mum", "London", "Europe/London", 51.5074, -0.1278],
    ["Emi", "Tokyo", "Asia/Tokyo", 35.6762, 139.6503],
    ["Zoe", "Sydney", "Australia/Sydney", -33.8688, 151.2093],
  ] as const;
  const entries = locations.map(
    ([personLabel, city, timeZoneIdentifier, latitude, longitude], order) => ({
      id: `b2000000-0000-4000-8000-${String(order + 1).padStart(12, "0")}`,
      personLabel,
      city,
      timeZoneIdentifier,
      coordinates: { latitude, longitude },
      order,
    }),
  );
  const document: WorldDocument = {
    format: "com.lancejones.meridian.world",
    version: 1,
    world: {
      id: "b2000000-0000-4000-8000-000000000100",
      name: "Friends across the world",
      entries,
      homeEntryID: entries[0].id,
      viewPreferences: {
        clockFormat: "twelveHour",
        units: "metric",
        offsetMode: "relativeToHome",
        lastUsedView: "globe",
      },
    },
  };
  return decodeDocument(
    new TextEncoder().encode(JSON.stringify(document, null, 2)),
  );
}
