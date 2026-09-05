import { test } from "node:test";
import assert from "node:assert/strict";
import {
  decodeDocument,
  decodeFragment,
  encodeFragment,
  home,
  MAX_BYTES,
  ordered,
} from "../src/document";
import { fixture, fixtureBytes, REVIEW_NOW, reviewNames } from "../src/review";
import {
  civilInstant,
  zoned,
  relativeDay,
  offset,
  clock,
  SelectedInstant,
  DAY,
  abbreviation,
} from "../src/time";
import {
  solarDay,
  altitude,
  sunDirection,
  vector,
  transition,
} from "../src/solar";
import { rotate } from "../src/globe";
import { validateWeather, weatherCopy } from "../src/weather";
const bytes = (v: unknown) => new TextEncoder().encode(JSON.stringify(v));
const date = (s: string) => Date.parse(s);

test("exact byte roundtrip, deep freeze, order and non-first Home preserved", () => {
  const d = fixture();
  d.world.entries.reverse();
  d.world.homeEntryID = d.world.entries[2].id;
  const raw = bytes(d),
    decoded = decodeDocument(raw);
  assert.deepEqual(decoded.bytes, raw);
  assert.deepEqual(decodeFragment(encodeFragment(raw)).bytes, raw);
  assert.equal(home(decoded.document.world).city, "London");
  assert.equal(ordered(decoded.document.world)[0].city, "Vancouver");
  assert.throws(() => (decoded.document.world.name = "Changed"));
  raw.fill(0);
  assert.equal(decoded.bytes[0], 123);
});
for (const name of [
  "five",
  "dense",
  "long",
  "24h",
  "boundaries",
  "weather",
  "stale",
  "no-weather",
])
  test("valid fixture " + name, () =>
    assert.ok(decodeDocument(fixtureBytes(name))),
  );
for (const name of reviewNames.slice(8))
  test("reject fixture " + name, () =>
    assert.throws(() => decodeDocument(fixtureBytes(name))),
  );
