import { execFileSync } from "node:child_process";
import {
  privateEnvironment,
  browserBuildEnvironment,
} from "../server/private-environment";
import { createSigner, weatherKitProvider } from "../server/weatherkit";
import { localLiveServer } from "../server/local-live";
async function start() {
  let token: () => string;
  try {
    token = createSigner(await privateEnvironment());
  } catch {
    console.log(
      JSON.stringify({
        status: "credentials_required",
        next: "Supply the four WEATHERKIT values privately, then rerun weather:live.",
      }),
    );
    process.exitCode = 2;
    return;
  }
  try {
    execFileSync(
      process.execPath,
      [
        "node_modules/vite/bin/vite.js",
        "build",
        "--mode",
        "live-review",
        "--outDir",
        ".browser-cache/live-dist",
      ],
      {
        env: browserBuildEnvironment(),
        stdio: "pipe",
      },
    );
    const server = localLiveServer(
      weatherKitProvider(token),
      ".browser-cache/live-dist",
    );
    server.on("error", () => {
      console.log(
        JSON.stringify({ status: "local_server_unavailable", port: 4180 }),
      );
      process.exitCode = 1;
    });
    server.listen(4180, "127.0.0.1", () =>
      console.log(
        "Real WeatherKit preview: http://127.0.0.1:4180/?fixture=five — real clock; no fixture weather fallback.",
      ),
    );
  } catch {
    console.log(JSON.stringify({ status: "local_build_failed" }));
    process.exitCode = 1;
  }
}
void start();
