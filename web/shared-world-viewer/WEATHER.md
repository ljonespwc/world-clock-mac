# Transport follow-up, September 6, 2026

The new short-link service authorizes weather by resolving the stored snapshot and deriving its coordinates server-side. Public-facing wire path: empty `POST /api/snapshots/<code>/weather`. Browser-supplied coordinate bodies and the old `/api/weather` path are rejected by that service. Page/unfurl/download reads never invoke WeatherKit; declared crawlers receive script-free metadata HTML and are denied weather. The browser reuses its existing normalized response/client and remains fully usable when weather fails.

## M11 launch-capacity correction

Lance selected a 60-minute reuse window for the read-only web viewer. Production source now uses a bounded Supabase weather cache rather than relying on one Vercel process's memory. Cache keys are HMACs of the existing fixed weather-query key; no World name, person label, link code, or IP address enters cached weather. A short atomic lease allows only one Vercel instance to fetch a missed coordinate while peers wait for and reuse its result.

Request abuse and provider cost are separate. A visitor may make at most 30 weather batches per minute, with a 5,000-batch global minute ceiling. The separate global provider ceiling is 5,000 coordinate calls per UTC day and is reserved only after a cache miss wins its lease. Cache hits consume no provider units. Failed provider refreshes retain explicitly stale data for at most two hours and back off for one minute.

The Supabase migration and Vercel source are deployed at `mondoclock.com`. Two current Shared Worlds returned complete weather for every place on an initial production request and on an immediate repeat; the cache table held the expected ten deduplicated place rows. Deterministic tests prove that simultaneous serverless instances share one lease and that cache hits spend no provider budget. The final instrumented production proof sent eight simultaneous cold requests for three unique synthetic coordinates: all eight requests returned HTTP 200 with all 24 readings available, the provider budget increased by exactly three, the distributed cache settled with three populated rows and no open leases, and an immediate warm request increased the provider budget by zero. The disposable snapshot was revoked and its three synthetic cache rows were removed after the proof. This closes the Shared World weather launch-hardening gate.

The transport runner on 4190 reads no WeatherKit credentials and has weather disabled. Deterministic transport browser tests use synthetic provider data, with no Apple calls. The older signed evidence below is from a prior task, not renewed signed verification in this transport task. No live key changed. `TRANSPORT.md` now defines the local retention, cache, abuse, cost, logging, rollback and pre-deployment contract; it supersedes earlier statements below that opaque snapshot authorization is still unimplemented. The old coordinate-only handler and loopback runners remain internal/testing seams and must not be routed as a public proxy. Neutral `VITE_WEATHER_MODE` / `VITE_WEATHER_URL` aliases are available; snapshot pages always use their same-origin code-bound weather route.

---

# Weather capability: local follow-up

The signed canary and five-place local preview now **succeed against Apple WeatherKit REST**. The coordinator supplied the private configuration in the ignored local file. This task did not print/copy its values or create/revoke credentials. No public deployment has been performed.

The first signed call returned HTTP 200 but exposed an integration defect: Apple's current attribution URL is `https://developer.apple.com/weatherkit/data-source-attribution/`, which our earlier validator rejected. That exact official URL is now allowed alongside the older legal-attribution URLs; other hosts, paths and query strings remain rejected. A focused regression test covers it.

Safe evidence: `evidence/weatherkit-canary.json` and `evidence/apple-live-five-places.json`. Vancouver, New York, London, Tokyo and Sydney each returned recent current conditions and 48 hourly entries. Browser verification covered current/forecast selection, Return to Now, exact World download and one weather batch despite scrubbing, with no page errors. Screenshots `apple-live-places.png` and `apple-live-globe-forecast.png` contain real weather and sample place labels.

## Local review

For the real provider, first run `npm run weather:canary`. It calls only the approved Vancouver coordinate and prints a safe JSON whitelist: status, provider HTTP status, observation/fetch/expiry times, current temperature/condition, hourly count and legal URL. Failures expose only a status/reason. It never prints tokens, headers, upstream bodies or developer identifiers. Exit codes are 0 for success, 1 for provider/build failure, and 2 for missing/invalid private configuration.

