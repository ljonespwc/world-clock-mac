# Meridian Ambient Celestial Design QA

## Comparison target

- Source visual truth: `/Users/lancejones/.codex/generated_images/01a06101-295f-7d20-9a74-ae3a55f4f083/exec-a78fc606-85e5-4292-ba47-427e2bc698c3.png`
- Native day implementation: `.build/review/m8-option3/01-day-fill-screen-sharing.jpeg`
- Native night implementation: `.build/review/m8-option3/02-night-fill-screen-sharing.jpeg`
- Corrected twilight implementation: `.build/review/m8-option3/04-twilight-fill-screen-sharing.jpeg`
- Final installed Release full screen: `.build/review/m8-option3/05-final-release-full-screen-day.jpeg`
- Combined comparison input: `.build/review/m8-option3/03-source-vs-native-comparison.png`
- Accepted refined Sun, full width: `.build/review/m8-cinematic-sun-native-study/refined-A/01-full-width-crop.jpeg`
- Accepted refined Sun, normal wide: `.build/review/m8-cinematic-sun-native-study/refined-A/02-normal-wide-crop.jpeg`
- Accepted refined Sun, compact minimum: `.build/review/m8-cinematic-sun-native-study/refined-A/03-compact-crop.jpeg`

The source is a 1,536 by 1,024-pixel two-state concept board. Each Hooli Screen Sharing capture is 1,763 by 769 pixels and contains a 1,763 by 680-pixel native display area after removing Screen Sharing chrome. The combined comparison preserves the source board's 3:2 aspect and each native state's wide display aspect instead of distorting either to a false pixel match: the source is normalized to 960 by 640 and padded to 960 by 740; each native content crop is normalized to 960 by 370 and the two states are stacked. The comparison is directional because the source intentionally presents two portrait-like half-states while the production target is a freely resizable Mac window.

## State and evidence

- Deterministic day, night, and civil-twilight fixtures use the existing M8 debug-only review route.
- The source and both primary implementation states were inspected together in the combined comparison input.
- The final 1,254-pixel transparent Sun and Moon assets were inspected at original resolution and in matched full-width, normal-wide, and compact native windows. Their alpha edges and internal texture remain directly readable without a rectangular background or procedural mask.

## Findings

No actionable P0, P1, or P2 differences remain.

- Fonts and typography: the native implementation preserves M8's accepted ultra-light serif time, tracked serif place name, and restrained supporting hierarchy. The very wide Hooli viewport produces a smaller proportional home reading than each half of the concept board, but the time remains the dominant element, readable across the room, untruncated, and optically balanced against the celestial plate.
- Spacing and layout rhythm: day keeps the reading left and sun upper-right; night keeps the moon upper-left and reading right, preserving M8's intentionally distinct phase composition. Remote places remain evenly distributed along the bottom and do not collide with the artwork. This responsive wide layout is an intentional adaptation rather than a literal copy of the concept board.
- Colors and visual tokens: the warm paper day field and deep ink night field remain within Meridian's existing phase palette. Warm amber, ivory, and muted copper light integrates with those fields without reducing text contrast or changing the accepted M7.1 globe treatment.
- Image quality and asset fidelity: both celestial plates are genuine transparent rasters, not procedural approximations. The selected Sun retains a photographic luminous surface without telescope-filter colouring; the Moon retains semi-photorealistic crater detail. Their transparent edges show no rectangular background, masking grid, stretch, or compression artifact. Both assets are present in the Debug and universal Release application bundles.
- Copy and content: no static product copy was changed. Canonical time, date, weather, daylight, exploration state, and remote-place content continue to come from the existing application state and review fixtures.
- Icons and interaction states: existing weather/daylight SF Symbols, Return to Now behavior, window controls, keyboard route, and responsive content behavior are unchanged.
- Accessibility and motion: the artwork is hidden from VoiceOver, does not intercept input, and adds no task, animation loop, or motion. Increased Contrast raises artwork opacity through the same focused placement model; Reduce Motion behavior remains unchanged.

## Comparison history

The first twilight pass placed the Sun low enough to overlap the Sydney remote-place reading, a P2 responsive collision. `AmbientCelestialPlacement` was revised to keep the twilight plate in the upper-right atmospheric region. Subsequent cinematic studies compared two genuine-alpha Sun candidates. Lance selected the less illustrative warm Sun, then accepted a final treatment that reduced its day diameter by 20 percent, moved its center farther beyond the upper-right edge, and softened base opacity from 0.84 to 0.74.

The first cinematic twilight render also inherited the day composition's multiply blend and appeared as a dark disk against the transition field. The artwork now selects blending by phase: multiply for the warm day field and screen for twilight. The final full-screen Hooli capture confirms that twilight remains luminous without changing the accepted day placement.

## Follow-up polish

- P3: the native remote row intentionally omits the concept board's miniature daylight lanes because this task selected the celestial imagery treatment, not a wider information-architecture revision.
- P3: the night composition mirrors the concept board's moon placement to retain M8's established phase-specific spatial change. This is a deliberate production adaptation, not an unresolved fidelity issue.

## Implementation checklist

- [x] Replace generic day and night circles with separate cinematic transparent raster assets.
- [x] Keep asset loading and phase placement in one focused SwiftUI component.
- [x] Verify day, night, twilight, increased-contrast placement, and resource loading deterministically.
- [x] Verify the complete test suite and universal Release build on Hooli.
- [x] Compare source and native outputs in one combined visual input.

final result: passed

---

# M10.5 compact-panel checkpoint QA

The first comparison below records the pre-simplification candidate. The later simplification, row-density, natural-height, and focus-border addenda supersede its control inventory and acceptance status; the final accepted state is recorded at the end of this file.

## Comparison target

- Original compact direction: `docs/visuals/07-menu-bar-quick-view.png`
- Accepted product-system anchor: `docs/design/expanded-places-anchor-native.png`
- Pre-refinement native baseline: `.build/review/m10-5/compact-panel/01-baseline-live-desktop.jpeg`
- Exact installed universal Release: `.build/review/m10-5/compact-panel/08-final-release-live-desktop.jpeg`
- Release compact crop: `.build/review/m10-5/compact-panel/08-final-release-live-crop.png`
- Three-way comparison: `.build/review/m10-5/compact-panel/09-final-combined-comparison.png`
- Adaptive five-row Release: `.build/review/m10-5/compact-panel/adaptive-five-rows-final/hooli-five-complete-rows.png`
- Corrected four-row Release: `.build/review/m10-5/compact-panel/natural-row-height/five-places-ava-complete.png`
- Corrected five-row Release: `.build/review/m10-5/compact-panel/natural-row-height/nine-places-fifth-row-complete.png`

