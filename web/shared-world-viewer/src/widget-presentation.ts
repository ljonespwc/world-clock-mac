import { InputError } from "./document";
import type { WeatherCopyResult } from "./weather";

export function coordinatesLabel({
  latitude,
  longitude,
}: {
  latitude: number;
  longitude: number;
}) {
  return `${Math.abs(latitude).toFixed(2)}° ${latitude < 0 ? "S" : "N"} · ${Math.abs(longitude).toFixed(2)}° ${longitude < 0 ? "W" : "E"}`;
}

// Provider metadata stays out of the widget's weather reading.
export function widgetWeatherReading(value: WeatherCopyResult) {
  if (value.conditionCode) return value.reading;
  return value.reading === "Loading weather…"
    ? value.reading
    : "Weather unavailable";
}

export function worldErrorCopy(error: unknown) {
  switch (error instanceof InputError ? error.code : "unavailable") {
    case "missing":
      return "This World could not be found. Ask the sender for a new link.";
    case "expired":
      return "This World has expired. Ask the sender to share it again.";
    case "revoked":
      return "This World has been removed. Ask the sender for a new link.";
    case "unavailable":
    case "limited":
      return "This World is unavailable. Try again later.";
    default:
      return "This link could not be opened. Ask the sender for a new link.";
  }
}