test("all native preference values accepted without altering ambient preference", () => {
  for (const clockFormat of ["system", "twelveHour", "twentyFourHour"] as const)
    for (const units of ["system", "metric", "imperial"] as const)
      for (const lastUsedView of ["list", "globe", "ambient"] as const) {
        const d = fixture();
        d.world.viewPreferences = {
          clockFormat,
          units,
          lastUsedView,
          offsetMode: "utc",
        };
        assert.deepEqual(decodeDocument(bytes(d)).document, d);
      }
});
test("missing fields, unknown fields, string lengths, null labels, control characters and preferences", () => {
  const mutations = [
    (d: any) => delete d.world.id,
    (d: any) => (d.world.unexpected = true),
    (d: any) => (d.world.name = "x".repeat(81)),
    (d: any) => (d.world.entries[0].city = " "),
    (d: any) => (d.world.entries[0].personLabel = "x".repeat(101)),
    (d: any) => (d.world.name = "bad\u202etext"),
    (d: any) => (d.world.viewPreferences.clockFormat = "bad"),
    (d: any) => (d.world.entries[0].coordinates.latitude = null),
    (d: any) => (d.world.entries[0].order = 0.5),
  ];
  for (const mutate of mutations) {
    const d = fixture();
    mutate(d);
    assert.throws(() => decodeDocument(bytes(d)));
  }
  const d = fixture();
  d.world.entries[0].personLabel = null;
  assert.ok(decodeDocument(bytes(d)));
  d.world.name = "👨‍👩‍👦".repeat(80);
  assert.ok(decodeDocument(bytes(d)));
});
test("UUIDs compare case-insensitively, nested duplicate keys and prototype keys rejected", () => {
  const d = fixture();
  d.world.entries[1].id = d.world.entries[0].id.toLowerCase();
  assert.throws(() => decodeDocument(bytes(d)));
  const raw = new TextDecoder().decode(fixtureBytes("five"));
  assert.throws(() =>
    decodeDocument(
      new TextEncoder().encode(
        raw.replace('"version": 1', '"version": 1, "version": 1'),
      ),
    ),
  );
  assert.throws(() =>
    decodeDocument(
      new TextEncoder().encode(
        raw.replace(
          '"latitude": 49.2827',
          '"latitude": 49.2827, "latitude": 1',
        ),
      ),
    ),
  );
  assert.throws(() =>
    decodeDocument(
      new TextEncoder().encode(
        raw.replace('"version": 1', '"version": 1, "__proto__": {}'),
      ),
    ),
  );
});
test("UTF8, incomplete base64, nested input and exact byte limit", () => {
  assert.throws(() => decodeDocument(new Uint8Array([255, 254])));
  for (const h of ["", "#world=a", "#world=%%%", "#world="])
    assert.throws(() => decodeFragment(h));
  assert.throws(() =>
    decodeDocument(new TextEncoder().encode("[".repeat(14) + "]".repeat(14))),
  );
  const raw = fixtureBytes("five"),
    padded = new Uint8Array(MAX_BYTES).fill(32);
  padded.set(raw);
  assert.ok(decodeDocument(padded));
  assert.throws(() => decodeDocument(new Uint8Array(MAX_BYTES + 1)));
});
test("spring and fall DST formatting, fractional offsets, international date line", () => {
  assert.equal(zoned(date("2026-03-08T09:59Z"), "America/Vancouver").hour, 1);
  assert.equal(zoned(date("2026-03-08T10:00Z"), "America/Vancouver").hour, 3);
  assert.equal(zoned(date("2026-10-25T00:59Z"), "Europe/London").hour, 1);
  assert.equal(zoned(date("2026-10-25T01:00Z"), "Europe/London").hour, 1);
  assert.equal(
    offset(
      date("2026-03-20T12:00Z"),
      "Europe/London",
      "America/Vancouver",
      "relativeToHome",
    ),
    "+7h",
  );
  assert.equal(
    offset(
      date("2026-04-01T12:00Z"),
      "Europe/London",
      "America/Vancouver",
      "relativeToHome",
    ),
    "+8h",
  );
  assert.equal(
    offset(REVIEW_NOW, "Asia/Kathmandu", "America/Vancouver", "utc"),
    "UTC+5:45",
  );
  assert.equal(
    relativeDay(date("2026-01-01T07:30Z"), "Asia/Tokyo", "America/Vancouver"),
    "Tomorrow",
  );
  assert.equal(
    relativeDay(
      date("2026-01-01T10:30Z"),
      "Pacific/Kiritimati",
      "Pacific/Pago_Pago",
    ),
    "2 days ahead",
  );
});
test("civil lane gaps move forward; repeated hours use first occurrence; midnight is next day", () => {
  assert.equal(
    civilInstant(date("2026-03-08T18:00Z"), "America/Vancouver", 2.5 / 24),
    date("2026-03-08T10:30Z"),
  );
  assert.equal(
    civilInstant(date("2026-11-01T20:00Z"), "America/Vancouver", 1.5 / 24),
    date("2026-11-01T08:30Z"),
  );
  assert.equal(
    civilInstant(date("2026-08-31T12:00Z"), "Europe/London", 1),
    date("2026-08-31T23:00Z"),
  );
  assert.equal(
    civilInstant(date("2026-08-31T17:00Z"), "America/Vancouver", 10 / 24),
    civilInstant(date("2026-08-31T17:00Z"), "Asia/Tokyo", 2 / 24),
  );
  assert.equal(
    zoned(
      civilInstant(date("2026-10-04T04:00Z"), "Australia/Lord_Howe", 2.25 / 24),
      "Australia/Lord_Howe",
    ).minute,
    45,
  );
});
test("clock formats and date-aware abbreviations", () => {
  assert.deepEqual(
    clock(date("2026-09-02T13:05Z"), "Etc/UTC", "twelveHour", "en-US"),
    { digits: "1:05", period: "PM" },
  );
  assert.deepEqual(
    clock(date("2026-09-02T13:05Z"), "Etc/UTC", "twentyFourHour", "en-US"),
    { digits: "13:05", period: "" },
  );
  assert.equal(abbreviation(REVIEW_NOW, "Asia/Tokyo"), "JST");
  assert.equal(abbreviation(REVIEW_NOW, "Europe/London"), "BST");
  assert.ok(clock(REVIEW_NOW, "Asia/Tokyo", "system", "ar-EG").digits.length);
});
test("canonical instant freezes during exploration and resumes current time", () => {
  let now = REVIEW_NOW;
  const state = new SelectedInstant(() => now);
  state.explore(now + DAY);
  now += 60000;
  state.tick();
  assert.equal(state.selected, REVIEW_NOW + DAY);
  assert.equal(state.mode, "exploring");
  for (let i = 0; i < 100; i++) state.explore(REVIEW_NOW + i * 60000);
  assert.equal(state.selected, REVIEW_NOW + 99 * 60000);
  state.returnToNow();
  assert.equal(state.selected, now);
  now += 60000;
  state.tick();
  assert.equal(state.selected, now);
  assert.equal(state.mode, "live");
});
test("solar solstice events, polar states, local DST day length and after-dark transition", () => {
  const v = fixture().world.entries[0],
    day = solarDay(date("2026-06-21T19:00Z"), v);
  assert.equal(day.events.length, 2);
  const sunrise = zoned(day.events[0].ms, v.timeZoneIdentifier),
    sunset = zoned(day.events[1].ms, v.timeZoneIdentifier);
  assert.ok(
    sunrise.hour * 60 + sunrise.minute >= 295 &&
      sunrise.hour * 60 + sunrise.minute <= 325,
  );
  assert.ok(
    sunset.hour * 60 + sunset.minute >= 1265 &&
      sunset.hour * 60 + sunset.minute <= 1295,
  );
  const polar = fixture("boundaries").world.entries[2];
  assert.equal(
    solarDay(date("2026-06-21T12:00Z"), polar).condition,
    "polarDay",
  );
  assert.equal(
    solarDay(date("2026-12-21T12:00Z"), polar).condition,
    "polarNight",
  );
  const spring = solarDay(date("2026-03-08T18:00Z"), v);
  assert.equal(spring.end - spring.start, 23 * 3600000);
  assert.ok(transition(date("2026-09-05T05:00Z"), v).startsWith("Sunrise in"));
  assert.ok(altitude(date("2026-06-21T19:00Z"), v) > 0);
  assert.ok(altitude(date("2026-06-21T07:00Z"), v) < 0);
});
test("globe coordinates, focus and equinox solar direction", () => {
  assert.deepEqual(vector(0, 0), [0, 0, 1]);
  for (const e of fixture().world.entries) {
    const v = rotate(
      vector(e.coordinates.latitude, e.coordinates.longitude),
      (-e.coordinates.longitude * Math.PI) / 180,
      (e.coordinates.latitude * Math.PI) / 180,
    );
    assert.ok(Math.abs(v[0]) < 1e-9 && Math.abs(v[1]) < 1e-9 && v[2] > 0.999);
  }
  const sun = sunDirection(date("2026-03-20T12:00Z"));
  assert.ok(Math.abs(sun[1]) < 0.02);
  assert.ok(sun[2] > 0.99);
  assert.notDeepEqual(sun, sunDirection(date("2026-03-20T00:00Z")));
});
test("captured weather validates references and preserves explicit timestamps while exploring", () => {
  const id = fixture().world.entries[0].id;
  const w = validateWeather(
    {
      capturedAt: "2026-09-04T18:00:00Z",
      entries: [{ entryID: id, celsius: 20, condition: "Cloudy" }],
    },
    [id],
  );
  assert.equal(
    weatherCopy(w, id, REVIEW_NOW, "imperial").reading,
    "68°F · Cloudy",
  );
  assert.match(
    weatherCopy(w, id, REVIEW_NOW + DAY, "metric").context,
    /Stale snapshot/,
  );
  assert.match(
    weatherCopy(w, id, REVIEW_NOW, "metric").context,
    /Not live or forecast/,
  );
  assert.throws(() =>
    validateWeather({ ...w, entries: [...w.entries, ...w.entries] }, [id]),
  );
  assert.equal(
    weatherCopy(undefined, id, REVIEW_NOW, "metric").reading,
    "Weather not shared",
  );
});
