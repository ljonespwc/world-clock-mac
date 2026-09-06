# Share-link transport: production contract

September 6, 2026. This implements the approved opaque-link architecture locally and at the temporary Vercel production origin. It supersedes this file's earlier fragment recommendation. Deployment and native integration are authorized and complete; product naming, domain purchase, M10.6 acceptance, and release remain separately gated.

## Wire contract

One share is the exact UTF-8 `.meridianworld` v1 file, including its whitespace and source-array order. There is no extra envelope or weather field to diverge from the native export. Upload uses `Content-Type: application/json`; content encoding is unsupported. The existing format identifier and file extension are deliberately preserved for native compatibility.

| Operation | Request | Result |
| --- | --- | --- |
| Create | `POST /api/snapshots`, raw document bytes | 201 JSON `{version:1,code,url,expiresAt}`; `url` is configured origin + `/s/` + code; expiry is ISO UTC |
| Page / unfurl | `GET` or `HEAD /s/<code>` | World-specific HTML title, description, Open Graph and summary-card metadata |
| Resolve | `GET` or `HEAD /api/snapshots/<code>` | Exact validated JSON bytes |
| Download | `GET` or `HEAD /api/snapshots/<code>/download` | Same bytes; attachment filename `Shared World.meridianworld` |
| Weather | Empty `POST /api/snapshots/<code>/weather` | Existing v1 normalized current/hourly weather response; no body fields accepted |

No listing, update, search, anonymous delete endpoint, code-renewal endpoint or general weather proxy exists. `POST /api/weather` is not routed by the transport service. The older coordinate-only handler is an internal provider seam and remains available to the separate loopback fixture/live-review tools; it must not be exposed publicly alongside this service.

Creation runs the shared `decodeDocument` validator before writing: 256 KiB, 1–64 entries, 80-grapheme World names, 100-grapheme city/optional labels, UUID syntax and case-insensitive uniqueness, complete contiguous order, valid Home, IANA zone support, finite latitude ±90 / longitude ±180 and supported preferences. It also rejects unknown/duplicate JSON keys, malformed UTF-8, lone surrogates in names, unsafe controls/bidi overrides and excessive nesting. Browser validation runs again after retrieval. The decoder copies into a plain `Uint8Array`, including when Node passes a pooled Buffer.

A v1 document's raw bytes may retain harmless surrounding whitespace and the original entry-array order. Display order follows each entry's `order`; no decoder repair, reserialization, UUID replacement or name substitution occurs. Server-side metadata uses bounded escaped World-name/city excerpts (first eight cities), plus the exact entry count. The full names and every entry remain in the viewer/download. No personal labels are added to the unfurl description. No dynamic preview image or weather is generated for unfurls.

Codes use Node `randomBytes(24)` → unpadded base64url: 32 characters, 192 random bits, no timestamp, counter, product prefix, World UUID or hash of the content. Repeated sharing of identical bytes produces independent codes. Collisions retry without overwriting. The randomized test samples verify shape and uniqueness, not a statistical proof of secrecy: resistance to guessing comes from the CSPRNG construction and entropy. With N active links and Q independent guesses, the approximate hit bound is N×Q/2^192. Possession remains bearer authorization; links are not encrypted private messages.

## One source through the complete viewer

`createShareHandler` resolves one stored snapshot for page metadata, retrieval, direct download and weather authorization. The browser loads `/s/<code>`, retrieves that snapshot with no cache, validates it and gives the same in-memory snapshot to Places, Globe and its exact-byte Blob download. Its existing single selected instant remains unchanged. Later local edits and later shares cannot mutate an existing record.

Weather authorization resolves the code server-side and derives the full coordinate list. The 64-entry cap applies before deduplication. Identical numeric coordinate pairs share the existing provider cache and in-flight work across snapshots. Only that server-built coordinate request can pass the internal handler's WeakSet authorization; browser-supplied coordinates, arbitrary preferences and the old public proxy path are rejected. Names, labels, UUIDs and codes are never passed to Apple. Signing stays in the existing server-only WeatherKit modules.

Page, HEAD, resolve and download operations never invoke the provider. Recognized bot/preview user agents and prefetch/preview headers receive script-free HTML, and their weather operation is denied. This proves ordinary declared crawler behavior locally; a client impersonating an ordinary interactive browser cannot reliably be distinguished from a human and is constrained by the same weather budget. Actual Slack/Messages/email crawler behavior remains a public-endpoint check.

