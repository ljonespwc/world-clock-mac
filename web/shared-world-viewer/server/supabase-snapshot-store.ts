import { createHash, randomBytes } from "node:crypto";
import { boundedBytes } from "../shared/transport.js";
import { decodeDocument } from "../src/document.js";
import {
  RETENTION_MS,
  StoreError,
  type SnapshotStore,
} from "./snapshot-store.js";

const RESPONSE_LIMIT = 400_000;

type StoredRow = {
  body_base64: string | null;
  created_at: string;
  expires_at: string;
  revoked_at: string | null;
};

function keyFor(code: string) {
  return createHash("sha256").update(code).digest("hex");
}

export class SupabaseSnapshotStore implements SnapshotStore {
  constructor(
    private readonly baseURL: string,
    private readonly serviceKey: string,
    private readonly now: () => number = Date.now,
    private readonly random: () => string = () =>
      randomBytes(24).toString("base64url"),
  ) {}

  private async request(path: string, init: RequestInit) {
    try {
      return await fetch(this.baseURL + path, {
        ...init,
        headers: {
          apikey: this.serviceKey,
          Authorization: `Bearer ${this.serviceKey}`,
          "Cache-Control": "no-store",
          ...init.headers,
        },
        redirect: "error",
        signal: AbortSignal.timeout(8_000),
      });
    } catch {
      throw new StoreError("unavailable");
    }
  }

  async create(input: Uint8Array) {
    const bytes = decodeDocument(input).bytes;
    for (let attempt = 0; attempt < 4; attempt++) {
      const code = this.random();
      const createdAt = this.now();
      const expiresAt = createdAt + RETENTION_MS;
      const response = await this.request(
        "/rest/v1/rpc/create_shared_world_snapshot",
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            p_code_hash: keyFor(code),
            p_body_base64: Buffer.from(bytes).toString("base64"),
            p_expires_at: new Date(expiresAt).toISOString(),
          }),
        },
      );
      if (!response.ok) throw new StoreError("unavailable");
      const result = JSON.parse(
        new TextDecoder().decode(await boundedBytes(response, 16)),
      ) as unknown;
      if (result === true) return { code, expiresAt };
      if (result !== false) throw new StoreError("unavailable");
    }
    throw new StoreError("unavailable");
  }

  async get(code: string) {
    const params = new URLSearchParams({
      select: "body_base64,created_at,expires_at,revoked_at",
      code_hash: `eq.${keyFor(code)}`,
      limit: "1",
    });
    const response = await this.request(
      `/rest/v1/shared_world_snapshots?${params}`,
      { method: "GET", headers: { Accept: "application/json" } },
    );
    if (!response.ok) throw new StoreError("unavailable");
    const rows = JSON.parse(
      new TextDecoder().decode(await boundedBytes(response, RESPONSE_LIMIT)),
    ) as StoredRow[];
    if (!Array.isArray(rows) || rows.length === 0)
      throw new StoreError("missing");
    if (rows.length !== 1) throw new StoreError("unavailable");
    const row = rows[0];
    if (row.revoked_at) throw new StoreError("revoked");
    if (this.now() >= Date.parse(row.expires_at))
      throw new StoreError("expired");
    if (!row.body_base64) throw new StoreError("unavailable");
    try {
      const bytes = Buffer.from(row.body_base64, "base64");
      if (bytes.toString("base64") !== row.body_base64)
        throw new StoreError("unavailable");
      return decodeDocument(bytes);
    } catch (error) {
      if (error instanceof StoreError) throw error;
      throw new StoreError("unavailable");
    }
  }

  async revoke(code: string) {
    const params = new URLSearchParams({ code_hash: `eq.${keyFor(code)}` });
    const response = await this.request(
      `/rest/v1/shared_world_snapshots?${params}`,
      {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json",
          Prefer: "return=representation",
        },
        body: JSON.stringify({
          body_base64: null,
          revoked_at: new Date(this.now()).toISOString(),
        }),
      },
    );
    if (!response.ok) throw new StoreError("unavailable");
    const rows = JSON.parse(
      new TextDecoder().decode(await boundedBytes(response, 1024)),
    ) as unknown[];
    if (!Array.isArray(rows) || rows.length !== 1)
      throw new StoreError("missing");
  }
}