The directional compact study is 496 by 678 pixels and belongs to the superseded light-paper visual exploration. The accepted Expanded Places crop is 594 by 420 pixels and supplies the current product's typography, colour, icon, row, daylight, and selection language. The final compact evidence comes from the exact universal Release product installed at `/Users/clockdev/Applications/Meridian Review.app` and captured through windowed Screen Sharing. Screen Sharing's fit-to-window mode reduces the native menu-panel pixels in the desktop capture, so the comparison is directional rather than a claim of pixel-identical resolution.

## State and evidence

- Live From home and From UTC modes were inspected with real cached WeatherKit content.
- Past/future exploration, forecast weather, the dynamic distance label, and Return to Now were exercised natively.
- A nine-place World proved five complete remote rows on Hooli before an internal ledger scroll and preserved the action rail while later rows remained reachable. A deterministic boundary test covers the four-row fallback for shorter displays.
- Selected-row treatment, stale weather and retry presentation, standard keyboard traversal, and accessibility-size/reduced-motion/increased-contrast reflow were inspected through windowed Screen Sharing.
- The exact installed Release product matches the verified build product. The final adaptive-height pass ran 60 focused tests and all 136 tests with zero failures; the universal warnings-as-errors Release build contains `x86_64` and `arm64`.

## Findings

No actionable P0, P1, or P2 difference remains.

- Typography and hierarchy: compact structural labels and place names use the accepted tracked sans family, clocks use Rajdhani with a tight explicit AM/PM gap, and relative day/timezone context remains subordinate without becoming illegible.
- Colour and material: the panel is one continuous deep blue-charcoal surface with quiet dividers, cyan mode/action states, green live states, periwinkle forecast states, warm solar marks, and cool lunar marks. The old light-paper panel and low-contrast inactive segmented labels are gone.
- Density and layout: the fixed 460-point panel preserves the complete home summary and consistent 128-point remote rows, enough for identity/time, weather, and the entire daylight lane. It prefers five complete remote rows when the measured full panel fits the active display and falls back to four on shorter displays. Additional places scroll only inside the ledger; the four primary destinations remain stable and visible.
- Weather and daylight graphics: filled multicolour SF Symbols, temperature/condition copy, endpoint moons, sunrise/sunset marks, hour dots, and the current-instant marker retain the accepted Expanded Places language at compact scale.
- Controls and states: the active World selector, Share World, From home/From UTC, row selection, Return to Now, Apple Weather legal route, Open Meridian, Find Place, Living Clock, and Settings retain explicit labels, hover/pressed treatment, keyboard focus, and semantic actions.
- Accessibility: ordinary Tab traversal reaches the attribution and every footer destination; the large-text composition remains scrollable as a whole; selected state and mode state remain semantic rather than colour-only; Reduce Motion introduces no new animation.
- Performance: the settled installed Release sampled 0.0%, 0.0%, 0.0%, 0.0%, and 2.1% CPU, approximately 126 MiB RSS, seven threads, and zero established TCP sockets. No timer, renderer, or polling path was added.

## Comparison history

The native baseline retained the former light surface and did not belong to the accepted Expanded Places system, a P2 product-coherence failure. The first dark pass preserved all behavior but allowed intrinsic row content to consume excess height, leaving only three complete remote rows. Compact row geometry was bounded to 112 points and the ledger viewport to four complete rows; the nine-place proof then confirmed stable internal scrolling. An eager AppKit layout call also produced a native layout-recursion diagnostic and was removed at its source. The complete final suite contains neither that diagnostic nor Swift compiler warnings.

After Lance approved a slightly taller default, the panel changed from a fixed four-row viewport to a measured five-or-four decision. The first verification of that refinement briefly reintroduced the eager AppKit layout call and its runtime diagnostic; the call was unnecessary and was removed before the final focused, full-suite, Release, and native-inspection passes. The final installed Release shows Vancouver plus five complete remote rows and the full action rail on Hooli. There are no Swift compiler warnings. The Debug test builds retain Xcode's packaging warnings for not stripping pre-signed XCTest support binaries plus its App Intents metadata warning; the Release retains only the App Intents metadata warning. None is an application-source diagnostic, and all are unchanged by the panel work.

Switching the installed candidate to `Five Places Across the Day` then exposed that the nominal 112-point row was only a minimum. Natural content expansion accumulated inside the fixed arithmetic viewport and clipped Ava's entire daylight lane. Standard rows now use a fixed 128-point contract, and the viewport calculation uses the identical value. Native inspection of the replacement Release confirms the complete Ava row in the four-row World and the complete Amara row in the five-row viewport, with both action rails unobstructed.

The compact implementation intentionally does not reproduce the original study's serif typography, paper material, three-button footer, or decorative omissions. Those choices were superseded by Lance's accepted M10.5 black-ceramic system and the product's now-required World, sharing, weather, Living Clock, and settings behaviors.

## Acceptance boundary

This QA pass establishes the compact implementation as a coherent, verified checkpoint candidate. It does not record Lance's visual acceptance, does not close M10.5, and does not authorize propagation to the next surface, commit, push, or M11.

final result: passed

---

# M10.5 Expanded Places visual-system extraction QA

## Comparison target

- Source visual truth: `docs/design/expanded-places-anchor-native.png`
- Directional source: `docs/design/expanded-places-direction-reference.png`
- Native implementation: `.build/review/m10-5/design-system/04-expanded-places-after-token-extraction-window.png`
- Full Screen Sharing evidence: `.build/review/m10-5/design-system/03-expanded-places-after-token-extraction-full.png`
- Combined full-view input: `.build/review/m10-5/design-system/05-anchor-vs-token-extraction.png`
- Combined focused input: `.build/review/m10-5/design-system/06-hero-and-row-focus.png`

The accepted native source crop is 594 by 420 pixels. The post-extraction native crop is 518 by 424 pixels from the same Hooli display and is normalized to 420 pixels high without stretching in the 1,188 by 420 comparison. The source was captured from Lance's final wider window; the implementation was captured from the app's supported 1,120 by 920-point restored window. The differing width is disclosed rather than treated as a pixel-exact viewport match. Both show the same five-place World, live selected instant, home selection, dark appearance, and standard text size. Dynamic minute and WeatherKit condition changes are content differences, not design changes.

## Findings

No actionable P0, P1, or P2 differences remain.

