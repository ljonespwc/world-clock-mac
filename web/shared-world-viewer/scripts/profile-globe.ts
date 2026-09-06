import { chromium, expect } from "@playwright/test";
import { writeFile } from "node:fs/promises";
import { REVIEW_NOW } from "../src/review";
const output = process.argv[2];
if (!output?.startsWith("evidence/"))
  throw new Error("Provide an evidence output path");
const browser = await chromium.launch({ channel: "chrome" });
try {
  const page = await browser.newPage({
    viewport: { width: 1280, height: 900 },
  });
  const textureResponses: Promise<{
    name: string;
    durationMs: number;
    bytes: number;
  }>[] = [];
  page.on("response", (response) => {
    if (/earth-(day|night|normal|roughness)\./.test(response.url()))
      textureResponses.push(
        (async () => {
          const bytes = (await response.body()).length;
          const timing = response.request().timing();
          return {
            name: new URL(response.url()).pathname,
            durationMs: timing.responseEnd,
            bytes,
          };
        })(),
      );
  });
  await page.clock.setFixedTime(REVIEW_NOW);
  await page.goto("http://127.0.0.1:4180/?fixture=five");
  const start = performance.now();
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  const canvas = page.locator("#earth");
  await expect(canvas).toHaveAttribute("data-instant", String(REVIEW_NOW));
  const readyMs = performance.now() - start;
  const textures = await Promise.all(textureResponses);
  const frameIntervals = await page.evaluate(async () => {
    const canvas = document.querySelector<HTMLCanvasElement>("#earth")!;
    const samples: number[] = [];
    let last = performance.now();
    for (let i = 0; i < 90; i++) {
      await new Promise<void>((resolve) =>
        requestAnimationFrame(() => resolve()),
      );
      const now = performance.now();
      samples.push(now - last);
      last = now;
      canvas.dispatchEvent(
        new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }),
      );
    }
    await new Promise<void>((resolve) =>
      requestAnimationFrame(() => resolve()),
    );
    return samples.slice(5).sort((a, b) => a - b);
  });
  const cdp = await page.context().newCDPSession(page);
  await cdp.send("Performance.enable");
  const metrics = async () =>
    Object.fromEntries(
      (await cdp.send("Performance.getMetrics")).metrics.map((m) => [
        m.name,
        m.value,
      ]),
    );
  const sample = async () => {
    const before = await metrics(),
      drawsBefore = await canvas.getAttribute("data-renders"),
      began = performance.now();
    await page.waitForTimeout(5000);
    const after = await metrics();
    return {
      drawsBefore,
      drawsAfter: await canvas.getAttribute("data-renders"),
      elapsedMs: performance.now() - began,
      taskMs: (after.TaskDuration - before.TaskDuration) * 1000,
      heapBytes: after.JSHeapUsedSize,
    };
  };
  const visible = await sample();
  await page.getByRole("button", { name: "▤ Places", exact: true }).click();
  const hidden = await sample();
  await writeFile(
    output,
    JSON.stringify(
      {
        browser: browser.version(),
        viewport: [1280, 900],
        readyMs,
        textures,
        payloadBytes: textures.reduce((s, t) => s + t.bytes, 0),
        manipulation: {
          frames: 90,
          medianMs: frameIntervals[Math.floor(frameIntervals.length * 0.5)],
          p95Ms: frameIntervals[Math.floor(frameIntervals.length * 0.95)],
        },
        visible,
        hidden,
        note: "Local Chrome cold browser context with real WeatherKit endpoint and fixed displayed time. Ready timing includes browser automation. RAF intervals are frame scheduling, not GPU timing. Heap excludes GPU allocations. Hidden means Globe hidden by the Places view.",
      },
      null,
      2,
    ),
  );
} finally {
  await browser.close();
}