After the canary succeeds, run `npm run weather:live` (also the new meaning of `npm run weather:review`) and open http://127.0.0.1:4180/?fixture=five. Stop any old fixture server occupying that port first. This runner uses real time and the real WeatherKit provider, without captured or mock fallback. It refuses to start without valid signing configuration. The page banner says local live review; individual rows still honestly show Loading, Current, Forecast, Stale, Unavailable or Out of range. Only the five sample places are approved in this local runner. Captured-weather query fixtures are rejected here.

The live runner binds only 127.0.0.1, checks the exact Host and Origin, restricts coordinates to those five saved places, and allows at most 50 unique-coordinate units per minute locally. These controls enable this bounded private review; they do not establish public transport authorization or production abuse controls. The same cache/provider/normalizer handles the response. Static files come only from the generated public build folder, not the source or secret directory. Browser build subprocesses have every WEATHERKIT_* value stripped from their environment.

For deterministic tests only, run `npm run weather:fixtures`. It retains the old mock server on 4180 and its failure examples. The banner explicitly says “Fixture weather” and “Not live Apple Weather”; weather context is prefixed “Fixture”. It must not be used as evidence of a signed Apple connection.

The other loopback ports show slow weather (4181), failed upstream (4182), malformed endpoint response (4183), and expired weather (4184). Use `?fixture=five` on each. The hourly buttons expose Forecast; selecting the past or moving beyond the 48-hour response exposes Out of range. Captured first-pass fixtures remain accessible through the ordinary development server. The review adapter is under `tests/`, accepts only the five fixture coordinates and must never be deployed.

Ordinary `npm run dev` and `npm run build` default to weather disabled. Public browser configuration, set at build time:

| Variable | Meaning |
| --- | --- |
| VITE_WEATHER_MODE | `live` enables the endpoint client; absent or `disabled` disables it. Mock mode requires the explicit weather:fixtures command. |
| VITE_WEATHER_URL | One complete endpoint URL ending in `/api/weather`, preferably the relative same-origin `/api/weather`. HTTPS is required except when both viewer and endpoint are loopback. No userinfo, query or fragment. |

No private environment variable uses the VITE prefix. No endpoint is configured by default. Do not put credentials into these two public values.

## Server entry point and private configuration

`server/index.ts` exports `weatherService(env, controls, cache)`, returning a standard `(Request) => Promise<Response>` handler. Instantiate it once per worker. It uses Node's built-in crypto and fetch; it has no additional dependency. Target an approved Node 22.12+ serverless or server runtime, not an unverified edge runtime. Deployment adapters and infrastructure have intentionally not been selected.

For deployment, supply these four values through the platform's private secret manager. For this local runner/canary, use the process environment or the ignored `.env.weatherkit.local` file in this directory. The file must be regular, at most 16 KiB, and mode 0600 (no group/other access). Node's dotenv parser supports a quoted multiline PEM. The loader reads only these four names; process values take precedence. Do not paste values into a task message.

| Private variable | Required value |
| --- | --- |
| WEATHERKIT_PRIVATE_KEY | Complete multiline PKCS#8 PEM P-256 private key, with actual newlines. |
| WEATHERKIT_TEAM_ID | Apple developer Team ID. |
| WEATHERKIT_KEY_ID | Enabled WeatherKit key ID. |
| WEATHERKIT_SERVICE_ID | Registered WeatherKit Service ID. |

Do not put values in checked-in defaults, browser build variables, screenshots, fixtures, shared payloads or logs. The local .gitignore excludes all .env files. Missing or invalid configuration returns a generic 503. The server generates ES256 tokens with five-minute expiration, reuses them only until 30 seconds before expiry, and transmits them solely in Authorization to the fixed Apple endpoint. It does not expose a token-generation route. Unit tests generate an ephemeral key in memory and verify the signature, claims and rotation; those keys/tokens are never persisted.

