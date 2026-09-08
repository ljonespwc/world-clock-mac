import { boundedBytes, CODE_PATTERN } from "../shared/transport.js";
import { productName, publicOrigin } from "../shared/presentation.js";
import { coordinateKey } from "../shared/weather-contract.js";
import { exampleWorld } from "../src/example-world.js";
import { createWeatherHandler } from "./handler.js";
import { createShareHandler } from "./share-handler.js";
import { SupabaseRateControls } from "./supabase-rate-controls.js";
import { SupabaseSnapshotStore } from "./supabase-snapshot-store.js";
import { SupabaseWeatherCache } from "./supabase-weather-cache.js";
import { createSigner, weatherKitProvider } from "./weatherkit.js";

const HTML_LIMIT = 2 * 1024 * 1024;

function required(name: string) {
  const value = process.env[name]?.trim();
  if (!value) throw Error("Service configuration is unavailable");
  return value;
}

const origin = publicOrigin(required("PUBLIC_ORIGIN"));
const supabaseURL = publicOrigin(required("SUPABASE_URL"));
if (!supabaseURL.endsWith(".supabase.co"))
  throw Error("Service configuration is unavailable");
const serviceKey = required("SUPABASE_SERVICE_ROLE_KEY");
const rateSecret = required("RATE_LIMIT_SECRET");
if (serviceKey.length < 32 || rateSecret.length < 32)
  throw Error("Service configuration is unavailable");

const store = new SupabaseSnapshotStore(supabaseURL, serviceKey);
const controls = new SupabaseRateControls(supabaseURL, serviceKey, rateSecret);
const brand = productName(process.env.PRODUCT_NAME);
const weather = weatherKitProvider(
  createSigner({
    WEATHERKIT_PRIVATE_KEY: process.env.WEATHERKIT_PRIVATE_KEY,
    WEATHERKIT_TEAM_ID: process.env.WEATHERKIT_TEAM_ID,
    WEATHERKIT_KEY_ID: process.env.WEATHERKIT_KEY_ID,
    WEATHERKIT_SERVICE_ID: process.env.WEATHERKIT_SERVICE_ID,
  }),
);
const cache = new SupabaseWeatherCache(supabaseURL, serviceKey, rateSecret);
const publicCoordinates = new Set(
  exampleWorld().document.world.entries.map((entry) =>
    coordinateKey(entry.coordinates),
  ),
);
const publicWeather = createWeatherHandler({
  provider: weather,
  cache,
  controls: {
    authorize: async (request, coordinates) =>
      request.headers.get("origin") === origin &&
      coordinates.every((value) => publicCoordinates.has(coordinateKey(value))),
    allow: async (request) => controls.allow(request, "weather", 1),
    reserveProvider: async (_, cost) => controls.reserveWeatherProvider(cost),
  },
});

let htmlPromise: Promise<string> | undefined;
async function pageHTML() {
  htmlPromise ??= (async () => {
    const response = await fetch(`${origin}/index.html`, {
      cache: "no-store",
      redirect: "error",
      signal: AbortSignal.timeout(5_000),
    });
    if (!response.ok) throw Error("Viewer unavailable");
    return new TextDecoder().decode(await boundedBytes(response, HTML_LIMIT));
  })();
  return htmlPromise;
}

function canonicalPath(pathname: string) {
  const share = /^\/api\/share\/([^/]+)$/.exec(pathname);
  if (share) return `/s/${share[1]}`;
  return pathname;
}

function canonicalRequest(request: Request) {
  const source = new URL(request.url);
  const path = canonicalPath(source.pathname);
  const search = new URLSearchParams(source.search);
  const routeCode = /\/(?:s|share|snapshots)\/([^/]+)/.exec(
    source.pathname,
  )?.[1];
  if (routeCode && search.get("code") === routeCode) search.delete("code");
  const target = new URL(path, origin);
  target.search = search.toString();
  const init: RequestInit & { duplex?: "half" } = {
    method: request.method,
    headers: request.headers,
    redirect: "error",
  };
  if (!["GET", "HEAD"].includes(request.method)) {
    init.body = request.body;
    init.duplex = "half";
  }
  return new Request(target, init);
}

export async function handleVercelRequest(request: Request) {
  const path = canonicalPath(new URL(request.url).pathname);
  if (path.startsWith("/s/")) {
    const code = path.slice(3);
    if (!CODE_PATTERN.test(code))
      return new Response("World unavailable", { status: 400 });
  }
  try {
    const handler = createShareHandler({
      store,
      controls,
      html: path.startsWith("/s/") ? await pageHTML() : "",
      origin,
      productName: brand,
      provider: weather,
      cache,
    });
    return await handler(canonicalRequest(request));
  } catch {
    return new Response(JSON.stringify({ error: "unavailable" }), {
      status: 503,
      headers: {
        "Content-Type": "application/json",
        "Cache-Control": "private, no-store",
        "X-Content-Type-Options": "nosniff",
      },
    });
  }
}

export async function handlePublicWeather(request: Request) {
  try {
    return await publicWeather(canonicalRequest(request));
  } catch {
    return new Response(JSON.stringify({ error: "Weather unavailable" }), {
      status: 503,
      headers: {
        "Content-Type": "application/json",
        "Cache-Control": "private, no-store",
        "X-Content-Type-Options": "nosniff",
      },
    });
  }
}