- Fonts and typography: Rajdhani Light remains active for hero and row clocks, the system-sans hierarchy is unchanged, uppercase tracking is preserved, and AM/PM remains optically aligned with an explicit two-point gap. No truncation or fallback appeared.
- Spacing and layout rhythm: the fixed hero, row insets, column hierarchy, separators, and anchored ruler remain coherent. The narrower supported window naturally gives the lanes less width; it does not clip persistent controls or change hierarchy.
- Colours and visual tokens: the deep blue-charcoal surface, cyan selection, green live state, periwinkle forecast state, warm solar treatment, cool lunar treatment, and quiet separators match the anchor. Centralizing their ownership introduced no visible colour drift.
- Image quality and asset fidelity: the accepted Earth raster retains the same crop, opacity, screen blend, sharp edge treatment, and subordinate role. No placeholder, procedural replacement, rectangular halo, or compression regression appeared.
- Copy and content: toolbar labels, place identity, date, timezone context, weather descriptions, and Shared Time Travel wording remain unchanged. Minute and condition changes are live data.
- Icons and states: filled multicolour weather symbols, solar/lunar marks, home signal, selected-row wash, and toolbar controls remain in the accepted family. Existing hit targets, keyboard behavior, and accessibility semantics were not changed by the extraction.
- Responsiveness and accessibility: the captured default restored size remains usable, and the fixed 256-point hero plus rows-only scrolling contract is unchanged. The 360-point accessibility hero, Increased Contrast selection, and semantic controls remain covered by existing implementation and tests.

## Comparison history

This was a no-change extraction pass. The first combined inspection found no P0, P1, or P2 visual issue, so no corrective visual iteration was required. The only comparison limitation is the disclosed difference between Lance's wider accepted capture and the app's restored default width; the code change moved identical values into focused owners and contract tests, and native inspection at the supported default width confirmed the same system.

## Implementation checklist

- [x] Preserve the accepted native reference separately from transient build evidence.
- [x] Record exact shared and screen-specific decisions in `docs/visual-system.md`.
- [x] Centralize only accepted repeated tokens; retain Expanded Places geometry locally.
- [x] Make the clock-period gap explicit rather than custom-font-dependent.
- [x] Compare the accepted reference and installed universal Release in combined full and focused inputs.
- [x] Run focused tests, the complete suite, universal Release, project validation, and `git diff --check` on Hooli.

## Follow-up polish

- P3: capture a new surface-specific anchor for each later checkpoint at its own accepted width and state; do not force compact, Globe, or Living Clock into the Expanded Places composition.

final result: passed

---

# M10.5 compact-panel final Release addendum

The compact-panel QA above was completed after the Expanded Places extraction record even though its detailed section appears earlier in this append-only file. The final artifact is the exact universal Release installed at `/Users/clockdev/Applications/Meridian Review.app`; the current three-way comparison is `.build/review/m10-5/compact-panel/09-final-combined-comparison.png`. No actionable P0, P1, or P2 issue remains, and Lance's separate visual-acceptance gate remains open.

final result: passed

---

# M10.5 compact-panel simplification QA

## Comparison target

- Source visual truth: `.build/review/m10-5/compact-panel/08-final-release-live-crop.png`
- Rendered implementation: `.build/review/m10-5/compact-panel/final-simplification/06-final-compact-crop.png`
- Full-view comparison: `.build/review/m10-5/compact-panel/final-simplification/before-after-comparison.png`
- Repeated-open comparison: `.build/review/m10-5/compact-panel/final-simplification/stability-comparison.png`
- Settings evidence: `.build/review/m10-5/compact-panel/final-simplification/05-settings-crop.png`

The source compact crop is 856 by 1,448 pixels. The implementation crop is 920 by 1,440 pixels. Both were normalized to 720 pixels high with Lanczos scaling and preserved aspect ratio, producing an 886 by 720 side-by-side comparison without stretching. The Settings crop is 1,080 by 1,020 pixels. The native Hooli display remained in windowed Screen Sharing with fit-to-window scaling; the panel itself remained 460 points wide and 774 points high.

## State and evidence

- The source and implementation show the same live five-place World at standard text size in dark appearance. Minute and weather-reading changes are live-data differences rather than visual drift.
- Three consecutive close/open cycles produced the same compact geometry and content structure with no transient stale-weather or attribution band.
- UTC was selected through Settings and verified in both compact and expanded rows, then the active World was restored to Relative to home for Lance's review.
- The exact installed app matches the clean universal Release product. Focused verification passed 60 tests; the full suite passed 136 tests; the Release binary contains `x86_64` and `arm64`.
- With the compact panel visible, the installed Release sampled 0.0% CPU in five consecutive samples, approximately 140 MiB RSS, seven threads, and zero TCP sockets.

## Findings

No actionable P0, P1, or P2 difference remains.

- Fonts and typography: Rajdhani clocks, tracked structural labels, compact weather type, and AM/PM treatment remain unchanged. Removing the segmented offset control restores a quieter hero hierarchy without changing any reading.
- Spacing and layout rhythm: the panel keeps the accepted home summary, four-row viewport, dividers, and four action destinations. Routine weather refresh no longer changes the panel height or pushes the action rail.
- Colors and visual tokens: the single deep blue-charcoal surface, cyan controls, green current-day labels, periwinkle forecast labels, and solar/lunar colors are unchanged. No new visual token or one-off fill was introduced.
- Image quality and asset fidelity: this change adds or replaces no raster, icon, or generated asset. Existing multicolor SF Symbols and daylight graphics retain their accepted rendering.
- Copy and content: the World name remains visible with one native chevron; the compact-only `From home` and `From UTC` labels and repeated Apple Weather mark are gone. Settings names the remaining choice `Relative to home` and `UTC` under `Time differences`.
- Affordances and interaction: switching the setting updates both compact and expanded offset labels through the existing per-World preference. Actionable refresh failure and retry remain available; ordinary stale cache state no longer flashes a footer.
- Accessibility: the World menu retains its active-World label and native menu semantics. The Settings picker has a descriptive label and hint, and removing one compact control shortens rather than fragments the keyboard path.

## Comparison history

The source checkpoint contained a P2 density and stability issue: a technical offset-mode selector occupied the home hero, while asynchronous weather attribution and stale-cache status could add and remove a footer after the panel opened. It also used a leading stack icon that differed from the expanded World selector. The implementation moves the persistent UTC option to Settings, suppresses only routine non-actionable stale status, hides attribution on this operational surface, and uses the same text-only World identity as the expanded toolbar. The post-fix side-by-side comparison and three repeated-open captures show a stable panel with no displaced rows or footer flicker.

Settings remains a native light Form pending its separate M10.5 branded-settings checkpoint. The eventual Apple Weather trademark and legal-link placement is also deliberately deferred to Settings/About and M11 compliance confirmation. Those are explicit later-surface tasks, not unresolved compact-panel defects.

## Row-density correction

Lance's nine-place review exposed redundant calendar text in every remote row. The corrected compact composition keeps the complete date in the home summary, keeps the relative-day label in each remote row, removes the repeated visible row date, and right-aligns the weather reading in the vacated position. The precise local date remains in each row's accessibility description.