The current official Apple authentication audit confirms alg=ES256, header kid and id=TEAM_ID.SERVICE_ID, and exactly iss/iat/exp/sub claims with a five-minute lifetime. The local signature uses P-256/SHA-256 and JOSE's 64-byte signature form. A backward-clock cache bug was corrected: a token is reused only when its issued-at time is not in the future. Tests now assert the full header and claims as well as that rollback case. The Apple account must have a registered Services ID and a WeatherKit-enabled authentication key; code validation cannot prove that account state.

Current signed evidence is `evidence/weatherkit-canary.json`; the five-place check is in `evidence/apple-live-five-places.json`. Only whitelisted condition metadata and ordinary viewer screenshots were recorded. The local credential gate is satisfied; earlier fixture screenshots remain explicitly synthetic evidence. Public deployment/transport controls are still a separate gate.

Observed live current-condition expiry is approximately five minutes after fetch, while hourly expiry is approximately one hour. The web viewer now deliberately reuses a response for 60 minutes, so current conditions may explicitly become Stale before the next refresh. Do not describe those cached conditions as continuously fresh.

The handler fails closed without `WeatherControls`. Implement:

- `authorize(request, coordinates)`: verify a transport-bound authorization for exactly these coordinates. Origin or successful browser validation is insufficient.
- `allow(request, cost)`: atomically enforce the approved per-origin/client, global concurrency and provider-budget limits. Cost is the number of unique coordinates, not one batch. Denial returns 429; authorization denial returns 403.
- `WeatherCache.get/set`: use an approved bounded shared response cache with TTL/retention enforcement and coordinated single-flight behavior across instances. The included 256-key in-memory cache and four-call concurrency cap prove only single-process behavior.

Do not substitute unconditional `true` controls outside the loopback fixture adapter. The current raw fragment has no signed authorization capability; public enablement is blocked on the transport decision described in TRANSPORT.md. There is no existing production proof mechanism to activate by setting an environment flag.

## Wire boundary and provider behavior

POST /api/weather accepts only `{version:1, coordinates:[{latitude,longitude}, ...]}`. No World name, place label, UUID, timezone, browser locale, user identity or device location is sent. Entries come from the already validated World in memory. A maximum of 64 entries is enforced before deduplication; finite latitude ±90 and longitude ±180 are required. Identical numerical coordinates share an upstream call. Coordinates are not rounded or expanded.

Request JSON is limited to 8 KiB, each upstream body to 256 KiB, and the normalized batch response to 768 KiB. Streaming reads enforce actual sizes as well as declared lengths. Unknown request and normalized-response fields are rejected. Bodies use fatal UTF-8 decoding. Provider responses may contain unused Apple fields, which are discarded during normalization.

Only the currentWeather and forecastHourly datasets are requested, in fixed English with metric units, with an hourly window from the current hour through 48 hours. WeatherKit selects datasets, not individual fields; only time, temperature and condition code are retained from each reading. Provider current observation time, readTime, reportedTime, expireTime, attributionURL and Mondo fetchedAt are preserved separately. Each location returns normalized data or null. Hourly arrays are bounded to 49 ordered entries. Invalid data, units, dates, unsafe attribution links and provider unavailability produce unavailable weather. No arbitrary upstream URL, dataset, country, time range or language parameter is accepted from the browser.

The browser renders current conditions at Now, and selects an existing hourly interval for future exploration. It never presents hourly predictions as historical observations and never extends the final hour. Provider-expired data, data fetched at least 60 minutes ago, or data retained after a failed refresh is explicitly Stale. Observation/valid timestamps remain visible. Failure does not change the selected instant, clock, daylight, globe, acquisition or original snapshot bytes.

## Cache, request budget and operational requirements

The cache key is version + fixed language/dataset/window + exact coordinates and is HMACed before entering Supabase. No World identity or labels enter it. The cache does not include a changing clock value, so reloads and different Shared Worlds can reuse the same place response. Successful responses are reused for 60 minutes even if Apple's own expiration is earlier: the provider expiration remains authoritative for the displayed **Stale** label. This is a deliberate conservative-call-budget policy, not a claim that current conditions stay fresh for 60 minutes.

