import { lstat, readFile } from "node:fs/promises";
import { parseEnv } from "node:util";
import type { PrivateEnvironment } from "./weatherkit";
const names = [
  "WEATHERKIT_PRIVATE_KEY",
  "WEATHERKIT_TEAM_ID",
  "WEATHERKIT_KEY_ID",
  "WEATHERKIT_SERVICE_ID",
] as const;
/** Only the four approved private values. Never return or log the surrounding environment. */
export async function privateEnvironment(
  env: NodeJS.ProcessEnv = process.env,
  file = ".env.weatherkit.local",
): Promise<PrivateEnvironment> {
  let stored: NodeJS.ProcessEnv = {};
  if (names.some((name) => !env[name])) {
    try {
      const info = await lstat(file);
      if (!info.isFile() || (info.mode & 0o077) !== 0 || info.size > 16384)
        throw Error();
      stored = parseEnv(await readFile(file, "utf8"));
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code !== "ENOENT")
        throw Error("Private weather configuration is unavailable");
    }
  }
  return Object.fromEntries(
    names.map((name) => [name, env[name] || stored[name]]),
  );
}
/** Build subprocesses receive no WeatherKit values, including optional future ones. */
export function browserBuildEnvironment(
  env: NodeJS.ProcessEnv = process.env,
): NodeJS.ProcessEnv {
  return {
    ...Object.fromEntries(
      Object.entries(env).filter(
        ([name]) =>
          !name.startsWith("WEATHERKIT_") && !name.startsWith("VITE_"),
      ),
    ),
    VITE_MERIDIAN_WEATHER_MODE: "live",
    VITE_MERIDIAN_WEATHER_URL: "/api/weather",
    ...(env.VITE_MERIDIAN_MAC_URL
      ? { VITE_MERIDIAN_MAC_URL: env.VITE_MERIDIAN_MAC_URL }
      : {}),
  };
}
