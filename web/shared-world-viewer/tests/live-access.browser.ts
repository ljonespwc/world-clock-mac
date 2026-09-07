import { scrubBy } from "./widget-actions";
import { test, expect } from "@playwright/test";
import { REVIEW_NOW } from "../src/review";
test("live review uses current clock, real endpoint path and no captured fixture fallback", async ({
  page,
}) => {
  await page.clock.setFixedTime(REVIEW_NOW + 2 * 86400000);
  await page.goto("http://127.0.0.1:4185/?fixture=five");
  await expect(page.locator(".review-note")).toHaveCount(0);
  await expect(page.locator(".hero-date")).toContainText("September 6, 2026");
  await expect(page.locator(".row-weather").first()).toContainText(
    "18°C Partly Cloudy",
  );
  await scrubBy(page, 60);
  await expect(page.locator(".row-weather").first()).toContainText("Clear");
  await page.goto("http://127.0.0.1:4185/?fixture=weather");
  await expect(page.locator(".error")).toContainText(
    "This World is unavailable. Try again later.",
  );
});
