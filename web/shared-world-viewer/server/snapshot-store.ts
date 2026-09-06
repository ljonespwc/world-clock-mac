import { randomBytes, createHash } from "node:crypto";
import {
  mkdir,
  readdir,
  readFile,
  lstat,
  writeFile,
  rename,
  unlink,
} from "node:fs/promises";
import { resolve } from "node:path";
import { decodeDocument, MAX_BYTES } from "../src/document.js";
import { CODE_PATTERN } from "../shared/transport.js";
export const RETENTION_MS = 30 * 86400000;
export const TOMBSTONE_MS = 7 * 86400000;
export class StoreError extends Error {
  constructor(public code: "missing" | "expired" | "revoked" | "unavailable") {
    super(code);
  }
}
type RecordValue = {
  version: 1;
  createdAt: number;
  expiresAt: number;
  state: "active" | "expired" | "revoked";
  body?: string;
};
export interface SnapshotStore {
  create(bytes: Uint8Array): Promise<{ code: string; expiresAt: number }>;
  get(code: string): Promise<ReturnType<typeof decodeDocument>>;
  revoke(code: string): Promise<void>;
}
const keyFor = (code: string) =>
  createHash("sha256").update(code).digest("hex");
/** Single-process local adapter. No provider or multi-process durability claim. */
export class LocalSnapshotStore implements SnapshotStore {
  private records = new Map<string, RecordValue>();
  private queue: Promise<unknown> = Promise.resolve();
  private constructor(
    private directory: string | null,
    private now: () => number,
    private limits: { records: number; bytes: number },
    private random: () => string,
  ) {}
  static async open(
    options: {
      directory?: string;
      now?: () => number;
      maxRecords?: number;
      maxBytes?: number;
      random?: () => string;
    } = {},
  ) {
    const store = new LocalSnapshotStore(
      options.directory ? resolve(options.directory) : null,
      options.now ?? Date.now,
      {
        records: options.maxRecords ?? 1000,
        bytes: options.maxBytes ?? 64 * 1024 * 1024,
      },
      options.random ?? (() => randomBytes(24).toString("base64url")),
    );
    if (store.directory) {
      await mkdir(store.directory, { recursive: true, mode: 0o700 });
      const info = await lstat(store.directory);
      if (!info.isDirectory() || (info.mode & 0o077) !== 0)
        throw new StoreError("unavailable");
      const files = await readdir(store.directory);
      if (files.length > store.limits.records + 1)
        throw new StoreError("unavailable");
      for (const file of files) {
        // Interrupted tombstone writes contain no document; discard safely on next operation.
        if (/^[a-f0-9]{64}\.tmp$/.test(file)) {
          await unlink(resolve(store.directory, file));
          continue;
        }
        if (!/^[a-f0-9]{64}\.json$/.test(file))
          throw new StoreError("unavailable");
        const path = resolve(store.directory, file),
          info = await lstat(path);
        if (
          !info.isFile() ||
          (info.mode & 0o077) !== 0 ||
          info.size > Math.ceil((MAX_BYTES * 4) / 3) + 512
        )
          throw new StoreError("unavailable");
        const record = JSON.parse(await readFile(path, "utf8")) as RecordValue;
        if (
          record.version !== 1 ||
          !Number.isFinite(record.createdAt) ||
          !Number.isFinite(record.expiresAt) ||
          record.expiresAt - record.createdAt !== RETENTION_MS ||
          !["active", "expired", "revoked"].includes(record.state) ||
          Object.keys(record).some(
            (k) =>
              !["version", "createdAt", "expiresAt", "state", "body"].includes(
                k,
              ),
          )
        )
          throw new StoreError("unavailable");
        if (record.state === "active") {
          if (typeof record.body !== "string")
            throw new StoreError("unavailable");
          const bytes = Buffer.from(record.body, "base64");
          if (bytes.toString("base64") !== record.body)
            throw new StoreError("unavailable");
          decodeDocument(bytes);
        } else if (record.body !== undefined)
          throw new StoreError("unavailable");
        store.records.set(file.slice(0, -5), record);
      }
    }
    await store.sweep();
    if (
      store.records.size > store.limits.records ||
      store.size() > store.limits.bytes
    )
      throw new StoreError("unavailable");
    return store;
  }
  private exclusive<T>(action: () => Promise<T>): Promise<T> {
    const pending = this.queue.then(action);
    this.queue = pending.catch(() => {});
    return pending;
  }
  private size() {
    return [...this.records.values()].reduce(
      (n, r) => n + (r.body ? Buffer.byteLength(r.body, "base64") : 0),
      0,
    );
  }
  private async save(key: string, record: RecordValue, create = false) {
    if (this.directory) {
      const path = resolve(this.directory, key + ".json");
      if (create)
        await writeFile(path, JSON.stringify(record), {
          flag: "wx",
          mode: 0o600,
        });
      else {
        const temp = resolve(this.directory, key + ".tmp");
        await writeFile(temp, JSON.stringify(record), { mode: 0o600 });
        await rename(temp, path);
      }
    }
    this.records.set(key, record);
  }
  private async sweep() {
    for (const [key, record] of this.records) {
      if (this.now() >= record.expiresAt + TOMBSTONE_MS) {
        if (this.directory)
          await unlink(resolve(this.directory, key + ".json"));
        this.records.delete(key);
      } else if (record.state === "active" && this.now() >= record.expiresAt) {
        await this.save(key, { ...record, state: "expired", body: undefined });
      }
    }
  }
  create(input: Uint8Array) {
    // Validate and copy before queueing, so caller mutation cannot race storage.
    const bytes = decodeDocument(input).bytes;
    return this.exclusive(async () => {
      await this.sweep();
      if (
        this.records.size >= this.limits.records ||
        this.size() + bytes.length > this.limits.bytes
      )
        throw new StoreError("unavailable");
      for (let attempt = 0; attempt < 4; attempt++) {
        const code = this.random();
        if (!CODE_PATTERN.test(code)) throw new StoreError("unavailable");
        const key = keyFor(code);
        if (this.records.has(key)) continue;
        const createdAt = this.now(),
          expiresAt = createdAt + RETENTION_MS;
        await this.save(
          key,
          {
            version: 1,
            createdAt,
            expiresAt,
            state: "active",
            body: Buffer.from(bytes).toString("base64"),
          },
          true,
        );
        return { code, expiresAt };
      }
      throw new StoreError("unavailable");
    });
  }
  get(code: string) {
    return this.exclusive(async () => {
      if (!CODE_PATTERN.test(code)) throw new StoreError("missing");
      await this.sweep();
      const record = this.records.get(keyFor(code));
      if (!record) throw new StoreError("missing");
      if (record.state !== "active") throw new StoreError(record.state);
      return decodeDocument(Buffer.from(record.body!, "base64"));
    });
  }
  revoke(code: string) {
    return this.exclusive(async () => {
      if (!CODE_PATTERN.test(code)) throw new StoreError("missing");
      await this.sweep();
      const key = keyFor(code),
        record = this.records.get(key);
      if (!record) throw new StoreError("missing");
      await this.save(key, { ...record, state: "revoked", body: undefined });
    });
  }
}
