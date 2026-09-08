/** Local review adapter only; this is not production authorization. */
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { resolve, extname } from "node:path";
import { createWeatherHandler } from "./handler";
import {
  coordinateKey,
  REQUEST_LIMIT,
  type Coordinates,
  type WeatherData,
} from "../shared/weather-contract";
import { fixture } from "../src/review";
export function localLiveServer(
  provider: (c: Coordinates) => Promise<WeatherData>,
  rootPath: string,
  port = 4180,
  now = Date.now,
) {
  const origin = "http://127.0.0.1:" + port,
    root = resolve(rootPath);
  const allowed = new Set(
    fixture("five").world.entries.map((e) => coordinateKey(e.coordinates)),
  );
  let windowStart = now(),
    cost = 0;
  const handler = createWeatherHandler({
    provider,
    now,
    controls: {
      authorize: async (r, cs) =>
        r.headers.get("origin") === origin &&
        cs.every((c) => allowed.has(coordinateKey(c))),
      allow: async (_, amount) => {
        if (now() - windowStart >= 60000) {
          cost = 0;
          windowStart = now();
        }
        if (cost + amount > 50) return false;
        cost += amount;
        return true;
      },
      reserveProvider: async () => true,
    },
  });
  return createServer(
    { requestTimeout: 10000, headersTimeout: 10000 },
    async (incoming, outgoing) => {
      try {
        if (incoming.headers.host !== "127.0.0.1:" + port) {
          outgoing.writeHead(403).end();
          return;
        }
        const url = new URL(incoming.url!, origin);
        if (url.pathname === "/api/weather") {
          if (incoming.method !== "POST") {
            outgoing.writeHead(405).end();
            return;
          }
          if (incoming.headers.origin !== origin || url.search) {
            outgoing.writeHead(403).end();
            return;
          }
          const chunks: Buffer[] = [];
          let size = 0;
          for await (const chunk of incoming) {
            size += chunk.length;
            if (size > REQUEST_LIMIT) {
              outgoing.writeHead(413).end();
              return;
            }
            chunks.push(chunk);
          }
          const response = await handler(
            new Request(origin + "/api/weather", {
              method: "POST",
              headers: {
                "Content-Type": incoming.headers["content-type"] ?? "",
                Origin: incoming.headers.origin,
              },
              body: Buffer.concat(chunks),
            }),
          );
          outgoing.writeHead(
            response.status,
            Object.fromEntries(response.headers),
          );
          outgoing.end(Buffer.from(await response.arrayBuffer()));
          return;
        }
        if (incoming.method !== "GET") {
          outgoing.writeHead(405).end();
          return;
        }
        const path = resolve(root, "." + url.pathname),
          file = path === root ? resolve(root, "index.html") : path;
        const mime: Record<string, string> = {
          ".html": "text/html",
          ".js": "text/javascript",
          ".css": "text/css",
          ".jpeg": "image/jpeg",
          ".jpg": "image/jpeg",
          ".png": "image/png",
          ".svg": "image/svg+xml",
          ".webp": "image/webp",
          ".woff2": "font/woff2",
          ".txt": "text/plain",
        };
        if (!file.startsWith(root + "/") || !mime[extname(file)]) {
          outgoing.writeHead(404).end();
          return;
        }
        const bytes = await readFile(file);
        outgoing.writeHead(200, {
          "Content-Type": mime[extname(file)],
          "Cache-Control": "no-store",
          "X-Content-Type-Options": "nosniff",
        });
        outgoing.end(bytes);
      } catch {
        if (!outgoing.headersSent) outgoing.writeHead(503);
        outgoing.end();
      }
    },
  );
}
