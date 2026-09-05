# Adopt the satin-enamel globe in native and web

September 5, 2026. **Lance approves the visual direction and requests replacement in both the Mac app and shared web viewer, followed by final testing.** This is authorization for local integration and review, not milestone acceptance, commit/push, public deployment or release.

## Ownership and next action

`World clock project coordination` owns the integration and final review build. It should send the web portion to the existing `Build M10.6 Shared World Viewer` task under the established ownership contract. This globe exploration task hands off its assets and prototype here and will not concurrently change native or web implementation.

- Coordinator task: `01a0542a-34d0-7181-a390-2174956ba3d8`.
- Web task: `01a06e2b-c6d5-7130-9051-d0920b703d91`.
- Web worktree: `/Users/lancejones/.codex/worktrees/8cb5/world-clock-mac`; it owns only `web/shared-world-viewer/**`.
- Native proof worktree on Hooli: `/Users/clockdev/Developer/meridian-globe-lab/native-proof`, branch `codex/globe-enamel-native-proof`, base `0e7ffb007aa42cce7f0fb902cb33a713525b51ed`. Changes are uncommitted. Recheck all worktrees before integration.

Read [the exploration checklist](meridian-globe-exploration.md) and [native proof evidence](design/globe-exploration/native-proof/README.md). Main native source and resources have not been changed by this task. Existing authority-document modifications belong to coordination/M10.6 and were preserved.

## Approved appearance and invariants

Softer satin-enamel sheen, rich authored geographic colour, real terrain relief through normals, and measured warm night lights. Preserve the blue atmosphere around both sides. Mac and web should share the identity; identical shaders or pixel matching are not required.

Use one canonical selected instant in each existing renderer. Lighting, relief highlights and the day/night boundary must respond at runtime; no baked Sun, atmosphere or camera highlight. Keep projection, geographic marker positions, selection, drag/zoom/focus, shared time travel, Return to Now, Reduce Motion and redraw-on-demand behaviour. No Blender, MCP, Python, mesh engine, credential, runtime generation or live raster feed belongs in the shipped app or browser.

## Native integration

The proof's [source patch](design/globe-exploration/native-proof/native-proof.patch) is a reference, **not a patch to apply wholesale**. Integrate only the final renderer/resource changes:

1. Adopt `enamelGlobeFragment` as the sole production globe fragment, with the approved terrain-normal and roughness treatment. Remove the old comparison fragment and `-MeridianOriginalGlobe` switch from the production implementation.
2. Load four maps: colour and emission as sRGB, normal and roughness as linear data, with mipmaps, repeating longitude and clamped latitude. The normal basis is east/north/outward; image V increases southward, but the normal green channel points north.
3. Copy the native maps from `native-proof/WorldClock/Resources/EnamelGlobe/` on Hooli. The four hashes must match [asset-qa.json](design/globe-exploration/native-proof/asset-qa.json). Bundle/resource project wiring is in the proof.
4. Preserve the existing atmosphere formula and canonical SunPosition input. Geometric normals control the day/night boundary; perturbed normals only shade relief.
5. **Do not adopt the changes to `WeatherReviewFixtures.swift` or `WorldClockApp.swift`.** They only create a frozen, in-memory globe review. Do not launch final review with `-MeridianWeatherReview unavailable` or `-MeridianGlobeReviewInstant`.
6. Build and install the normal privately signed review app on Hooli with the existing WeatherKit configuration. Verify actual live WeatherKit readings, normal saved Worlds and real Now progression. Do not invent a new App ID, alter credentials or copy signing material locally.

The currently installed `/Users/clockdev/Applications/Meridian Review.app` is this task's **ad hoc signed Debug fixture build**. Its weather-unavailable message is deliberate, not a diagnosed provider outage. The previous signed review app is backed up at `native-proof/.build/accepted-review/WorldClock.app`. Preserve that rollback until the integrated review build has been verified. Keep old comparison assets in the lab/Git history rather than shipping duplicate textures by default.

## Web integration

The self-contained [web texture package](design/globe-exploration/runtime-web/manifest.json) is ready under `docs/design/globe-exploration/runtime-web/` in the personal control checkout and `/Users/clockdev/Developer/meridian-globe-lab/runtime-package-2026-09-05/web/` on Hooli:

| File | Purpose | Bytes |
| --- | --- | ---: |
| `earth-day.webp` | Authored colour, sRGB | 154,618 |
| `earth-night.webp` | Measured warm emission, sRGB | 90,240 |
| `earth-normal.png` | Linear tangent normal data | 1,407,484 |
| `earth-roughness.png` | Linear grayscale roughness | 202,496 |

All maps are 2048×1024. Total: 1,854,838 bytes (1.77 MiB). Colour/night are the existing approved 2K derivatives. Normal vectors were BOX-downsampled from 4K, seam-averaged, given neutral pole rows, renormalized and stored as lossless 8-bit PNG. Roughness was BOX-downsampled and seam-averaged. Dimensions and PNG edge equality pass; hashes and transformations are in the manifest. Browser appearance/performance are not yet verified.

The web task should:

1. Copy the four maps and relevant provenance into its owned directory, preserving a reproducible build without dependencies on this docs folder or Hooli.
2. Adapt the current two-texture WebGL shader to the enamel material. Load normal/roughness as data without sRGB conversion; handle colour decoding and output encoding consistently with WebGL's actual pipeline. Do not directly paste Metal's colour handling into the current browser shader, which presently works on sampled display-space values.
3. Retain its Sun input, geographic UVs, atmosphere, selection/marker projection and event-driven render scheduling. Use the same east/north normal convention; test seam wrapping and poles after browser decoding and mipmapping.
4. Serve the maps as ordinary local/static assets from the viewer's own origin. No remote image fetch, Blender/MCP dependency, dynamic user-supplied texture URL, credential or new backend is needed for this globe.
5. Retain loading/error/no-WebGL behaviour, texture cleanup/context-loss handling and the functioning live-weather provider. The globe change does not alter snapshot transport, sharing privacy, downloads, or WeatherKit access.
6. Inspect the actual local viewer in the **in-app browser**, including desktop/narrow layouts and real weather. Restart its real preview runner if it serves a cached build. Report exact tested URL, build, browser errors, asset payload and performance.

