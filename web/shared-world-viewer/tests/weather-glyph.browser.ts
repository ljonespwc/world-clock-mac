import { test, expect } from "@playwright/test";
import { weatherCodes, weatherGlyphDefinition } from "../src/weather-glyph";
import { fixture, fixtureBytes, REVIEW_NOW } from "../src/review";
import { encodeFragment } from "../src/document";
import { normalize } from "../server/weatherkit";
import { providerFixture } from "./weather-fixture";
import { altitude } from "../src/solar";

test("built live-mode Places and Globe render the selected current/hourly glyph", async ({
  page,
}) => {
  const now = REVIEW_NOW + 2 * 86400000;
  await page.clock.setFixedTime(now);
  await page.goto("http://127.0.0.1:4185/?fixture=five");
  const first = page.locator(".row-weather").first();
  await expect(first).toContainText("Partly Cloudy");
  await expect(first.locator("svg.weather-glyph")).toHaveAttribute(
    "data-kind",
    "partial-cloud",
  );
  await expect(first.locator(".wx-cloud")).toHaveCSS(
    "fill",
    "rgb(174, 199, 217)",
  );
  await expect(first.locator(".wx-sun")).toBeVisible();
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await expect(first).toContainText("Forecast");
  await expect(first.locator("svg.weather-glyph")).toHaveAttribute(
    "data-kind",
    "clear",
  );
  await page.getByRole("button", { name: "Globe", exact: false }).click();
  await expect(page.locator(".place-details .weather-glyph")).toHaveAttribute(
    "data-kind",
    "clear",
  );
  await expect(page.locator(".place-details .weather-glyph")).toHaveCSS(
    "width",
    "26px",
  );
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator(".place-details .weather-glyph")).toHaveAttribute(
    "data-kind",
    "partial-cloud",
  );
});