If a link expires or is revoked while weather is pending, the handler checks it again before releasing the response. A browser that already received bytes or weather can retain them; revocation does not remotely erase a loaded page. The loaded viewer remains complete when weather fails, including time travel, daylight, selection, Globe and its existing in-memory download.

## Operating policy

| Concern | Implemented locally | Required public decision / proof |
| --- | --- | --- |
| Retention | Fixed 30 days from creation, returned by create. Reads never extend it. No renewal. | Approve the exact user-facing promise and include it in native privacy preview. |
| Expiry / deletion | On access, creation or restart, elapsed records lose their bytes and become `expired`; operator revocation removes bytes immediately and leaves `revoked`. Tombstones disappear seven days after the original expiry, then reads return `missing`. | Provider TTL/lifecycle or a scheduled purge must prove physical deletion within an approved SLA even during idle periods. |
| Revocation | Offline local operator tool only, with the server stopped. There is no sender self-service, account or deletion token. | Decide operational removal ownership and response time; do not promise sender self-revocation without a separately approved capability design. |
| Copies | Local adapter creates no backup; OS backups, old disk blocks, browser downloads and messaging previews are outside its erasure control. | Approve backup retention, restore procedures that retain tombstones, CDN purge and deletion limitations. A downloaded native World remains independent. |
| Storage | Single-process private `.local-snapshots/`, 0700 directory, 0600 records, SHA-256(code) filenames, exact bytes as base64; exclusive creation; atomic tombstone replacement. 1,000 records including tombstones; 64 MiB total raw active payload. Full stores fail closed, never evict live links. | Choose durable storage with atomic put-if-absent and atomic global capacity checks. Local filesystem tests prove orderly restart, not fsync/power-loss durability or multiple writers. |
| Cache | Page, snapshot, download, errors and weather use `private, no-store`, no-referrer, noindex/nofollow/noarchive. No public snapshot CDN cache or ETag. Local static assets also use no-store. | Enforce headers at every proxy/CDN and disable automatic access/body tracing. Shared hashed assets can receive a separate public cache policy after verification. Third-party crawlers may ignore cache directives. |
| Weather cache | Existing 256-key process cache: exact coordinates + fixed version/language/current/hourly window; 25-minute successful reuse, 1-minute failure backoff, no served data older than 2-hour retention. Old keys can remain in memory until eviction/restart; provider expiry still controls Stale UI. | Shared bounded cache, physical TTL, cross-instance single-flight and provider-expiry/refresh policy. Preserve Apple's timestamps. |
| Abuse | Ten create attempts/minute and 600 read attempts/minute globally per local process. Weather reserves unique-coordinate units before cache/provider work; 1,000/day hard local ceiling, including cache hits. 16 active HTTP requests, 32 connections; existing provider concurrency four / 64 in-flight coordinate keys. | Durable atomic per-client and global ingress/create/read/egress/concurrency limits; trusted client identity behind proxies; distributed weather quota reservation and denial tests. Origin/CORS is not authentication; an attacker can create valid snapshots. |
| Request bounds | 8 KiB HTTP headers; 10-second body deadline; actual and declared 256 KiB upload limit; 15-second local HTTP receive timeout. Unknown routes/methods, content encoding, query-bearing API/page URLs and foreign Origin/cross-site requests rejected. | Edge ingress bytes, request timeouts and body limits before runtime billing; exact Host/Origin policy, load/burst/slow-body proof. No cross-origin browser API by default. |
| Cost | Local runner has no provider and makes zero Apple calls. Fixture runner is synthetic. Storage cap is 64 MiB raw (~86 MiB base64 plus metadata), no paid resources. Local counters reset on process restart and UTC boundaries. | Choose account quota shared with native, hard daily/monthly provider-call and storage/egress ceilings, monetary maximum, alerts and billing cutoff. No dollar price or included entitlement is assumed. |
| Logging | No application request/access log, cookies, analytics, persisted IPs, codes, names, coordinates, bodies, referrers, upstream errors or secrets. CLI prints only startup/fixed errors; create responses necessarily contain the bearer link. | Disable/redact provider/CDN/APM URL logs (path contains bearer code), bodies and secrets. If operations counters are approved, retain only aggregate status/cache/budget counts, with a bounded retention period. |

