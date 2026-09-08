import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm, readdir, readFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import {
  LocalSnapshotStore,
  RETENTION_MS,
  TOMBSTONE_MS,
} from "../server/snapshot-store";
import { createShareHandler } from "../server/share-handler";
import { localLimits } from "../server/local-limits";
import { fixture, fixtureBytes, REVIEW_NOW, reviewNames } from "../src/review";
import { MAX_BYTES, decodeDocument } from "../src/document";
import { shareCode, CODE_PATTERN, boundedBytes } from "../shared/transport";
import { loadSnapshot } from "../src/shared-snapshot";
import { productName, publicOrigin } from "../shared/presentation";
import { normalize } from "../server/weatherkit";
import { providerFixture } from "./weather-fixture";
const origin = "https://share.example";
const html =
  '<!doctype html><html><head><title>Default</title><meta name="description" content="Default"><script type="module" src="/assets/app.js"></script></head><body><div id="app"></div></body></html>';
const bytes = (data: unknown) => new TextEncoder().encode(JSON.stringify(data));
const request = (path: string, init?: RequestInit) =>
  new Request(origin + path, init);
const upload = (body = fixtureBytes("five")) =>
  request("/api/snapshots", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: body.slice().buffer as ArrayBuffer,
  });
async function setup(
  options: Partial<Parameters<typeof createShareHandler>[0]> = {},
) {
  const store =
    options.store ?? (await LocalSnapshotStore.open({ now: () => REVIEW_NOW }));
  return {
    store,
    handler: createShareHandler({
      store,
      html,
      origin,
      controls: localLimits(() => REVIEW_NOW),
      ...options,
    }),
  };
}
test("five-place exact-byte upload, shared metadata and frozen resolution; independent repeated sharing", async () => {
  const { handler } = await setup();
  const raw = new Uint8Array([...fixtureBytes("five"), 13, 10, 32]);
  const response = await handler(upload(raw));
  assert.equal(response.status, 201);
  const created = await response.json();
  assert.deepEqual(Object.keys(created).sort(), [
    "code",
    "expiresAt",
    "url",
    "version",
  ]);
  assert.equal(created.version, 1);
  assert.equal(created.url, origin + "/s/" + created.code);
  assert.equal(
    created.expiresAt,
    new Date(REVIEW_NOW + RETENTION_MS).toISOString(),
  );
  const again = await (await handler(upload(raw))).json();
  assert.notEqual(again.code, created.code);
  const edited = fixture();
  edited.world.name = "Later local edit";
  const next = await (await handler(upload(bytes(edited)))).json();
  assert.notEqual(next.code, created.code);
  const read = await handler(request(`/api/snapshots/${created.code}`));
  assert.equal(read.status, 200);
  assert.deepEqual(new Uint8Array(await read.arrayBuffer()), raw);
  assert.equal(read.headers.get("cache-control"), "private, no-store");
  assert.equal(read.headers.get("referrer-policy"), "no-referrer");
  assert.equal(
    (await handler(request(`/api/snapshots/${created.code}/download`))).status,
    404,
  );
  const page = await handler(request("/s/" + created.code));
  const text = await page.text();
  assert.match(text, /Five Places Across the Day/);
  assert.doesNotMatch(text, /Later local edit/);
  assert.match(text, /og:title/);
  assert.match(text, /Vancouver, New York, London, and Tokyo, plus 1 more/);
  assert.match(text, /og:image/);
  assert.match(text, /mondo-share-preview\.png/);
  assert.equal(
    (
      await handler(
        request(`/api/snapshots/${created.code}`, { method: "HEAD" }),
      )
    ).body,
    null,
  );
});
test("codes have fixed 192-bit random shape, no identifiers or sequence; collision retry never overwrites", async () => {
  const store = await LocalSnapshotStore.open();
  const codes = new Set<string>();
  for (let i = 0; i < 128; i++) {
    const { code } = await store.create(fixtureBytes("five"));
    assert.match(code, CODE_PATTERN);
    assert.equal(Buffer.from(code, "base64url").length, 24);
    assert.equal(shareCode("/s/" + code), code);
    codes.add(code);
  }
  assert.equal(codes.size, 128);
  const { handler } = await setup({ store });
  for (const guess of [
    "1",
    "00000000-0000-0000-0000-000000000001",
    "A".repeat(32),
  ])
    assert.notEqual(
      (await handler(request("/api/snapshots/" + guess))).status,
      200,
    );
  assert.equal((await handler(request("/api/snapshots"))).status, 405);
  let sequence = 0;
  const collisions = await LocalSnapshotStore.open({
    random: () => (++sequence <= 2 ? "A" : "B").repeat(32),
  });
  const first = await collisions.create(fixtureBytes("five"));
  const second = await collisions.create(fixtureBytes("dense"));
  assert.notEqual(first.code, second.code);
  assert.equal(
    (await collisions.get(first.code)).document.world.entries.length,
    5,
  );
  const stuck = await LocalSnapshotStore.open({ random: () => "C".repeat(32) });
  await stuck.create(fixtureBytes("five"));
  await assert.rejects(stuck.create(fixtureBytes("five")));
});
test("strict validation before storage: native constraints, 64 entries, full byte bound and UTF8", async () => {
  const { handler, store } = await setup({
    controls: {
      allow: async () => true,
      reserveWeatherProvider: async () => true,
    },
  });
  for (const name of reviewNames.slice(8))
    assert.ok((await handler(upload(fixtureBytes(name)))).status >= 400, name);
  for (const mutate of [
    (d: any) => (d.world.entries = []),
    (d: any) => d.world.entries.push(...d.world.entries),
    (d: any) => (d.world.entries[0].id = "x"),
    (d: any) => (d.world.name = "x".repeat(81)),
    (d: any) => (d.world.entries[0].city = "x".repeat(101)),
    (d: any) => (d.world.entries[0].placeLabel = " "),
    (d: any) => (d.world.viewPreferences.units = "kelvin"),
    (d: any) => (d.world.entries[0].coordinates.latitude = Infinity),
  ]) {
    const d = fixture();
    mutate(d);
    assert.equal((await handler(upload(bytes(d)))).status, 400);
  }
  const dense = fixture("dense");
  assert.equal(dense.world.entries.length, 64);
  assert.equal((await handler(upload(bytes(dense)))).status, 201);
  dense.world.entries.push(dense.world.entries[0]);
  assert.equal((await handler(upload(bytes(dense)))).status, 400);
  const exact = new Uint8Array(MAX_BYTES).fill(32);
  exact.set(fixtureBytes("five"));
  const created = await (await handler(upload(exact))).json();
  assert.deepEqual((await store.get(created.code)).bytes, exact);
  assert.equal(
    (await handler(upload(new Uint8Array(MAX_BYTES + 1)))).status,
    413,
  );
  assert.equal((await handler(upload(new Uint8Array([0xff])))).status, 400);
});
test("persistent store restart, caller mutation, expiry, deletion, tombstone retirement and capacity", async () => {
  const directory = await mkdtemp(join(tmpdir(), "snapshot-test-"));
  let now = REVIEW_NOW;
  try {
    const store = await LocalSnapshotStore.open({
      directory,
      now: () => now,
      maxRecords: 2,
    });
    const original = fixtureBytes("five"),
      input = original.slice();
    const pending = store.create(input);
    input.fill(0);
    const { code } = await pending;
    const read = await store.get(code);
    read.bytes.fill(0);
    assert.deepEqual((await store.get(code)).bytes, original);
    const files = await readdir(directory);
    assert.match(files[0], /^[a-f0-9]{64}\.json$/);
    assert.ok(!files[0].includes(code));
    const restarted = await LocalSnapshotStore.open({
      directory,
      now: () => now,
    });
    assert.deepEqual((await restarted.get(code)).bytes, original);
    await restarted.revoke(code);
    assert.doesNotMatch(
      await readFile(join(directory, files[0]), "utf8"),
      /body/,
    );
    await assert.rejects(restarted.get(code), { code: "revoked" });
    const reopened = await LocalSnapshotStore.open({
      directory,
      now: () => now,
    });
    await assert.rejects(reopened.get(code), { code: "revoked" });
    const expiring = await reopened.create(original);
    now += RETENTION_MS;
    await assert.rejects(reopened.get(expiring.code), { code: "expired" });
    now += TOMBSTONE_MS;
    await assert.rejects(reopened.get(code), { code: "missing" });
    assert.equal((await readdir(directory)).length, 0);
    const full = await LocalSnapshotStore.open({ maxRecords: 1 });
    await full.create(original);
    await assert.rejects(full.create(original), { code: "unavailable" });
    const byteFull = await LocalSnapshotStore.open({ maxBytes: 1 });
    await assert.rejects(byteFull.create(original));
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});
test("safe crawler metadata and rename-safe protocol; no WeatherKit on preview or HEAD", async () => {
  let calls = 0;
  const { store, handler } = await setup({
    productName: "New & Name",
    provider: async () => {
      calls++;
      return normalize(providerFixture(), REVIEW_NOW);
    },
  });
  const d = fixture();
  d.world.name = 'Meridian <script>alert("x")</script> & friends';
  d.world.entries[0].city = '"><img src=x onerror=alert(1)>';
  const { code } = await store.create(bytes(d));
  for (const agent of [
    "Slackbot-LinkExpanding 1.0",
    "Twitterbot",
    "facebookexternalhit",
    "LinkedInBot",
  ]) {
    const page = await handler(
      request("/s/" + code, {
        headers: {
          "User-Agent": agent,
          ...(agent.startsWith("Slackbot-LinkExpanding")
            ? { Range: "bytes=0-65535" }
            : {}),
        },
      }),
    );
    assert.equal(page.status, 200);
    const text = await page.text();
    assert.match(text, /Meridian &lt;script&gt;/);
    assert.match(text, /New &amp; Name/);
    assert.doesNotMatch(text, /<script|<img src=x/);
    assert.equal(
      (
        await handler(
          request(`/api/snapshots/${code}/weather`, {
            method: "POST",
            headers: { "User-Agent": agent },
          }),
        )
      ).status,
      403,
    );
  }
  await handler(request("/s/" + code, { method: "HEAD" }));
  assert.equal(calls, 0);
  assert.equal(
    (await store.get(code)).document.format,
    "com.lancejones.meridian.world",
  );
  assert.equal(productName(" Other "), "Other");
  assert.equal(productName(), "Mondo");
  assert.throws(() => publicOrigin("https://host.example/path"));
  assert.throws(() => publicOrigin("http://host.example"));
});
test("weather derives and deduplicates only stored coordinates, no arbitrary proxy, cached across links, 64 bound", async () => {
  const seen: unknown[] = [];
  const { store, handler } = await setup({
    provider: async (c) => {
      seen.push(c);
      return normalize(providerFixture(), REVIEW_NOW);
    },
  });
  const d = fixture("dense");
  const { code } = await store.create(bytes(d));
  const malicious = request(`/api/snapshots/${code}/weather`, {
    method: "POST",
    body: JSON.stringify({ coordinates: [{ latitude: 0, longitude: 0 }] }),
  });
  assert.ok((await handler(malicious)).status >= 400);
  assert.equal(seen.length, 0);
  assert.equal(
    (await handler(request("/api/weather", { method: "POST", body: "{}" })))
      .status,
    404,
  );
  const response = await handler(
    request(`/api/snapshots/${code}/weather`, { method: "POST" }),
  );
  assert.equal(response.status, 200);
  const expected = [
    ...new Map(
      d.world.entries.map((e) => [
        JSON.stringify(e.coordinates),
        e.coordinates,
      ]),
    ).values(),
  ];
  assert.deepEqual(seen, expected);
  assert.equal((await response.json()).results.length, expected.length);
  const second = await store.create(bytes(d));
  await handler(
    request(`/api/snapshots/${second.code}/weather`, { method: "POST" }),
  );
  assert.equal(seen.length, expected.length);
  await store.revoke(code);
  assert.equal(
    (
      await handler(
        request(`/api/snapshots/${code}/weather`, { method: "POST" }),
      )
    ).status,
    410,
  );
});
test("late weather is withheld after revocation and provider failure leaves exact document usable", async () => {
  let release!: () => void, entered!: () => void;
  const started = new Promise<void>((r) => (entered = r)),
    wait = new Promise<void>((r) => (release = r));
  const { store, handler } = await setup({
    provider: async () => {
      entered();
      await wait;
      throw Error("private upstream details");
    },
  });
  const { code } = await store.create(fixtureBytes("five"));
  const pending = handler(
    request(`/api/snapshots/${code}/weather`, { method: "POST" }),
  );
  await started;
  await store.revoke(code);
  release();
  assert.equal((await pending).status, 410);
  const fresh = await store.create(fixtureBytes("five"));
  const failed = await handler(
    request(`/api/snapshots/${fresh.code}/weather`, { method: "POST" }),
  );
  assert.ok((await failed.json()).results.every((r: any) => r.data === null));
  assert.equal(
    (await handler(request(`/api/snapshots/${fresh.code}`))).status,
    200,
  );
});
test("honest missing/malformed/expired/revoked/unavailable states and fail-closed controls", async () => {
  let now = REVIEW_NOW;
  const store = await LocalSnapshotStore.open({ now: () => now });
  const { handler } = await setup({ store });
  const { code } = await store.create(fixtureBytes("five"));
  const revoked = await store.create(fixtureBytes("five"));
  await store.revoke(revoked.code);
  now += RETENTION_MS;
  for (const [suffix, status, error] of [
    ["x", 400, "malformed"],
    ["Z".repeat(32), 404, "missing"],
    [code, 410, "expired"],
    [revoked.code, 410, "revoked"],
  ] as const) {
    const api = await handler(request("/api/snapshots/" + suffix));
    assert.equal(api.status, status);
    assert.equal((await api.json()).error, error);
    assert.equal((await handler(request("/s/" + suffix))).status, status);
  }
  const broken = await setup({
    store: {
      create: async () => {
        throw Error("secret store path");
      },
      get: async () => {
        throw Error("secret");
      },
      revoke: async () => {},
    },
  });
  assert.equal(
    await (await broken.handler(upload())).text(),
    '{"error":"unavailable"}',
  );
  const closed = createShareHandler({ store, origin, html });
  assert.equal((await closed(upload())).status, 503);
  const denied = await setup({
    controls: {
      allow: async () => false,
      reserveWeatherProvider: async () => false,
    },
  });
  assert.equal((await denied.handler(upload())).status, 429);
  assert.equal(
    (await handler(request(`/api/snapshots/${code}?world=x`))).status,
    400,
  );
  assert.equal(
    (
      await handler(
        request(`/api/snapshots/${code}`, {
          headers: { Origin: "https://evil.example" },
        }),
      )
    ).status,
    403,
  );
});
test("local ceilings, stream bounds/deadlines, and browser response validation", async () => {
  let now = REVIEW_NOW;
  const limits = localLimits(() => now);
  const req = upload();
  for (let i = 0; i < 10; i++)
    assert.equal(await limits.allow(req, "create", 1), true);
  assert.equal(await limits.allow(req, "create", 1), false);
  now += 60000;
  assert.equal(await limits.allow(req, "create", 1), true);
  for (let i = 0; i < 30; i++)
    assert.equal(await limits.allow(req, "weather", 1), true);
  assert.equal(await limits.allow(req, "weather", 1), false);
  for (let i = 0; i < 78; i++)
    assert.equal(await limits.reserveWeatherProvider(64), true);
  assert.equal(await limits.reserveWeatherProvider(64), false);
  const slow = new Response(new ReadableStream({ start() {} }));
  await assert.rejects(boundedBytes(slow, MAX_BYTES, 10));
  const chunked = new Response(
    new ReadableStream({
      start(c) {
        c.enqueue(new Uint8Array(MAX_BYTES));
        c.enqueue(new Uint8Array(1));
        c.close();
      },
    }),
  );
  await assert.rejects(boundedBytes(chunked, MAX_BYTES));
  const { handler, store } = await setup();
  const { code } = await store.create(fixtureBytes("five"));
  const fetcher = (async (path: string) =>
    handler(request(path))) as typeof fetch;
  assert.deepEqual(
    (await loadSnapshot(code, fetcher)).document,
    decodeDocument(fixtureBytes("five")).document,
  );
  await assert.rejects(loadSnapshot("Z".repeat(32), fetcher), {
    code: "missing",
  });
  await assert.rejects(
    loadSnapshot(
      code,
      (async () =>
        new Response("<html>secret</html>", { status: 503 })) as typeof fetch,
    ),
    { code: "unavailable" },
  );
  await assert.rejects(
    loadSnapshot(
      code,
      (async () =>
        new Response("{}", {
          headers: { "Content-Type": "application/json" },
        })) as typeof fetch,
    ),
  );
});
