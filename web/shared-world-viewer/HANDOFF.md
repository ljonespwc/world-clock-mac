Current transport follow-up: [TRANSPORT-HANDOFF.md](TRANSPORT-HANDOFF.md) records the September 6 immutable short-link implementation, tests and remaining gates. The earlier viewer handoff below is preserved as historical evidence; statements that hosted transport has not been implemented are superseded by that follow-up. No deployment or acceptance is implied.

# Local acceptance handoff

**Globe interaction refinement, September 5:** selecting a globe marker or a
saved-place button now rotates to its exact center over 480 ms using the native
smoothstep easing and shortest longitude route. Further selections retarget from
the current orientation; dragging/arrow keys interrupt, and reduced motion skips
the animation. Rendering becomes idle afterward. Facing markers always display
their labels in dark translucent pills; the previous hover-only label rule and
marker collision suppression are removed. Far-side markers remain hidden.
Validated with 51 unit tests, production build, and 24 focused browser checks
across Chrome, Firefox and WebKit, including geographic alignment and renderer
failure handling. The real 4180 runner was rebuilt and reloaded in the in-app
browser; Tokyo picker and London marker selection were visually checked with no
console warnings/errors. Evidence: `evidence/globe-focus-browser-tests.txt`,
`globe-focus-unit-tests.txt`, `globe-focus-tokyo-iab.png`, and
`globe-focus-london-iab.png`. This work is included in the M10.6 branch
checkpoint; milestone acceptance and deployment remain separate.

**Latest local refinement, September 6:** the accepted light page framing now
includes a public example World, four benefit-led chapters, three selected
transparent editorial objects, and one four-phase Living Clock panorama with
HTML/CSS place readings. All explanatory copy uses explicit centered measures
with natural wrapping: headings remain centered and prose is left-aligned inside
those columns. See [LANDING-HANDOFF.md](LANDING-HANDOFF.md) for routing,
provenance, current verification, and the remaining service/deployment boundary.
Review the homepage at http://127.0.0.1:4180/. Earlier build IDs and status below
are historical.

**Latest local change, September 5:** the approved satin-enamel globe is integrated and verified in the actual in-app browser on the real 4180 WeatherKit runner. See [ENAMEL-HANDOFF.md](ENAMEL-HANDOFF.md) for the current served build, four-map provenance, desktop/narrow evidence, 51 unit / 81 browser checks, performance comparison and scoped file report. Earlier weather/glyph build IDs below are historical evidence.

The M10.6 real-provider access pass now succeeds against Apple WeatherKit, uncommitted and unaccepted. The signed canary and five distinct locations are verified. Broader page-content/layout feedback has not been incorporated. Starting HEAD was verified as `c3d33da12ad7de563aee61e90f33ea138e8ad7cd`. All deliverable changes are confined to `web/shared-world-viewer/`. No native files, authority documents, documentation site, Hooli checkout or Apple credential/account state were changed by this task. There was no commit, push or deployment.

After the coordinator supplies the four private WEATHERKIT values through process environment or the ignored `.env.weatherkit.local` (mode 0600) in this directory, run `npm run weather:canary`, then `npm run weather:live`. The stable local URL is `http://127.0.0.1:4180/?fixture=five`. The runner uses real time, has no fixture fallback, and is restricted to the five approved coordinates. `weather:review` now aliases this live runner; the old mock server is explicitly `weather:fixtures`. The mock server was stopped before this gate. See [WEATHER.md](WEATHER.md) for exact provisioning and verification instructions and [changed-files.txt](changed-files.txt) for all deliverables.

The Apple authentication audit confirmed the required header/claims/ES256/Bearer structure. A backward-clock token-cache edge case was fixed and covered with exact-header/claims tests. The local runner strips signing values from build subprocesses, limits Host/Origin/coordinates/request sizes, serves only built public assets and emits generic startup errors. After the coordinator supplied private configuration, Apple returned HTTP 200. An overly narrow attribution-URL allowlist was corrected to accept Apple's exact current official data-sources URL.