A simpler web sheen is acceptable. Start with all four prepared maps to preserve the endorsed relief; reduce detail only if measurement identifies a real web cost, and report the visible tradeoff.

## Provenance

Daytime colour is Meridian-authored and constrained by real geography, elevation and historical climate, not a photographic Earth skin. See [v2 source/rights record](design/globe-exploration/blender-proof-v2/README.md): Natural Earth geography/glaciers, GMT SRTM15+ terrain and Beck climate classifications. Carry the source credits/licences forward into the final asset provenance.

Night emission uses NASA Black Marble **2016** measured nighttime illumination with a uniform warm tint; it is historical lighting, not current population counts or a live feed. See [v3 source/rights record](design/globe-exploration/blender-proof-v3/README.md). Do not describe the entire asset package as AI-generated or free of satellite-derived input. Image generation established the visual concept; deterministic geographic maps implement it.

## Verification and final handoff to Lance

Prototype evidence: 177 tests pass; universal warnings-as-errors Release build passes; offscreen GPU renders, texture formats/hashes, date-line/polar views and exterior-atmosphere comparison pass. The new maps add about 54 MiB of Metal texture allocation over the old pair. Offscreen 1200×1200 single-sample GPU time was below 0.5 ms on M4; that is not a browser or displayed-frame-rate benchmark.

Native visual inspection confirmed the enamel, relief, Vancouver alignment, blue atmosphere, scroll zoom and Places/Globe menu navigation. Some Screen Sharing clicks/drags/shortcuts were inconsistent; their cause was not established. Do not claim full rotation, city focus, time scrubbing or Reduce Motion interaction acceptance from that session.

- [ ] Native clean focused/full tests and universal Release build after integration; installed source/resource/signature verification.
- [ ] Native real saved Worlds, real Now progression, live WeatherKit current/forecast and honest unavailable/out-of-range states.
- [ ] Web clean tests/build, real in-app-browser result, current local weather flow, no leaked credentials or missing texture requests.
- [ ] On both: full rotation, zoom, coastal city-marker alignment, city focus, date-line seam and poles, moving terminator, night emission, time scrubbing, Return to Now, keyboard and reduced motion.
- [ ] Visible/hidden idle behaviour, manipulation smoothness, memory/load cost and web payload/context-loss checks, with limits of evidence stated.
- [ ] Leave one clearly identified native review app and one working local web URL, with a short final-test checklist for Lance.
- [ ] Update canonical provenance/decisions/checklist without marking M10.6 or the complete runtime result accepted prematurely. Await Lance's final test acceptance; no automatic commit, push or deployment.

## Integration result — native checkpoint

The approved four-map renderer is integrated in the normal native source. `enamelGlobeFragment` is the sole production fragment; colour and emission load as sRGB, normal and roughness as linear data, and the older day/night JPG pair plus comparison switch are absent from the Release bundle. The former installed proof is preserved as rollback evidence outside the shipping resources.

Hooli verification as `clockdev` passed 15 focused Globe integration tests, all 177 tests, and a clean warnings-as-errors universal Release build for `x86_64 arm64`. The privately signed installed review app passed strict signature validation and contains the WeatherKit entitlement and embedded provisioning profile without copying private material into the personal checkout.

The signed app was reviewed with normal saved Worlds and real time: live WeatherKit current conditions appeared, time advanced, globe drag and marker focus remained aligned, a future shared instant moved the terminator and night emission while reporting weather honestly out of range, and Return to Now restored the current presentation. Settled visible samples were 0.0–0.3% CPU, about 281 MB RSS after the four 4K textures loaded, six sleeping threads, and zero sockets. With the main window closed, five samples were 0.0% CPU and RSS returned to about 69 MB.

## Integration result — web checkpoint

The shared viewer now carries optimized 2K derivatives of the same four maps and uses renderer-specific linear-light relief, roughness, restrained dielectric sheen, warm historical emission, the canonical browser Sun input, and the existing atmosphere. A longitude-wrap mip-gradient correction removed a visible date-line stripe. Failure and context-loss cleanup remain idempotent, and the older-WebGL fallback retains all four maps with linear filtering.

Verification passed 51 unit tests, 15 focused renderer checks, and the complete 81-test browser suite—27 each in Chrome, Firefox, and WebKit—plus typecheck, production build, formatting, and `git diff --check`. GPU/readback checks confirmed normal and roughness influence, seam and pole values, night emission, canonical Sun uniforms, and zero GL errors. The actual in-app browser was inspected at desktop and 390-point narrow sizes with real Apple Weather, all five glyphs, current/hourly selection, direct Pacific/date-line drag, zoom, refocus, time travel, and Return to Now; no browser warning or error logs were present.

The four maps total 1,854,838 bytes and the complete static build is 2,299,512 bytes. A local ready sample measured 203 ms versus 156 ms for the prior globe; the 90-frame median/p95 interval was 16/17 ms versus 16/18 ms. Twelve-second visible and separate Places-hidden samples produced zero additional draws or requests. Actual GPU memory was unavailable; a conservative uncompressed four-map mip estimate is 42.7 MiB versus 16 MiB for the previous pair.

Native and web integration are complete locally. Lance's final visual acceptance remains open. Nothing was committed, pushed, deployed, accepted for M10.6, or advanced into M11.
