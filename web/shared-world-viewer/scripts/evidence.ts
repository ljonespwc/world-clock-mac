import { chromium } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
import { writeFile, readFile, readdir, stat } from "node:fs/promises";
import { gzipSync } from "node:zlib";
import { createHash } from "node:crypto";
import { fixture, fixtureBytes } from "../src/review";
import { encodeFragment, MAX_BYTES } from "../src/document";
const browser = await chromium.launch({ channel: "chrome" });
const context = await browser.newContext({
  viewport: { width: 1440, height: 1050 },
  locale: "en-US",
});
const page = await context.newPage();
const errors: string[] = [];
page.on("pageerror", (e) => errors.push(e.message));
page.on("console", (m) => {
  if (m.type() === "error") errors.push(m.text());
});
const shots: [string, string, number, number, string?][] = [
  ["desktop-places", "five", 1440, 1050],
  ["laptop-places", "five", 1280, 800],
  ["narrow-places", "five", 390, 844],
  ["desktop-globe", "five", 1440, 1050, "globe"],
  ["narrow-globe", "five", 390, 844, "globe"],
  ["dense", "dense", 1280, 900],
  ["long-labels", "long", 390, 844],
  ["no-weather", "no-weather", 1280, 900],
  ["captured-weather", "weather", 1440, 1050],
  ["stale-weather", "stale", 1440, 1050],
  ["24-hour", "24h", 1280, 900],
  ["boundaries", "boundaries", 1280, 900],
  ["invalid", "version", 1280, 800],
];
for (const [name, fixture, width, height, view] of shots) {
  await page.setViewportSize({ width, height });
  await page.goto("http://127.0.0.1:4176/?fixture=" + fixture);
  await page.evaluate(() => document.fonts.ready);
  if (view) {
    await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
    await page.waitForFunction(
      () => !!document.querySelector("#earth")?.getAttribute("data-renders"),
    );
  }
  await page.screenshot({
    path: "evidence/" + name + ".png",
    fullPage: width < 760,
  });
}
await page.setViewportSize({ width: 1280, height: 900 });
await page.emulateMedia({ reducedMotion: "reduce", contrast: "more" });
await page.goto("http://127.0.0.1:4176/?fixture=five");
await page
  .getByRole("slider", { name: "Time in Lance, Vancouver", exact: true })
  .focus();
await page.keyboard.press("ArrowRight");
await page.screenshot({ path: "evidence/accessibility.png" });
await page.emulateMedia({
  reducedMotion: "no-preference",
  contrast: "no-preference",
});
await page.goto("http://127.0.0.1:4176/?fixture=five");
const audit = await new AxeBuilder({ page }).analyze(); // Review-only fixture banner is outside production landmarks.
await writeFile(
  "evidence/review-accessibility.json",
  JSON.stringify(
    {
      violations: audit.violations,
      incomplete: audit.incomplete.map((i) => ({ id: i.id, help: i.help })),
      note: "Region rule covered without exclusions by production browser suite.",
    },
    null,
    2,
  ),
);
// Browser URL roundtrips at realistic, dense, maximum Unicode and exact byte cap.
const maximum = fixture("dense");
let seed = 20260904;
function unicodeName(length: number) {
  return Array.from({ length }, () => {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    return String.fromCharCode(0x4e00 + (seed % 20902));
  }).join("");
}
maximum.world.name = unicodeName(80);
maximum.world.entries.forEach((e, i) => {
  e.city = unicodeName(100);
  e.personLabel = unicodeName(100);
  e.placeLabel = unicodeName(100);
  e.id = "A1000000-0000-4000-8000-" + i.toString(16).padStart(12, "0");
});
maximum.world.homeEntryID = maximum.world.entries[0].id;
const maxBytes = new TextEncoder().encode(JSON.stringify(maximum)),
  padded = new Uint8Array(MAX_BYTES).fill(32);
padded.set(maxBytes);
await writeFile("fixtures/maximum-unicode.meridianworld", maxBytes);
const payloads = [
  ["five-pretty", fixtureBytes("five")],
  ["five-compact", new TextEncoder().encode(JSON.stringify(fixture()))],
  ["dense", fixtureBytes("dense")],
  ["maximum-unicode", maxBytes],
  ["exact-cap", padded],
] as const;
const transport = [];
for (const [name, bytes] of payloads) {
  const url = "http://127.0.0.1:4176/" + encodeFragment(bytes);
  await page.goto("about:blank");
  await page.goto(url);
  await page.waitForSelector(".world-name");
  transport.push({
    name,
    bytes: bytes.length,
    gzipBytes: gzipSync(bytes).length,
    base64URLCharacters: url.length,
    compressedBase64Characters:
      Math.ceil((gzipSync(bytes).length * 4) / 3) + 27,
    loaded: await page.locator(".place-row").count(),
    urlPreserved: page.url() === url,
  });
}
await writeFile(
  "evidence/transport-sizes.json",
  JSON.stringify(transport, null, 2),
);
await writeFile("evidence/dev-console.json", JSON.stringify(errors, null, 2));
await browser.close();
const inventory: {
  file: string;
  bytes: number;
  gzipBytes: number;
  sha256: string;
}[] = [];
async function walk(path: string) {
  for (const name of await readdir(path)) {
    const f = path + "/" + name;
    if ((await stat(f)).isDirectory()) await walk(f);
    else {
      const bytes = await readFile(f);
      inventory.push({
        file: f,
        bytes: bytes.length,
        gzipBytes: gzipSync(bytes).length,
        sha256: createHash("sha256").update(bytes).digest("hex"),
      });
    }
  }
}
await walk("dist");
await writeFile("evidence/bundle.json", JSON.stringify(inventory, null, 2));
