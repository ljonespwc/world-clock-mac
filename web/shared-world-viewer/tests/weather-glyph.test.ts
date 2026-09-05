import { test } from "node:test";
import assert from "node:assert/strict";
import { weatherCodes, weatherGlyphDefinition } from "../src/weather-glyph";
import { liveWeatherCopy } from "../src/live-weather";
import { weatherCopy } from "../src/weather";
import { normalize } from "../server/weatherkit";
import { providerFixture } from "./weather-fixture";
import { REVIEW_NOW } from "../src/review";

// Native WeatherModels/LivingClockScenes taxonomy, recorded independently of the glyph map.
const nativeCodes =
  "clear mostlyClear partlyCloudy cloudy mostlyCloudy blowingDust foggy haze smoky breezy windy drizzle heavyRain rain sunShowers hail hurricane isolatedThunderstorms scatteredThunderstorms strongStorms thunderstorms tropicalStorm blizzard blowingSnow flurries heavySnow snow sunFlurries freezingDrizzle freezingRain frigid sleet wintryMix hot".split(
    " ",
  );
test("all 34 native and REST condition codes have original local geometry in both phases", () => {
  assert.equal(nativeCodes.length, 34);
  assert.deepEqual(
    weatherCodes.map((c) => c[0].toLowerCase() + c.slice(1)),
    nativeCodes,
  );
  for (const code of nativeCodes)
    for (const day of [true, false]) {
      const glyph = weatherGlyphDefinition(code, day);
      assert.notEqual(glyph.kind, "unknown", code);
      assert.ok(glyph.parts.length > 0, code);
      assert.deepEqual(
        glyph,
        weatherGlyphDefinition(code[0].toUpperCase() + code.slice(1), day),
      );
      assert.doesNotMatch(
        JSON.stringify(glyph.parts),
        /https?:|href|script|image|foreignObject/,
      );
    }
});
test("celestial variants follow day and night; overcast and rain remain weather-specific", () => {
  for (const code of [
    "Clear",
    "MostlyClear",
    "PartlyCloudy",
    "Haze",
    "SunShowers",
    "IsolatedThunderstorms",
    "ScatteredThunderstorms",
    "SunFlurries",
    "Hot",
  ]) {
    assert.match(
      JSON.stringify(weatherGlyphDefinition(code, true).parts),
      /wx-sun/,
    );
    assert.match(
      JSON.stringify(weatherGlyphDefinition(code, false).parts),
      /wx-moon/,
    );
    assert.doesNotMatch(
      JSON.stringify(weatherGlyphDefinition(code, false).parts),
      /wx-sun/,
    );
  }
  for (const code of ["Cloudy", "Rain", "Snow"])
    assert.deepEqual(
      weatherGlyphDefinition(code, true).parts,
      weatherGlyphDefinition(code, false).parts,
    );
});
test("unknown codes remain neutral; captured descriptions normalize safely", () => {
  for (const code of ["FutureWeather", "", "<script>alert(1)</script>"]) {
    const glyph = weatherGlyphDefinition(code, true);
    assert.equal(glyph.kind, "unknown");
    assert.match(JSON.stringify(glyph.parts), /wx-neutral/);
    assert.doesNotMatch(JSON.stringify(glyph.parts), /script|sun|rain|snow/);
  }
  assert.equal(
    weatherGlyphDefinition("Partly cloudy", true).kind,
    "partial-cloud",
  );
});
test("glyph condition comes from the exact current/hourly text sample and is absent without data", () => {
  const coordinates = { latitude: 49.2827, longitude: -123.1207 };
  const data = normalize(providerFixture(), REVIEW_NOW);
  const state = {
    status: "ready" as const,
    response: { version: 1 as const, results: [{ coordinates, data }] },
  };
  const copy = (instant: number, live: boolean) =>
    liveWeatherCopy(state, coordinates, instant, REVIEW_NOW, live, "metric");
  assert.equal(copy(REVIEW_NOW, true).conditionCode, "PartlyCloudy");
  assert.equal(copy(REVIEW_NOW + 3600000, false).conditionCode, "Clear");
  assert.equal(copy(REVIEW_NOW - 3600000, false).conditionCode, undefined);
  assert.equal(copy(REVIEW_NOW + 72 * 3600000, false).conditionCode, undefined);
  for (const status of ["disabled", "loading", "unavailable"] as const)
    assert.equal(
      liveWeatherCopy(
        { status },
        coordinates,
        REVIEW_NOW,
        REVIEW_NOW,
        true,
        "metric",
      ).conditionCode,
      undefined,
    );
  assert.equal(
    liveWeatherCopy(
      { ...state, status: "unavailable" },
      coordinates,
      REVIEW_NOW,
      REVIEW_NOW,
      true,
      "metric",
    ).conditionCode,
    "PartlyCloudy",
  );
  assert.equal(
    weatherCopy(
      {
        capturedAt: new Date(REVIEW_NOW).toISOString(),
        entries: [{ entryID: "a", celsius: 18, condition: "Rain" }],
      },
      "a",
      REVIEW_NOW,
      "metric",
    ).conditionCode,
    "Rain",
  );
});
