/** Test only: prove live-mode clock wiring with a deterministic upstream, not live Apple evidence. */
import { execFileSync } from "node:child_process";
import { browserBuildEnvironment } from "../server/private-environment";
import { localLiveServer } from "../server/local-live";
import { normalize } from "../server/weatherkit";
import { providerFixture } from "./weather-fixture";
import { REVIEW_NOW } from "../src/review";
export const TEST_NOW = REVIEW_NOW + 2 * 86400000;
execFileSync(
  process.execPath,
  [
    "node_modules/vite/bin/vite.js",
    "build",
    "--mode",
    "live-review",
    "--outDir",
    ".browser-cache/live-test-dist",
  ],
  { env: browserBuildEnvironment(), stdio: "pipe" },
);
const provider = async () => {
  const raw = providerFixture();
  const shift = (s: string) =>
    new Date(Date.parse(s) + 2 * 86400000).toISOString();
  for (const m of [raw.currentWeather.metadata, raw.forecastHourly.metadata]) {
    m.readTime = shift(m.readTime);
    m.reportedTime = shift(m.reportedTime);
    m.expireTime = shift(m.expireTime);
  }
  raw.currentWeather.asOf = shift(raw.currentWeather.asOf);
  raw.forecastHourly.hours.forEach(
    (h) => (h.forecastStart = shift(h.forecastStart)),
  );
  return normalize(raw, TEST_NOW);
};
localLiveServer(
  provider,
  ".browser-cache/live-test-dist",
  4185,
  () => TEST_NOW,
).listen(4185, "127.0.0.1");