The real preview is running at [127.0.0.1:4180](http://127.0.0.1:4180/?fixture=five). [Signed canary](evidence/weatherkit-canary.json) and [five-place evidence](evidence/apple-live-five-places.json) prove recent current conditions and 48 hourly entries for each of Vancouver, New York, London, Tokyo and Sydney. [Real Places](evidence/apple-live-places.png) and [real Globe forecast](evidence/apple-live-globe-forecast.png) are distinct from earlier mock screenshots. Current/forecast selection, Return to Now and exact download passed with one browser weather request and no page errors.

Apple's current responses expire in approximately five minutes. The existing 25-minute refresh policy is unchanged; it will explicitly show Stale until refresh. Shortening that policy to the earlier provider expiry remains an owner decision. Public deployment and transport authorization remain separate from this verified local connection.

## Weather glyph correction — September 5, 2026

The reported missing glyphs were reproduced in the actual 4180 DOM: zero `.weather-glyph` elements, text-only `.row-weather` markup, and the old `index-fni2nyc2.js` / `index-D-VpSQ0z.css` assets. The live runner serves `.browser-cache/live-dist`, built once at startup, and had not been restarted after the source wiring. Source styling was also unfinished: no `.weather-glyph` or `wx-*` rules existed. Module presence was insufficient evidence of a working preview.

The correction completes the original inline-SVG semantic styles, retains the selected current/hourly condition and existing solar calculation, and rebuilds/restarts the same real WeatherKit runner. All 34 native/REST codes have local geometry and an unknown code uses a neutral outline. Glyphs are decorative, nonfocusable and motionless. The accepted daylight lanes retain exactly one existing sun/moon marker; no endpoint glyphs were added. Service, cache, credentials and native files were not changed.

The corrected live server serves `index-BQvDBYej.js` and `index-B8Cv_BDN.css`. At 2026-09-05 07:34 UTC, [live DOM evidence](evidence/apple-live-glyphs.json) verified five painted 22px row glyphs, per-place solar phases, the 26px Globe glyph, current/hourly selection and Return to Now, with one browser weather request and zero page errors. Visually inspected [live Places](evidence/apple-live-glyph-places.png), [live Globe](evidence/apple-live-glyph-globe.png), and [narrow live Places](evidence/apple-live-glyph-narrow.png). The [34-code day/night catalogue](evidence/weather-glyph-catalog-chrome.png) is explicitly deterministic test evidence, including clear, cloud, rain and neutral fallback. Reproduce the live check with `npx tsx scripts/verify-live-glyphs.ts` after `npm run weather:live`; reload any tab holding the preceding bundle.

Validation: 50 unit tests passed; focused Chrome glyph checks 2/2; complete browser suite 66/66 across Chrome, Firefox and WebKit; production build, TypeScript and formatting passed. See [browser log](evidence/glyph-browser-tests.txt), [browser report](evidence/browser-results.json), [format check](evidence/glyph-format.txt), and [verification record](evidence/glyph-verification.md). The live server is left on port 4180. No commit, push or deployment occurred.

## Delivered behavior

Immutable native-v1 snapshots support Places and an interactive day/night Globe. Selection, camera and one shared selected instant remain presentation state. All clocks, daylight lanes, almanac values and Earth lighting follow that instant. Return to Now restores live time. Download preserves every original document byte. Invalid, missing and oversized input have bounded, readable failure states. Acquisition has one configurable HTTPS destination and an honest unconfigured state.

The visual adaptation uses the native palette, Rajdhani clock, tight period spacing, Earth hero and quiet row dividers. Desktop ledger scrolling keeps the hero and ruler visible; narrow layouts reflow. The Globe uses an orthographic sphere instead of native perspective Metal rendering. Saved identities stay reachable when globe labels overlap. Weather stays outside version 1. The browser client and server-side WeatherKit REST handler now support current/hourly responses, 25-minute caching, bounded requests, deduplication, metadata, legal attribution and honest failure states. Default builds disable weather. The separate local live runner has now been verified against Apple.

## Verification on September 4, 2026

| Check | Result / evidence |
| --- | --- |
| Clean npm install | Passed; `evidence/clean-install.txt` |
| Unit suite | Earlier access pass: 46 passed; current glyph pass: 50 passed; `evidence/glyph-verification.md` |
| TypeScript and production build | Passed; `evidence/build.txt` |
| Browser suite after glyph correction | 66 passed, 22 each in installed Chrome and Playwright Firefox/WebKit; `evidence/browser-results.json` |
| Package audit | Zero vulnerabilities; `evidence/npm-audit.json` |
| Source formatting | Prettier check passed |
| Development smoke check | agent-browser rendered the current dev server without page errors |

Browser checks cover document limits and malformed cases, a complete 256 KiB fragment, inert hostile names, exact download bytes, synchronized time and selection, keyboard/ruler/globe controls, expansion beyond three days, dense and narrow layouts, reduced motion and increased contrast, acquisition dialog dismissal, no storage/external requests, settled rendering, offline/texture failure and absence of review fixtures in production. Axe checks passed on Places and Globe. Automated accessibility success does not replace spoken screen-reader review; the separate review capture records incomplete automated contrast/ARIA judgments for human inspection.

Installed Chrome was 152.0.7977.76. The automated Firefox engine was 153 and WebKit 26.5. Separate GUI checks in installed Safari 26.6.2 and Firefox 154.0.1 exercised the preceding mock-weather path, Globe, current-to-forecast selection and Return to Now. First-pass captures are also retained. Safari remote automation was unavailable and its permission was not changed. Edge was not installed. Physical keyboard, spoken VoiceOver, native import and real acquisition were not verified.

The preceding mock-weather 12-second Chrome samples measured 0.240% renderer task CPU proxy with weather disabled and 0.128% with mock weather enabled. Both had one globe draw before and after, zero settled requests, zero external requests and zero console errors. Weather-enabled JS heap was 5,131,960 bytes. These are renderer task-time proxies, not total browser/GPU energy. See `evidence/performance.json` and `evidence/weather-performance.json`.

The current enamel production build is 2,299,512 bytes including assets/licences, with JavaScript 197,494 bytes (61,393 gzip) and CSS 14,381 bytes (4,188 gzip). No package dependency was added for weather, its original SVG glyphs or the enamel material; server crypto/fetch are built into Node. The default disabled build and separate enabled review build both passed browser checks; a private-environment canary test also builds the enabled client and verifies that secrets and signer code do not ship.

Weather tests cover success through an actual deterministic HTTP server, loading, malformed data, upstream failure, stale data, hourly selection and out-of-range behavior. They verify no request per scrub, exact downloads under failure, one legal treatment and desktop/narrow accessibility. Controls fail closed by default. Multi-instance controls and public transport remain deployment gates. Signed Apple behavior and the actual provider timestamps/legal URL are now verified locally.

## Visual evidence

- [Desktop Places](evidence/desktop-places.png), [1280 × 800 Places](evidence/laptop-places.png), [narrow Places](evidence/narrow-places.png).
- [Desktop Globe](evidence/desktop-globe.png), [narrow Globe](evidence/narrow-globe.png).
- [64 places](evidence/dense.png), [long labels](evidence/long-labels.png), [24-hour clocks](evidence/24-hour.png), [date and solar boundaries](evidence/boundaries.png).
- [No weather](evidence/no-weather.png), [captured weather](evidence/captured-weather.png), [stale weather](evidence/stale-weather.png), [invalid input](evidence/invalid.png), [accessibility mode](evidence/accessibility.png).
- [Installed Safari Places](evidence/safari-places.png), [Safari exploration](evidence/safari-globe-exploring.png), [installed Firefox Places](evidence/firefox-current-places.png), [Firefox Globe](evidence/firefox-current-globe.png).

Additional follow-up captures: [current Places](evidence/live-weather-places-chrome.png), [current Globe](evidence/live-weather-globe-chrome.png), [narrow weather](evidence/live-weather-narrow-chrome.png), [hourly forecast](evidence/weather-forecast-chrome.png), [loading](evidence/weather-loading-chrome.png), [upstream unavailable](evidence/weather-4182-chrome.png), [malformed response](evidence/weather-4183-chrome.png), [stale](evidence/weather-4184-chrome.png), [Safari forecast](evidence/safari-weather-forecast.png), and [Firefox forecast](evidence/firefox-weather-forecast.png). Engine-specific variants are included.

Captures are evidence for review, not new accepted native anchors. All follow-up weather values are synthetic.

## Decisions for the primary/native owner

1. Approve the transport contract before adding native Share Link. The local raw `#world=` reference is lossless and needs no server, but the measured high-entropy 64-place URL is 94,120 characters and a valid byte-limit stress URL is 349,555. No public messaging or unfurl behavior is established. [TRANSPORT.md](TRANSPORT.md) compares the options and recommends a narrow immutable host only if short links or World-specific previews are required; no host is implemented.
2. Approve cross-platform validation parity: browser-supported geographic IANA zones versus Foundation's allowlist, and this viewer's stricter unknown-field, duplicate-key and control/bidi policy. Establish shared native/web fixtures before native release. Civil-time disambiguation and solar calculations follow the reviewed native semantics but do not substitute for an end-to-end native export/import check.
3. Complete the live-weather deployment gates in [WEATHER.md](WEATHER.md): real private environment, signed Apple canary, transport-bound coordinate authorization, shared cache/single-flight, weighted abuse/quota controls and supported runtime timeout. The raw fragment cannot prove request provenance. Add the approved native pre-link coordinate disclosure. The native v1 schema remains unchanged.
4. Supply the real acquisition destination using `VITE_MERIDIAN_MAC_URL`; then verify the Mac download/import and acquisition loop. Confirm the accepted hero's upstream provenance before public publication; see [ASSETS.md](ASSETS.md).
5. Apply Lance's separate page-content/layout feedback only in a subsequent authorized correction pass. This pass preserves the existing structure apart from weather status text, a visible narrow-screen weather line and one footer attribution.

Acceptance should include Lance's visual review and actual Safari/Firefox/Chrome/Edge plus VoiceOver on the eventual endpoint, followed by the native sharing/privacy/import loop. This handoff does not mark the milestone accepted or authorize release.
