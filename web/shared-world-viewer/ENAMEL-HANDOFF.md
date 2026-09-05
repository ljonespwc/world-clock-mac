# Satin-enamel web globe integration

September 5, 2026. Local integration complete for review; M10.6 acceptance, commit, push and deployment remain separate. All changes are under `web/shared-world-viewer/**`.

## Running result

Real live-weather preview: http://127.0.0.1:4180/?fixture=five. Started with `npm run weather:live`, process 36402, tool session 36556. This runner builds once at startup; reload existing tabs after a rebuild. The final in-app browser served `index-MTlE08d9.js` and `index-B8Cv_BDN.css`. The disabled production build is `index-DqCRyk65.js` with the same stylesheet. No service, cache interval, signing configuration or credential was changed.

The **actual Codex in-app browser** was inspected at its default 1280×720 viewport and at 390×844. [Recorded DOM/build/weather state](evidence/enamel-iab-review.json), [desktop night/forecast](evidence/enamel-iab-desktop-night-forecast.png), [desktop Places](evidence/enamel-iab-desktop-places.png), [narrow Globe](evidence/enamel-iab-narrow-globe.png), [narrow Places](evidence/enamel-iab-narrow-places.png), and [drag across the Pacific/date line](evidence/enamel-iab-drag.png). The override was reset and the live Globe tab was left open. All five real weather readings and glyphs were present; London switched to a valid hourly forecast, and Return to Now restored current conditions. The clock progressed normally. No warning/error console entries were recorded.

## Implementation and preserved behavior

The four approved 2048×1024 maps are bundled locally with exact matching hashes. [Manifest and provenance](assets/enamel/README.md) include the source records and shipped credit notice. Colour/night WebPs are copied unchanged; normal/roughness PNGs remain lossless linear data. The old globe pair is replaced rather than shipped as a theme. The accepted Places hero is unchanged.

`src/globe-material.ts` implements linear-light terrain shading, broad dielectric sheen varied by roughness, a restrained smooth coat and warm historical emission. Colour/emission receive explicit sRGB decoding and final surface encoding; data maps do not. The WebGL 1 colour mip filtering approximation is documented in the provenance. East/north/outward normal orientation is preserved, including north-positive green despite south-increasing image V. Geometric normals alone drive the existing day/night blend; normal relief cannot move the terminator. Original geographic UV/projection, canonical Sun, atmosphere, camera controls and marker calculations are retained.

A visible date-line stripe appeared when ordinary mip derivatives crossed the longitude wrap. Wrapped gradients fixed it; the subsequent actual in-app Pacific rotation shows no stripe. Mipmaps repeat longitude and clamp latitude. Without the required standard extensions, the compatibility path still uses all four maps with base-level linear filtering; its minification may be less smooth. No renderer dependency, mesh engine, runtime generator or remote texture fetch was added.

The renderer still draws only on change. Pending frames now recheck visibility/load state. Failure/context loss cancels pending draws and image callbacks, disconnects resize observation and releases textures, quad buffer and program. Non-persisted page exit calls the same idempotent cleanup. Context loss retains the existing honest reload instruction, while clocks, selection and Places remain usable. Weather, downloads, acquisition, lane markers and selected-instant logic are unchanged.

## Validation

- 51 unit tests passed, including exact approved asset hashes and all prior weather/document tests: [unit log](evidence/enamel-unit-tests.txt).
- 15 focused renderer checks passed across Chrome, Firefox and WebKit: [focused log](evidence/enamel-focused.txt).
- Complete final suite: **81 passed**, 27 per engine, with production and live-mode builds: [full log](evidence/enamel-browser-tests.txt), [structured report](evidence/browser-results.json).
- TypeScript, production build and Prettier passed: [build](evidence/enamel-build.txt), [format](evidence/enamel-format.txt).
- Actual GPU checks confirm four uploaded maps, mip/wrap configuration, visible normal/roughness influence, Sun uniforms, night-emission contribution and zero GL errors. Uploaded PNG seam columns and neutral normal pole rows read back exactly. The test uses WebGL readback; a 2D canvas conversion in WebKit altered a few source values and was unsuitable for this data test.
- Marker checks wait for the scheduled draw and place Vancouver, London, Tokyo and Sydney within half a CSS pixel of the focused centre. Full rotation, both poles, moving sunlight/time travel/Return to Now, reduced motion, missing-map cleanup and explicit context loss/reload passed. [North pole](evidence/enamel-north-pole-chrome.png), [south pole](evidence/enamel-south-pole-chrome.png), [rotation](evidence/enamel-rotation-chrome.png).
- Existing browser tests passed for exact downloads, keyboard controls, drag/zoom/refocus, shared time, offline/texture failure, weather current/hourly/failure/out-of-range, request deduplication, accessibility and narrow layouts.
- Actual in-app actions included direct drag, zoom in/out, refocus, London selection, +1 hour, Return to Now and Places/Globe switches. These are local browser results, not native or public-endpoint acceptance.

