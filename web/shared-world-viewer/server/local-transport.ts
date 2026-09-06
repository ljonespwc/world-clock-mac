import { createServer } from "node:http";
import { Readable } from "node:stream";
import { readFile, realpath } from "node:fs/promises";
import { extname, resolve } from "node:path";
import { createShareHandler, privateHeaders } from "./share-handler";
import { LocalSnapshotStore } from "./snapshot-store";
import { localLimits } from "./local-limits";
/** Loopback only. Serves built assets, never source, fixtures, store or signing material. */
export async function localTransport(options: {
  port: number;
  root?: string;
  store: LocalSnapshotStore;
  productName?: string;
  provider?: Parameters<typeof createShareHandler>[0]["provider"];
  controls?: Parameters<typeof createShareHandler>[0]["controls"];
}) {
  const origin = `http://127.0.0.1:${options.port}`,
    root = await realpath(resolve(options.root ?? "dist"));
  const handler = createShareHandler({
    ...options,
    origin,
    html: await readFile(resolve(root, "index.html"), "utf8"),
    controls: options.controls ?? localLimits(),
  });
  let active = 0;
  const server = createServer(
    { requestTimeout: 15000, headersTimeout: 10000, maxHeaderSize: 8192 },
    async (incoming, outgoing) => {
      if (incoming.headers.host !== new URL(origin).host || active >= 16) {
        outgoing.writeHead(503, privateHeaders).end();
        incoming.resume();
        return;
      }
      active++;
      try {
        const url = new URL(incoming.url ?? "/", origin);
        if (
          url.pathname.startsWith("/api/") ||
          url.pathname === "/s" ||
          url.pathname.startsWith("/s/")
        ) {
          const headers = new Headers();
          for (const [key, value] of Object.entries(incoming.headers))
            if (value)
              headers.set(key, Array.isArray(value) ? value.join(",") : value);
          const hasBody = !["GET", "HEAD"].includes(incoming.method ?? "GET");
          const request = new Request(url, {
            method: incoming.method,
            headers,
            ...(hasBody
              ? {
                  body: Readable.toWeb(incoming) as ReadableStream<Uint8Array>,
                  duplex: "half",
                }
              : {}),
          } as RequestInit);
          const response = await handler(request);
          outgoing.writeHead(
            response.status,
            Object.fromEntries(response.headers),
          );
          outgoing.end(Buffer.from(await response.arrayBuffer()));
          incoming.resume();
          return;
        }
        if (
          !["GET", "HEAD"].includes(incoming.method ?? "GET") ||
          (url.pathname !== "/" && !url.pathname.startsWith("/assets/"))
        ) {
          outgoing.writeHead(404, privateHeaders).end();
          return;
        }
        const file = await realpath(
          resolve(
            root,
            "." + (url.pathname === "/" ? "/index.html" : url.pathname),
          ),
        );
        if (!file.startsWith(root + "/")) {
          outgoing.writeHead(404, privateHeaders).end();
          return;
        }
        const mime: Record<string, string> = {
          ".html": "text/html",
          ".js": "text/javascript",
          ".css": "text/css",
          ".png": "image/png",
          ".svg": "image/svg+xml",
          ".webp": "image/webp",
          ".woff2": "font/woff2",
        };
        const bytes = await readFile(file);
        outgoing.writeHead(200, {
          ...privateHeaders,
          "Content-Type": mime[extname(file)] ?? "text/plain",
        });
        outgoing.end(incoming.method === "HEAD" ? undefined : bytes);
      } catch {
        if (!outgoing.headersSent) outgoing.writeHead(503, privateHeaders);
        outgoing.end();
      } finally {
        active--;
      }
    },
  );
  server.maxConnections = 32;
  await new Promise<void>((ok, fail) => {
    server.once("error", fail);
    server.listen(options.port, "127.0.0.1", ok);
  });
  return server;
}
if (process.argv[1]?.endsWith("server/local-transport.ts")) {
  try {
    const store = await LocalSnapshotStore.open({
      directory: ".local-snapshots",
    });
    await localTransport({
      port: 4190,
      store,
      productName: process.env.VITE_PRODUCT_NAME,
    });
    console.log(
      "Local snapshot review: http://127.0.0.1:4190 (weather disabled; no public deployment)",
    );
  } catch {
    console.error(
      "Local snapshot service could not start. Check its private store, build and port.",
    );
    process.exitCode = 1;
  }
}
