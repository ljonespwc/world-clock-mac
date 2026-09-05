# M10.7 Living Clock static integration review

**Status:** Accepted and complete on September 4, 2026 at the static V1 boundary. M10.6 remains paused and untouched; M11 has not begun.

## Result

Living Clock now chooses one featured place from the active World and presents that place's local time, date, solar phase, weather, and full-bleed Deep Vapour environment. It starts with the World's canonical Home, advances through every saved place in stable order once per minute, and lets the user select any visible supporting place directly.

The transition is a restrained 1.2-second dissolve. Selecting a place gives it a fresh 60-second interval. Automatic advance pauses while the Living Clock is hidden, hovered, keyboard-focused, or exploring time. Reduce Motion changes the feature without animating the dissolve.

This remains presentation over the existing canonical World, selected instant, solar almanac, and WeatherCoordinator. Rotation is neither persisted nor allowed to reorder a World or create another clock/weather owner.

## Scene catalogue

Thirty opaque 1672×941 proof-resolution PNGs are bundled under WorldClock/Resources/LivingClockScenes. Each repository asset's SHA-256 equals its selected source in the external Gate B catalogue:

/Users/lancejones/Documents/Codex/2026-09-04/meridian-m10-7-scene-lab/outputs/gate-b-final-catalogue/catalogue.json

The ten scene families are crossed with day, twilight, and night:

| Family | WeatherKit condition codes |
|---|---|
| Clear | clear, mostlyClear |
| Partial cloud | partlyCloudy |
| Overcast | cloudy, mostlyCloudy |
| Low visibility | blowingDust, foggy, haze, smoky |
| Wind | breezy, windy |
| Rain | drizzle, heavyRain, rain, sunShowers |
| Storm | hail, hurricane, isolatedThunderstorms, scatteredThunderstorms, strongStorms, thunderstorms, tropicalStorm |
| Snow | blizzard, blowingSnow, flurries, heavySnow, snow, sunFlurries |
| Ice/wintry | freezingDrizzle, freezingRain, frigid, sleet, wintryMix |
| Extreme heat | hot |

Unknown future codes and unavailable weather do not guess. They retain the accepted neutral day, twilight, or night composition. When a known environmental scene is active, it replaces the legacy standalone Sun/Moon and ornamental phase lines so the scene is not visually double-exposed.

## Native review

Windowed Screen Sharing on Hooli covered:

- matched source-versus-native panorama inspection for rainy twilight and cloudy night;
- clear day, day storm, day low visibility, twilight rain, night overcast, and night ice/wintry crops;
- the exact installed Release using current cached WeatherKit state;
- the temperature-first hero/supporting weather order in clear-day Debug and the exact installed Release;
- largest, resized, and compact exact-Release window geometry;
- a direct supporting-place selection from Vancouver to Tokyo;
- an observed automatic Vancouver-to-London advance after 60 seconds with the pointer outside the Living Clock.

The resulting native captures are under .build/review/m10-7/native/. The first visual pass exposed and removed the duplicated legacy celestial overlays. The corrected captures preserve the approved atmospheric compositions, native information hierarchy, and phase-specific foreground contrast.

A later text-treatment pass fixed the featured reading to one leading anchor for every environmental phase, tightened the time-to-place relationship, and removed the broad opacity washes that dulled the clear-day plate. Day scenes now use deep-ink foreground type directly over the luminous imagery. Twilight and night use warm ivory with only a two-point glyph shadow. Weather and solar copy stays neutral while its small native symbols retain semantic colour. Both hero and supporting weather readings use the same temperature-first order: temperature, symbol, separator, then condition.

The final icon-role pass removes the featured scene palette from supporting-place phase glyphs. Day, twilight, and night status now use adaptive neutral symbols; WeatherKit symbols retain their own multicolour layers; actual sunrise, sunset, and daylight graphics keep Meridian's solar and lunar colours; and the active-place underline alone carries the scene accent. The Globe marker follows the same separation: accent ring for selection, solar/lunar fill for real daylight state.

