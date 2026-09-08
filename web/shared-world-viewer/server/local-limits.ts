import type { ShareControls } from "./share-handler";
/** Conservative single-process transport limits for local review. */
export function localLimits(now = Date.now): ShareControls {
  let minute = -1,
    day = -1,
    reads = 0,
    creates = 0,
    weatherRequests = 0,
    providerCalls = 0;
  return {
    allow: async (_, operation, cost) => {
      const currentMinute = Math.floor(now() / 60000),
        currentDay = Math.floor(now() / 86400000);
      if (minute !== currentMinute) {
        minute = currentMinute;
        reads = 0;
        creates = 0;
        weatherRequests = 0;
      }
      if (day !== currentDay) {
        day = currentDay;
        providerCalls = 0;
      }
      if (!Number.isInteger(cost) || cost < 1 || cost > 64) return false;
      if (operation === "create") return ++creates <= 10;
      if (operation === "read") return ++reads <= 600;
      return ++weatherRequests <= 30;
    },
    reserveWeatherProvider: async (cost) => {
      if (!Number.isInteger(cost) || cost < 1 || cost > 64) return false;
      if (providerCalls + cost > 5_000) return false;
      providerCalls += cost;
      return true;
    },
  };
}
