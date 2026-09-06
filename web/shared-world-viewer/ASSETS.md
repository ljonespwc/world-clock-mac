# Asset and dependency record

Recorded September 4, 2026. Assets are served locally; no font CDN, remote image service or map service is used. Output hashes and exact build sizes are in [evidence/bundle.json](evidence/bundle.json). The locked dependency tree is in package-lock.json; [evidence/dependencies.json](evidence/dependencies.json) records the 32 packages installed on this host, rather than every optional platform package in the lockfile.

## Runtime and tooling

The only direct runtime dependency is `@js-temporal/polyfill` 0.5.1 (ISC), with JSBI (Apache-2.0). Complete runtime licence notices ship in `public/assets/THIRD-PARTY-LICENSES.txt`. The globe is custom WebGL, without a globe or mapping dependency.

Development dependencies are Vite 7.3.6, TypeScript 5.9.2, tsx 4.20.5, Node types 22.18.0, Playwright 1.62.1, axe Playwright 4.10.2 and Prettier 3.6.2. Their installed dependency licences include MIT, ISC, Apache-2.0, BSD-3-Clause and MPL-2.0 (axe-core). See the inventory for each package. Browser engines and development tools are not shipped. The final npm audit reports zero vulnerabilities; this is a dated package audit, not a security guarantee.

## Font

Rajdhani Light was copied from the existing native asset, converted to WOFF2 with fontTools 4.64.0 and Brotli 1.2.0, with all glyphs retained. It is 99,448 bytes. The existing SIL Open Font License accompanies it as `Rajdhani-OFL.txt`.

- Source TTF SHA-256: `140e9f13af69538161c5780fcf7f81594c069aea887e7bffd417ae1c641213c3`.
- Licence SHA-256: `793bdd8538a0c03afb5bc10906be27ad1dc76f143cfeac8c55cd9075a5b3a55c`.
- WOFF2 SHA-256: `f0cf2ae93e2368150c98c919e3a391d241880934eb2a8aad1af5743bda5a6451`.

## Earth maps

The September 5 enamel integration replaces the old two-map satellite globe with the approved self-contained four-map package. All four files are copied byte-for-byte and hash-tested against [the approved manifest](assets/enamel/manifest.json). Full source, rights, transformations, data conventions and the simpler WebGL colour/filtering treatment are recorded in [the enamel provenance](assets/enamel/README.md). The shipped `ENAMEL-SOURCES.txt` retains credits beside the maps.

| Output              |     Bytes | Shipped SHA-256                                                    |
| ------------------- | --------: | ------------------------------------------------------------------ |
| earth-day.webp      |   154,618 | `9805ac8735b81b96b4b1c86dcf687f033c0f1741c7b3bbe64adf3207e49f089d` |
| earth-night.webp    |    90,240 | `5dc839ab8e96e49f825857c603cd688246b7716d5303420d6e650c5d77fe6692` |
| earth-normal.png    | 1,407,484 | `e1b8ca1a4136259de5ec41652247779320b3acab916505e332577d93bec190e1` |
| earth-roughness.png |   202,496 | `99115119508bb12321581f2bc179ea9f5da1ddc98e0af73a5aa166248d1b5e01` |

Colour is original Meridian artwork constrained by Natural Earth geography, GMT SRTM15+ terrain and Beck et al. historical climate classifications. Night uses warm-tinted measured NASA Black Marble 2016 illumination; it is neither live lights nor population counts. The package is not wholly AI-generated or free of satellite-derived input. Total globe map payload is 1,854,838 bytes, versus 255,886 bytes for the replaced pair. No old comparison textures ship.

## Places hero

`hero-earth.webp` reuses the accepted native `expanded-places-earth.png`, resized to 1000 pixels wide with sips and encoded with the same WebP settings. Output: 112,992 bytes. Source SHA-256: `ad44ce2abbe9f243cd6a0d88788c4cb3797f3af6880c1bcafa67ef573fb251ec`.

The repository identifies this as the accepted native hero but does not establish its original external source or rights in the material reviewed. The primary owner must confirm that provenance before public release. This local reuse does not establish publication clearance.

## Landing-page editorial assets

The current landing story uses three selected original RGBA editorial objects and
one full-bleed Living Clock panorama. They are locally served and lazy-loaded; no
remote image request is required. The three editorial objects have genuine alpha
and contain no text, controls, logos, copied UI, or baked checkerboard. The Living
Clock panorama intentionally has no alpha and contains no baked text or interface
chrome; its four place readings are semantic HTML/CSS using Meridian's weather
glyphs.

