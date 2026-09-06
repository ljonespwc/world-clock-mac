import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
import { readFile } from "node:fs/promises";
import { encodeFragment } from "../src/document";
import { fixtureBytes, REVIEW_NOW } from "../src/review";
const basePort = Number(process.env.WEATHER_TEST_PORT ?? 4180);
const route = (port = basePort) =>
  "http://127.0.0.1:" + port + "/" + encodeFragment(fixtureBytes("five"));
test("weather success, hourly selection, no scrub requests, legal treatment and exact download", async ({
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
  await expect(page.locator(".row-weather").first()).toContainText("Current");
  await expect(page.locator(".weather-credit")).toHaveText(" · Data sources");
  await expect(page.getByRole("img", { name: "Apple Weather" })).toBeVisible();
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
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await expect(page.locator(".row-weather").first()).toContainText("Forecast");
  await page.screenshot({
    path: "evidence/weather-forecast-" + test.info().project.name + ".png",
    fullPage: true,
  });
  for (let i = 0; i < 4; i++)
    await page.getByRole("button", { name: "+1 day", exact: true }).click();
  await expect(page.locator(".row-weather").first()).toContainText(
    "out of range",
  );
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await page.getByRole("button", { name: "Globe", exact: false }).click();
  await expect(page.locator(".weather-context")).toContainText("Current");
  const downloadEvent = page.waitForEvent("download");
  await page.getByRole("link", { name: "Download World" }).click();
  expect(await readFile((await (await downloadEvent).path())!)).toEqual(
    Buffer.from(fixtureBytes("five")),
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
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await expect(page.locator(".hero-clock")).toHaveText("12:34PM");
  await expect(page.locator(".row-weather").first()).toContainText("Forecast");
});
for (const [port, expected] of [
  [basePort + 2, "Weather unavailable"],
  [basePort + 3, "Weather unavailable"],
  [basePort + 4, "Stale"],
] as const) {
  test("weather state " + port + " preserves the viewer", async ({ page }) => {
    const errors: string[] = [];
    page.on("pageerror", (e) => errors.push(e.message));
    await page.clock.setFixedTime(REVIEW_NOW);
    await page.goto(route(port));
    await expect(page.locator(".row-weather").first()).toContainText(expected);
    await page.getByRole("button", { name: "+1 hour", exact: true }).click();
    await page
      .getByRole("button", { name: "Return to Now", exact: true })
      .click();
    await expect(page.locator(".hero-clock")).toHaveText("11:34AM");
    await expect(
      page.getByRole("link", { name: "Download World" }),
    ).toBeVisible();
    expect((await new AxeBuilder({ page }).analyze()).violations).toEqual([]);
    const downloaded = page.waitForEvent("download");
    await page.getByRole("link", { name: "Download World" }).click();
    expect(await readFile((await (await downloaded).path())!)).toEqual(
      Buffer.from(fixtureBytes("five")),
    );
    expect(errors).toEqual([]);
    await page.screenshot({
      path:
        "evidence/weather-" + port + "-" + test.info().project.name + ".png",
      fullPage: true,
    });
  });
}
