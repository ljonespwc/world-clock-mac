import { REVIEW_NOW } from "../src/review";
export function providerFixture(stale = false) {
  const iso = (ms: number) => new Date(ms).toISOString();
  const metadata = {
    attributionURL: "https://weatherkit.apple.com/legal-attribution.html",
    units: "m",
    readTime: iso(REVIEW_NOW),
    reportedTime: iso(REVIEW_NOW),
    expireTime: iso(REVIEW_NOW + (stale ? -1 : 1) * 3600000),
  };
  return {
    currentWeather: {
      metadata,
      asOf: iso(REVIEW_NOW),
      temperature: 18,
      conditionCode: "PartlyCloudy",
    },
    forecastHourly: {
      metadata,
      hours: Array.from({ length: 48 }, (_, i) => ({
        forecastStart: iso(
          Math.floor(REVIEW_NOW / 3600000) * 3600000 + i * 3600000,
        ),
        temperature: 20 + i / 10,
        conditionCode: "Clear",
      })),
    },
  };
}
