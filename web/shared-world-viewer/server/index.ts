import {
  createWeatherHandler,
  type WeatherCache,
  type WeatherControls,
} from "./handler";
import {
  createSigner,
  weatherKitProvider,
  type PrivateEnvironment,
} from "./weatherkit";
/** Instantiate once per worker in an approved Node serverless adapter. No default authorization. */
export function weatherService(
  env: PrivateEnvironment,
  controls?: WeatherControls,
  cache?: WeatherCache,
) {
  try {
    return createWeatherHandler({
      provider: weatherKitProvider(createSigner(env)),
      controls,
      cache,
    });
  } catch {
    return async (_request: Request) =>
      new Response('{"error":"Weather unavailable"}', {
        status: 503,
        headers: {
          "Content-Type": "application/json",
          "Cache-Control": "no-store",
        },
      });
  }
}
