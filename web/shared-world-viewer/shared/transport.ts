import { InputError } from "../src/document.js";
// 24 random bytes, encoded without padding. No product, time, sequence or World ID.
export const CODE_PATTERN = /^[A-Za-z0-9_-]{32}$/;
export const SHARE_PATH = "/s/";
export function shareCode(path: string): string | null {
  if (!path.startsWith(SHARE_PATH)) return null;
  const code = path.slice(SHARE_PATH.length);
  if (!CODE_PATTERN.test(code))
    throw new InputError(
      "malformed",
      "This shared link is incomplete or malformed.",
    );
  return code;
}
export async function boundedBytes(
  message: Request | Response,
  limit: number,
  timeout = 10000,
) {
  const length = message.headers.get("content-length");
  if (length && (!/^\d+$/.test(length) || Number(length) > limit))
    throw new InputError(
      "oversized",
      "This World exceeds the 256 KiB safety limit.",
    );
  if (!message.body) throw new InputError("malformed", "This World is empty.");
  const reader = message.body.getReader();
  let timer: ReturnType<typeof setTimeout>;
  const deadline = new Promise<never>((_, reject) => {
    timer = setTimeout(() => {
      reject(
        new InputError(
          "unavailable",
          "The World service took too long to respond. Try again later.",
        ),
      );
      void reader.cancel().catch(() => {});
    }, timeout);
  });
  const chunks: Uint8Array[] = [];
  let size = 0;
  try {
    for (;;) {
      const { value, done } = await Promise.race([reader.read(), deadline]);
      if (done) break;
      size += value.length;
      if (size > limit)
        throw new InputError(
          "oversized",
          "This World exceeds the 256 KiB safety limit.",
        );
      chunks.push(value);
    }
    const bytes = new Uint8Array(size);
    let offset = 0;
    for (const chunk of chunks) {
      bytes.set(chunk, offset);
      offset += chunk.length;
    }
    return bytes;
  } finally {
    clearTimeout(timer!);
    void reader.cancel().catch(() => {});
  }
}
export const transportMessages: Record<string, string> = {
  missing:
    "This shared World was not found. Check the link or ask the sender for a new one.",
  expired: "This shared World has expired. Ask the sender to share it again.",
  revoked: "This shared World has been removed. Ask the sender for a new link.",
  unavailable: "The World service is temporarily unavailable. Try again later.",
  limited: "The World service is busy. Try again later.",
};
