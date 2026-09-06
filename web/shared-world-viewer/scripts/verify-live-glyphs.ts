/** Real local preview verification. No fixture interception and no private configuration access. */
import { chromium, expect } from "@playwright/test";
import { writeFile } from "node:fs/promises";
import { weatherGlyphDefinition } from "../src/weather-glyph";
import { fixture } from "../src/review";
import { altitude } from "../src/solar";
import { weatherResponse } from "../shared/weather-contract";

const browser = await chromium.launch({ channel: "chrome" });
try {
  const page = await browser.newPage({
    viewport: { width: 1440, height: 1050 },
  });
  const errors: string[] = [];
  let weatherRequests = 0;
  page.on("pageerror", (error) => errors.push(error.message));
  page.on("request", (request) => {
    if (request.url().endsWith("/api/weather")) weatherRequests++;
  });
  const responseEvent = page.waitForResponse(
    (r) => r.url() === "http://127.0.0.1:4180/api/weather",
  );
  await page.goto("http://127.0.0.1:4180/?fixture=five");
  await expect(page.locator(".review-note")).toHaveText(
    "Local live review · Sample places · Apple WeatherKit",
  );
  const response = await responseEvent;
  expect(response.status()).toBe(200);
  const entries = fixture("five").world.entries;
  const data = weatherResponse(
    await response.json(),
    entries.map((e) => e.coordinates),
  );
  const glyphs = page.locator(".row-weather .weather-glyph");
  await expect(glyphs).toHaveCount(5);
  const verifiedAt = Date.now();
  for (let i = 0; i < entries.length; i++) {
    const result = data.results.find(
      (r) =>
        r.coordinates.latitude === entries[i].coordinates.latitude &&
        r.coordinates.longitude === entries[i].coordinates.longitude,
    )!;
    expect(result.data).toBeDefined();
    const day = altitude(verifiedAt, entries[i]) >= 0;
    await expect(glyphs.nth(i)).toHaveAttribute(
      "data-kind",
      weatherGlyphDefinition(result.data!.current.condition, day).kind,
    );
    await expect(glyphs.nth(i)).toHaveAttribute(
      "data-phase",
      day ? "day" : "night",
    );
    await expect(glyphs.nth(i)).toBeVisible();
  }
  const rendered = await glyphs.evaluateAll((nodes) =>
    nodes.map((n) => ({
      kind: n.getAttribute("data-kind"),
      phase: n.getAttribute("data-phase"),
      width: n.getBoundingClientRect().width,
      height: n.getBoundingClientRect().height,
      paints: [...n.querySelectorAll("path,circle")].map((p) => ({
        fill: getComputedStyle(p).fill,
        stroke: getComputedStyle(p).stroke,
      })),
    })),
  );
  expect(
    rendered.every(
      (g) =>
        g.width === 22 &&
        g.height === 22 &&
        g.paints.every((p) => p.stroke !== "none"),
    ),
  ).toBe(true);
  await expect(page.locator(".lane-marker")).toHaveCount(5);
  await page.screenshot({
    path: "evidence/apple-live-glyph-places.png",
    fullPage: true,
  });
  await page.getByRole("button", { name: "Globe", exact: false }).click();
  await expect(page.locator(".place-details .weather-glyph")).toBeVisible();
  await page.screenshot({
    path: "evidence/apple-live-glyph-globe.png",
    fullPage: true,
  });
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await expect(page.locator(".weather-context")).toContainText("Forecast");
  await expect(page.locator(".place-details .weather-glyph")).toBeVisible();
  await page.screenshot({
    path: "evidence/apple-live-glyph-globe-forecast.png",
    fullPage: true,
  });
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator(".weather-context")).toContainText("Current");
  await page.getByRole("button", { name: "Places", exact: false }).click();
  await page.setViewportSize({ width: 390, height: 844 });
  await page.screenshot({ path: "evidence/apple-live-glyph-narrow.png" });
  expect(errors).toEqual([]);
  expect(weatherRequests).toBe(1);
  const evidence = {
    verifiedAt: new Date(verifiedAt).toISOString(),
    source:
      "real Apple WeatherKit via local live runner; no mocks or clock overrides",
    url: page.url(),
    browserStatus: response.status(),
    weatherRequests,
    pageErrors: errors,
    servedScripts: await page
      .locator("script[src]")
      .evaluateAll((nodes) => nodes.map((n) => n.getAttribute("src"))),
    servedStyles: await page
      .locator('link[rel="stylesheet"]')
      .evaluateAll((nodes) => nodes.map((n) => n.getAttribute("href"))),
    rows: entries.map((entry, i) => {
      const d = data.results.find(
        (r) =>
          r.coordinates.latitude === entry.coordinates.latitude &&
          r.coordinates.longitude === entry.coordinates.longitude,
      )!.data!;
      return {
        city: entry.city,
        condition: d.current.condition,
        celsius: d.current.celsius,
        observedAt: d.current.time,
        fetchedAt: d.fetchedAt,
        expiresAt: d.currentMetadata.expireTime,
        hourlyCount: d.hourly.length,
        glyph: rendered[i],
      };
    }),
    checks: [
      "five visible painted inline SVGs",
      "solar phase for each location",
      "Globe current and forecast glyph",
      "Return to Now",
      "one weather request across view switches and time exploration",
      "five existing daylight markers",
      "no page errors",
    ],
  };
  await writeFile(
    "evidence/apple-live-glyphs.json",
    JSON.stringify(evidence, null, 2) + "\n",
  );
  console.log(
    JSON.stringify({
      status: "passed",
      glyphs: rendered.length,
      weatherRequests,
      pageErrors: errors.length,
      evidence: "evidence/apple-live-glyphs.json",
    }),
  );
} finally {
  await browser.close();
}
