import { test } from "node:test";
import assert from "node:assert/strict";
import { generateKeyPairSync, randomBytes } from "node:crypto";
import { mkdir, writeFile, rm } from "node:fs/promises";
import {
  createSigner,
  weatherKitProvider,
  WeatherKitError,
  normalize,
} from "../server/weatherkit";
import {
  privateEnvironment,
  browserBuildEnvironment,
} from "../server/private-environment";
import { localLiveServer } from "../server/local-live";
import { providerFixture } from "./weather-fixture";
import { REVIEW_NOW } from "../src/review";
import { attribution } from "../shared/weather-contract";
test("current Apple data-source attribution normalizes without broadening trusted URLs", () => {
  const url = "https://developer.apple.com/weatherkit/data-source-attribution/";
  const raw = providerFixture();
  raw.currentWeather.metadata.attributionURL = url;
  raw.forecastHourly.metadata.attributionURL = url;
  assert.equal(normalize(raw, REVIEW_NOW).currentMetadata.attributionURL, url);
  for (const unsafe of [
    url + "?redirect=elsewhere",
    "https://developer.apple.com/other/",
    "https://developer.apple.com.evil.test/weatherkit/data-source-attribution/",
  ])
    assert.throws(() => attribution(unsafe));
});
test("Apple JWT exact headers/claims and clock rollback produce valid current issuance", () => {
  const key = generateKeyPairSync("ec", {
    namedCurve: "prime256v1",
  }).privateKey;
  const team = randomBytes(5).toString("hex").toUpperCase(),
    kid = randomBytes(5).toString("hex").toUpperCase(),
    service = "test." + randomBytes(5).toString("hex");
  let now = REVIEW_NOW;
  const signer = createSigner(
    {
      WEATHERKIT_TEAM_ID: team,
      WEATHERKIT_KEY_ID: kid,
      WEATHERKIT_SERVICE_ID: service,
      WEATHERKIT_PRIVATE_KEY: key
        .export({ type: "pkcs8", format: "pem" })
        .toString(),
    },
    () => now,
  );
  const decoded = () =>
    signer()
      .split(".")
      .slice(0, 2)
      .map((s) => JSON.parse(Buffer.from(s, "base64url").toString()));
  const [header, claims] = decoded();
  assert.deepEqual(header, { alg: "ES256", kid, id: team + "." + service });
  assert.deepEqual(claims, {
    iss: team,
    sub: service,
    iat: now / 1000,
    exp: now / 1000 + 300,
  });
  now -= 120000;
  assert.equal(decoded()[1].iat, now / 1000);
});
test("private file loads only four values, respects process values, and excludes secrets from child builds", async () => {
  const dir =
    ".browser-cache/private-env-test-" + randomBytes(5).toString("hex");
  await mkdir(dir, { recursive: true });
  const file = dir + "/private.env",
    sentinel = randomBytes(24).toString("hex");
  try {
    await writeFile(
      file,
      'WEATHERKIT_PRIVATE_KEY="' +
        sentinel +
        '\nsecond line"\nWEATHERKIT_TEAM_ID=file-only\nIGNORED=value\n',
      { mode: 0o600 },
    );
    const env = await privateEnvironment(
      { WEATHERKIT_TEAM_ID: "process-only" },
      file,
    );
    assert.equal(env.WEATHERKIT_TEAM_ID, "process-only");
    assert.equal(env.WEATHERKIT_PRIVATE_KEY, sentinel + "\nsecond line");
    assert.equal(Object.hasOwn(env, "IGNORED"), false);
    const clean = browserBuildEnvironment({
      WEATHERKIT_PRIVATE_KEY: sentinel,
      WEATHERKIT_TEAM_ID: sentinel,
      WEATHERKIT_OTHER: sentinel,
      VITE_ACCIDENTAL_SECRET: sentinel,
      PATH: process.env.PATH,
    });
    assert.equal(JSON.stringify(clean).includes(sentinel), false);
    assert.equal(clean.VITE_MERIDIAN_WEATHER_URL, "/api/weather");
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});
test("upstream rejection and network exceptions retain only safe diagnostic status", async () => {
  const rejected = weatherKitProvider(
    () => "test-only",
    (async () =>
      new Response("sensitive provider body", { status: 401 })) as typeof fetch,
  );
  await assert.rejects(
    rejected({ latitude: 0, longitude: 0 }),
    (e) =>
      e instanceof WeatherKitError &&
      e.status === 401 &&
      e.reason === "provider_rejected" &&
      !String(e).includes("sensitive"),
  );
  const network = weatherKitProvider(() => "test-only", (async () => {
    throw Error("sensitive network detail");
  }) as typeof fetch);
  await assert.rejects(
    network({ latitude: 0, longitude: 0 }),
    (e) =>
      e instanceof WeatherKitError &&
      e.status === null &&
      !String(e).includes("sensitive"),
  );
});
test("local live adapter limits origin, coordinates, input size and static files", async () => {
  let calls = 0;
  const server = localLiveServer(
    async () => {
      calls++;
      return normalize(providerFixture(), REVIEW_NOW);
    },
    ".browser-cache",
    4199,
    () => REVIEW_NOW,
  );
  await new Promise<void>((resolve) =>
    server.listen(4199, "127.0.0.1", resolve),
  );
  const body = {
    version: 1,
    coordinates: [{ latitude: 49.2827, longitude: -123.1207 }],
  };
  const post = (value: unknown = body, origin = "http://127.0.0.1:4199") =>
    fetch("http://127.0.0.1:4199/api/weather", {
      method: "POST",
      headers: { "Content-Type": "application/json", Origin: origin },
      body: JSON.stringify(value),
    });
  try {
    assert.equal((await post(body, "https://outside.test")).status, 403);
    assert.equal(
      (await post({ version: 1, coordinates: [{ latitude: 0, longitude: 0 }] }))
        .status,
      403,
    );
    assert.equal((await post()).status, 200);
    assert.equal(calls, 1);
    assert.equal((await post("x".repeat(8193))).status, 413);
    assert.equal(
      (await fetch("http://127.0.0.1:4199/.env.weatherkit.local")).status,
      404,
    );
  } finally {
    await new Promise<void>((resolve, reject) =>
      server.close((e) => (e ? reject(e) : resolve())),
    );
  }
});