The active review World was restored through Settings from UTC to Relative to home. The installed Release consequently shows the same relative offsets as Expanded Places, including `HST −3h`, `EDT +3h`, `BRT +4h`, and `BST +8h`. UTC remains a persisted specialist option in Settings; the two presentations continue to share one preference and no compact-only offset rule was added.

- Windowed native evidence: `.build/review/m10-5/compact-panel/row-cleanup/native-windowed.jpeg`
- Focused panel crop: `.build/review/m10-5/compact-panel/row-cleanup/native-panel-crop.jpeg`
- Focused tests: 60 passed, 0 failed.
- Complete suite: 136 passed, 0 failed, with no warning lines.
- Clean unsigned universal Release: passed for `x86_64 arm64`; the only warning was the expected App Intents metadata-extraction skip.

This correction does not mark the compact checkpoint or M10.5 accepted.

## Implementation checklist

- [x] Remove the compact offset selector without removing or resetting the persisted preference.
- [x] Provide Relative to home and UTC in Settings for the active World.
- [x] Suppress routine stale-cache footer flicker while preserving failure and retry states.
- [x] Remove Apple Weather attribution from the compact panel without changing WeatherKit data behavior.
- [x] Match the expanded text-only World selector convention.
- [x] Remove the obsolete compact control file and project reference.
- [x] Verify compact/expanded preference propagation, repeated-open stability, tests, and universal Release on Hooli.

final result: passed

---

# M10.5 compact World-selector focus-border correction

## Finding and correction

The compact panel's World menu was the first AppKit-backed control in the panel. On panel presentation, SwiftUI attempted to restore the canonical place-row focus before those rows had mounted, leaving first-responder focus on the World menu and drawing a small square blue ring around its label. A World change could repeat the defect because the compact `FocusState` still held a row identifier from the previous World.

The selector now uses the expanded World control's exact persistent chrome: a 34-point container, eight-point continuous corner radius, quiet resting fill, and one-point hairline from `MeridianNavigationStyle`. The compact focus restoration also clears any stale row identifier and reapplies canonical place-row focus after the presented content mounts. This removes the stuck menu ring after selection and close/reopen without removing the menu from the keyboard focus order or changing its native menu and accessibility semantics.

## Native evidence and verification

- Windowed Hooli inspection exercised initial open, menu open, World change, close, and reopen. Each settled state retained only the rounded selector hairline.
- Evidence: `.build/review/m10-5/compact-panel/world-menu-border/final-release-open-full.jpeg` and `.build/review/m10-5/compact-panel/world-menu-border/final-release-after-switch-reopen-full.jpeg`.
- Focused Debug: 23 style and native-interaction tests passed, 0 failed.
- Complete Debug: 136 tests passed, 0 failed.
- Clean unsigned-review Release: passed as a universal `x86_64 arm64` application.
- Swift compiler warnings: 0. The clean focused Debug run contained nine Xcode notices about not stripping signed XCTest support binaries and two App Intents metadata warnings; the subsequent complete Debug run contained only the two metadata warnings, and Release contained only the single metadata warning.

At the time of this correction, the compact checkpoint and M10.5 acceptance remained open.

final result: passed

---

# M10.5 compact-panel acceptance closeout

On September 3, 2026, Lance completed hands-on functional and visual review and accepted the compact panel in its final reconciled state. That state consists of the simplified offset and weather chrome, the date/weather row cleanup, 128-point complete rows with measured five-or-four-row adaptation, and the corrected rounded World selector with post-mount canonical-row focus restoration.

Earlier references in this file to visible `From home` / `From UTC` controls, an Apple Weather legal route in the compact panel, 112-point rows, a fixed four-row viewport, or an open compact acceptance gate describe superseded checkpoints rather than the accepted product. UTC remains available in Settings and applies to both clock surfaces; Apple Weather attribution remains a later Settings/About and M11 compliance obligation.

The accepted native reference is `docs/design/compact-panel-anchor-native.jpeg`. The compact checkpoint is accepted; M10.5 as a whole remains in progress, uncommitted, and unpushed, and M11 has not begun.

The subsequent long-name polish leaves the accepted row heights and information bands unchanged. It gives compact identities 160 points rather than 138, permits restrained 88% scaling before a tail ellipsis, and adds the complete display name and city as native hover help. The header action now reads `Share` on one line instead of wrapping `Share World`; the World selector remains protected on one line with its existing bounded scaling. Native inspection in `TOYO CREW` shows both Disneyland labels in full and the longest Club Marrakesh label truncating without compressing its clock, weather, or daylight lane. Thirty-two focused tests, all 160 tests, and the universal warnings-as-errors Release build pass.

Matched native comparison then confirmed that the long `NINE PLACES AROUND THE CLOCK` selector had been widening the compact panel's internal stack and consuming the left inset. The cause was the Menu-level horizontal `fixedSize`, not the rows or scrollbar. Removing that single override keeps the selector inside its existing 205-point text bound; both short and long World names now preserve the same 16-point left and right content insets while the long name scales and truncates within the control. Thirty-two focused tests, all 160 tests, and the universal warnings-as-errors Release build pass after the correction.

# M10.5 Globe seamless-surface candidate

## Reference and candidate

- Pre-refinement native baseline: `.build/review/m10/03-globe-accessibility-offline-windowed.jpeg`
- Current native candidate: `.build/review/m10-5/globe/01-seamless-globe-new-york-selected.jpeg`

The baseline used three visibly separate treatments: the shared light shell, a gray-blue gradient/noise field rendered across the Metal canvas, and a light paper detail rail separated by a vertical rule. The candidate uses the accepted M10.5 deep ink blue-charcoal as one continuous title-bar, toolbar, canvas, and detail surface. There is no structural divider between the Globe and the place details.

## Matched visual findings

- Background and structure: empty Metal space now matches the exact product surface rather than approximating it with a second gradient. The toolbar and detail rail meet the canvas without a seam or rule.
- Globe preservation: Earth textures, day/night shading, grid, rim lighting, and the localized blue atmosphere are unchanged. The halo remains clearly visible against the darker field without becoming a full-canvas tint.
- Detail hierarchy: selected place, date, Rajdhani time, filled multicolour weather, daylight state, timezone, coordinates, and bottom actions use the accepted visual language while retaining the existing information and interactions.
- Responsive behavior: the continuous field remains stable at the ordinary restored size and a substantially wider window. Wider space increases the breathing room around Earth without creating a differently coloured panel.
- Interaction: selecting New York through its Globe label moves the canonical selection and updates the detail rail; the selected marker remains visibly distinct.