## Payload and measurements

| Measure | Previous globe | Enamel globe |
| --- | ---: | ---: |
| Globe map bytes | 255,886 | 1,854,838 |
| Globe ready after click, local sample | 156 ms | 203 ms |
| 90-frame manipulation median / p95 RAF interval | 16 / 18 ms | 16 / 17 ms |
| 12-second idle renderer task CPU proxy | 0.174% | 0.145% |
| 12-second idle draws | 1 → 1 | 1 → 1 |
| 12-second idle requests | 0 | 0 |
| Separate 5-second visible / Places-hidden draws | 91 → 91 / 91 → 91 | 91 → 91 / 91 → 91 |

The complete production build is 2,299,512 bytes including notices. JS is 197,494 bytes (61,393 gzip), CSS 14,381 bytes (4,188 gzip). [Exact bundle inventory](evidence/bundle.json). Four actual local map responses total 1,854,838 bytes, with 1.9–2.6 ms request durations in the sampled loopback run. The older baseline's Resource Timing list was unavailable under its fixed clock; its payload above comes from the archived source-file sizes, not that empty timing list.

The runs used installed Chrome 152, 1280×900, a cold browser context, and a fixed displayed instant with the real WeatherKit endpoint. Ready time includes browser automation. RAF intervals indicate scheduling, not isolated GPU duration or proof of smoothness on other devices. CDP task time is a CPU proxy, not whole-browser/GPU energy. The approximately 4.5 MB idle JS heap excludes image and GPU memory. A conservative RGBA8 estimate for four full mip chains is 42.7 MiB, versus 16 MiB for the previous pair without mipmaps; actual driver allocation was not measured. The hidden sample means Globe hidden by Places, not a background-tab or OS sleep test. No detail reduction was indicated by these measurements.

[Before profile](evidence/enamel-baseline-profile.json) · [after profile](evidence/enamel-profile.json) · [before idle](evidence/enamel-baseline-idle.json) · [after idle](evidence/enamel-idle.json). Reproduce with `npx tsx scripts/profile-globe.ts evidence/enamel-profile.json` and the existing `scripts/profile.ts` with `PROFILE_ORIGIN=http://127.0.0.1:4180`.

## Changed files in this integration

- Runtime: `src/globe-material.ts` (new material/map list), `src/globe.ts` (four-map upload, mip gradients, cleanup), `src/main.ts` (source credit and page-exit cleanup only).
- Assets: replacement `public/assets/earth-day.webp`, `earth-night.webp`; new `earth-normal.png`, `earth-roughness.png`, `ENAMEL-SOURCES.txt`; six provenance records under `assets/enamel/`.
- Verification: `tests/enamel.test.ts`, `tests/enamel.browser.ts`, `scripts/profile-globe.ts`, focused/full logs, GPU/visual captures, in-app review record, profile/bundle inventory.
- Handoff: `ASSETS.md`, `HANDOFF.md`, this file and `changed-files.txt`. No dependency/lockfile changes in this integration.

## Final hands-on review

On the live URL, review the sheen/relief at your usual size; focus London and Tokyo, scrub across sunset, and return to Now. Check that the night-light brightness and blue atmosphere feel right, then drag/zoom and inspect the small coastal markers. The coordinator owns native parity, public transport and final acceptance. The supplied GMT provenance includes attribution but no standalone terrain licence text; that distinction is preserved in the package rather than replaced with a blanket rights claim.
