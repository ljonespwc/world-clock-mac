import {
  decodeDocument,
  InputError,
  MAX_BYTES,
  ordered,
} from "../src/document.js";
import {
  boundedBytes,
  CODE_PATTERN,
  shareCode,
  transportMessages,
} from "../shared/transport.js";
import {
  escapeHTML,
  productName,
  publicOrigin,
} from "../shared/presentation.js";
import { createWeatherHandler, type WeatherCache } from "./handler.js";
import type { Coordinates, WeatherData } from "../shared/weather-contract.js";
import { StoreError, type SnapshotStore } from "./snapshot-store.js";
export type ShareControls = {
  allow(
    request: Request,
    operation: "read" | "create" | "weather",
    cost: number,
  ): Promise<boolean>;
};
export const privateHeaders = {
  "Cache-Control": "private, no-store",
  "Referrer-Policy": "no-referrer",
  "X-Content-Type-Options": "nosniff",
  "X-Robots-Tag": "noindex, nofollow, noarchive",
  "Content-Security-Policy":
    "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'none'",
};
const crawler = (request: Request) =>
  /bot|crawler|spider|slack|facebookexternalhit|twitter|linkedin|preview/i.test(
    request.headers.get("user-agent") ?? "",
  ) ||
  /prefetch|preview/i.test(
    request.headers.get("sec-purpose") ?? request.headers.get("purpose") ?? "",
  );
const json = (body: unknown, status = 200, headers = {}) =>
  new Response(JSON.stringify(body), {
    status,
    headers: {
      ...privateHeaders,
      "Content-Type": "application/json",
      ...headers,
    },
  });
