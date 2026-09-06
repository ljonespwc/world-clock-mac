import { decodeDocument, InputError, MAX_BYTES } from "./document";
import { boundedBytes, transportMessages } from "../shared/transport";
export async function loadSnapshot(
  code: string,
  fetcher: typeof fetch = fetch,
) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 12000);
  try {
    const response = await fetcher(`/api/snapshots/${code}`, {
      credentials: "omit",
      cache: "no-store",
      referrerPolicy: "no-referrer",
      redirect: "error",
      signal: controller.signal,
    });
    if (!response.ok) {
      let code = "unavailable";
      try {
        const error = JSON.parse(
          new TextDecoder().decode(await boundedBytes(response, 1024)),
        ) as { error?: string };
        if (error.error && Object.hasOwn(transportMessages, error.error))
          code = error.error;
      } catch {
        /* A proxy may return HTML. Never display its body or internal error. */
      }
      throw new InputError(code, transportMessages[code]);
    }
    if (
      response.headers.get("content-type")?.split(";")[0] !== "application/json"
    )
      throw Error("Unexpected response");
    return decodeDocument(await boundedBytes(response, MAX_BYTES));
  } catch (error) {
    if (error instanceof InputError) throw error;
    throw new InputError("unavailable", transportMessages.unavailable);
  } finally {
    clearTimeout(timer);
  }
}