Failed refreshes back off for one minute server-side, retaining old data for at most two hours; retained data is never silently labelled live. Concurrent identical requests coalesce within one process, and the production Supabase lease coordinates cache misses across Vercel instances. A batch has at most 64 unique upstream operations, four active at a time and an eight-second timeout for each signed provider request. Worst-case cold batches can approach 128 seconds. The browser deadline is 140 seconds. Use a runtime/request budget supporting this bound (at least 150 seconds with overhead), or approve a smaller supported batch/deadline strategy.

The browser has one in-flight batch, refreshes no more than once per 60 minutes while visible, and does not refetch on selection or scrubbing. Hidden pages suspend scheduling. It uses no cookies, referrer, credentials, persistent browser cache or storage for weather. The endpoint returns no-store; provider-cache reuse occurs inside the service.

Before public deployment, require:

- An ingress byte limit and wall-clock/body-read deadline, exact Origin policy/CORS where applicable, and rejection of unsupported methods/routes before expensive work. CORS is not authentication.
- Transport-bound coordinate authorization, global weighted limits and quota reservation, burst/concurrency controls, distributed single-flight/cache bounds, and a hard spending/quota cutoff. Prevent many authorized links or coordinate variations from exhausting a budget.
- A provider-account quota review shared with the native app. Apple currently documents 500,000 monthly calls included with membership; actual account entitlement, usage and paid tiers are unverified. Each uncached unique location consumes a request. Do not assume a batch counts as one provider call.
- Aggregate operational counters for success, status classes, cache hit/miss, duration and quota only if approved. Redact request bodies, coordinate-bearing Apple URLs, Authorization and all signing environment values from platform access/error traces. No recipient analytics or identity retention.
- Real cold-start, timeout, burst, cache eviction, cross-instance stampede, unavailable-provider and billing-cutoff tests. The local tests do not prove these controls.

## Attribution, privacy and rollback

The footer displays Apple's supplied white Weather mark once, with validated provider legal data-sources links. The PNG is bundled locally, unmodified, so rendering it makes no third-party image request. Its URL and checksum are in ASSETS.md. Full Apple attribution and trademark acceptance must be checked against the actual signed response and final endpoint before release.

The weather endpoint receives shared-place coordinates and routine connection information. Apple receives coordinates from Mondo's server; it does not receive World names or labels from this operation. The snapshot fragment still has its existing clipboard/history/link-recipient exposure. The service's cache contains coordinate-keyed weather temporarily. The native owner must add the approved pre-link privacy disclosure; that native change is outside this task.

For key rotation, provision the replacement privately, deploy it server-side, verify a signed canary without logging its token, then revoke the old key according to the owner's overlap policy. Rolling workers can retain a token for up to five minutes. No browser rebuild or shared-document change should be needed for private key rotation.

Rollback by disabling routing/controls at the endpoint (fail closed), and optionally rebuild with weather mode disabled. The browser will show unavailable/stale weather while clock and download continue. Purge the provider cache if required; no World data migration exists. Revoke compromised keys through the authorized owner. A viewer already holding weather in memory cannot be remotely erased.

## Evidence and next acceptance

Focused tests cover bounds, deduplication, normalized metadata, cache/retry/retention, failure-closed controls, signature/expiration, browser bundle secret canaries and the complete browser state path. The three-engine browser suite includes the deterministic HTTP server, real client requests, current/hourly selection, explicit loading, failure, malformed and stale states, attribution, accessibility, exact downloads and no request per scrub. See HANDOFF.md and evidence/.

Still required: approved public transport authorization, production multi-instance/cache/quota/privacy controls, deployed browser/VoiceOver checks, and the native privacy/share/import/acquisition loop. Private credentials, signed success and actual attribution compatibility have now been verified locally; provider rejection cases remain covered by deterministic tests. No deployment or milestone acceptance is implied.

Primary references checked September 4, 2026: [Apple WeatherKit overview, quotas and attribution](https://developer.apple.com/weatherkit/), [REST authentication](https://developer.apple.com/documentation/weatherkitrestapi/request-authentication-for-weatherkit-rest-api), [weather endpoint](https://developer.apple.com/documentation/weatherkitrestapi/get-api-v1-weather-_language_-_latitude_-_longitude_), [metadata](https://developer.apple.com/documentation/weatherkitrestapi/metadata).
