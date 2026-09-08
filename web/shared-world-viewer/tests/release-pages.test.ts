import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

const read = (path: string) => readFile(new URL(path, import.meta.url), "utf8");

test("privacy page states the real storage and tracking boundary", async () => {
  const html = await read("../public/privacy/index.html");
  assert.match(html, /no accounts, advertising, analytics/);
  assert.match(html, /stored for 30 days/);
  assert.match(html, /anyone who\s+has its unguessable link/);
  assert.match(html, /up\s+to 60 minutes/);
  assert.match(html, /cached reading may be shown for up to two hours/);
  assert.match(html, /does not request\s+precise device location/);
  assert.match(html, /mailto:lancecj@gmail\.com/);
});

test("support page exposes working contact and compatibility information", async () => {
  const html = await read("../public/support/index.html");
  assert.match(html, /mailto:lancecj@gmail\.com/);
  assert.match(html, />lancecj@gmail\.com<\/a>/);
  assert.doesNotMatch(html, /Email support/);
  assert.match(html, /macOS 15 or later/);
  assert.match(html, /install it from the Mac App Store/);
  assert.match(html, /File →\s+Open Shared World…/);
  assert.match(html, /independent copy/);
  assert.doesNotMatch(html, /choose Open in Mondo/);
  assert.match(html, /href="\/privacy\/"/);
});

test("landing page links to support and privacy", async () => {
  const html = await read("../index.html");
  assert.match(html, /href="\/support\/"/);
  assert.match(html, /href="\/privacy\/"/);
});
