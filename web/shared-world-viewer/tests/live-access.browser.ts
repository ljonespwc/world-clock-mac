import { test, expect } from "@playwright/test";
import { REVIEW_NOW } from "../src/review";
test("live review uses current clock, real endpoint path and no captured fixture fallback", async ({
  page,
}) => {
  await page.clock.setFixedTime(REVIEW_NOW + 2 * 86400000);
  await page.goto("http://127.0.0.1:4185/?fixture=five");
  await expect(page.locator(".review-note")).toHaveText(
    "Local live review · Sample places · Apple WeatherKit",
  );
  await expect(page.locator(".hero-date")).toContainText("September 6, 2026");
  await expect(page.locator(".row-weather").first()).toContainText(
    "Current · Observed 2026-09-06",
  );
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await expect(page.locator(".row-weather").first()).toContainText("Forecast");
  await page.goto("http://127.0.0.1:4185/?fixture=weather");
  await expect(page.locator(".error")).toContainText(
    "Only the five-place live review",
  );
});