test("all conditions and fallback render visibly; night, narrow, contrast and daylight lanes remain correct", async ({
  page,
  context,
}) => {
  test.setTimeout(60000);
  const codes = [...weatherCodes, "FutureWeather"];
  const doc = fixture("dense");
  doc.world.name = "Deterministic weather glyph review";
  doc.world.entries = doc.world.entries.slice(0, codes.length).map((e, i) => ({
    ...e,
    personLabel: codes[i],
    city: "Vancouver",
    timeZoneIdentifier: "America/Vancouver",
    coordinates: { latitude: 49.2827 + i / 1000, longitude: -123.1207 },
  }));
  const results = doc.world.entries.map((e, i) => {
    const raw = providerFixture();
    raw.currentWeather.conditionCode = codes[i];
    raw.forecastHourly.hours.forEach((h) => (h.conditionCode = codes[i]));
    return { coordinates: e.coordinates, data: normalize(raw, REVIEW_NOW) };
  });
  let requests = 0;
  await page.route("**/api/weather", async (route) => {
    requests++;
    await route.fulfill({ json: { version: 1, results } });
  });
  await page.clock.setFixedTime(REVIEW_NOW);
  await page.goto(
    `http://127.0.0.1:${process.env.WEATHER_TEST_PORT ?? 4180}/` +
      encodeFragment(new TextEncoder().encode(JSON.stringify(doc))),
  );
  const glyphs = page.locator(".row-weather .weather-glyph");
  await expect(glyphs).toHaveCount(codes.length);
  for (let i = 0; i < codes.length; i++) {
    const glyph = glyphs.nth(i);
    await expect(glyph).toHaveAttribute(
      "data-kind",
      weatherGlyphDefinition(codes[i], true).kind,
    );
    await expect(glyph).toHaveAttribute(
      "data-phase",
      altitude(REVIEW_NOW, doc.world.entries[i]) >= 0 ? "day" : "night",
    );
    await expect(glyph).toHaveAttribute("aria-hidden", "true");
    await expect(glyph).toHaveAttribute("focusable", "false");
  }
  const painted = await glyphs.evaluateAll((nodes) =>
    nodes.every(
      (n) =>
        n.getBoundingClientRect().width === 22 &&
        [...n.querySelectorAll("path,circle")].every((p) => {
          const s = getComputedStyle(p);
          return (
            s.stroke !== "none" &&
            s.stroke !== "rgb(0, 0, 0)" &&
            s.stroke !== "rgba(0, 0, 0, 0)"
          );
        }),
    ),
  );
  expect(painted).toBe(true);
  const day = await glyphs.evaluateAll((nodes) =>
    nodes.map((n) => n.outerHTML),
  );
  await expect(page.locator(".lane-marker")).toHaveCount(codes.length);
  expect(
    await page
      .locator(".lane-marker")
      .evaluateAll((nodes) =>
        nodes.every(
          (n) =>
            n.textContent === "☀" &&
            n.parentElement?.querySelectorAll(".lane-marker").length === 1 &&
            n.parentElement.querySelectorAll("svg").length === 0,
        ),
      ),
  ).toBe(true);
  for (let i = 0; i < 12; i++)
    await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await expect(glyphs.first()).toHaveAttribute("data-phase", "night");
  await expect(glyphs.first().locator(".wx-moon")).toBeVisible();
  await expect(glyphs.first().locator(".wx-sun")).toHaveCount(0);
  expect(
    await page
      .locator(".lane-marker")
      .evaluateAll((nodes) =>
        nodes.every(
          (n) =>
            n.textContent === "☾" &&
            n.parentElement?.querySelectorAll(".lane-marker").length === 1 &&
            n.parentElement.querySelectorAll("svg").length === 0,
        ),
      ),
  ).toBe(true);
  const night = await glyphs.evaluateAll((nodes) =>
    nodes.map((n) => n.outerHTML),
  );
  await page.getByRole("button", { name: "Globe", exact: false }).click();
  await expect(page.locator(".place-details .wx-moon")).toBeVisible();
  await page.getByRole("button", { name: "Places", exact: false }).click();
  await page.setViewportSize({ width: 390, height: 844 });
  await page.emulateMedia({ reducedMotion: "reduce", contrast: "more" });
  await expect(glyphs.first()).toHaveCSS("stroke-width", "2.2px");
  await expect(glyphs.first()).toHaveCSS("pointer-events", "none");
  expect(
    await glyphs.evaluateAll((nodes) =>
      nodes.every((n) => n.getAnimations({ subtree: true }).length === 0),
    ),
  ).toBe(true);
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  await page.screenshot({
    path: "evidence/weather-glyph-narrow-" + test.info().project.name + ".png",
    fullPage: true,
  });
  await page.emulateMedia({ forcedColors: "active", reducedMotion: "reduce" });
  expect(
    await glyphs.evaluateAll((nodes) =>
      nodes.every((n) =>
        [...n.querySelectorAll("path,circle")].every(
          (p) => getComputedStyle(p).stroke !== "none",
        ),
      ),
    ),
  ).toBe(true);
  expect(requests).toBe(1);

  // Contact sheet uses the actual rendered SVG and stylesheet from the tested built page.
  // Deterministic test data only; this is not evidence of live Apple conditions.
  const css = await page.evaluate(() =>
    [...document.styleSheets]
      .flatMap((s) => [...s.cssRules].map((r) => r.cssText))
      .join("\n"),
  );
  const sheet = await context.newPage();
  await sheet.setViewportSize({ width: 1100, height: 1080 });
  await sheet.setContent(
    "<style>" +
      css +
      "body{padding:32px}h1{font:24px system-ui}main{display:grid;grid-template-columns:repeat(4,1fr);gap:24px 12px;margin-top:28px}article{display:flex;align-items:center;gap:14px;font:12px system-ui}.weather-glyph{width:28px;height:28px;flex-basis:28px}</style><h1>Original Meridian weather glyphs</h1><p>Deterministic taxonomy review · day / night · 34 conditions + neutral fallback</p><main>" +
      codes
        .map(
          (code, i) =>
            "<article>" +
            day[i] +
            night[i] +
            "<span>" +
            code +
            "</span></article>",
        )
        .join("") +
      "</main>",
  );
  await sheet.screenshot({
    path: "evidence/weather-glyph-catalog-" + test.info().project.name + ".png",
    fullPage: true,
  });
  await sheet.close();
});