export function createShareHandler(options: {
  store: SnapshotStore;
  html: string;
  origin: string;
  productName?: string;
  controls?: ShareControls;
  provider?: (coordinates: Coordinates) => Promise<WeatherData>;
  cache?: WeatherCache;
  now?: () => number;
}) {
  const origin = publicOrigin(options.origin),
    brand = productName(options.productName);
  // Only requests constructed AFTER server-side snapshot resolution enter the old weather seam.
  const authorized = new WeakSet<Request>();
  const weather = options.provider
    ? createWeatherHandler({
        provider: options.provider,
        cache: options.cache,
        now: options.now,
        controls: {
          authorize: async (request) => authorized.has(request),
          allow: async () => true,
        },
      })
    : null;
  return async (request: Request): Promise<Response> => {
    const url = new URL(request.url);
    const page = url.pathname === "/s" || url.pathname.startsWith("/s/");
    const previewCrawler = crawler(request);
    const match = /^\/api\/snapshots\/([^/]+)(\/download|\/weather)?$/.exec(
      url.pathname,
    );
    const create = url.pathname === "/api/snapshots";
    const failure = (code: string, status: number) => {
      const message =
        transportMessages[code] ??
        "This shared link is incomplete or malformed.";
      if (!page)
        return json(
          { error: code },
          status,
          status === 429 ? { "Retry-After": "60" } : {},
        );
      return new Response(
        `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>World unavailable · ${escapeHTML(brand)}</title></head><body><main role="alert"><h1>World unavailable</h1><p>${escapeHTML(message)}</p><p>Nothing has been imported or saved.</p></main></body></html>`,
        {
          status,
          headers: {
            ...privateHeaders,
            "Content-Type": "text/html; charset=utf-8",
          },
        },
      );
    };
    if (!page && !match && !create) return failure("missing", 404);
    if (
      url.origin !== origin ||
      url.search ||
      (request.headers.has("range") && !(page && previewCrawler))
    )
      return failure("malformed", 400);
    const suppliedOrigin = request.headers.get("origin");
    if (
      (suppliedOrigin && suppliedOrigin !== origin) ||
      request.headers.get("sec-fetch-site") === "cross-site"
    )
      return failure("malformed", 403);
    const operation = create
      ? "create"
      : match?.[2] === "/weather"
        ? "weather"
        : "read";
    if (
      operation === "read"
        ? !["GET", "HEAD"].includes(request.method)
        : request.method !== "POST"
    )
      return failure("malformed", 405);
    if (operation !== "create" && operation !== "weather" && request.body)
      return failure("malformed", 400);
    if (!options.controls) return failure("unavailable", 503);
    try {
      if (
        !(await options.controls.allow(
          request,
          operation === "weather" ? "read" : operation,
          1,
        ))
      )
        return failure("limited", 429);
      if (create) {
        if (
          request.headers.get("content-type")?.split(";")[0].trim() !==
            "application/json" ||
          request.headers.has("content-encoding")
        )
          return failure("malformed", 415);
        const bytes = await boundedBytes(request, MAX_BYTES);
        decodeDocument(bytes);
        const result = await options.store.create(bytes);
        return json(
          {
            version: 1,
            code: result.code,
            url: origin + "/s/" + result.code,
            expiresAt: new Date(result.expiresAt).toISOString(),
          },
          201,
        );
      }
      const code = page ? shareCode(url.pathname)! : match![1];
      if (!CODE_PATTERN.test(code)) return failure("malformed", 400);
      const snapshot = await options.store.get(code);
      if (operation === "weather") {
        if (previewCrawler) return failure("unavailable", 403);
        // Empty POST only: there is no browser-supplied coordinate or preference field.
        if (request.body && (await boundedBytes(request, 1)).length !== 0)
          return failure("malformed", 400);
        if (!weather) return failure("unavailable", 503);
        const coordinates = snapshot.document.world.entries.map(
          (e) => e.coordinates,
        );
        const unique = new Set(
          coordinates.map((c) => `${c.latitude},${c.longitude}`),
        ).size;
        if (!(await options.controls.allow(request, "weather", unique)))
          return failure("limited", 429);
        const internal = new Request(origin + "/api/weather", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ version: 1, coordinates }),
        });
        authorized.add(internal);
        const response = await weather(internal);
        // Re-resolve after the provider wait: expiry/revocation must not release a late response.
        await options.store.get(code);
        const headers = new Headers(response.headers);
        for (const [key, value] of Object.entries(privateHeaders))
          headers.set(key, value);
        return new Response(response.body, {
          status: response.status,
          headers,
        });
      }
      if (page) {
        const world = snapshot.document.world;
        const title = `${world.name.trim().slice(0, 220)} — a World shared with you`;
        const cities = ordered(world)
          .slice(0, 4)
          .map((entry) => entry.city.trim().slice(0, 80));
        const listedCities = new Intl.ListFormat("en", {
          style: "long",
          type: "conjunction",
        }).format(cities);
        const remaining = world.entries.length - cities.length;
        const description = `See local time, weather, and daylight across ${listedCities}${remaining > 0 ? `, plus ${remaining} more` : ""}.`;
        const pageURL = origin + "/s/" + code;
        const imageURL =
          origin + "/assets/meridian-share-preview.png?v=20260906b";
        const metadata = `<meta property="og:type" content="website"><meta property="og:title" content="${escapeHTML(title)}"><meta property="og:description" content="${escapeHTML(description)}"><meta property="og:site_name" content="${escapeHTML(brand)}"><meta property="og:url" content="${escapeHTML(pageURL)}"><meta property="og:image" content="${escapeHTML(imageURL)}"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630"><meta property="og:image:alt" content="The Earth at night"><meta name="twitter:card" content="summary_large_image"><meta name="twitter:image" content="${escapeHTML(imageURL)}">`;
        let html = options.html
          .replace(
            /<title>[\s\S]*?<\/title>/,
            () => `<title>${escapeHTML(title)}</title>`,
          )
          .replace(
            /<meta\s+name="description"\s+content="[^"]*"\s*\/?\s*>/,
            () =>
              `<meta name="description" content="${escapeHTML(description)}">`,
          )
          .replace("</head>", () => metadata + "</head>");
        if (previewCrawler)
          html = html.replace(/<script\b[^>]*>[\s\S]*?<\/script>/g, "");
        return new Response(request.method === "HEAD" ? null : html, {
          headers: {
            ...privateHeaders,
            "Content-Type": "text/html; charset=utf-8",
          },
        });
      }
      return new Response(
        request.method === "HEAD"
          ? null
          : (snapshot.bytes.slice().buffer as ArrayBuffer),
        {
          headers: {
            ...privateHeaders,
            "Content-Type": "application/json",
            "Content-Length": String(snapshot.bytes.length),
            ...(match?.[2] === "/download"
              ? {
                  "Content-Disposition":
                    'attachment; filename="Shared World.meridianworld"',
                }
              : {}),
          },
        },
      );
    } catch (error) {
      if (error instanceof StoreError)
        return failure(
          error.code,
          error.code === "missing"
            ? 404
            : error.code === "unavailable"
              ? 503
              : 410,
        );
      if (error instanceof InputError)
        return failure(
          error.code,
          error.code === "oversized"
            ? 413
            : error.code === "unavailable"
              ? 503
              : 400,
        );
      return failure("unavailable", 503);
    }
  };
}