No P0, P1, or P2 issue was found in this first candidate. Full pending S05 state coverage remains part of the checkpoint acceptance pass rather than being inferred from one attractive frame.

## Verification boundary

The complete Hooli test suite passed 137 tests with zero failures. A clean universal `x86_64 arm64` Release build passed with Swift warnings treated as errors; the only Release warning was the existing App Intents metadata skip. The installed executable is byte-identical to that Release build. Five settled visible samples held at 0.3% CPU and approximately 185 MiB RSS; the process had seven threads and zero TCP sockets. This record establishes a Globe checkpoint candidate only: Lance's visual acceptance, final S05 coverage, M10.5 acceptance, commit, push, and M11 remain separate gates.

## Detail-rail refinement

- Native New York candidate: `.build/review/m10-5/globe-detail/02-new-york-topline-windowed.jpeg`

The lower Find Place and Edit Places links duplicated the shared toolbar and are removed. The revised 330-point scroll-safe rail uses spacing rather than rules to organize one identity block followed only by Weather and Daylight. The timezone abbreviation sits once on the clock baseline, while relative day, home-relative offset, and latitude/longitude remain near the selected place identity. The redundant Place section, expanded timezone name, implementation-facing IANA identifier, and live `Current weather` descriptor are absent. Forecast explanation remains available only while exploring a different instant, when it carries distinct meaning. Vancouver reads as Home; New York reads as `+3h from Vancouver`.

Native inspection confirms direct label selection still rotates the Globe and updates the rail, all content fits at the restored review size, and the seamless background remains intact. Forty-one focused Globe, solar, and native-interaction tests passed after the final hierarchy change; the complete suite passed 137 tests with zero failures; and the exact installed universal Release matches the warnings-as-errors build product. This remains a candidate pending Lance's visual acceptance.

The nine-place follow-up confirms the same saved-place identity treatment as Expanded Places: `VANCOUVER (LANCE)`, `NEW YORK (NOAH)`, and `LONDON (MUM)` lead with geographic truth without discarding the useful personal label. Search-result names retain their original search identity. The Daylight state now uses the plain-language pair `In daylight` and `In darkness`; `.build/review/m10-5/globe-detail/03-london-personal-label-darkness.jpeg` records the latter in its genuine night state. Seventeen focused tests and the complete 139-test suite pass, and the exact installed app matches the clean universal warnings-as-errors Release build.

The relative solar transition is subordinate rather than a competing statistic: one quiet caption sits immediately beneath `In daylight` or `In darkness`, while the exact sunrise and sunset rows remain unchanged. Native inspection covered Vancouver before sunset, New York just after sunset, and London overnight; the copy advanced from `Sunset in …` to the next civil day's `Sunrise in …` as expected. Polar and unavailable states use truthful non-countdown language. The accepted canonical minute update drives the visible value, with no additional timer or polling. Native evidence is `.build/review/m10-5/globe-detail/04-london-solar-countdown.jpeg`. Twenty focused tests and the complete 142-test suite pass.

Home identity is now separate from timezone equality. Portland, Palo Alto, and any other place sharing Vancouver's current offset display `+0h` in Places and `+0h from Vancouver` in the Globe detail rail; only the entry whose saved ID equals the World's home ID displays `Home`. The real home marker retains its accepted breathing rhythm and scale with a modestly brighter opacity range, including the corresponding static reduced-motion treatment.

# M10.5 Globe checkpoint acceptance

On September 3, 2026, Lance completed hands-on review and accepted the Globe surface: seamless deep-ink chrome and canvas; preserved Earth, atmosphere, lighting, markers, rotation, and zoom; canonical city-first personal identity; the focused Weather and Daylight hierarchy; and the subordinate relative solar transition. The accepted native reference is `docs/design/globe-anchor-native.jpeg`.

The Globe checkpoint is accepted; M10.5 as a whole remains in progress, uncommitted, and unpushed, and M11 has not begun.

final result: passed

---

# M10.5 Living Clock foreground review

The Living Clock foreground now uses Meridian's accepted Rajdhani clock typography and system-sans identity hierarchy. Its home identity is intentionally more human than the operational screens: a saved label leads, with city and date together beneath it; an unlabelled home shows only the city and date, and neither form adds `Now in`. Home weather and solar context remain subordinate to the primary time; each visible remote place now includes local time, relative day, daylight phase, temperature, condition, and honest current/forecast/stale/unavailable semantics without weather attribution or duplicate provider UI.

Native day, twilight, and night panoramas preserve the existing Sun/Moon artwork and phase palettes. Responsive inspection also covers the ordinary minimum window and a minimum-height ultrawide form; the latter now becomes a distributed horizontal strip rather than a clipped vertical list. The final nine-place Release opens at the selected display's usable windowed bounds and presents the home plus five complete remote readings. Solar transition copy now follows the active World's 12/24-hour preference, while the subordinate home context and remote day/weather type are one restrained step larger without changing the primary hierarchy. Focused tests pass 14/14, the complete suite passes 145/145, and the clean warnings-as-errors universal Release passes for `x86_64 arm64`. A second full-suite run with the installed app stopped confirmed that the earlier same-bundle test-host collision was the source of a transient AppKit layout diagnostic; the clean-runtime result contains no layout-recursion or Swift compiler warning.

On September 3, 2026, Lance completed hands-on review and accepted the Living Clock foreground checkpoint. The accepted scope is the native foreground, responsive geometry, current Sun/Moon foundation, and weather/solar information treatment; M10.7 still owns generated environmental scenes, featured-place rotation, and optional video.

---

# M10.5 Find Place candidate review

Find Place now uses the accepted Meridian deep-ink surface, system-sans hierarchy, and cyan focus and selection treatment. The centered empty invitation, live searching state, row-based suggestions, selected state, and no-results state no longer jump between unrelated light-sheet and dark-product visual languages. Empty results and provider failures deliberately share one quiet `No places found` presentation; the Wi-Fi warning, retry button, and explanatory failure copy are absent. Dividers are limited to result rows; the sheet has no decorative section rules.

The preferred 760×620-point sheet and 680×520-point minimum keep the search field, content state, and primary action visible without crowding. A selected suggestion keeps name and geographic context together and exposes the sheet's single Add Place action. Clicking a row only selects it; Add Place or Return resolves that one selection, saves it, focuses it on the Globe, and closes the sheet. The duplicate footer actions, confusing instructional copy, and temporary unsaved focus path are removed.

