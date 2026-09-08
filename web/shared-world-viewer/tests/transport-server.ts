/** Deterministic loopback test adapter. Never deploy or use these predictable fixture codes publicly. */
import { LocalSnapshotStore, RETENTION_MS } from "../server/snapshot-store";
import { localTransport } from "../server/local-transport";
import { fixtureBytes, fixture, REVIEW_NOW } from "../src/review";
import { providerFixture } from "./weather-fixture";
import { normalize } from "../server/weatherkit";
import { execFileSync } from "node:child_process";
import { browserBuildEnvironment } from "../server/private-environment";
execFileSync(
  process.execPath,
  [
    "node_modules/vite/bin/vite.js",
    "build",
    "--outDir",
    ".browser-cache/rename-dist",
  ],
  {
    env: {
      ...browserBuildEnvironment(),
      VITE_PRODUCT_NAME: "Other & Name",
      VITE_MAC_URL: "https://store.example/app",
    },
    stdio: "pipe",
  },
);
let now = REVIEW_NOW - RETENTION_MS;
let index = 0;
const store = await LocalSnapshotStore.open({
  now: () => now,
  random: () => String(++index).padStart(32, "0"),
});
await store.create(fixtureBytes("five")); // 1 expired
now = REVIEW_NOW;
const revoked = await store.create(fixtureBytes("five")); // 2 revoked
await store.revoke(revoked.code);
await store.create(fixtureBytes("five")); // 3 five
await store.create(fixtureBytes("dense")); // 4 dense
for (const port of [4191, 4192])
  await localTransport({
    port,
    store,
    controls: {
      allow: async () => true,
      reserveWeatherProvider: async () => true,
    },
    provider: async () => {
      if (port === 4192) throw Error("Synthetic failure");
      return normalize(providerFixture(), REVIEW_NOW);
    },
  });
console.log(
  "Deterministic snapshot servers ready on 4191 and 4192; no live provider",
);

const renamedWorld = fixture();
renamedWorld.world.name = "Meridian family";
await store.create(new TextEncoder().encode(JSON.stringify(renamedWorld)));
await localTransport({
  port: 4193,
  root: ".browser-cache/rename-dist",
  store,
  productName: "Other & Name",
});
