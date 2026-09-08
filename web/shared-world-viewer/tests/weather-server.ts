/** Deterministic loopback review server. Never deploy this test adapter. */
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { resolve, extname } from "node:path";
import { createWeatherHandler } from "../server/handler";
import { normalize } from "../server/weatherkit";
import { coordinateKey, REQUEST_LIMIT } from "../shared/weather-contract";
import { fixture, REVIEW_NOW } from "../src/review";
import { providerFixture } from "./weather-fixture";
const basePort = Number(process.env.WEATHER_TEST_PORT ?? 4180);
const allowed = new Set(
  fixture().world.entries.map((e) => coordinateKey(e.coordinates)),
);
const root = resolve(".browser-cache/weather-dist");
for (const [i, scenario] of [
  "current",
  "loading",
  "failure",
  "malformed",
  "stale",
].entries()) {
  const handler = createWeatherHandler({
    controls: {
      authorize: async (_, cs) =>
        cs.every((c) => allowed.has(coordinateKey(c))),
      allow: async () => true,
      reserveProvider: async () => true,
    },
    now: () => REVIEW_NOW,
    provider: async () => {
      if (scenario === "loading") await new Promise((r) => setTimeout(r, 500));
      if (scenario === "failure") throw Error("Mock upstream unavailable");
      return normalize(providerFixture(scenario === "stale"), REVIEW_NOW);
    },
  });
  createServer(async (incoming, outgoing) => {
    try {
      if (incoming.url === "/api/weather") {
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
        const request = new Request(
          "http://127.0.0.1:" + (basePort + i) + "/api/weather",
          {
            method: incoming.method,
            headers: { "content-type": incoming.headers["content-type"] ?? "" },
            body: Buffer.concat(chunks),
          },
        );
        const response =
          scenario === "malformed"
            ? new Response('{"version":1,"results":[{"unexpected":"data"}]}', {
                headers: { "content-type": "application/json" },
              })
            : await handler(request);
        outgoing.writeHead(
          response.status,
          Object.fromEntries(response.headers),
        );
        outgoing.end(Buffer.from(await response.arrayBuffer()));
        return;
      }
      const path = resolve(
        root,
        "." + new URL(incoming.url!, "http://localhost").pathname,
      );
      if (!path.startsWith(root + "/") && path !== root) {
        outgoing.writeHead(404).end();
        return;
      }
      const file = path === root ? resolve(root, "index.html") : path;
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
      };
      outgoing.writeHead(200, {
        "content-type": mime[extname(file)] ?? "text/plain",
      });
      outgoing.end(await readFile(file));
    } catch {
      outgoing.writeHead(500).end();
    }
  }).listen(basePort + i, "127.0.0.1");
}
console.log(
  "Deterministic weather review: http://127.0.0.1:4180/?fixture=five (mock Apple boundary; no live credentials)",
);
