import { test } from "node:test";
import assert from "node:assert/strict";
import { generateKeyPairSync, randomBytes, verify } from "node:crypto";
import { readFileSync, readdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import {
  CACHE_MS,
  REQUEST_LIMIT,
  RESPONSE_LIMIT,
  UPSTREAM_LIMIT,
  boundedJSON,
  requestCoordinates,
  weatherResponse,
} from "../shared/weather-contract";
import {
  createSigner,
  normalize,
  weatherKitProvider,
} from "../server/weatherkit";
import { createWeatherHandler, MemoryWeatherCache } from "../server/handler";
import { WeatherClient, liveWeatherCopy } from "../src/live-weather";
import { providerFixture } from "./weather-fixture";
import { REVIEW_NOW } from "../src/review";
const c = { latitude: 49.2827, longitude: -123.1207 };
const body = (coordinates = [c]) => ({ version: 1, coordinates });
const req = (value: unknown = body()) =>
  new Request("https://local.test/api/weather", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(value),
  });
const controls = { authorize: async () => true, allow: async () => true };
const data = () => normalize(providerFixture(), REVIEW_NOW);
test("weather request is versioned, coordinate-only, finite, bounded and deduplicated", () => {
  assert.equal(requestCoordinates(body(Array(64).fill(c))).length, 1);
  for (const v of [
    body(Array(65).fill(c)),
    body([]),
    { ...body(), name: "private" },
    { ...body(), version: 2 },
    body([{ latitude: Infinity, longitude: 0 }]),
    body([{ latitude: 91, longitude: 0 }]),
    body([{ latitude: 0, longitude: -181 }]),
    { version: 1, coordinates: [{ ...c, label: "private" }] },
  ])
    assert.throws(() => requestCoordinates(v));
});
test("streaming limits reject claimed and actual oversized request/upstream/browser bodies", async () => {
  for (const limit of [REQUEST_LIMIT, RESPONSE_LIMIT, UPSTREAM_LIMIT]) {
    await assert.rejects(
      boundedJSON(new Response(" ".repeat(limit + 1)), limit),
    );
    await assert.rejects(
      boundedJSON(
        new Response("{}", {
          headers: { "content-length": String(limit + 1) },
        }),
        limit,
      ),
    );
  }
});
test("normalization retains metadata and only displayed fields; malformed/huge data rejected", () => {
  const raw = providerFixture(),
    normalized = normalize(raw, REVIEW_NOW);
  assert.equal(normalized.current.condition, "PartlyCloudy");
  assert.deepEqual(normalized.currentMetadata, {
    attributionURL: raw.currentWeather.metadata.attributionURL,
    readTime: raw.currentWeather.metadata.readTime,
    reportedTime: raw.currentWeather.metadata.reportedTime,
    expireTime: raw.currentWeather.metadata.expireTime,
  });
  assert.equal(
    Object.keys(normalized.current).sort().join(),
    "celsius,condition,time",
  );
  raw.forecastHourly.hours.push(...raw.forecastHourly.hours);
  assert.throws(() => normalize(raw, REVIEW_NOW));
  const bad = providerFixture();
  bad.currentWeather.metadata.attributionURL = "https://evil.test/";
  assert.throws(() => normalize(bad, REVIEW_NOW));
  const unordered = data();
  unordered.hourly.reverse();
  assert.throws(() =>
    weatherResponse(
      { version: 1, results: [{ coordinates: c, data: unordered }] },
      [c],
    ),
  );
});
test("cache deduplicates concurrent calls, survives reload-equivalent requests, expires at 25 minutes", async () => {
  let calls = 0,
    time = REVIEW_NOW;
  const handler = createWeatherHandler({
    controls,
    now: () => time,
    provider: async () => {
      calls++;
      await new Promise((r) => setTimeout(r, 10));
      return data();
    },
  });
  await Promise.all([handler(req(body([c, c]))), handler(req())]);
  assert.equal(calls, 1);
  time += CACHE_MS - 1;
  await handler(req());
  assert.equal(calls, 1);
  time += 1;
  await handler(req());
  assert.equal(calls, 2);
});
test("failure retains explicitly stale data briefly and backs off upstream errors", async () => {
  let fail = false,
    calls = 0,
    time = REVIEW_NOW;
  const handler = createWeatherHandler({
    controls,
    now: () => time,
    provider: async () => {
      calls++;
      if (fail) throw Error("private upstream details");
      return data();
    },
  });
  await handler(req());
  fail = true;
  time += CACHE_MS;
  const result = await (await handler(req())).json();
  assert.ok(result.results[0].data);
  await handler(req());
  assert.equal(calls, 2);
  time += 2 * 3600000;
  assert.equal((await (await handler(req())).json()).results[0].data, null);
});
test("production defaults fail closed and abuse controls run before the provider", async () => {
  let calls = 0;
  const provider = async () => {
    calls++;
    return data();
  };
  assert.equal((await createWeatherHandler({ provider })(req())).status, 503);
  assert.equal(
    (
      await createWeatherHandler({
        provider,
        controls: { ...controls, authorize: async () => false },
      })(req())
    ).status,
    403,
  );
  assert.equal(
    (
      await createWeatherHandler({
        provider,
        controls: { ...controls, allow: async () => false },
      })(req())
    ).status,
    429,
  );
  assert.equal(
    (
      await createWeatherHandler({ provider, controls })(
        req({ ...body(), world: {} }),
      )
    ).status,
    400,
  );
  assert.equal(calls, 0);
});
test("local cache bounds retained locations to 256", async () => {
  const cache = new MemoryWeatherCache();
  for (let i = 0; i < 257; i++)
    await cache.set(String(i), { data: null, retryAt: 1, retainUntil: 2 });
  assert.equal(await cache.get("0"), undefined);
  assert.ok(await cache.get("256"));
});
test("ES256 signing is server-only, P-256, five-minute and reuses only a short-lived token", () => {
  const { privateKey, publicKey } = generateKeyPairSync("ec", {
    namedCurve: "prime256v1",
  });
  let time = REVIEW_NOW;
  const signer = createSigner(
    {
      WEATHERKIT_PRIVATE_KEY: privateKey
        .export({ type: "pkcs8", format: "pem" })
        .toString(),
      WEATHERKIT_TEAM_ID: randomBytes(5).toString("hex").toUpperCase(),
      WEATHERKIT_KEY_ID: randomBytes(5).toString("hex").toUpperCase(),
      WEATHERKIT_SERVICE_ID: "test." + randomBytes(8).toString("hex"),
    },
    () => time,
  );
  const token = signer(),
    [header, payload, signature] = token.split(".");
  const claims = JSON.parse(Buffer.from(payload, "base64url").toString());
  assert.equal(claims.exp - claims.iat, 300);
  assert.equal(
    JSON.parse(Buffer.from(header, "base64url").toString()).alg,
    "ES256",
  );
  assert.equal(
    verify(
      "sha256",
      Buffer.from(header + "." + payload),
      { key: publicKey, dsaEncoding: "ieee-p1363" },
      Buffer.from(signature, "base64url"),
    ),
    true,
  );
  assert.equal(signer(), token);
  time += 271000;
  assert.notEqual(signer(), token);
  assert.throws(() => createSigner({}));
});
test("provider requests only current/hourly at fixed Apple host with bounded 48h window", async () => {
  const provider = weatherKitProvider(
    () => "ephemeral-test-only",
    (async (input, init) => {
      const u = new URL(String(input));
      assert.equal(u.origin, "https://weatherkit.apple.com");
      assert.equal(
        u.searchParams.get("dataSets"),
        "currentWeather,forecastHourly",
      );
      assert.equal(
        Date.parse(u.searchParams.get("hourlyEnd")!) -
          Date.parse(u.searchParams.get("hourlyStart")!),
        48 * 3600000,
      );
      assert.equal(init?.redirect, "error");
      return new Response(JSON.stringify(providerFixture()));
    }) as typeof fetch,
    () => REVIEW_NOW,
  );
  assert.equal((await provider(c)).hourly.length, 48);
});
test("current, forecast, stale, unavailable, loading, disabled and out-of-range states are honest", () => {
  const state = {
    status: "ready" as const,
    response: {
      version: 1 as const,
      results: [{ coordinates: c, data: data() }],
    },
  };
  const copy = (instant: number, now = REVIEW_NOW, live = false) =>
    liveWeatherCopy(state, c, instant, now, live, "metric");
  assert.match(copy(REVIEW_NOW, REVIEW_NOW, true).context, /^Current/);
  assert.match(copy(REVIEW_NOW + 3600000).context, /^Forecast/);
  assert.match(copy(REVIEW_NOW, REVIEW_NOW + CACHE_MS, true).context, /^Stale/);
  assert.match(copy(REVIEW_NOW - 3600000).reading, /out of range/);
  assert.match(copy(REVIEW_NOW + 50 * 3600000).reading, /out of range/);
  for (const [status, text] of [
    ["loading", "Loading"],
    ["disabled", "not shared"],
    ["unavailable", "unavailable"],
  ] as const)
    assert.ok(
      liveWeatherCopy(
        { status },
        c,
        REVIEW_NOW,
        REVIEW_NOW,
        true,
        "metric",
      ).reading.includes(text),
    );
});
test("browser client coalesces requests, strips identity and never fetches on local selection", async () => {
  let calls = 0;
  const client = new WeatherClient(
    "https://local.test/api/weather",
    [c, c],
    () => {},
    (async (_, init) => {
      calls++;
      assert.deepEqual(JSON.parse(init!.body as string), body());
      assert.equal(init?.credentials, "omit");
      return new Response(
        JSON.stringify({
          version: 1,
          results: [{ coordinates: c, data: data() }],
        }),
      );
    }) as typeof fetch,
    () => REVIEW_NOW,
  );
  await Promise.all([client.refresh(), client.refresh()]);
  await client.refresh();
  for (let i = 0; i < 20; i++)
    liveWeatherCopy(
      client.state,
      c,
      REVIEW_NOW + i * 3600000,
      REVIEW_NOW,
      false,
      "metric",
    );
  assert.equal(calls, 1);
});
test("private environment material and server signer never enter browser build", () => {
  const secret = "private-canary-" + randomBytes(16).toString("hex");
  execFileSync(
    process.execPath,
    [
      "node_modules/vite/bin/vite.js",
      "build",
      "--outDir",
      ".browser-cache/secret-build",
    ],
    {
      env: {
        ...process.env,
        VITE_MERIDIAN_WEATHER_MODE: "live",
        VITE_MERIDIAN_WEATHER_URL: "/api/weather",
        WEATHERKIT_PRIVATE_KEY: secret,
        WEATHERKIT_TEAM_ID: secret,
        WEATHERKIT_KEY_ID: secret,
        WEATHERKIT_SERVICE_ID: secret,
      },
      stdio: "pipe",
    },
  );
  const files = readdirSync(".browser-cache/secret-build/assets").filter((p) =>
    p.endsWith(".js"),
  );
  for (const file of files) {
    const contents = readFileSync(
      ".browser-cache/secret-build/assets/" + file,
      "utf8",
    );
    for (const forbidden of [
      secret,
      "WEATHERKIT_PRIVATE_KEY",
      "createPrivateKey",
      "ieee-p1363",
      "WEATHERKIT_TEAM_ID",
      "WEATHERKIT_KEY_ID",
      "WEATHERKIT_SERVICE_ID",
    ])
      assert.equal(contents.includes(forbidden), false);
  }
});
