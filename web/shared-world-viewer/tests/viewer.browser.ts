import { test, expect, type Page } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
import { readFile } from "node:fs/promises";
import { encodeFragment } from "../src/document";
import { fixtureBytes, REVIEW_NOW } from "../src/review";
const route = (name = "five") => "/" + encodeFragment(fixtureBytes(name));
test("bounded maximum-size fragment survives browser navigation", async ({
  page,
}) => {
  const raw = await readFile("fixtures/maximum-unicode.meridianworld");
  const bytes = new Uint8Array(262144).fill(32);
  bytes.set(raw);
  await page.goto("/" + encodeFragment(bytes));
  await expect(page.locator(".place-row")).toHaveCount(64);
});
test("time ruler expands honestly beyond three days and resets", async ({
  page,
}) => {
  await open(page);
  for (let i = 0; i < 5; i++)
    await page.getByRole("button", { name: "+1 day", exact: true }).click();
  await expect(page.locator(".shared-ruler")).toHaveAttribute("max", "7200");
  await expect(page.locator(".ruler-labels")).toContainText("+5 days");
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator(".shared-ruler")).toHaveAttribute("max", "4320");
});
test("untrusted names remain inert text", async ({ page }) => {
  const raw = JSON.parse(new TextDecoder().decode(fixtureBytes("five")));
  raw.world.name = '<img src=x onerror="window.injected=true">';
  await page.goto(
    "/" + encodeFragment(new TextEncoder().encode(JSON.stringify(raw))),
  );
  await expect(page.locator(".world-name")).toHaveText(raw.world.name);
  expect(await page.evaluate(() => Object.hasOwn(window, "injected"))).toBe(
    false,
  );
});
async function open(page: Page, name = "five") {
  await page.clock.setFixedTime(REVIEW_NOW);
  await page.goto(route(name));
  await expect(page.locator(".world-name")).toBeVisible();
}
test("Places and exact snapshot download; no persistence or external network", async ({
  page,
}) => {
  const external: string[] = [];
  page.on("request", (r) => {
    if (
      !r.url().startsWith("http://127.0.0.1:4177") &&
      !r.url().startsWith("blob:")
    )
      external.push(r.url());
  });
  await open(page);
  await expect(page.locator(".place-row")).toHaveCount(5);
  await expect(page.locator(".hero-clock")).toHaveText("11:34AM");
  const downloadPromise = page.waitForEvent("download");
  await page.getByRole("link", { name: "Download World" }).click();
  const download = await downloadPromise;
  expect(await readFile((await download.path())!)).toEqual(
    Buffer.from(fixtureBytes("five")),
  );
  expect(external).toEqual([]);
  expect(
    await page.evaluate(() => ({
      cookies: document.cookie,
      local: localStorage.length,
      session: sessionStorage.length,
    })),
  ).toEqual({ cookies: "", local: 0, session: 0 });
});
test("one instant survives view switches, row focus, time travel and Return to Now", async ({
  page,
}) => {
  await open(page);
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW + 3600000),
  );
  await expect(page.locator(".hero-clock")).toHaveText("12:34PM");
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW + 3600000),
  );
  await page.locator(".place-picker button").nth(2).click();
  await expect(page.locator(".detail-name")).toHaveText("London (Mum)");
  await expect(page.locator(".detail-clock")).toHaveText("8:34PM");
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
  await page.getByRole("button", { name: "▤ Places", exact: true }).click();
  await expect(page.locator(".place-row.selected .place-name")).toHaveText(
    "Mum",
  );
  await expect(page.locator(".hero-clock")).toHaveText("11:34AM");
});
test("keyboard row lane scrubbing and shared ruler", async ({ page }) => {
  await open(page);
  const lane = page.getByRole("slider", {
    name: "Time in Lance, Vancouver",
    exact: true,
  });
  await lane.focus();
  await page.keyboard.press("ArrowRight");
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW + 15 * 60000),
  );
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  const ruler = page.getByRole("slider", {
    name: "Shared time travel, minutes from now",
    exact: true,
  });
  await ruler.focus();
  await page.keyboard.press("ArrowLeft");
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW - 15 * 60000),
  );
  await expect(ruler).toBeFocused();
});
test("globe markers, drag, keyboard rotation and zoom change pixels without changing instant", async ({
  page,
}) => {
  await open(page);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  const canvas = page.locator("#earth");
  await expect(canvas).toHaveAttribute("data-instant", String(REVIEW_NOW));
  const first = await canvas.screenshot();
  await canvas.focus();
  await page.keyboard.press("ArrowRight");
  await page.keyboard.press("+");
  await expect
    .poll(async () => Buffer.compare(first, await canvas.screenshot()))
    .not.toBe(0);
  const rect = (await canvas.boundingBox())!;
  await page.mouse.move(rect.x + rect.width * 0.5, rect.y + rect.height * 0.5);
  await page.mouse.down();
  await page.mouse.move(rect.x + rect.width * 0.7, rect.y + rect.height * 0.6, {
    steps: 8,
  });
  await page.mouse.up();
  await page
    .getByRole("button", { name: "Focus selected", exact: true })
    .click();
  await page
    .getByRole("button", { name: "Focus Lance, Vancouver", exact: true })
    .click();
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
});
test("invalid, unsupported, oversized and missing input never renders places or download", async ({
  page,
}) => {
  for (const name of [
    "malformed",
    "version",
    "oversized",
    "duplicate-id",
    "duplicate-order",
    "home",
    "timezone",
    "coordinates",
  ]) {
    await page.goto(route(name));
    await expect(page.getByRole("alert")).toBeVisible();
    await expect(page.locator(".place-row")).toHaveCount(0);
    await expect(
      page.getByRole("link", { name: "Download World" }),
    ).toHaveCount(0);
  }
  await page.goto("/?world=");
  await expect(page.getByRole("alert")).toBeVisible();
});
test("dense and long labels reflow at narrow widths and preserve all entries", async ({
  page,
}) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await open(page, "dense");
  await expect(page.locator(".place-row")).toHaveCount(64);
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  await open(page, "long");
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator(".detail-name")).toBeVisible();
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
});
test("keyboard accessibility, contrast and reduced motion in both views", async ({
  page,
}) => {
  await page.emulateMedia({ reducedMotion: "reduce", contrast: "more" });
  await open(page);
  expect((await new AxeBuilder({ page }).analyze()).violations).toEqual([]);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).focus();
  await page.keyboard.press("Enter");
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
  expect((await new AxeBuilder({ page }).analyze()).violations).toEqual([]);
});
test("no store listing is invented; informational dialog closes with Escape", async ({
  page,
}) => {
  await open(page);
  await page
    .locator("#page-hero-acquisition")
    .getByRole("button", { name: "Get Meridian for Mac", exact: true })
    .click();
  await expect(page.getByRole("dialog")).toContainText(
    "has not been announced",
  );
  await page.keyboard.press("Escape");
  await expect(page.getByRole("dialog")).not.toBeVisible();
});
test("settled globe performs no repeated draws or network polling", async ({
  page,
}) => {
  await open(page);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
  await page.waitForTimeout(250);
  const count = await page.locator("#earth").getAttribute("data-renders");
  const requests: string[] = [];
  page.on("request", (r) => requests.push(r.url()));
  await page.waitForTimeout(2200);
  expect(await page.locator("#earth").getAttribute("data-renders")).toEqual(
    count,
  );
  expect(requests).toEqual([]);
});
test("core works offline after loading; texture failure retains usable details", async ({
  page,
  context,
}) => {
  await open(page);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
  await context.setOffline(true);
  await page.getByRole("button", { name: "+1 day", exact: true }).click();
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW + 86400000),
  );
  await context.setOffline(false);
  await page.route("**/earth-day.webp*", (r) => r.abort());
  await page.goto("about:blank");
  await open(page);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator(".globe-status")).toContainText(
    "imagery is unavailable",
  );
  await page.locator(".place-picker button").nth(2).click();
  await expect(page.locator(".detail-name")).toHaveText("London (Mum)");
});
test("production has no review-mode fallback, no page errors", async ({
  page,
}) => {
  const errors: string[] = [];
  page.on("pageerror", (e) => errors.push(e.message));
  await page.goto("/?fixture=five");
  await expect(
    page.getByRole("heading", { name: "World unavailable" }),
  ).toBeVisible();
  await open(page);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
  expect(errors).toEqual([]);
});