MapKit autocomplete now supplies and filters as many as ten partial-query suggestions before Meridian performs any concrete place search. Only the selected completion is resolved when it is added. This removes the former burst of up to fifteen searches for every intermediate query, and a five-second bound ensures `Searching` cannot persist indefinitely. Native Hooli checks confirmed prompt multiple results for `San`, Palo Alto, California as the first `Palo Alto` result, five meaningful `GE` suggestions, recovery after a no-match query, and one clean `No places found` state for nonsense input. Thirty-one focused tests and the complete 148-test suite pass, followed by a clean universal `x86_64 arm64` warnings-as-errors Release build. Native evidence is stored under `.build/review/m10-5/find-place/`.

Lance completed hands-on review and accepted the Find Place checkpoint on September 3, 2026. The accepted scope includes its deep-ink presentation, autocomplete breadth, one Add Place action, keyboard activation, automatic query recovery, and unified no-results state. M10.5 remains in progress; nothing was committed, pushed, or advanced into another milestone.

---

# M10.5 Edit Places accepted review

## Native comparison

The prior native Edit Places sheet mixed a light paper header and footer, serif display type, a yellow home glyph, generic buttons, and a dark list. The current Hooli candidate uses one continuous deep-ink surface and adapts the accepted Expanded Places system to a focused management task rather than copying the anchor's composition.

## Findings and corrections

- Colour and structure: header, scrollable ledger, Undo, footer, and nested rename sheet share the canonical surface. Dividers appear only between rows.
- Typography: system sans owns identity and actions; local times use Rajdhani with the accepted tight period treatment.
- Identity: the real home uses the simple cyan outline house in a fixed gutter. Saved labels lead, with city and date-aware timezone context beneath them.
- Actions: the non-transactional sheet uses the same quiet `Close` plus X affordance and Escape behavior as Find Place. Add Place uses the shared signature style. Every non-home row has a restrained labelled Make Home action in the existing action space; the current home keeps only its cyan house status. Rename stays explicitly labelled; delete remains a familiar restrained trash action with a disabled one-place state.
- Layout: 74-point standard rows and 104-point accessibility rows preserve the complete identity, time, and action hierarchy. The list scrolls within 720×560 minimum and 820×680 preferred sheet geometry.
- Behavior: existing add, rename, reorder, delete, home-repair, Undo, and persistence ownership is unchanged. Removal presents a stable overlay above the list rather than moving the footer.
- Accessibility: row identity includes city and actual-home state; Rename and Delete keep explicit labels and hints; disabled deletion explains why; the nested field receives initial focus and supports Return, Escape, and the visible Save and Cancel actions.

## Verification boundary

Windowed Screen Sharing inspection covered the nine-place list, Make Home, rename presentation, overflow, delete, Undo appearance, restoration, and repeated sheet opening. Moving home from Lance/Vancouver to Noah/New York immediately moved the cyan house and updated the Globe identity; moving it back restored the original state. Removing the incorrect default Return role corrected the action semantics; an explicit post-mount focus reset also prevents SwiftUI from automatically placing initial keyboard focus on Close. Opening and reopening are therefore visually quiet, Return does not dismiss the sheet, and Escape and the visible Close action do. Pressing Tab still gives Close the standard blue keyboard-focus indicator. Ten focused tests and the complete 150-test suite pass. The full Debug run contains no Swift or source warnings; Xcode emits only its signed-XCTest stripping and App Intents metadata-extraction diagnostics. A warnings-as-errors universal Release passes for `x86_64 arm64`; its only warning is the expected App Intents metadata-extraction skip. The installed executable is byte-identical to that Release product.

Lance completed hands-on review and accepted the Edit Places checkpoint on September 3, 2026, including its visual treatment, Make Home behavior, management actions, and dismissal behavior. Complete M10.5 acceptance, commit, push, M10.6, M10.7, and M11 remain separate gates.

final result: accepted

---

# M10.5 Worlds management accepted checkpoint

Worlds management now uses Meridian's accepted deep-ink surface and supporting-screen hierarchy. The active World owns the left identity gutter with a check and `ACTIVE` label. Inactive Worlds have a clear `Switch to` action; Rename stays labelled; Delete is a restrained trash icon with the Personal World visibly protected. `New World` is the only footer action, and the create/rename editors share the same dark surface and dismissal conventions as the accepted management sheets.

The active row now uses its former empty action slot as the next meaningful step: `Add Places` for a newly created, Home-only World and `Edit Places` thereafter. It hands off to the existing Edit Places sheet only after Worlds closes, works from both the compact and expanded entry points, and focuses `Add Places` after creation without forcing the next screen open.

Windowed native verification on Hooli confirmed the compact-panel path through `Add Places` into the existing Edit Places sheet for the same active World. The action fits the row without crowding Rename or Delete. Forty-two focused tests, all 153 tests, and the universal warnings-as-errors Release build passed; Lance's hands-on visual acceptance remains open.

Manual World reordering is deliberately absent. It changed only menu presentation and did not justify a persistent control on every row. Personal stays first; additional Worlds retain stable creation or import order. Keyboard up/down still moves manager selection without changing the collection. The row-level switch action, protected Personal World, rename, delete, and `New World` flows remain unchanged. The previous candidate evidence is `.build/review/m10-5/worlds/03-final-worlds-manager.jpeg`; final evidence must be refreshed after the simplified row is verified natively. The simplified implementation passed 41 focused tests, the complete 152-test suite, and a clean universal warnings-as-errors Release build.

Focused verification passed 44 tests; the complete suite passed 151 tests; and the clean warnings-as-errors universal Release passed for `x86_64 arm64` with only the expected App Intents metadata skip. Five settled manager-open samples measured 0.0% CPU, about 158 MiB RSS, and zero TCP sockets. On September 4, 2026, Lance completed hands-on review and accepted the Worlds checkpoint, including World creation, the Add/Edit Places continuation, switching, stable Personal-first ordering, management actions, the more prominent selector, and the final Globe-label collision correction. S08 Final QA is complete; M10.5 remains in progress and uncommitted.

---

# M10.5 Globe label stability and World selector

The shared World control is now deliberately more visible in both the compact panel and expanded window as `WORLD · NAME`, while retaining the native menu disclosure, keyboard behavior, and accessibility semantics. The expanded control is 42 points high; the compact treatment is 40 points within its 52-point header. Native windowed inspection confirmed that both short and long World names remain legible without compressing the adjacent controls.

Globe marker placement no longer treats selection as a reason to rerun label winners. A marker's side and visible state persist while it remains front-facing; drag and focus animation freeze those decisions, and an at-rest side change requires a material geometric improvement. All labels reserve their emphasized width from the outset, so bold selection has no layout side effect. Selection can reveal and raise a crowded marker, but it cannot hide an already visible neighbour. A repeated Paris/Mum-London selection regression locks that behavior while the initial collision test continues to suppress genuinely crowded new labels. The exact installed Release also kept both labels visible through a repeated Mum/London → Paris → Mum/London native selection cycle.

