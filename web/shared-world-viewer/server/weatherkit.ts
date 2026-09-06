/** Server-only. Never import this module from src/ or shared/. */
import { createPrivateKey, sign } from "node:crypto";
import {
  boundedJSON,
  UPSTREAM_LIMIT,
  record,
  weatherData,
  type Coordinates,
  type WeatherData,
} from "../shared/weather-contract.js";
export type PrivateEnvironment = Partial<
  Pick<
    NodeJS.ProcessEnv,
    | "WEATHERKIT_PRIVATE_KEY"
    | "WEATHERKIT_TEAM_ID"
    | "WEATHERKIT_KEY_ID"
    | "WEATHERKIT_SERVICE_ID"
  >
>;
export function createSigner(
  env: PrivateEnvironment,
  now = Date.now,
): () => string {
  const {
    WEATHERKIT_PRIVATE_KEY: pem,
    WEATHERKIT_TEAM_ID: team,
    WEATHERKIT_KEY_ID: kid,
    WEATHERKIT_SERVICE_ID: service,
  } = env;
  if (
    !pem ||
    !team ||
    !kid ||
    !service ||
    !/^[A-Z0-9]{10}$/.test(team) ||
    !/^[A-Z0-9]{10}$/.test(kid) ||
    !/^[A-Za-z0-9.-]{1,200}$/.test(service)
  )
    throw Error("Weather signing is not configured");
  let key;
  try {
    key = createPrivateKey(pem);
  } catch {
    throw Error("Weather signing is not configured");
  }
  if (
    key.asymmetricKeyType !== "ec" ||
    key.asymmetricKeyDetails?.namedCurve !== "prime256v1"
  )
    throw Error("Unsupported weather signing key");
  let token = "",
    issued = 0,
    expires = 0;
  const encode = (v: unknown) =>
    Buffer.from(JSON.stringify(v)).toString("base64url");
  return () => {
    const seconds = Math.floor(now() / 1000);
    if (token && seconds >= issued && seconds < expires - 30) return token;
    issued = seconds;
    expires = seconds + 300;
    const payload =
      encode({ alg: "ES256", kid, id: team + "." + service }) +
      "." +
      encode({ iss: team, iat: seconds, exp: expires, sub: service });
    token =
      payload +
      "." +
      sign("sha256", Buffer.from(payload), {
        key,
        dsaEncoding: "ieee-p1363",
      }).toString("base64url");
    return token;
  };
}
export function normalize(raw: unknown, fetchedAt: number): WeatherData {
  const root = record(raw),
    current = record(root.currentWeather),
    hourly = record(root.forecastHourly);
  const cm = record(current.metadata),
    hm = record(hourly.metadata);
  if (
    cm.temporarilyUnavailable === true ||
    hm.temporarilyUnavailable === true ||
    cm.units !== "m" ||
    hm.units !== "m" ||
    !Array.isArray(hourly.hours) ||
    hourly.hours.length > 49
  )
    throw Error("Weather unavailable");
  const meta = (m: Record<string, unknown>) => ({
    attributionURL: m.attributionURL,
    readTime: m.readTime,
    reportedTime: m.reportedTime,
    expireTime: m.expireTime,
  });
  return weatherData({
    fetchedAt: new Date(fetchedAt).toISOString(),
    currentMetadata: meta(cm),
    hourlyMetadata: meta(hm),
    current: {
      time: current.asOf,
      celsius: current.temperature,
      condition: current.conditionCode,
    },
    hourly: hourly.hours.map((v) => {
      const h = record(v);
      return {
        time: h.forecastStart,
        celsius: h.temperature,
        condition: h.conditionCode,
      };
    }),
  });
}
export function weatherKitProvider(
  token: () => string,
  fetcher: typeof fetch = fetch,
  now = Date.now,
) {
  return async (c: Coordinates): Promise<WeatherData> => {
    const start = Math.floor(now() / 3600000) * 3600000;
    const url = new URL(
      "https://weatherkit.apple.com/api/v1/weather/en/" +
        c.latitude +
        "/" +
        c.longitude,
    );
    url.searchParams.set("dataSets", "currentWeather,forecastHourly");
    url.searchParams.set("hourlyStart", new Date(start).toISOString());
    url.searchParams.set(
      "hourlyEnd",
      new Date(start + 48 * 3600000).toISOString(),
    );
    let response: Response;
    try {
      response = await fetcher(url, {
        headers: { Authorization: "Bearer " + token() },
        redirect: "error",
        signal: AbortSignal.timeout(8000),
      });
    } catch {
      throw new WeatherKitError("request_failed", null);
    }
    if (!response.ok)
      throw new WeatherKitError("provider_rejected", response.status);
    try {
      return normalize(await boundedJSON(response, UPSTREAM_LIMIT), now());
    } catch {
      throw new WeatherKitError("invalid_response", response.status);
    }
  };
}
/** Safe diagnostics only; never retain an upstream body, URL, headers or error cause. */
export class WeatherKitError extends Error {
  constructor(
    readonly reason:
      | "request_failed"
      | "provider_rejected"
      | "invalid_response",
    readonly status: number | null,
  ) {
    super("Weather unavailable");
  }
}
