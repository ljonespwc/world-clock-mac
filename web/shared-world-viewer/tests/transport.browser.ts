import { test, expect } from "@playwright/test";
import { readFile } from "node:fs/promises";
import { fixtureBytes, fixture, REVIEW_NOW } from "../src/review";
const code = (n: number) => String(n).padStart(32, "0");
const origin = "http://127.0.0.1:4191";
const url = (n = 3, port = 4191) => `http://127.0.0.1:${port}/s/${code(n)}`;
test("short link renders Places and Globe from one snapshot, exact download, one authorized weather call", async ({
  page,
}) => {
  await page.clock.setFixedTime(REVIEW_NOW);
  const errors: string[] = [],
    external: string[] = [],
    bodies: (string | null)[] = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => {
    if (m.type() === "error") errors.push(m.text());
  });
  page.on("request", (r) => {
    if (!r.url().startsWith(origin) && !r.url().startsWith("blob:"))
      external.push(r.url());
    if (r.url().endsWith("/weather")) bodies.push(r.postData());
  });
  await page.goto(url());
  await expect(page.locator(".place-row")).toHaveCount(5);
  await expect(page.locator(".row-weather").first()).toContainText("Current");
  await expect(page.locator(".world-name")).toHaveText(
    "Five Places Across the Day",
  );
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW + 3600000),
  );
  await page.locator(".place-picker button").nth(2).click();
  await expect(page.locator(".detail-name")).toHaveText("London (Mum)");
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator("#app")).toHaveAttribute("data-mode", "live");
  const downloading = page.waitForEvent("download");
  await page.getByRole("link", { name: "Download World" }).click();
  const download = await downloading;
  expect(await readFile((await download.path())!)).toEqual(
    Buffer.from(fixtureBytes("five")),
  );
  expect(bodies).toEqual([null]);
  expect(external).toEqual([]);
  expect(errors).toEqual([]);
  expect(
    await page.evaluate(() => [
      document.cookie,
      localStorage.length,
      sessionStorage.length,
    ]),
  ).toEqual(["", 0, 0]);
  await page.screenshot({
    path: `evidence/transport-${test.info().project.name}-globe.png`,
  });
});
test("native-like upload preserves bytes and immutable old links after edited reshare", async ({
  request,
  page,
}) => {
  const raw = Buffer.concat([
    Buffer.from(fixtureBytes("five")),
    Buffer.from("\r\n  "),
  ]);
  const created = await request.post(origin + "/api/snapshots", {
    data: raw,
    headers: { "Content-Type": "application/json" },
  });
  expect(created.status()).toBe(201);
  const first = await created.json();
  const changed = fixture();
  changed.world.name = "Meridian family after edit";
  const second = await (
    await request.post(origin + "/api/snapshots", {
      data: JSON.stringify(changed),
      headers: { "Content-Type": "application/json" },
    })
  ).json();
  expect(first.code).not.toBe(second.code);
  await page.goto(first.url);
  await expect(page.locator(".world-name")).toHaveText(
    "Five Places Across the Day",
  );
  expect(
    await (
      await request.get(origin + `/api/snapshots/${first.code}/download`)
    ).body(),
  ).toEqual(raw);
  await page.goto(second.url);
  await expect(page.locator(".world-name")).toHaveText(changed.world.name);
});
test("64 entries and exact 256 KiB upload survive short-link browser flow at 390px", async ({
  request,
  page,
}) => {
  const padded = Buffer.alloc(256 * 1024, 32);
  Buffer.from(fixtureBytes("dense")).copy(padded);
  const create = await request.post(origin + "/api/snapshots", {
    data: padded,
    headers: { "Content-Type": "application/json" },
  });
  expect(create.status()).toBe(201);
  const created = await create.json();
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto(created.url);
  await expect(page.locator(".place-row")).toHaveCount(64);
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth <= innerWidth,
    ),
  ).toBe(true);
  const downloading = page.waitForEvent("download");
  await page.getByRole("link", { name: "Download World" }).click();
  expect(await readFile((await (await downloading).path())!)).toEqual(padded);
  await page.screenshot({
    path: `evidence/transport-${test.info().project.name}-dense-phone.png`,
  });
});
test("crawler gets specific metadata and no scripts or weather", async ({
  browser,
  request,
}) => {
  const context = await browser.newContext({
    userAgent: "Slackbot-LinkExpanding 1.0",
    extraHTTPHeaders: { Range: "bytes=0-65535" },
  });
  const page = await context.newPage();
  const requests: string[] = [];
  page.on("request", (r) => requests.push(r.url()));
  await page.goto(url());
  expect(await page.title()).toContain("Five Places Across the Day");
  await expect(page.locator('meta[property="og:description"]')).toHaveAttribute(
    "content",
    /Vancouver, New York, London, and Tokyo, plus 1 more/,
  );
  await expect(page.locator('meta[property="og:image"]')).toHaveAttribute(
    "content",
    /meridian-share-preview\.png/,
  );
  expect(requests.some((r) => r.includes("/api/"))).toBe(false);
  expect(await page.locator("script").count()).toBe(0);
  const weather = await request.post(
    origin + `/api/snapshots/${code(3)}/weather`,
    { headers: { "User-Agent": "Slackbot" } },
  );
  expect(weather.status()).toBe(403);
  await context.close();
});
test("expired, removed, missing and malformed shared links show honest HTTP and page states", async ({
  page,
}) => {
  for (const [n, status, copy] of [
    [1, 410, "expired"],
    [2, 410, "removed"],
    [999999, 404, "not found"],
  ] as const) {
    const response = await page.goto(url(n));
    expect(response?.status()).toBe(status);
    await expect(page.getByRole("alert")).toContainText(copy);
    await expect(
      page.getByRole("link", { name: "Download World" }),
    ).toHaveCount(0);
  }
  const response = await page.goto(origin + "/s/bad");
  expect(response?.status()).toBe(400);
  await expect(page.getByRole("alert")).toContainText("malformed");
  await page.screenshot({
    path: `evidence/transport-${test.info().project.name}-invalid.png`,
  });
});
test("unavailable snapshot response cannot fall back to example or injected proxy text", async ({
  page,
}) => {
  await page.route("**/api/snapshots/" + code(3), (route) =>
    route.fulfill({
      status: 503,
      contentType: "text/html",
      body: "private proxy internals",
    }),
  );
  await page.goto(url());
  await expect(page.getByRole("alert")).toContainText(
    "temporarily unavailable",
  );
  await expect(page.locator(".place-row")).toHaveCount(0);
  await expect(page.getByText("private proxy internals")).toHaveCount(0);
});
test("weather failure preserves complete viewer and selected instant", async ({
  page,
}) => {
  await page.goto(url(3, 4192));
  await expect(page.locator(".row-weather").first()).toContainText(
    "Weather unavailable",
  );
  await page.getByRole("button", { name: "+1 hour", exact: true }).click();
  const instant = await page.locator("#app").getAttribute("data-instant");
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    instant!,
  );
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator("#app")).toHaveAttribute("data-mode", "live");
  await expect(
    page.getByRole("link", { name: "Download World" }),
  ).toBeVisible();
  await page.screenshot({
    path: `evidence/transport-${test.info().project.name}-no-weather.png`,
  });
});

test("product rename changes presentation and acquisition, never user content or document format", async ({
  page,
  request,
}) => {
  await page.goto(url(5, 4193));
  await expect(page.locator(".world-name")).toHaveText("Meridian family");
  await expect(page.locator(".brand")).toHaveText("◉ Other & Name");
  await expect(
    page.getByRole("link", { name: "Get Other & Name for Mac ↗" }).first(),
  ).toHaveAttribute("href", "https://store.example/app");
  await expect(page.locator('meta[property="og:site_name"]')).toHaveAttribute(
    "content",
    "Other & Name",
  );
  expect(await page.title()).toBe("Meridian family · Other & Name");
  const response = await request.get(
    `http://127.0.0.1:4193/api/snapshots/${code(5)}/download`,
  );
  expect(response.headers()["content-disposition"]).toContain(".meridianworld");
  expect((await response.json()).format).toBe("com.lancejones.meridian.world");
});
