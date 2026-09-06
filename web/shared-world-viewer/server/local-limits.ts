import type { ShareControls } from "./share-handler";
/** Conservative single-process ceilings; all attempts consume budget, cache hits included. */
export function localLimits(now = Date.now): ShareControls {
  let minute = -1,
    day = -1,
    reads = 0,
    creates = 0,
    weather = 0;
  return {
    allow: async (_, operation, cost) => {
      const currentMinute = Math.floor(now() / 60000),
        currentDay = Math.floor(now() / 86400000);
      if (minute !== currentMinute) {
        minute = currentMinute;
        reads = 0;
        creates = 0;
      }
      if (day !== currentDay) {
        day = currentDay;
        weather = 0;
      }
      if (!Number.isInteger(cost) || cost < 1 || cost > 64) return false;
      if (operation === "create") return ++creates <= 10;
      if (operation === "read") return ++reads <= 600;
      if (weather + cost > 1000) return false;
      weather += cost;
      return true;
    },
  };
}
