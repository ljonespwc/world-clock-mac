import test from "node:test";
import assert from "node:assert/strict";
import { InputError } from "../src/document";
import {
  coordinatesLabel,
  widgetWeatherReading,
  worldErrorCopy,
} from "../src/widget-presentation";

test("coordinates use compass directions in either hemisphere", () => {
  assert.equal(
    coordinatesLabel({ latitude: 49.2827, longitude: -123.1207 }),
    "49.28° N · 123.12° W",
  );
  assert.equal(
    coordinatesLabel({ latitude: -33.8688, longitude: 151.2093 }),
    "33.87° S · 151.21° E",
  );
  assert.equal(
    coordinatesLabel({ latitude: 0, longitude: 0 }),
    "0.00° N · 0.00° E",
  );
});

test("weather keeps conditions and honest empty states without metadata", () => {
  assert.equal(
    widgetWeatherReading({
      reading: "18°C · Partly Cloudy",
      conditionCode: "PartlyCloudy",
      context: "Stale · Current · Observed 2026-09-06 18:00 UTC",
    }),
    "18°C · Partly Cloudy",
  );
  assert.equal(
    widgetWeatherReading({
      reading: "Loading weather…",
      context: "Time is ready",
    }),
    "Loading weather…",
  );
  for (const reading of [
    "Weather not shared",
    "Weather out of range",
    "Weather unavailable",
  ])
    assert.equal(
      widgetWeatherReading({ reading, context: "Technical detail" }),
      "Weather unavailable",
    );
});

test("World errors do not expose parser or transport diagnostics", () => {
  for (const code of [
    "malformed",
    "version",
    "coordinates",
    "timezone",
    "oversized",
  ])
    assert.equal(
      worldErrorCopy(new InputError(code, "Sensitive parser diagnostic")),
      "This link could not be opened. Ask the sender for a new link.",
    );
  assert.match(
    worldErrorCopy(new InputError("missing", "diagnostic")),
    /could not be found/,
  );
  assert.match(
    worldErrorCopy(new InputError("expired", "diagnostic")),
    /expired/,
  );
  assert.match(
    worldErrorCopy(new InputError("revoked", "diagnostic")),
    /removed/,
  );
  assert.equal(
    worldErrorCopy(new Error("Network stack trace")),
    "This World is unavailable. Try again later.",
  );
});