Rate rejection is 429 with Retry-After 60 seconds (weather daily ceilings may take longer to clear); missing is 404; malformed input/link is 400; oversized is 413; unsupported upload media is 415; unsupported method is 405; expired/removed is 410; service/storage/disabled-weather failure is 503. Unauthorized declared crawlers/cross-site requests return 403. API errors expose a fixed code only. World-page errors explain missing, expired, removed or unavailable states without substituting the example World. A lost create response may leave a valid orphan until expiry; retrying creates another snapshot. No idempotency or hidden deduplication is promised.

## Deployment and rename configuration

The implementation is provider-independent standard Request/Response on the existing Node 22.12+ runtime and dependencies. `createShareHandler` requires an explicit validated `origin`, the built HTML, a `SnapshotStore` and `ShareControls`; absent controls fail closed. Supply the existing `weatherKitProvider(createSigner(privateEnvironment))` as its server-only `provider` only after authorized provisioning and runtime/budget verification. No live key is read or changed by the local transport runner. Do not deploy the loopback or test adapters.

`VITE_PRODUCT_NAME` defaults to `Meridian` and supplies browser branding, title and landing copy; pass the same value as server `productName`. `VITE_MAC_URL` supplies an approved HTTPS acquisition destination; missing/invalid values keep the honest informational dialog. `VITE_WEATHER_MODE` / `VITE_WEATHER_URL` are neutral aliases for the legacy loopback weather build values. Previous `VITE_MERIDIAN_*` names remain compatibility aliases. Snapshot pages always use their same-origin code-bound route, regardless of legacy coordinate endpoint configuration.

The origin is a server deployment value, never inferred from Host/forwarded headers and never stored in a snapshot or code. HTTPS is required except loopback. Route/protocol names, record fields and storage keys contain no product name or domain. Existing branded asset filenames are presentation assets only. Renaming branding/domain does not migrate records or issue different codes. Moving origins requires an authorized routing/redirect decision to preserve old links, prevent referrer leakage and update unfurls; it cannot recall copied old links.

**Compatibility exception:** `.meridianworld` and `com.lancejones.meridian.world` remain the native v1 extension/format identifier. Do not replace those when changing display name. The eventual public extension, UTI, icon, native export/import and old-file compatibility decision belongs to native release coordination.

## Rollback and key rotation

1. Disable creates at ingress/controls if storage or abuse safety is uncertain; retain read access to valid existing records where safe. Full transport failure returns 503, never another World.
2. Disable only the optional weather provider/route for a WeatherKit incident. Loaded pages continue with unavailable/stale weather; snapshot reads and downloads remain operational.
3. Roll back viewer assets and service together if their seam changes; retain `/s/` and v1 decoding for existing records. Never fall back to the coordinate-only public handler or fragment creation as an automatic recovery path.
4. Restore storage only with expiry/revocation metadata and approved deletion semantics. A stale backup must not resurrect revoked links. Purge controlled caches if necessary; external copies cannot be recalled.
5. WeatherKit key rotation stays entirely server-side: authorized owner provisions replacement privately, verifies signed canary, rolls workers and revokes old material under the approved overlap policy. Existing signer tokens last at most five minutes. No browser rebuild, document change or new code is required.
6. Bearer codes have no signing/encryption key to rotate. A leaked code needs record revocation; a broad store compromise may require disabling reads and re-sharing. Provider storage-at-rest key rotation is a future storage-provider responsibility and must preserve exact bytes and tombstones.

Before release, complete the remaining 64-place latency, ordinary public unfurl, clean-install, and App Store-destination checks. Reconfirm actual account entitlement and attribution, multi-instance rate behavior, malicious-upload rejection, outages, redacted logs, deletion, billing cutoff, backups, and cold starts. The current hosting choice is Vercel plus Supabase; no user account system is implied.

## Historical fragment evidence

The original raw `#world=` and legacy `?world=` reference seams remain for local/backward compatibility; no new native producer is proposed. They cannot authorize public weather. Native-like five-place bytes measured 1,889 bytes / 2,548 fragment URL characters, representative 64-place bytes 19,535 / 26,076, and the exact file limit 262,144 / 349,555. These explain the approved short-code choice; they do not establish a messaging client URL limit. Previous evidence is in `evidence/transport-sizes.json`.
