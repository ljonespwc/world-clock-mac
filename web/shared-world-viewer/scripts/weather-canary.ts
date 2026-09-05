import { privateEnvironment } from "../server/private-environment";
import {
  createSigner,
  weatherKitProvider,
  WeatherKitError,
} from "../server/weatherkit";
async function canary() {
  let signer: () => string;
  try {
    signer = createSigner(await privateEnvironment());
  } catch {
    console.log(JSON.stringify({ status: "credentials_required" }));
    process.exitCode = 2;
    return;
  }
  try {
    // One approved saved place: Vancouver. No arbitrary coordinate or URL argument.
    const d = await weatherKitProvider(signer)({
      latitude: 49.2827,
      longitude: -123.1207,
    });
    console.log(
      JSON.stringify(
        {
          status: "success",
          providerStatus: 200,
          observedAt: d.current.time,
          fetchedAt: d.fetchedAt,
          expiresAt: d.currentMetadata.expireTime,
          celsius: d.current.celsius,
          condition: d.current.condition,
          hourlyCount: d.hourly.length,
          attributionURL: d.currentMetadata.attributionURL,
        },
        null,
        2,
      ),
    );
  } catch (error) {
    console.log(
      JSON.stringify({
        status: "failed",
        providerStatus: error instanceof WeatherKitError ? error.status : null,
        reason: error instanceof WeatherKitError ? error.reason : "unavailable",
      }),
    );
    process.exitCode = 1;
  }
}
void canary();
