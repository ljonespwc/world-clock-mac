export const MAX_BYTES = 256 * 1024;
export interface Entry {
  id: string;
  city: string;
  personLabel?: string | null;
  placeLabel?: string | null;
  timeZoneIdentifier: string;
  coordinates: { latitude: number; longitude: number };
  order: number;
}
export interface World {
  id: string;
  name: string;
  entries: Entry[];
  homeEntryID: string;
  viewPreferences: {
    clockFormat: "system" | "twelveHour" | "twentyFourHour";
    units: "system" | "metric" | "imperial";
    offsetMode: "relativeToHome" | "utc";
    lastUsedView: "list" | "globe" | "ambient";
  };
}
export interface WorldDocument {
  format: string;
  version: number;
  world: World;
}
export class InputError extends Error {
  constructor(
    public code: string,
    message: string,
  ) {
    super(message);
  }
}
const fail = (code: string, message: string): never => {
  throw new InputError(code, message);
};
const object = (v: unknown): Record<string, unknown> =>
  v !== null && typeof v === "object" && !Array.isArray(v)
    ? (v as Record<string, unknown>)
    : fail("malformed", "This is not a valid World.");
function keys(
  v: Record<string, unknown>,
  required: string[],
  optional: string[] = [],
) {
  if (
    required.some((k) => !(k in v)) ||
    Object.keys(v).some((k) => ![...required, ...optional].includes(k))
  )
    fail("malformed", "This World has missing or unsupported fields.");
}
const segmenter = new Intl.Segmenter("en", { granularity: "grapheme" });
function name(v: unknown, max: number) {
  if (
    typeof v !== "string" ||
    !v.trim() ||
    /[\uD800-\uDFFF]/u.test(v) ||
    Array.from(segmenter.segment(v.trim())).length > max ||
    /[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f\u202a-\u202e\u2066-\u2069]/u.test(
      v,
    )
  )
    fail(
      "name",
      "A name is missing, too long, or contains unsafe control characters.",
    );
}
function uuid(v: unknown): string {
  if (
    typeof v !== "string" ||
    !/^[a-f\d]{8}(?:-[a-f\d]{4}){3}-[a-f\d]{12}$/i.test(v)
  )
    return fail("identifier", "A World identifier is invalid.");
  return v.toLowerCase();
}
// JSON.parse owns grammar. This bounded preflight rejects duplicate keys and deep nesting.
function strictJSON(raw: string): unknown {
  const tokens =
    raw.match(/"(?:[^"\\]|\\[\s\S])*"|[{}\[\]:,]|[^\s{}\[\]:,]+/g) ?? [];
  const stack: { object: boolean; keys: Set<string>; expectingKey: boolean }[] =
    [];
  for (const token of tokens) {
    const top = stack.at(-1);
    if (top?.object && top.expectingKey && token.startsWith('"')) {
      const key = JSON.parse(token) as string;
      if (top.keys.has(key))
        fail("malformed", "This World contains duplicate JSON fields.");
      top.keys.add(key);
      top.expectingKey = false;
    }
    if (token === "{" || token === "[") {
      stack.push({
        object: token === "{",
        keys: new Set(),
        expectingKey: token === "{",
      });
      if (stack.length > 12)
        fail("malformed", "This World is nested too deeply.");
    } else if (token === "}" || token === "]") stack.pop();
    else if (token === "," && top?.object) top.expectingKey = true;
  }
  return JSON.parse(raw);
}
function freeze<T>(v: T): T {
  if (v && typeof v === "object") {
    Object.values(v).forEach(freeze);
    Object.freeze(v);
  }
  return v;
}
export function decodeDocument(bytes: Uint8Array): {
  document: WorldDocument;
  bytes: Uint8Array;
} {
  if (bytes.byteLength > MAX_BYTES)
    fail("oversized", "This World exceeds the 256 KiB safety limit.");
  let value: unknown;
  try {
    value = strictJSON(new TextDecoder("utf-8", { fatal: true }).decode(bytes));
  } catch (e) {
    if (e instanceof InputError) throw e;
    fail("malformed", "This is not valid UTF-8 World JSON.");
  }
  const d = object(value);
  if (d.format !== "com.lancejones.meridian.world")
    fail("format", "This link does not contain a supported World.");
  if (d.version !== 1)
    fail(
      "version",
      "This World uses an unsupported version. Ask the sender for a version 1 World.",
    );
  keys(d, ["format", "version", "world"]);
  const w = object(d.world);
  keys(w, ["id", "name", "entries", "homeEntryID", "viewPreferences"]);
  uuid(w.id);
  name(w.name, 80);
  if (
    !Array.isArray(w.entries) ||
    w.entries.length < 1 ||
    w.entries.length > 64
  )
    fail("count", "A World must contain 1–64 places.");
  const ids = new Set<string>();
  const orders = new Set<number>();
  for (const item of w.entries as unknown[]) {
    const e = object(item);
    keys(
      e,
      ["id", "city", "timeZoneIdentifier", "coordinates", "order"],
      ["personLabel", "placeLabel"],
    );
    const id = uuid(e.id);
    if (ids.has(id))
      fail("identifier", "This World contains duplicate place identifiers.");
    ids.add(id);
    name(e.city, 100);
    for (const k of ["personLabel", "placeLabel"])
      if (e[k] !== undefined && e[k] !== null) name(e[k], 100);
    const tz = e.timeZoneIdentifier;
    if (
      typeof tz !== "string" ||
      tz.length > 128 ||
      !/^[A-Za-z_]+\/[A-Za-z0-9_+\-/]+$/.test(tz)
    )
      fail("timezone", "A place has an invalid IANA timezone.");
    try {
      new Intl.DateTimeFormat("en", { timeZone: tz as string });
    } catch {
      fail(
        "timezone",
        "A place uses a timezone this browser does not support.",
      );
    }
    const c = object(e.coordinates);
    keys(c, ["latitude", "longitude"]);
    if (
      typeof c.latitude !== "number" ||
      !Number.isFinite(c.latitude) ||
      Math.abs(c.latitude) > 90 ||
      typeof c.longitude !== "number" ||
      !Number.isFinite(c.longitude) ||
      Math.abs(c.longitude) > 180
    )
      fail("coordinates", "A place has invalid coordinates.");
    if (
      !Number.isInteger(e.order) ||
      (e.order as number) < 0 ||
      (e.order as number) >= (w.entries as unknown[]).length ||
      orders.has(e.order as number)
    )
      fail("order", "The place order is incomplete or duplicated.");
    orders.add(e.order as number);
  }
  if (!ids.has(uuid(w.homeEntryID)))
    fail("home", "The Home reference does not match a place.");
  const p = object(w.viewPreferences);
  keys(p, ["clockFormat", "units", "offsetMode", "lastUsedView"]);
  for (const [key, allowed] of Object.entries({
    clockFormat: ["system", "twelveHour", "twentyFourHour"],
    units: ["system", "metric", "imperial"],
    offsetMode: ["relativeToHome", "utc"],
    lastUsedView: ["list", "globe", "ambient"],
  }))
    if (!allowed.includes(p[key] as string))
      fail("preferences", "This World has unsupported view preferences.");
  return {
    document: freeze(d as unknown as WorldDocument),
    // Always copy into a plain Uint8Array: Node Buffer.slice shares its backing pool.
    bytes: Uint8Array.from(bytes),
  };
}
export function displayName(e: Entry) {
  return e.personLabel?.trim() || e.placeLabel?.trim() || e.city;
}
export function ordered(w: World) {
  return [...w.entries].sort((a, b) => a.order - b.order);
}
export function home(w: World) {
  return w.entries.find(
    (e) => e.id.toLowerCase() === w.homeEntryID.toLowerCase(),
  )!;
}
export function decodeFragment(hash: string) {
  if (!hash.startsWith("#world="))
    fail(
      "unavailable",
      "This link has no World snapshot. Ask the sender for the complete shared link.",
    );
  const encoded = hash.slice(7);
  if (encoded.length > Math.ceil(MAX_BYTES / 3) * 4)
    fail("oversized", "This World exceeds the 256 KiB safety limit.");
  if (!encoded || !/^[\w-]+$/.test(encoded) || encoded.length % 4 === 1)
    fail("malformed", "The shared link is incomplete or malformed.");
  try {
    return decodeDocument(
      Uint8Array.from(
        atob(encoded.replace(/-/g, "+").replace(/_/g, "/")),
        (c) => c.charCodeAt(0),
      ),
    );
  } catch (e) {
    if (e instanceof InputError) throw e;
    return fail("malformed", "The shared link could not be decoded.");
  }
}
export function encodeFragment(bytes: Uint8Array) {
  return (
    "#world=" +
    btoa(Array.from(bytes, (c) => String.fromCharCode(c)).join(""))
      .replace(/\+/g, "-")
      .replace(/\//g, "_")
      .replace(/=+$/, "")
  );
}