Final verification passed 44 focused tests and all 157 tests, followed by a clean warnings-as-errors universal `x86_64 arm64` Release build. The only Release warning was the expected App Intents metadata-extraction skip. The exact installed Hooli executable matches the verified product at SHA-256 `7d1e71aeadc6a1c871e9b1e1d09c400fd53672504f553a75850d1f299fa8e208`. M10.5 remains in progress, uncommitted, and unpushed.

---

# M10.5 World Import accepted checkpoint

The old light paper preview has been replaced with one deep-ink import surface. The valid state presents the World name, complete ordered place list, meaningful non-duplicate labels, city and familiar season-aware timezone abbreviation, actual-home glyph, independent-copy explanation, and the single Import World action. Raw coordinates, full IANA identifiers, repeated label prefixes, and the non-editable World-preferences summary were removed from the presentation, not from the validated document model. Smaller geometry scrolls; the 820×660 preferred window keeps the representative five-place document and its useful trust details visible together.

The unsupported-document state was inspected natively and matches the same hierarchy. It says that Meridian did not import or change anything and uses `Close`; the valid transaction retains `Cancel`. Automated coverage continues to prove exact document round-trip, invalid/unsupported/oversized rejection, strict field validation, stable ordering, home identity, duplicate-name numbering, and independent IDs.

Focused verification passed 26 tests; the complete suite passed 160 tests; and the clean warnings-as-errors universal Release passed for `x86_64 arm64` with only the expected App Intents metadata skip. On September 4, 2026, Lance completed hands-on review and accepted the complete World Import checkpoint, including valid import, numbered duplicate handling, success/Done state, keyboard operation, long-name follow-through in the compact panel, and the final visual treatment. M10.5 as a whole remains open; nothing was committed, pushed, or advanced into a later milestone.

---

# M10.5 Share World candidate

The former ivory M9 attachment utility is replaced by one deep-ink Share World surface. Its hierarchy is deliberately short: purpose and quiet Close action, an exact visual preview, and one Share World action. File dimensions, decorative rules, generic paper treatment, the technical `Share Card and World` language, and the later-added disclosure footer no longer compete with the decision the sender is making. Close opens and reopens without automatic blue focus chrome while retaining Escape and deliberate keyboard focus.

The generated World Card now carries the accepted visual system into ordinary link or message previews: system-sans identity, Rajdhani clocks with tight periods, cyan, solar, live, forecast, and lunar semantic colour, deep ink, row-only dividers, and restrained Earth artwork. The dense native proof shows eight complete entries and an honest `+2 more`; the same output remains readable at 1600×1000, 800×500, and 400×250.

The current M9 export behavior is intentionally preserved behind the candidate. The standard macOS picker opens with exactly one image and one independent `.meridianworld` document. M10.6—not this surface pass—will replace the two-item delivery with one shared link and implement the read-only web presentation.

The share picker return path is also part of the visual contract. A retained picker delegate plus the picker menu's end-of-tracking notification clears macOS's restored first-responder state after the picker has actually closed, including Escape cancellation. Close therefore stays quiet both on initial sheet presentation and after opening and cancelling the picker. This does not suppress the standard blue indicator when the user deliberately reaches Close with the keyboard.

Focused verification passed 28 tests; the complete suite passed 162 tests; and the clean warnings-as-errors universal Release passed for `x86_64 arm64` with only the expected App Intents metadata skip. Windowed Hooli review covered representative and dense Worlds, close/reopen focus behavior, native picker presentation, Escape cancellation, the quiet returned Close control, and deliberate Tab focus. On September 4, 2026, Lance completed hands-on review and accepted the Share World checkpoint. S09 Final QA is complete. Nothing was committed, pushed, accepted for M10.5 as a whole, or advanced into a later milestone.

---

# M10.5 Settings/About candidate

The prior Settings surface was a small light grouped form that no longer belonged to the accepted Meridian system. The current candidate uses one deep-ink native window and limits itself to three necessary setting groups: Menu Bar, active-World Time & Weather, and Keyboard. The About destination owns the product name, version, promise, and the single Apple Weather attribution/legal link.

The setting controls write through their existing canonical owners. Menu-bar display and the global shortcut remain app-wide. Clock format, temperature units, and time-difference mode remain persisted per World and update every surface that observes the active World. Keyboard shows the current shortcut once in its recorder; the redundant Disable/Restore row is absent. Native focus effects are suppressed throughout Settings and About so returning from the Option–Space panel does not leave blue focus surrounds, while the controls remain keyboard-operable.

Windowed native QA on Hooli covered the final default geometry, both destinations, Weather attribution, and a reversible 12/24-hour change reflected immediately in Expanded Places. Final automated verification passed 50 focused tests, the complete 165-test suite, and the universal Release build. Lance accepted the Settings/About checkpoint on September 4, 2026.

# M10.5 final interface integration

The status item now uses a filled, semibold, 17-point Americas globe with Meridian cyan and blue native symbol layers. This is the largest treatment that remains balanced within the macOS menu bar; the system still owns spacing, hover/pressed feedback, and the full click target. The optional local-time and saved-place labels use 12-point medium monospaced digits, so adding useful context does not weaken the icon. Windowed inspection covered all three modes and the compact-panel-open state, then restored icon-only as the default.

The final pass did not redesign native alerts for their own sake. Loading, empty, unavailable, retry, Undo, confirmation, share-picker, sheet, activation, and transition states use the accepted deep-ink hierarchy where Meridian owns the surface and remain recognizably native where macOS owns the interaction. The time/daylight system was rechecked across live and explored moments, dawn/day/dusk/night, polar/unavailable solar results, forecast selection, 12/24-hour formatting, keyboard increments, and Return to Now. The cross-state suite passed 126 tests with zero failures. The recurring AppKit layout warning emitted when XCTest creates the SwiftUI test host predates this pass and is not emitted as a Swift compiler warning or Release-build warning.

The M10.5-only automatic review launcher and its forced standard-window geometry are removed. The complete suite passes 166 tests with zero failures, followed by a clean universal `x86_64 arm64` warnings-as-errors Release build. The installed product is byte-identical to that build and its visible compact panel settles at 0.0% CPU, about 119 MiB RSS, five threads, and zero Internet sockets. Current native evidence and logs are under `.build/review/m10-5/final-pass/`.

---

# M10.7 Living Clock static-scene integration

## Matched visual comparison

The accepted Deep Vapour rainy-twilight and cloudy-night panorama crops were inspected in the same comparison pass as their native Hooli renderings. The native aspect-fill treatment preserves the authored cloud structure and foreground-safe regions while adapting from the 2560×1080 catalogue crop to the installed window's wider usable aspect.

