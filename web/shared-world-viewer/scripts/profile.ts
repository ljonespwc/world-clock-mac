import { chromium } from "@playwright/test";
import { writeFile } from "node:fs/promises";
import { encodeFragment } from "../src/document";
import { fixtureBytes, REVIEW_NOW } from "../src/review";
const origin = process.env.PROFILE_ORIGIN ?? "http://127.0.0.1:4178";
const output = process.env.PROFILE_OUTPUT ?? "evidence/performance.json";
const browser = await chromium.launch({ channel: "chrome" });
const context = await browser.newContext({
  viewport: { width: 1280, height: 900 },
  locale: "en-US",
});
const page = await context.newPage();
await page.clock.setFixedTime(REVIEW_NOW);
const errors: string[] = [];
const remote: string[] = [];
page.on("pageerror", (e) => errors.push(e.message));
page.on("console", (m) => {
  if (m.type() === "error") errors.push(m.text());
});
page.on("request", (r) => {
  if (!r.url().startsWith(origin)) remote.push(r.url());
});
await page.goto(origin + "/" + encodeFragment(fixtureBytes("five")));
await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
await page.waitForFunction(() =>
  document.querySelector("#earth")?.getAttribute("data-renders"),
);
await page.waitForTimeout(500);
const cdp = await context.newCDPSession(page);
await cdp.send("Performance.enable");
const metric = async () =>
  Object.fromEntries(
    (await cdp.send("Performance.getMetrics")).metrics.map((m) => [
      m.name,
      m.value,
    ]),
  );
const before = await metric(),
  draws = await page.locator("#earth").getAttribute("data-renders");
const requests: string[] = [];
page.on("request", (r) => requests.push(r.url()));
const start = performance.now();
await page.waitForTimeout(12000);
const after = await metric();
const elapsed = (performance.now() - start) / 1000;
await writeFile(
  output,
  JSON.stringify(
    {
      browser: browser.version(),
      origin,
      elapsedSeconds: elapsed,
      rendererTaskSeconds: after.TaskDuration - before.TaskDuration,
      rendererTaskCPUPercent:
        ((after.TaskDuration - before.TaskDuration) / elapsed) * 100,
      scriptSeconds: after.ScriptDuration - before.ScriptDuration,
      layoutSeconds: after.LayoutDuration - before.LayoutDuration,
      heapBytes: after.JSHeapUsedSize,
      drawsBefore: draws,
      drawsAfter: await page.locator("#earth").getAttribute("data-renders"),
      settledRequests: requests,
      externalRequests: remote,
      consoleErrors: errors,
      note: "CDP renderer task time is a CPU proxy, not whole-browser/GPU energy. Real 12-second wall-clock sample with fixed displayed review time.",
    },
    null,
    2,
  ),
);
await browser.close();
