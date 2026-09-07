import { scrubBy } from "./widget-actions";
import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
import { encodeFragment } from "../src/document";
import { fixtureBytes, REVIEW_NOW } from "../src/review";
const basePort = Number(process.env.WEATHER_TEST_PORT ?? 4180);
const route = (port = basePort) =>
  "http://127.0.0.1:" + port + "/" + encodeFragment(fixtureBytes("five"));
test("weather success, hourly selection and compact presentation without scrub requests", async ({
  page,
}) => {
  const errors: string[] = [],
    requests: string[] = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("request", (r) => {
    if (r.url().endsWith("/api/weather")) requests.push(r.postData()!);
  });
  await page.clock.setFixedTime(REVIEW_NOW);
  await page.goto(route());
  await expect(page.locator(".row-weather").first()).toContainText("18°C");
  await expect(page.locator(".row-weather").first()).toContainText(
    "Partly Cloudy",
  );
  await expect(page.locator(".weather-credit, .row-weather small")).toHaveCount(
    0,
  );
  await expect(page.getByRole("img", { name: "Apple Weather" })).toHaveCount(0);
  await page.screenshot({
    path: "evidence/live-weather-places-" + test.info().project.name + ".png",
    fullPage: true,
  });
  expect(JSON.parse(requests[0])).toEqual({
    version: 1,
    coordinates: JSON.parse(
      new TextDecoder().decode(fixtureBytes("five")),
    ).world.entries.map((e: { coordinates: unknown }) => e.coordinates),
  });
  await scrubBy(page, 60);
  await expect(page.locator(".row-weather").first()).toContainText("Clear");
  await page.screenshot({
    path: "evidence/weather-forecast-" + test.info().project.name + ".png",
    fullPage: true,
  });
  await page.locator(".shared-ruler").press("End");
  await expect(page.locator(".row-weather").first()).toContainText(
    "Weather unavailable",
  );
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await page.getByRole("button", { name: "Globe", exact: false }).click();
  await expect(page.locator(".place-details .weather-reading")).toContainText(
    "18°C Partly Cloudy",
  );
  await expect(page.locator(".weather-context")).toHaveCount(0);
  await expect(page.getByRole("link", { name: "Download World" })).toHaveCount(
    0,
  );
  expect(requests).toHaveLength(1);
  expect((await new AxeBuilder({ page }).analyze()).violations).toEqual([]);
  expect(errors).toEqual([]);
  await page.screenshot({
    path: "evidence/live-weather-globe-" + test.info().project.name + ".png",
    fullPage: true,
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await page.getByRole("button", { name: "Places", exact: false }).click();
  await expect(page.locator(".row-weather").first()).toBeVisible();
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  expect((await new AxeBuilder({ page }).analyze()).violations).toEqual([]);
  await page.screenshot({
    path: "evidence/live-weather-narrow-" + test.info().project.name + ".png",
    fullPage: true,
  });
});
test("slow weather leaves clock and interaction ready", async ({ page }) => {
  await page.clock.setFixedTime(REVIEW_NOW);
  await page.route("**/api/weather", async (route) => {
    const response = await route.fetch();
    await new Promise((resolve) => setTimeout(resolve, 1000));
    await route.fulfill({ response });
  });
  await page.goto(route(basePort + 1));
  await expect(page.locator(".row-weather").first()).toContainText("Loading");
  await page.screenshot({
    path: "evidence/weather-loading-" + test.info().project.name + ".png",
    fullPage: true,
  });
  await expect(page.locator(".hero-clock")).toBeVisible();
  await scrubBy(page, 60);
  await expect(page.locator(".hero-clock")).toHaveText("12:34PM");
  await expect(page.locator(".row-weather").first()).toContainText("Clear");
});
for (const [port, expected] of [
  [basePort + 2, "Weather unavailable"],
  [basePort + 3, "Weather unavailable"],
  [basePort + 4, "18°C"],
] as const) {
  test("weather state " + port + " preserves the viewer", async ({ page }) => {
    const errors: string[] = [];
    page.on("pageerror", (e) => errors.push(e.message));
    await page.clock.setFixedTime(REVIEW_NOW);
    await page.goto(route(port));
    await expect(page.locator(".row-weather").first()).toContainText(expected);
    await scrubBy(page, 60);
    await page
      .getByRole("button", { name: "Return to Now", exact: true })
      .click();
    await expect(page.locator(".hero-clock")).toHaveText("11:34AM");
    await expect(
      page.getByRole("link", { name: "Download World" }),
    ).toHaveCount(0);
    expect((await new AxeBuilder({ page }).analyze()).violations).toEqual([]);
    expect(errors).toEqual([]);
    await page.screenshot({
      path:
        "evidence/weather-" + port + "-" + test.info().project.name + ".png",
      fullPage: true,
    });
  });
}