The first implementation pass failed this comparison because M10.5's separate engraved Sun/Moon and ornamental phase lines were still rendered over the new environmental plates. Those duplicates created oversized circular forms that did not exist in the accepted sources. The compositing rule now suppresses legacy celestial and ornamental overlays whenever a known 30-state scene is active, while retaining the entire neutral phase treatment for unavailable or unknown weather.

Corrected representative captures cover clear day, day storm, day low visibility, rainy twilight, cloudy night, and night ice/wintry states. Day keeps dark foreground type over the luminous plates; twilight and night retain the accepted warm light hierarchy. No scene contains generated text, controls, logos, labels, or interface chrome. The supporting-place rail remains readable and directly interactive without adding a second navigation surface.

## Interaction and responsive disposition

- The feature begins at the canonical Home and follows saved order at a 60-second cadence.
- A 1.2-second opacity dissolve changes the complete environment and foreground together; Reduce Motion removes the animation.
- Every visible supporting reading is a direct place button. Native testing confirmed an immediate Vancouver-to-Tokyo selection and an automatic Vancouver-to-London advance.
- Hover, keyboard focus, hidden-window state, and time exploration pause automatic advance.
- The existing compact, landscape, panorama, and accessibility compositions remain responsible for foreground reflow; the plate uses aspect-fill and clipping rather than scaling one fixed canvas.
- Unknown or unavailable weather uses the neutral phase scene, so the interface never communicates a false environmental condition.

## Remaining acceptance boundary

The integrated files are the approved proof-resolution sources. Lance's compact, landscape, maximum-window, dense-World, and accessibility hands-on review remains open, as does faithful production-resolution preparation. Gate C motion has not begun.

final result: passed

---

# M10.7 Living Clock scene typography and legibility

## Sources and normalized comparison

The visual source is the accepted 1672×941 Deep Vapour scene catalogue together with the accepted M10.5 Living Clock foreground hierarchy. Native evidence was captured through windowed Hooli Screen Sharing at 1776×768; the scene/native comparisons normalize both sides to the same 883×337 content crop. The final comparisons are `.build/review/m10-7/legibility/18-day-clear-source-native.png`, `19-day-storm-source-native.png`, and `20-twilight-rain-source-native.png`. The old installed Release and final night treatment are paired in `17-night-before-after.png`. Temperature-first clear-day and exact-Release proofs are `21-day-clear-temperature-first.jpeg` and `22-exact-release-temperature-first.jpeg`; exact-Release responsive proofs are `23-exact-release-resized.jpeg` and `24-exact-release-compact.jpeg`.

## Findings and corrections

- The first refinement used broad feathered dark washes behind the hero and supporting rail. Clear day became visibly gray and foggy, so this was a P2 mismatch with the luminous source and the layer was removed completely.
- An intermediate storm-day proof used light type. The lower supporting readings lost contrast against the bright cloud base, so this was a P2 legibility issue. Every day family now uses deep-ink foreground type; twilight and night use warm ivory with only a two-point glyph shadow.
- Environmental scenes keep one stable leading hero instead of moving it by solar phase. The time, identity, weather, and solar lines read as one intentional group without competing with the background.
- Hero and supporting weather readings now lead with temperature, keep the WeatherKit symbol beside it, add a quiet separator, and end with the exact condition or state. The ordering is identical at both hierarchy levels.
- Weather and solar wording remains neutral. Colour is confined to the small semantic symbols, preventing orange body copy from fighting bright skies.
- The source plates are unchanged and remain full-bleed. No opacity veil, panel, pill, backdrop, divider, or generated UI is present.
- Native panorama checks for clear day, storm day, rainy twilight, and cloudy night show no clipping, overlap, unreadable text, or displaced hero. Exact-Release largest, resized, and compact checks preserve the temperature-first ordering and stable leading anchor. The responsive layout remains owned by the existing compact, landscape, panorama, and accessibility decisions.

No P0, P1, or P2 visual issues remain in the scoped text-treatment pass.

final result: passed

---

# M10.7 icon roles and Globe rail balance

Living Clock's supporting-place phase glyphs now use the scene's neutral secondary foreground instead of inheriting a featured-scene accent/celestial pair. WeatherKit symbols remain native multicolour, real solar data retains amber/cool-blue semantics, and selection is expressed by the existing scene-accent underline. The corresponding Globe marker uses an accent selection ring around a solar/lunar daylight dot; World Import uses accent for Home identity instead of borrowing solar amber.

The Globe detail hierarchy is vertically centred beside Earth whenever its natural content height fits the rail. A compact window retains the 30-point safe inset and scrollable overflow. Windowed Hooli inspection covered the large balanced composition and the constrained fallback; neither treatment changes the globe renderer, atmosphere, detail hierarchy, or information content.

---

# M11 Mondo globe mark integration

## Source and placement

The accepted 1254 x 1254 transparent day-and-night globe remains byte-identical to Lance's selected source. Deterministic derivatives now cover the complete macOS icon catalogue, About, favicon, Apple touch icon, and each of the three website acquisition buttons. The accepted menu-bar SF Symbol and World-specific social preview were deliberately left alone.

## Rendered review

The live local landing page was inspected in the Codex in-app browser at the opening, Mac-benefits, and closing acquisition placements. Each button uses the same real globe asset, 38-point desktop mark, 18-point semibold label, 62-point minimum height, balanced left/right padding, and preserved accessible name. The mark remains legible against the teal button without crowding its label; all three placements match.

The interactive viewer header now pairs the Mondo wordmark with the real globe asset rather than the former blue marker glyph. Places and Globe were inspected at the rendered desktop size; the 26-point mark is balanced with the 22-point wordmark, and the narrow layout steps both down without changing the lockup. Lance accepted the rendered result.

The source and every derivative report genuine alpha. The native asset catalogue contains the required 16, 32, 128, 256, and 512 point macOS slots at 1x and 2x. Xcode compiled the catalogue into `AppIcon.icns` with no asset warnings, the built application identifies `AppIcon` in both icon metadata keys, and About now presents that same application icon instead of a separate symbol.

## Verification

- Web format, 63 unit tests, production build, and 39 focused browser checks across Chrome, Firefox, and WebKit: passed.
- Native complete suite: 186 tests passed with zero failures.
- Clean universal Release with Swift warnings treated as errors: passed for `x86_64 arm64`.
- Release diagnostics: the single expected App Intents metadata-extraction skip; no icon or Swift warnings.
- Responsive CTA sizing is explicitly covered at the existing narrow breakpoint; direct narrow native icon inspection remains part of Lance's M11 hands-on acceptance.

No P0, P1, or P2 issues remain in the implemented identity-mark slice.

final result: passed