| Runtime asset | Dimensions | Bytes | SHA-256 |
| --- | ---: | ---: | --- |
| `meridian-local-moments-clean.png` | 1508×379 | 480,653 | `0b33db2ba438112a785114be4470f826f905945a9b92e26eef2b9e9cefee4818` |
| `meridian-shared-time-rail.png` | 1942×237 | 474,048 | `2768baf2b68922a6311b5ac837981854b329be08f1f41cc619ea6687ae6a15c6` |
| `meridian-world-constellations.png` | 1866×547 | 286,201 | `6c8556c528a8190c8bd176b30513b177ab88d961dd6780da465193a56068a3b5` |
| `meridian-living-clock-four-phase.png` | 2172×724 | 1,658,311 | `dd405d08d388c0243ada3e4bde27d3eb06b5258c42f172fca5e03105df242ca3` |

Lance selected Local Moments A, Shared Time C, and Multiple Worlds A from the
controlled nine-image study. The source masters, rejected alternatives, exact
visual brief, and four-phase composition record are retained in
[assets/landing-benefit-options/README.md](assets/landing-benefit-options/README.md).
They are generated editorial metaphors, not live geographic or weather evidence.

The current production inventory, including every file size and hash, is
[evidence/bundle.json](evidence/bundle.json). The enamel globe maps total
1,854,838 bytes; the unchanged Places hero is another 112,992 bytes. Compressed
image/file sizes are not a promise about a future host's transfer compression or
cache settings. Local load, idle and manipulation measurements are recorded
separately in the enamel handoff.

Conversion utilities were temporary local development tools under the ignored `.browser-cache/` directory. They are not install-time or runtime requirements.

## Apple Weather attribution mark

The unmodified white Apple Weather mark is bundled as `public/assets/apple-weather.png` (231 × 42 pixels, 3,114 bytes), obtained from [Apple's WeatherKit branding asset](https://weatherkit.apple.com/assets/branding/en/Apple_Weather_wht_en_3X_090122.png). SHA-256: `93a85eb9dbab1b7fae43f3ad7a212a228f2f7fc0f9b45e108ee950941b822b0e`. It is used solely for required WeatherKit attribution, not as a Meridian logo. Apple retains its trademark rights; this is not an open-source asset. The viewer renders the mark once beside provider legal links. Confirm final usage against [Apple's attribution requirements](https://developer.apple.com/weatherkit/) before public release. No third-party runtime image request is needed.

The weather follow-up adds no npm dependency. The server uses Node's built-in crypto and fetch. Private credential handling remains outside the browser build; see the enabled-build secret canary test in `tests/weather.test.ts`.

## Original weather glyphs

`src/weather-glyph.ts` contains original hand-authored path/circle geometry, created for Meridian in this task. No SF Symbol geometry, emoji, downloaded icon set, network SVG or external image asset is used. The 34 native/REST condition codes map to local SVG primitives with warm sun, cool cloud/rain/snow, restrained storm and neutral unknown treatment. The existing selected instant's solar calculation selects day/night variants. Inline glyphs are decorative (`aria-hidden`, nonfocusable) beside the authoritative condition text. See `evidence/weather-glyph-catalog-chrome.png` for the deterministic day/night catalogue; live-provider captures are separately named `apple-live-glyph-*.png`.

## Shared-World annotation

The single handwritten annotation shown above an opened shared World uses Caveat SemiBold, bundled as `public/assets/Caveat-SemiBold.woff2` under the SIL Open Font License in `public/assets/Caveat-OFL.txt`. The WOFF2 file is 51,220 bytes with SHA-256 `d51e2283010e661d9f3dafdc9ff4b82b2ebcb2f7aa43ca48a105f5f68d46cc32`; it was obtained from the Fontsource/jsDelivr build of Caveat.

The curved arrow is Phosphor's regular `arrow-bend-left-down`, bundled as `public/assets/phosphor-arrow-bend-left-down.svg` under the MIT licence in `public/assets/Phosphor-LICENSE.txt`. Its fill was changed from `currentColor` to Meridian teal; no geometry was altered. The 292-byte SVG has SHA-256 `a658d3b77621e863d980ae2abc5982283eb60c624073b0dedf246b944fdba7e2`. It is decorative and hidden from assistive technology.
