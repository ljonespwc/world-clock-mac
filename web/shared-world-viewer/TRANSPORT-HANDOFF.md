# M10.6 transport integration handoff

The transport implements exact immutable snapshot storage, random bearer links, World-specific unfurls, code-based browser/native retrieval and server-derived weather authorization. The primary integration task deployed it to the temporary Vercel origin with a minimal private Supabase store and wired the native Share World flow. M10.6 is accepted. The active M11 revision removes the public download route and adds direct shared-link import; this document otherwise preserves the original transport handoff evidence.

## Local review

From this directory, with Node 22.12+:

```sh
npm ci
npm run transport:review
```

This builds production assets and starts **127.0.0.1:4190**, with a persistent private ignored `.local-snapshots/` store and weather disabled. It leaves the existing live-weather review on port 4180 alone. In another terminal:

```sh
curl --fail --silent -H 'Content-Type: application/json' \
  --data-binary @fixtures/five.meridianworld \
  http://127.0.0.1:4190/api/snapshots
```

Open the returned `url`. The task's review example is <http://127.0.0.1:4190/s/mllBG5wVKKFuddMf5ZWCE3ualqiMIT9d>; it contains only the native-like sample fixture. It remains valid across orderly restarts of this local store, until expiry/removal. The root URL continues to show the existing example landing page. Try `/s/bad` for malformed input and `/s/ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ` for a missing code. The private JSON endpoint is `/api/snapshots/<code>`; `/download` is intentionally unavailable.

Offline local removal: stop the 4190 server, run `npx tsx scripts/revoke-local.ts`, paste one code on standard input, press Return then Control-D, and restart `npm run transport:review`. The script does not print the code. Do not run it against a store held open by another process. The local adapter supports one process only. Removing the code erases local record bytes and returns Removed on subsequent reads; it cannot erase downloaded copies or external previews.

For a rename review, set `VITE_PRODUCT_NAME='Your Product' VITE_MAC_URL='https://approved.example/app' npm run transport:review`; use only an approved real destination for release. Both are presentation settings; the native v1 extension and format remain unchanged.

## Verification

Commands:

```sh
npm test
npm run build
npm run format:check
PLAYWRIGHT_BROWSERS_PATH=.browser-cache/playwright npx playwright install firefox webkit
npm run test:browser
```

The browser suite needs installed Chrome. It starts isolated servers on 4177, 4185, 4191–4193 and 4200–4204, and fails if one is occupied. The fixture-only predictable codes in `tests/transport-server.ts` are never production codes. Existing local Firefox/WebKit binaries were reused from the previous viewer worktree for this run; no browser or native toolchain was installed.

Results and focused follow-up evidence are recorded in `evidence/transport-unit-tests.txt`, `transport-build.txt`, `transport-browser-tests.txt`, `transport-browser-focused.txt` and `transport-format.txt`. Browser screenshots use `transport-<engine>-*` names. Existing unrelated screenshot baselines are preserved. Tests cover validation failures, exact 256 KiB and 64-entry boundaries, restart, immutability, copy ownership, collisions, expiry/removal, escaping, crawlers, coordinate derivation/deduplication, late-revocation handling, provider failure, budgets/deadlines, safe browser errors, responsive viewer behavior and rename compatibility.

The full initial browser pass was **123/123** on installed Chrome plus Firefox and WebKit test engines. The final focused pass passed **24/24**, including rename/acquisition coverage. All **60/60** unit/integration tests, TypeScript, production build, formatting and `git diff --check` passed. Final browser JS is 202.60 kB (63.32 kB gzip); CSS is 20.56 kB (5.68 kB gzip). Actual in-app-browser review confirmed the random local link, five Places, no-weather state, shared time travel, Globe and Return to Now. This is not Safari.app/Firefox.app/Edge GUI coverage or native acceptance. Edge was not installed; actual public crawler behavior, VoiceOver and signed native import remain hands-on release checks.

## Native and authority handoff

1. Keep native `WorldDocumentCodec.encode` bytes unchanged. After the exact privacy preview, POST those bytes to `/api/snapshots` and put only the returned HTTPS URL into the standard share sheet. Validate response version, expected HTTPS origin, `/s/` route and 32-character code before presenting it. Do not automatically upload on local edits. Sharing again creates another snapshot.
2. Preview the actual World name, every personal/place label, city and coordinate. Disclose host/bearer access, Apple Weather coordinate requests when a recipient opens the viewer, provisional 30-day expiry, operator-only removal and irrevocable downloaded/external copies. Public policy needs explicit product approval first.
3. Exercise real native upload → browser → direct app/paste handoff → native preview → independent collision-safe import on Hooli, including non-first Home, reordered arrays, 64 entries, supported preferences and long Unicode. The local fixtures are native-like, not a fresh signed-app snapshot. Foundation versus Node/browser IANA alias lists and stricter web JSON/name rejection need parity review; do not silently repair rejected Worlds.
4. No public World extension, UTI, document icon, or legacy-file compatibility is required for version 1. The internal snapshot format and transport/storage remain rename-neutral until a deliberate schema change.
5. Update stale authority wording when authorized: product brief/execution-contract weather paragraphs still describe cache-only stateless service, and some runbook/checklist paragraphs still say M10.6 paused. The later approved opaque-snapshot section and current task define this implementation; this task did not alter authority files or mark checkboxes.
6. Confirm the actual Mac App Store destination and complete clean-install acquisition/import checks. Local missing-destination behavior remains an honest dialog.

## Deployment decisions and hands-on checks

`TRANSPORT.md` is the concrete local protocol and operational contract. Before public release, approve retention/removal promises; select runtime, domain and storage; implement atomic distributed rate/capacity/quota controls and hard monetary/egress ceilings; verify deletion/backups/redacted provider logs; provision private WeatherKit only through the owner; exercise rotation/rollback and the full 64-place deadline. The local durable adapter and rate counters are not production multi-instance guarantees. No public service is runnable just by renaming its host.

Hands-on review: create a new link, change the sender World and share again, confirm old/new pages differ, open or paste a real link into Meridian, complete recipient selection, explore Places and Globe with keyboard, test Return to Now, view the dense 390px case, inspect missing/expired/removed/unavailable messages, and verify the ordinary Slack/Messages/email unfurl. Public unfurl images, real provider latency/billing, native share sheet, VoiceOver, signed import and product acceptance remain outside this local proof.

Changed-file manifest: `transport-changed-files.txt`. Protocol/storage live in `shared/transport.ts`, `server/snapshot-store.ts`, `server/share-handler.ts`; loopback operations in `server/local-transport.ts`, `server/local-limits.ts`, `scripts/revoke-local.ts`; browser seam in `src/shared-snapshot.ts`, `src/main.ts`, `src/live-weather.ts`; presentation configuration in `shared/presentation.ts`, `src/config.ts`, `vite.config.ts`. Remaining changes are focused tests, documentation, scripts, ignore rules and evidence.
