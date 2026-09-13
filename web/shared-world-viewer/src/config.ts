import { productName } from "../shared/presentation";
export const brandName = productName(import.meta.env.VITE_PRODUCT_NAME);
export const defaultAcquisitionURL =
  "https://apps.apple.com/us/app/mondo-clock/id6809886360";
const destination =
  (import.meta.env.VITE_MAC_URL as string | undefined) ?? defaultAcquisitionURL;
export function weatherEndpoint(): string | null {
  if (import.meta.env.VITE_WEATHER_MODE !== "live") return null;
  const value = import.meta.env.VITE_WEATHER_URL as string | undefined;
  if (!value) return null;
  try {
    const url = new URL(value, location.origin);
    const local =
      ["127.0.0.1", "localhost"].includes(url.hostname) &&
      ["127.0.0.1", "localhost"].includes(location.hostname);
    if (
      (url.protocol !== "https:" && !(local && url.protocol === "http:")) ||
      url.username ||
      url.password ||
      url.search ||
      url.hash ||
      url.pathname !== "/api/weather"
    )
      return null;
    return url.href;
  } catch {
    return null;
  }
}
export function acquisitionURL() {
  if (!destination) return null;
  try {
    const url = new URL(destination);
    return url.protocol === "https:" && !url.username && !url.password
      ? url.href
      : null;
  } catch {
    return null;
  }
}
