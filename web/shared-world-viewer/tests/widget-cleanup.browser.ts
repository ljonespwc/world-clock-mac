import { test, expect, type Page } from "@playwright/test";
import { encodeFragment } from "../src/document";
import { fixtureBytes, REVIEW_NOW } from "../src/review";
const review = "http://127.0.0.1:4200/";
const prohibited =
  /WeatherKit|Apple Weather|provider|data sources?|fixture|live review|observed|captured|snapshot|disclaimer|About this view|Explore this World here|The shared places stay|Download World|Get Meridian|\bUTC\b|\bCurrent\b|\bForecast\b|\bStale\b/i;
async function cleanWidget(page: Page) {
  // Exclude hidden alternate view and accessible-only local date descriptions.
  expect(await page.locator("#app").innerText()).not.toMatch(prohibited);
  await expect(
    page.locator(
      "#app .footer, #app .credits, #app .review-note, #app .weather-context, #app .weather-credit, #app .row-weather small",
    ),
  ).toHaveCount(0);
  await expect(page.locator("#app .row-weather[title]")).toHaveCount(0);
  await expect(page.getByRole("button", { name: /^[−+]1 day$/ })).toHaveCount(
    0,
  );
}
for (const width of [1440, 390]) {
  test(`clean widget, controls and weather in both views at ${width}px`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height: width > 760 ? 1800 : 1100 });
    await page.clock.setFixedTime(REVIEW_NOW);
    await page.goto(review + encodeFragment(fixtureBytes("five")));
    await expect(page.locator(".row-weather").first()).toHaveText(
      "18°C Partly Cloudy",
    );
    await expect(page.locator(".shared-note")).toHaveCount(0);
    const now = page.getByRole("button", {
      name: "Return to Now",
      exact: true,
    });
    const hour = page.locator(".step-controls button");
    await expect(now).toBeHidden();
    await expect(hour).toHaveCount(2);
    if (width > 760) await expect(hour.first()).toBeHidden();
    else {
      await expect(hour.first()).toBeVisible();
      await hour.last().click();
      await expect(page.locator("#app")).toHaveAttribute(
        "data-instant",
        String(REVIEW_NOW + 3600000),
      );
      await hour.first().click();
      await expect(page.locator("#app")).toHaveAttribute(
        "data-instant",
        String(REVIEW_NOW),
      );
      await now.click();
    }
    await cleanWidget(page);
    if (test.info().project.name === "chrome")
      await page.locator("#app").screenshot({
        path: `evidence/widget-cleanup-${width === 1440 ? "wide" : "narrow"}-places.png`,
      });
    await page.locator(".shared-ruler").press("ArrowRight");
    await expect(now).toBeVisible();
    await expect(page.locator("#app")).toHaveAttribute(
      "data-instant",
      String(REVIEW_NOW + 15 * 60000),
    );
    await now.click();
    await expect(now).toBeHidden();
    await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
    await expect(page.locator("#earth")).toHaveAttribute(
      "data-instant",
      String(REVIEW_NOW),
    );
    await expect(page.locator(".coordinates")).toHaveText(
      "49.28° N · 123.12° W",
    );
    await expect(
      page.locator(".globe-hint, .globe-controls, .place-picker"),
    ).toHaveCount(0);
    await expect(page.locator(".detail-time .detail-zone")).toHaveText("PDT");
    await expect(page.locator("#earth")).toHaveAttribute(
      "aria-label",
      /arrow keys.*plus and minus zoom/,
    );
    await cleanWidget(page);
    await expect(page.locator(".shared-ruler")).toBeVisible();
    await page.locator("#earth").evaluate(async () => document.fonts.ready);
    if (test.info().project.name === "chrome" && width === 1440) {
      await expect
        .poll(() => page.locator("#earth").getAttribute("data-renders"))
        .not.toBeNull();
      await page.waitForTimeout(600);
      await page
        .locator("#app")
        .screenshot({ path: "evidence/widget-cleanup-wide-globe.png" });
    }
  });
}
test("wide touch view retains hour controls without a globe toolbar", async ({
  browser,
}) => {
  const context = await browser.newContext({
    hasTouch: true,
    viewport: { width: 1280, height: 900 },
  });
  const page = await context.newPage();
  await page.goto(review + encodeFragment(fixtureBytes("five")));
  await expect(page.locator(".step-controls button").last()).toBeVisible();
  await page.locator(".step-controls button").last().click();
  await expect(page.locator("#app")).toHaveAttribute("data-mode", "exploring");
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator(".globe-controls")).toHaveCount(0);
  await context.close();
});
test("error and unavailable states stay concise at wide and narrow sizes", async ({
  page,
}) => {
  for (const width of [1440, 390]) {
    await page.setViewportSize({ width, height: 900 });
    for (const name of [
      "malformed",
      "version",
      "oversized",
      "timezone",
      "coordinates",
    ]) {
      await page.goto(review + encodeFragment(fixtureBytes(name)));
      await expect(page.getByRole("alert")).toContainText(
        "Ask the sender for a new link.",
      );
      await cleanWidget(page);
    }
    await page.goto(review + "?world=");
    await expect(page.getByRole("alert")).toBeVisible();
    await cleanWidget(page);
    await page.goto(
      "http://127.0.0.1:4202/" + encodeFragment(fixtureBytes("five")),
    );
    await expect(page.locator(".row-weather").first()).toHaveText(
      "Weather unavailable",
    );
    await cleanWidget(page);
    await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
    await expect(page.locator(".place-details .weather-reading")).toHaveText(
      "Weather unavailable",
    );
    await cleanWidget(page);
  }
});