The main Globe's complete right-hand detail hierarchy now centres vertically beside Earth whenever it fits. At constrained heights it keeps the existing 30-point safe inset and scrolls normally rather than clipping or compressing content.

## Automated and build verification

On Hooli as clockdev after the final icon-role and Globe-layout pass:

- focused Living Clock, Ambient, Globe, visual-system, and sharing regression tests: **69 passed, 0 failed**;
- complete suite: **177 passed, 0 failed**;
- clean universal warnings-as-errors Release: **passed**;
- Release architectures: **x86_64 arm64**;
- Swift/source warnings: **none**;
- only Release warning: expected App Intents metadata-extraction skip;
- bundled Living Clock scenes: **30**;
- debug-only MeridianLivingClockScene argument in Release executable: **absent**;
- project and entitlement plist validation: **passed**;
- git diff --check: **passed**;
- all current changed files, including the 30 scenes, are byte-identical between the personal and Hooli checkouts;
- the pre-acceptance verification began from HEAD `8d971ba0b71ede6ee7e56a73f04e01bd6f3c9ba6`; the accepted closeout is recorded in the repository history.

The final exact Release product is installed at `/Users/clockdev/Applications/Meridian Review.app`. Its executable SHA-256 is `2a82e1599902b9db212795be02c41881004d93ba6a66e14286af56929034d9d1`, byte-identical to the verified build product. The prior installed review app remains recoverable in Hooli's Trash.

With Living Clock visible, five settled samples measured:

- CPU: **0.0%**;
- RSS: approximately **120 MB**;
- threads: **3**;
- Internet sockets: **0**;
- complete Release bundle: **65 MB**.

Logs are under /Users/clockdev/Developer/world-clock-mac/.build/review/m10-7/.

The final visual-role evidence is under `.build/review/m10-7/color-audit/`: `04-globe-centered-large.png`, `05-globe-centered-compact.png`, `06-exact-release-globe-centered.png`, `07-exact-release-living-clock-neutral-icons.png`, and `08-exact-release-living-clock-bright-icons.png`.

## Changed implementation

- WorldClock/LivingClockScenes.swift owns the bounded condition mapping, scene identifiers, resource lookup, and pure rotation helpers.
- WorldClock/AmbientDisplayView.swift owns only Living Clock presentation, temperature-first weather composition, timed/manual selection, pause state, and transitions.
- WorldClock/AmbientMaterials.swift composites the selected full-bleed plate or the existing neutral fallback.
- WorldClock/AmbientPresentation.swift exposes phase iteration, stable environmental hero placement, structured weather copy, and featured-place accessibility language.
- WorldClock/AmbientReviewFixtures.swift adds a DEBUG-only deterministic scene selector.
- WorldClock.xcodeproj/project.pbxproj bundles the scene directory and new source/tests.
- WorldClockTests/LivingClockSceneTests.swift locks all 34 mappings, the 30-cell matrix, resources, fallback, order, wrap, and supporting-place behavior.
- WorldClockTests/AmbientDisplayTests.swift locks deterministic review-scene parsing.

## Acceptance and V1 boundary

Lance completed hands-on review and accepted the Living Clock's environmental imagery, hero and supporting-place hierarchy, fixed navigation rail, manual and timed place changes, text contrast, icon roles, responsive composition, and the vertically balanced Globe detail rail.

The current 1672×941 catalogue is accepted for V1. M11 will inspect it on final target displays and prepare faithful higher-resolution assets only if a visible improvement justifies the added bundle cost; this is an evidence check, not a mandatory redesign or automatic upscale.

Gate C video motion is deliberately omitted from V1. The accepted static catalogue, 60-second place rotation, manual selection, and restrained native dissolve provide the intended sense of life without adding video size, looping, or energy cost. Motion may be reconsidered after V1 as a separate product decision.
