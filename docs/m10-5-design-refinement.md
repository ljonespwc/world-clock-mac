# M10.5 design refinement — visual identity and interaction finish

**Status:** Accepted and complete on September 4, 2026 after every implemented product surface completed its native checkpoint, coverage-ledger QA, final integration verification, and Lance's hands-on approval. M10.6 is next and has not begun.

**Position:** M10.5 follows accepted M10 and must be accepted before M10.6 shared-web and M10.7 Living Clock scene work begin; both later milestones must be accepted before M11 App Store release-candidate work begins.

## Purpose

Turn the complete, working Meridian product into one visually coherent, cinematic, exceptionally considered Mac application. This is a creative refinement milestone, not a feature milestone. The accepted clock, World, weather, time-travel, globe, Living Clock, sharing, persistence, and accessibility behaviour remains intact unless visual review exposes a concrete usability defect that Lance separately approves correcting.

The ten Solar Almanac studies in `docs/visuals/` remain useful directional references, not final specifications. The current native application is the design surface. Accepted globe atmosphere, deep ink background, marker geometry, and home halo remain constraints. The cinematic Living Clock Sun and Moon remain M10.5's working foundation; Lance has reopened its final environmental background for the separate M10.7 weather-scene milestone.

M10.5 must finish Living Clock's foreground presentation before that experiment: typography, information hierarchy, controls, responsive geometry, time travel, accessibility, home weather, and smaller-place time-and-weather readings. It must not start the later-expanded 30-state scene catalogue, featured-place timer, generated background production, or video playback.

## Visual-system lock — September 3, 2026

Lance explicitly accepted the complete Expanded Places surface: its layout, iconography, colour, typography, spacing, weather treatment, daylight lanes, selection model, and Shared Time Travel presentation. That native result is now the first durable M10.5 visual anchor.

- `docs/design/expanded-places-anchor-native.png` is the accepted native reference. It must not be silently replaced after a regression.
- `docs/design/expanded-places-direction-reference.png` preserves the high-resolution art-direction study that informed the native result, but it does not override accepted native behavior or geometry.
- `docs/visual-system.md` records the shared character, exact tokens, typography, icon language, component boundaries, screen-specific geometry, propagation order, and regression gate.
- `MeridianVisualStyle.swift` owns only accepted reusable colours and clock treatment. `ExpandedPlacesStyle.swift` retains the hero, artwork, and screen geometry. `MeridianNavigationStyle.swift` retains reusable toolbar interactions.
- `ClockTimeText` receives Meridian's two-point period gap explicitly; it no longer infers that accepted spacing from the mere presence of any custom font.
- Contract tests protect the clock face, AM/PM gap, fixed hero height, horizontal and row insets, and ruler spacing.

The token extraction deliberately produced no aesthetic revision. Matched native inspection found no P0, P1, or P2 regression in typography, colours, imagery, spacing, iconography, copy, or interaction hierarchy. Verification passed two focused contract tests, the complete 133-test suite, and a clean universal warnings-as-errors Release build on Hooli. Five settled samples of the installed window measured 0.0% CPU, about 132 MiB RSS, seven threads, and zero Internet sockets. Supporting surfaces are not bulk-restyled by this lock.

## Compact-panel checkpoint — accepted September 3, 2026

The compact panel now carries the accepted Expanded Places system without copying the expanded composition. It uses one continuous deep blue-charcoal surface; Rajdhani clocks with a tight AM/PM gap; tracked sans place hierarchy; filled multicolour weather symbols; compact solar/lunar lanes; cyan, green, periwinkle, and warm-solar semantic accents; quiet row dividers; and explicit labelled actions.

The standard panel measures its complete layout against the active display. It prefers the full home summary plus five complete remote rows and falls back to four rows on shorter displays. Worlds with additional places scroll only inside the remote ledger, preserving Open Meridian, Find Place, Living Clock, and Settings destinations. The active World selector, Share World, row selection, forecast exploration, Return to Now, actionable weather retry, keyboard traversal, and accessibility-size reflow retain their existing behavior and semantics.

The final simplification pass removes three pieces of compact-panel chrome that did not earn their space. The active World menu now uses the same text-only identity and single native disclosure chevron as the expanded window. Apple Weather attribution is absent from this panel; a clear product-level legal route remains required in Settings/About and must be confirmed before M11 release acceptance. Routine stale-cache refreshes no longer insert and then remove a transient footer, while genuine refresh failure and manual retry remain visible and recoverable. `Relative to home` remains the per-World everyday default; the existing UTC preference is preserved in Settings under `Time differences` instead of occupying the home hero. The obsolete compact-only segmented-control bridge was removed rather than left as dead code.

The row-density correction keeps the full date only in the home summary. Remote rows retain `Today`, `Tomorrow`, or the corresponding relative-day state but no longer repeat the local calendar date; their weather reading moves into that vacated lower-right position. The exact local date remains part of the row's VoiceOver description. Lance's nine-place review World was restored from UTC to the existing Relative to home preference, so compact and expanded rows share familiar values such as `HST −3h`, `EDT +3h`, and `BST +8h`. UTC remains available as the same low-cost persisted specialist option in Settings rather than creating different offset semantics between surfaces.

Native Hooli review covered live and UTC modes, a nine-place density/scroll proof, selected rows, future exploration and return, stale weather, all footer destinations, standard keyboard focus, and accessibility-size/reduced-motion/increased-contrast presentation. The final simplification pass additionally covered three repeated healthy-panel openings, the Settings preference, compact and expanded UTC propagation, and restoration to Relative to home. Focused verification passed 60 tests with zero failures, the complete suite passed 136 tests with zero failures, and a clean universal `x86_64 arm64` warnings-as-errors Release build passed. The visible compact Release then sampled 0.0% CPU five times, approximately 140 MiB RSS, seven threads, and zero TCP sockets. Matched evidence is under `.build/review/m10-5/compact-panel/`, and the detailed visual record is in `design-qa.md`.

The subsequent row-density correction repeated the 60 focused tests, all 136 tests, and the clean universal warnings-as-errors Release build. The installed Release was inspected with the nine-place World in Relative to home mode; the repeated dates are absent, weather is right-aligned, and the visible remote offsets match the expanded presentation. Evidence is under `.build/review/m10-5/compact-panel/row-cleanup/`.

The initial height refinement selected the visible-row count from the panel's measured fit rather than a fixed display-size guess, but it retained a 112-point minimum-row budget. Lance's live switch to `Five Places Across the Day` exposed the resulting defect: the earlier rows expanded to their natural content height while the four-row viewport stayed at its smaller arithmetic height, cutting off Ava's daylight lane. The final correction gives every standard row one consistent 128-point height that contains all three information bands, and the viewport now budgets that same value. Hooli's 1,480-point visible display fits five complete remote rows with the action rail still visible; the deterministic boundary test confirms the four-row fallback when that five-row panel would exceed the available height.

The natural-row correction repeated 60 focused tests, all 136 tests, and the clean universal `x86_64 arm64` warnings-as-errors Release build. There were no Swift compiler warnings. Each Debug test build emitted nine Xcode packaging warnings that pre-signed XCTest support binaries were not stripped and two App Intents metadata warnings because neither target has an AppIntents dependency; the Release build emitted only the single App Intents metadata warning. The exact installed Release was inspected through windowed Screen Sharing in both Worlds: Ava's complete daylight lane is visible in the four-remote-row World, and Amara's complete daylight lane is visible in the five-remote-row viewport. Evidence is under `.build/review/m10-5/compact-panel/natural-row-height/`.

The compact World selector now uses the expanded selector's exact 34-point rounded container, eight-point corner radius, resting fill, and one-point hairline. Native probing showed that styling alone did not remove the blue rectangle: the panel presented before its intended canonical-row focus could attach, so AppKit left first-responder focus on the World menu; changing Worlds also retained a row focus identifier from the previous World. The final correction clears that stale identifier and restores the canonical row focus after the new panel or World content mounts. The native menu remains keyboard-reachable and accessibility-labelled, while ordinary selection and close/reopen paths retain only the persistent rounded border. Final verification passed 23 focused style and native-interaction tests and all 136 tests, followed by a clean universal `x86_64 arm64` warnings-as-errors Release build with no Swift warnings. The clean focused Debug run emitted nine Xcode signed-test-binary stripping warnings and two App Intents metadata warnings; the subsequent complete Debug run emitted only the two metadata warnings, and Release emitted only its single metadata warning. Evidence is under `.build/review/m10-5/compact-panel/world-menu-border/`.

Lance completed hands-on functional and visual review and accepted this compact-panel checkpoint on September 3, 2026. The final compact contract is now recorded in `docs/visual-system.md`, S02 is final, and the accepted native reference is `docs/design/compact-panel-anchor-native.jpeg`. This accepts only the compact-panel checkpoint: it does not close M10.5, authorize a commit or push, select the next surface, or begin M11.

The September 4 long-name polish preserves that accepted composition while using its remaining horizontal slack more deliberately. The compact place-identity column increases from 138 to 160 points without reducing the clock or relative-day columns. Names may scale only to 88% before retaining a one-line trailing ellipsis; hovering the visible name or subordinate city reveals its complete text, while VoiceOver continues to announce the full identity. In the header, the contextually redundant `Share World` shortens to the single-line `Share`, allowing the protected one-line World selector to retain its existing scale behavior. Windowed inspection of `TOYO CREW` confirmed that `DISNEYLAND RESORT` and `DISNEYLAND PARIS` now fit, while the unusually long Club Marrakesh label truncates cleanly instead of displacing time or weather. Thirty-two focused style/native-interaction tests and the complete 160-test suite pass, followed by a clean universal warnings-as-errors Release build whose only warning is the expected App Intents metadata skip.

The same native pass exposed a separate long-World-name geometry defect. The compact Menu's horizontal `fixedSize` overrode its intended 205-point label bound; `NINE PLACES AROUND THE CLOCK` widened the internal stack beyond the fixed 460-point panel and SwiftUI centered that overflow, visually consuming the left inset across every row. Removing only that override makes the existing bounded label scale and truncate inside its control instead of resizing its parent. Matched windowed inspection confirms that `MY PEOPLE` and `NINE PLACES AROUND THE CLOCK` now retain the same balanced 16-point content insets. Thirty-two focused tests and all 160 tests pass, followed by a clean universal warnings-as-errors Release build.

## Globe checkpoint — accepted September 3, 2026

The Globe now carries the accepted deep ink blue-charcoal surface continuously through the native title bar, shared toolbar, Metal canvas, and place-detail rail. The former Metal-only gray-blue radial gradient and noise field are removed, and the structural divider between the canvas and detail rail is gone. One shared sRGB surface definition supplies SwiftUI and AppKit directly and supplies Metal through its linearized equivalent, preventing three visually similar but independently tuned backgrounds from drifting apart.

This is a surrounding-presentation change, not a redesign of the Globe. The accepted Earth textures, localized blue atmospheric halo, rim light, day/night lighting, marker geometry, home halo, label positioning, rotation, zoom, selection, and render-on-demand behavior remain intact. The detail rail adopts the accepted sans typography, Rajdhani clock treatment, semantic colours, filled multicolour weather presentation, quiet controls, and omission of operational-screen Apple Weather attribution.

Native windowed review covered ordinary and wider layouts plus direct saved-marker and label selection. The settled visible Globe sampled 0.3% CPU five times, approximately 185 MiB RSS, seven threads, and zero TCP sockets. Early candidate evidence is `.build/review/m10-5/globe/01-seamless-globe-new-york-selected.jpeg`; the accepted native reference is `docs/design/globe-anchor-native.jpeg`.

The subsequent detail-rail refinement removes duplicate Find Place and Edit Places actions because the shared toolbar already owns both destinations. The final scroll-safe hierarchy contains one local identity block followed only by Weather and Daylight. The clock carries one quiet timezone abbreviation; relative day, relationship to home, and latitude/longitude stay near the identity. Saved custom labels follow the canonical city parenthetically, while unsaved search-result names remain intact. Full timezone names, IANA identifiers, a duplicate Place section, and the redundant live `Current weather` label are absent.

Daylight uses the direct pair `In daylight` and `In darkness`, followed by one subordinate relative transition and the exact sunrise/sunset times. The transition advances to the next civil day's sunrise after sunset and handles polar or unavailable conditions honestly without adding a timer or polling path. Lance completed hands-on visual review and accepted the Globe checkpoint on September 3, 2026. Final evidence is under `.build/review/m10-5/globe-detail/`, with `docs/design/globe-anchor-native.jpeg` as the durable reference. Twenty focused tests and the complete 142-test suite passed, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build whose only warning was the expected App Intents metadata-extraction skip. Personal and Hooli changed files are byte-identical. This accepts only the Globe checkpoint: it does not close M10.5, authorize a commit or push, select the next surface, or begin M11.

## Working method: structured but deliberately flexible

M10.5 is organized as a coverage ledger, not a waterfall. Work may move among screens or among global concepts such as naming, typography, colour, weather symbols, controls, and motion whenever that produces a better comparison.

The recommended flow is:

1. Capture a deterministic native baseline of the current product and populate the coverage ledger.
2. Establish a small number of high-level identity directions: name, personality, palette, typography, icon language, material, and motion character.
3. Test each promising global direction on representative anchor surfaces before rolling it through the app. The compact panel, expanded Places view, Globe, and Living Clock are the anchors.
4. Refine individual surfaces and components in any useful order, recording decisions and unresolved relationships as work moves between them.
5. Run a whole-product coherence sweep and the complete state/size/accessibility regression matrix.
6. Remove rejected experiments, temporary selectors, duplicated styling, and review-only assets before acceptance.

This sequence is guidance, not a mandatory order. The only hard gates are:

- Capture the relevant before state before changing it.
- Do not roll a global visual choice everywhere until Lance has seen it on representative anchor surfaces.
- Keep experiments isolated and easy to remove; do not build a permanent theme engine for temporary comparisons.
- Record accepted decisions and rejected directions as the work evolves.
- Resolve or explicitly waive every item in the coverage ledger before M10.5 acceptance.

## Creative tracks

These tracks may proceed independently or overlap.

### Identity and brand

- Final product name and naming lockup.
- Application icon, menu-bar symbol, document icon direction, and recognizable visual signature.
- Product personality: cinematic, calm, precise, human, native, and free of generic dashboard styling.
- Voice and microcopy for controls, states, explanations, errors, and empty views.

### Global visual system

- Core and semantic colour palette across light, deep-ink, daylight, twilight, night, weather, selection, focus, warning, stale, and unavailable states.
- Typography roles for hero time, row time, city/person name, date, offset, weather, controls, supporting copy, and accessibility sizes.
- Spacing, alignment, grid, dividers, corner treatment, shadows, materials, and window composition.
- Shared control hierarchy for primary, secondary, quiet, destructive, disabled, selected, hover, pressed, and keyboard-focus states.
- A restrained motion language with purposeful transitions, meaningful feedback, and Reduce Motion equivalents.

### Information graphics and assets

- A coherent weather icon family and condition treatment.
- Daylight lanes, sunrise/sunset boundaries, celestial markers, current-time markers, shared scrubber, offsets, and forecast indicators.
- Home, selected, saved, unsaved, collision-suppressed, hover, and keyboard-focus marker treatments.
- World Card, share preview, import/document presentation, and any product-brand artwork.
- Image generation may be used to explore original icon or artwork directions. Adopted assets must be inspected in the real native slot, have clear ownership and provenance, and be delivered in an appropriate production format.

### Composition and affordances

- Button grouping, placement, labels, prominence, and acquisition targets.
- Discoverability and feedback for scrubbing, dragging, reordering, selecting, zooming, switching, retrying, sharing, and returning to Now.
- Responsive hierarchy across default, minimum, tall, wide, compact, and full-screen geometry.
- Removal of redundant explanation, generic scaffolding, accidental visual noise, and controls that compete with the primary purpose.

## Direction study 01 — expanded Places identity

**Status:** Black Ceramic with Ghosted Earth selected as the working visual reference; no production implementation or final system acceptance yet.

The first generated comparison used the expanded Places surface to test five deliberately different visual identities. The generated studies are exploratory references only and are not production assets.

### Lead direction

Use the **black ceramic precision** study (displayed as Option 1) as the foundation. It has the strongest modern-luxury character, clearest hierarchy, and most convincing expensive-watch restraint. Carry forward:

- A near-black blue-charcoal base, primarily flat and quiet rather than visibly glassy.
- Clean sans-serif typography throughout; do not retain the current heavy display serif as the product voice.
- Selective uppercase for compact structural labels, place names, timezone abbreviations, and controls—not for every line of copy.
- Natural sentence case or lowercase for weather descriptions and the full date.
- Smaller AM/PM text, optically aligned to the time numerals rather than matching their full size.
- Quiet timezone abbreviations for each place.
- Crisp, coherent weather and celestial iconography.
- Restrained green used semantically for live/current/Today/Return-to-Now states, not as a general decorative accent.
- The strong Find Place and Edit Places actions and the clearly separated sunrise/sunset information.

### Elements to borrow

Borrow selectively from the **sapphire atmospheric** study (displayed as Option 2):

- A subtle partial Earth hemisphere as an atmospheric brand signature in the expanded hero area.
- A barely perceptible sapphire or blue-black depth treatment confined mainly to the hero field, fading into flatter rows.
- The luminous solar treatment and especially clear weather icon family.

The Earth must remain subordinate to the time and solar information: low contrast, noninteractive, outside critical text, and hidden or simplified when width, text size, or contrast requirements demand it. It must not introduce another live globe renderer, animation loop, or timer. Do not repeat it throughout list rows or the compact panel merely for decoration.

### Rejected directions

- **Cool white precision** (Option 3): structurally clean, but the white/blue/orange palette felt cold and bland.
- **Midnight editorial** (Option 4): the heavy serif and gold treatment felt too traditional and is not the desired product voice.
- **Optical modernism** (Option 5): the colour system was strongly disliked.

### Next comparison

The next visual study should combine Option 1's typography, hierarchy, and restraint with only the best atmospheric ingredients from Option 2. Compare three controlled variants of the same screen and content: an almost-flat black treatment with a ghosted Earth, a restrained sapphire hero fading into black rows, and a blue-black ceramic treatment with only a small Earth limb. This is a comparison of Earth prominence and depth—not permission to reopen the accepted globe or Living Clock visual treatments.

### Comparison result and icon realization

Lance selected the **Black Ceramic with Ghosted Earth** result from the second comparison as the strongest working direction. The quiet Earth image, near-flat black ceramic field, controlled colour, compact uppercase structure, smaller AM/PM, and clear solar/weather hierarchy should drive the first native experiment. The generated frame remains art direction rather than an asset sheet or pixel specification.

Realize the icon language as a coherent native system:

- Use SF Symbols for navigation and utility concepts such as Places, Globe, Find Place, and Edit Places, choosing one consistent weight, scale, and optical alignment.
- Continue accepting WeatherKit's supplied SF Symbol names for condition accuracy. In expanded Places, request their filled variants and preserve Apple's native multicolour layers so clouds, precipitation, solar, lunar, and mixed conditions keep their intended visual mass and semantic colour.
- Use SF Symbols and the existing lunar-phase symbols for sunrise, sunset, daylight-lane, and current celestial states. Give them one related solar-glyph treatment: the same optical grid and stroke character as weather, with warm solar and cool lunar semantic colour.
- Keep weather and solar glyphs visibly related but not identical. Weather communicates a condition; the far-right solar summary and daylight lanes communicate time and light state.
- Audit the complete real WeatherKit condition set in native sizes before drawing anything custom. Create a custom vector only for a demonstrated symbol gap; do not turn the generated raster mockup into bitmap icons or build a new icon library by default.

The ghosted Earth may later be tested as one approved static image with phase-aware tint, opacity, or luminance for day, twilight, and night. Any such study must use the existing canonical selected instant and home solar phase, remain subtle and static, preserve contrast, and add no second globe renderer, animation cadence, or alternate state owner.

## Anchor execution plan — expanded Places

The expanded Places view is the first M10.5 anchor surface. Finalize it to a screen-level acceptance gate before carrying its visual language elsewhere. The selected **Black Ceramic with Ghosted Earth** frame is the visual target; the existing product remains the functional authority.

**Visual direction locked — September 3, 2026.** Lance accepted the expanded Places anchor after the final filled-weather-symbol pass. Its palette, typography, hero, rows, navigation, daylight lanes, shared ruler, selection treatment, personal-label hierarchy, and icon language are now the production direction to propagate deliberately to supporting surfaces. Final cross-state QA remains part of M10.5 and may correct defects, but should not casually reopen this accepted aesthetic.

### 1. Freeze a matched comparison set

- Preserve the selected generated frame as the named visual reference for this study.
- Capture a fresh native baseline on Hooli from the exact review application at the normal 1,120×820 window size with the standard five-place World, live selected instant, current weather, and Places selected.
- Capture additional baseline evidence at the supported minimum size, a wide size, one accessibility text size, and an exploring instant. Use the same content and selected instant for before/after comparisons wherever possible.
- Store transient comparison artifacts under ignored `.build/review/m10-5/expanded-places/`; keep durable conclusions in the eventual `docs/m10-5-review.md`.

### 2. Reconcile the visual mock with the real product

Create a zone-by-zone gap ledger before changing implementation:

| Zone | Compare and resolve |
| --- | --- |
| Window and toolbar | Title bar, World identity, Places/Globe selection, Find Place, Edit Places, spacing, focus, hover, and native window behaviour. |
| Home hero | Hierarchy, modern sans typography, selective uppercase, small AM/PM, full date, weather, live/exploring identity, Return to Now, sunrise/sunset, and ghosted Earth placement. |
| Place rows | City/person labels, home and selected states, local time, AM/PM, relative day, timezone abbreviation, offset mode, weather, separators, alignment, density, and row hit target. |
| Daylight lanes | Hour labels, dawn/day/dusk/night, current or forecast marker, sunrise/sunset symbols, lunar phase, scrub affordance, focus, drag, and keyboard adjustment. |
| Shared controls and footer | From home/From UTC, shared time-travel ruler, distance from Now, WeatherKit attribution, stale/unavailable/retry states, and any required overflow or scrolling. |

The mock must not silently remove accepted behavior. In particular:

- Preserve the one canonical selected instant and the existing minute-boundary live-clock cadence. The seconds shown in the generated frame are visual-generation residue, not a new product requirement.
- Preserve shared time travel, Return to Now, From home/From UTC, 12/24-hour and unit preferences, WeatherKit state and legal obligations, complete keyboard operation, VoiceOver meaning, and adaptive layout.
- Decide the final placement and presentation of functions absent from the mock; do not hide them merely to achieve visual similarity.
- Treat the provisional Meridian name separately from this screen's visual acceptance so a later naming decision does not force layout rework.

Lance does not want a visible Apple Weather attribution block on the expanded Places screen. Checkpoint A therefore removes that screen's existing bulky attribution treatment while preserving weather, stale/retry state, and every weather interaction. Before M10.5 or M11 release acceptance, the app still requires a clear compliant Apple Weather trademark and legal-link location outside this screen; that placement remains an explicit open design/legal item rather than being silently discarded.

### 3. Establish isolated ownership

- Keep `WorldSurfaceView.swift` responsible for the standard-window shell, toolbar, view switching, and sheet routing.
- Keep `ExpandedClockSurface.swift` responsible for expanded Places composition and state wiring.
- Keep shared clock content in `ClockPresentationComponents.swift`, weather state and glyph presentation in `WeatherPresentation.swift`, and daylight/scrub graphics in `TimeTravelControls.swift`.
- Introduce at most one small, focused expanded-Places visual-style owner for the experimental colours and typography metrics. Do not replace `MeridianPalette` globally, add a generic theme framework, or restyle other surfaces accidentally.
- Reuse the existing state and components. Extract a new component only when it has a clear visual or behavioral responsibility and materially improves the current file boundary.

### 4. Build in coherent visual passes

Implement the anchor screen in this order where practical, while allowing local iteration:

1. **Foundation:** near-black blue-charcoal surface, contrast roles, hairline separators, spacing grid, and the broad hero-versus-rows composition.
2. **Typography:** system-native modern sans roles, selective uppercase, monospaced numerals where needed, smaller optically aligned AM/PM, quiet timezone abbreviations, date and weather casing, truncation, and accessibility scaling.
3. **Hero:** home hierarchy, solar summary, static ghosted Earth asset and crop, Find Place/Edit Places balance, and live versus exploring treatment. Begin with one static night-leaning Earth treatment; reserve phase-aware tint/opacity for a separate follow-up comparison after the base composition works.
4. **Rows:** column alignment, density, selected/home signals, weather/temperature hierarchy, timezone and offset presentation, and stable behavior for long city or personal labels.
5. **Icon system:** consistent SF Symbol weight, size, alignment, hierarchical colour, WeatherKit condition coverage, and related-but-distinct solar and lunar treatment.
6. **Time graphics and controls:** daylight lanes, markers, scrub affordance, shared ruler, offset controls, weather footer, and visible hover/focus/pressed/disabled feedback.

Do not polish isolated details while the composition is unresolved. Each pass should leave the screen internally coherent and runnable.

### 5. Review at three meaningful checkpoints

- **Checkpoint A — identity:** native normal-size screen with the foundation, typography, hero composition, and provisional Earth treatment.
- **Checkpoint B — information system:** completed rows, weather and celestial glyphs, daylight lanes, timezone/offset treatment, and shared controls.
- **Checkpoint C — behavior and resilience:** matched captures for live and exploring states, weather failure/recovery, dense content, minimum and wide geometry, accessibility text, increased contrast, keyboard focus, and representative hover/pressed/disabled states.

At each checkpoint, compare the selected reference and native render together at matched geometry. Record visible discrepancies and classify them as functional defects, visual-system mismatches, intentional native adaptations, or generated-image artifacts. Resolve material issues before advancing; do not require Lance to review every mechanical micro-adjustment.

#### Checkpoint A review record

The first native identity pass is implemented only on the expanded Places surface:

- The screen now uses a near-black blue-charcoal foundation, quiet separators, modern system sans typography, selective uppercase place labels, smaller AM/PM, and compact timezone abbreviation plus offset context.
- A single static transparent Earth asset sits behind the home hero as subdued atmosphere. It is input-transparent, accessibility-hidden, and introduces no renderer, timer, network request, or new state owner.
- Weather conditions, retry state, offset modes, shared time travel, Return to Now, accessibility meaning, and keyboard behavior remain wired to the accepted product state. The visible Apple Weather attribution block is intentionally absent from this screen; compliant product-level placement remains unresolved outside this checkpoint.
- The Globe presentation retains its existing light shell and accepted renderer. The experimental styling is owned by `ExpandedPlacesStyle.swift` and is applied only when the standard window is showing Places.
- The generated reference is directional rather than literal: its seconds are discarded, while the native screen preserves the accepted minute clock; its roomier row treatment is deferred to Checkpoint B so identity can be judged before the information system is rebuilt.

The matched visual evidence is under `.build/review/m10-5/expanded-places/`. Final-source Hooli verification passed 127 tests and a universal `arm64 x86_64` Release build with Swift warnings treated as errors. The only build warning was the existing App Intents metadata-extraction skip. Five settled samples of the open review screen measured 0.0% CPU, about 129 MB RSS, and zero established Internet sockets. The work remains uncommitted and unpushed.

#### Checkpoint A typography and hero correction

- Expanded time numerals now use Rajdhani Light only, chosen for its thin, squared watch-face geometry. Labels, dates, controls, timezone context, and every other surface remain on the native system sans family.
- `Rajdhani-Light.ttf` is sourced from the official Google Fonts repository under the SIL Open Font License 1.1. The bundled font SHA-256 is `140e9f13af69538161c5780fcf7f81594c069aea887e7bffd417ae1c641213c3`; its bundled license SHA-256 is `f62ef357d3a1c3d27edd35a6e1ba350e8a8d13499797964eeadefbf0b3b15d1f`.
- The static Earth is substantially larger and intentionally clipped by the hero, exposing approximately its upper third to half on the far right. Its subdued screen-blended opacity keeps the sunrise and sunset summary legible.
- Expanded weather symbols retain Apple's native semantic colour and use filled variants for stronger visual mass. This remains presentation-only and does not alter WeatherKit state or condition selection.
- The corrected native result is paired with Lance's selected frame in `.build/review/m10-5/expanded-places/08-reference-vs-native-corrected.png`. The updated Hooli pass completed 9 focused weather-presentation tests, 128 complete tests, and a clean universal `arm64 x86_64` warnings-as-errors Release build. The only Release warning remained the expected App Intents metadata-extraction skip. The visible review app settled at 0.0% CPU, about 61 MB RSS, five threads, and zero established TCP sockets.
- The second hero pass removes condition-driven row washes and the separate hero gradient so the toolbar, hero, rows, ruler, and footer share one blue-charcoal canvas; only the canonical selected-row treatment may differ. The hero now restores the reference's `NOW IN` hierarchy, enlarges the place, time, period, and full date with year, removes visible hero weather, and presents only larger two-line sunrise and sunset details using the active 12/24-hour preference.
- The first row-system pass lowers the hero solar block to align with the date, moves the home glyph into a fixed leading gutter, widens the place column, stacks relative day above timezone/offset context, enlarges weather, and adds lunar endpoints plus restrained hourly star ticks to expanded night lanes. Compact layout and accepted offset behavior remain unchanged.
- Native Hooli review confirmed the full Vancouver label, non-displacing home gutter, stacked status context, enlarged weather hierarchy, lowered solar summary, and intact lane geometry. The matched comparison is `.build/review/m10-5/expanded-places/14-reference-vs-row-system.png`. Fourteen focused solar/weather tests and the complete 128-test suite passed, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; the only Release warning was the expected App Intents metadata-extraction skip. Personal and Hooli changed-file manifests remain byte-identical, and this checkpoint remains uncommitted and unpushed.
- The second row-system pass replaces Foundation's numeric `GMT+1`, `GMT+9`, and similar fallbacks with familiar date-aware abbreviations such as BST, JST, and NZDT. Expanded row times become the dominant secondary element and drop their redundant local-date caption; weather symbols and temperatures increase one restrained step while condition copy stays unchanged. The hero solar summary moves closer to the right rail. These are expanded-Places presentation changes only: compact rows, canonical instants, offsets, weather state, and accessibility descriptions remain intact.
- Native comparison `.build/review/m10-5/expanded-places/17-reference-vs-row-pass-2.png` confirms the corrected abbreviations and revised hierarchy at the same representative state. Nineteen focused time/weather tests and the complete 129-test suite pass, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; the only Release warning is the expected App Intents metadata-extraction skip.
- The ruler-cleanup pass removes the visible keyboard legend while retaining its keyboard and VoiceOver guidance, enlarges the central Now label, and keeps the dynamic distance beside `Shared time travel`. Native tracing confirms that dragging any place lane already updates the one canonical selected instant, every row, the ruler marker, and its `hours ago` or `hours from now` status together. Temperature units are tightened typographically (`22°C`). The standard expanded opening height is now 920 points so its five-place composition and complete ruler fit without manual resizing when the display permits; smaller displays clamp safely and users can still resize afterward. Worlds with additional places scroll inside the rows region while the hero and shared time-travel controls remain anchored and visible. While exploring, the compact `Return to Now` button is centered directly above the ruler's `Now` marker instead of occupying the home hero; it disappears in live mode and retains Command–R and accessibility support.
- Final native evidence is `.build/review/m10-5/expanded-places/20-native-live-ruler-crop.jpeg` and `21-native-exploring-ruler-crop.jpeg`; matched source comparisons are `22-reference-vs-final-live.png` and `23-reference-vs-final-exploring.png`. The row scrub, dynamic distance, centered return control, restored live state, complete opening-height ruler, and tightened temperature typography were exercised in the installed Hooli review app. Forty-one focused tests and the complete 130-test suite pass, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; the only Release warning is the expected App Intents metadata-extraction skip.
- Expanded rows, their daylight lanes, and the shared ruler suppress SwiftUI's default blue focus-ring drawing while retaining focusability, keyboard actions, and accessibility semantics. A selected row now uses the existing quiet full-width tint plus a restrained leading accent bar; the former full-rectangle stroke is removed so no horizontal hairlines remain after focus moves into time travel. Native sequence testing selected Tokyo, moved focus into both the shared ruler and a row lane, scrubbed, and returned live without any blue focus border or retained horizontal stroke; the resulting capture is `.build/review/m10-5/expanded-places/25-focus-border-cleanup-crop.jpeg`. Thirty-two focused tests and the complete 130-test suite pass, followed by another clean universal `arm64 x86_64` warnings-as-errors Release build.
- The live and exploring ruler headers now share one fixed-height composition: the dynamic distance stays at the leading edge, while `Return to Now` overlays the centre above the canonical Now marker without entering layout. Moving between states therefore changes content without shifting the ruler. The home hero replaces the vague `SHARED MOMENT` label with `EARLIER IN`, `LATER IN`, or `AT THIS TIME IN`, based on the selected instant relative to Now; live mode remains `NOW IN`. The pre-correction native captures are `.build/review/m10-5/expanded-places/26-before-live-timeline.jpeg` and `27-before-exploring-timeline.jpeg`; matched corrected captures are `28-after-live-timeline-crop.jpeg` and `29-after-exploring-timeline-crop.jpeg`. Native transition testing confirmed identical ruler placement in both states and a clean Return to Now restoration. Thirty-three focused time-travel and interaction tests and the complete 131-test suite pass, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; the only Release warning is the expected App Intents metadata-extraction skip.
- The home hero's primary clock increases one restrained step while its identity stack tightens from six to three points of spacing. Because the custom clock font carries a visibly generous intrinsic line box, the standard-size clock receives an eight-point optical trim on both vertical edges (four points at accessibility sizes), and the date or explored-instant line receives a three-point lift. Together these changes cut the visible whitespace around the clock approximately in half. Native before/after evidence is `.build/review/m10-5/expanded-places/31-hero-balance-crop.jpeg` and `33-hero-tightened-crop.jpeg`; the complete 131-test suite passes, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build.
- The first native-shell pass renames the reusable main window from `Meridian` to `Meridian World Clock`, removes the redundant separator between the shared toolbar and the continuous Places canvas, and relies on the native macOS `Menu` disclosure indicator instead of drawing a second chevron beside the active World name. The World picker retains the same menu, fixed sizing, keyboard reachability, and accessibility label; no navigation or application state changed. Windowed Hooli inspection confirms the new title, one disclosure arrow, and continuous top surface. The complete 131-test suite passes, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; the only Release warning is the expected App Intents metadata-extraction skip.
- The customer-facing naming pass establishes one navigation vocabulary across the compact panel, standard window, menus, sheets, help, and accessibility copy: `Places` and `Globe` are views; `Find Place`, `Edit Places`, and `Share World` are direct actions; `Living Clock` names the detachable cinematic display; and `Manage Worlds…` remains the collection-management command. The active-World control continues to show the World's actual editable name. Internal `Ambient…` type and file names remain unchanged because they are implementation details, not visible product language. Windowed Hooli inspection confirms the longer labels fit in the standard toolbar and compact panel and that `Find a Place` opens from the compact action. The complete 131-test suite passes, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; the only Release warning is the expected App Intents metadata-extraction skip.
- The first polished-navigation pass gives the shared standard-window bar a stable two-part hierarchy: a larger, brighter active-World menu on the left and one right-anchored control cluster containing the `Places`/`Globe` selector and direct actions. `Find Place`, `Edit Places`, and visible `Share` labels preserve discovery; `Living Clock` receives the only signature outline so the bar has one clear invitation rather than five equally loud buttons. The controls share a focused owner in `MeridianNavigationStyle.swift`, preserve native menu disclosure and keyboard shortcuts, keep their established internal spacing, and fall back to a flexible layout when the window narrows. Windowed Hooli inspection confirms that Living Clock reaches the right rail, the World name has stronger identity, and the toolbar remains stable and legible while switching between Places and Globe; Screen Sharing remained fitted and windowed throughout. The complete 131-test suite passes, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; the only Release warning is the expected App Intents metadata-extraction skip.
- Release-window testing then exposed a pre-existing restoration asymmetry: an undersized saved frame was expanded to the 920-point designed height but retained its 900-point width, compressing the daylight lanes after close and reopen. Standard-window restoration now raises both dimensions to the designed `1,120 × 920` opening size when the display permits, preserves any larger saved size, clamps on smaller displays, and still permits manual resizing while the window remains open. Hooli's actual saved frame advanced from `900 × 920` to `1,120 × 920`; two native close/reopen cycles retained the corrected geometry. The focused native-interaction suite passes 20 tests, the complete suite passes 132 tests, and a clean universal `arm64 x86_64` warnings-as-errors Release build succeeds with only the expected App Intents metadata-extraction skip.
- Expanded home heroes become geographically authoritative even when a saved entry has a personal or custom label: the canonical city leads the `NOW IN`, `EARLIER IN`, or `LATER IN` location, while rows deliberately retain label-first hierarchy because names such as Lance, Maya, Mum, or Tokyo office are useful scanning anchors there. This uses the existing separate city and label fields rather than guessing whether text is a person's name.
- The refined personal-label treatment keeps both identities on one confident hero line—`VANCOUVER (LANCE)`—instead of demoting Lance to a separate caption, while unlabelled cities remain unchanged. The combined title stays single-line and has a bounded scale-down path for unusually long city-label pairs. The expanded home row's former filled yellow house becomes a slightly larger cyan outline house in the existing non-displacing gutter, reserving yellow for solar meaning. Native Hooli inspection confirms the five-person representative World retains its compact hero height and the row remains `LANCE` with `Vancouver` beneath. The complete suite passes 132 tests, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build with only the expected App Intents metadata-extraction skip.
- The Globe detail rail now avoids re-stating the selected place as a separate information section. Its identity block presents `NOW IN`, place, the large local clock with one quiet timezone abbreviation on the same baseline, full date, relative day and home offset, and latitude/longitude. Weather and Daylight follow as the only titled groups. The duplicate full timezone name, IANA identifier, and live `Current weather` descriptor are removed; forecast explanation remains only while exploring a non-current instant. The lower Find Place and Edit Places actions are also removed because the shared toolbar already owns them. Native evidence is `.build/review/m10-5/globe-detail/02-new-york-topline-windowed.jpeg`; forty-one focused Globe, solar, and native-interaction tests and the complete 137-test suite passed after the final hierarchy change.
- Globe identity now follows the accepted Expanded Places rule for saved custom labels: the canonical city leads and the saved label follows in parentheses, as in `VANCOUVER (LANCE)` or `LONDON (MUM)`. Unsaved search-result identities remain unchanged. The Daylight status uses the direct semantic pair `In daylight` and `In darkness`, replacing the ambiguous `Across the night`. Native nine-place evidence is `.build/review/m10-5/globe-detail/03-london-personal-label-darkness.jpeg`. Seventeen focused tests and the complete 139-test suite pass, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build; its only warning is the expected App Intents metadata-extraction skip.
- The Globe Daylight group now folds a restrained relative transition directly beneath its primary state, such as `Sunset in 3 hr 16 min` or `Sunrise in 5 hr 41 min`; exact sunrise and sunset times remain beneath it as reference. The countdown derives from the canonical selected instant and existing solar snapshot, rolls forward to the next civil day's sunrise after sunset, and uses honest polar/unavailable copy. It adds no independent timer, task, or polling path and combines with the daylight state for accessibility. Native evidence is `.build/review/m10-5/globe-detail/04-london-solar-countdown.jpeg`. Twenty focused tests and the complete 142-test suite pass; the exact installed app matches the clean universal `arm64 x86_64` warnings-as-errors Release build.
- Equal-offset places no longer borrow the semantic `Home` label from the actual home entry. Relative-to-home formatting now displays `+0h` in place rows and `+0h from Vancouver` in the Globe detail rail, while the real home remains ID-based and continues to read `Home`. The home marker's accepted four-second breathing cycle, scale, and reduced-motion fallback remain unchanged; its opacity range increases from `0.13–0.26` to `0.18–0.36` so the actual home is easier to identify against the Earth.
- The final weather-symbol correction addresses the real live-data failure mode: WeatherKit or cached payloads may supply an outline symbol such as `cloud`, so changing rendering mode alone cannot create a filled silhouette. Expanded Places now requests the SF Symbol filled variant explicitly and renders it with Apple's native multicolour layers at regular weight. Native inspection against real cached weather confirms solid clouds, filled yellow suns, a filled two-tone partly-cloudy treatment, and the intentionally linear wind glyph; compact and other surfaces keep their established variants. Evidence is `.build/review/m10-5/expanded-places/34-native-multicolor-weather-screen-sharing.jpeg` and `35-native-multicolor-weather-crop.jpeg`. Lance's conditional acceptance therefore locks the expanded Places visual direction after this correction. The complete suite passes 131 tests, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build with only the expected App Intents metadata-extraction skip.
- The nine-place layout now keeps the hero and shared time-travel ruler anchored while only the place rows scroll, so additional entries never force the canonical ruler below the fold or require window enlargement. The custom Rajdhani clock treatment also tightens the AM/PM gap to two points in both the hero and expanded rows; compact and non-Rajdhani clocks retain their existing spacing. Native before/after scrolling confirms the first and final entries are reachable while the ruler remains stationary in `.build/review/m10-5/expanded-places/36-nine-place-fixed-ruler.jpeg` and `37-nine-place-rows-scrolled.jpeg`. The complete suite passes 131 tests, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build with only the expected App Intents metadata-extraction skip.
- The expanded Places hero now has a fixed 256-point standard height and a separate fixed 360-point accessibility height. Its former unconstrained `GeometryReader` could absorb spare vertical room after the rows became independently scrollable, making the hero swell as the window grew. Native comparison at ordinary and expanded window sizes confirms that only row capacity changes: the hero remains stable while the larger window reveals all nine entries and keeps the shared ruler anchored. Evidence is `.build/review/m10-5/expanded-places/38-fixed-hero-standard-window.jpeg` and `39-fixed-hero-expanded-window.jpeg`. The complete suite passes 131 tests, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build with only the expected App Intents metadata-extraction skip.
- The redundant section divider immediately above Shared Time Travel is removed; the ruler's own line and point marks now provide the visual boundary. Row separators remain unchanged, including a closing separator beneath the final place so the independently scrolling list has balanced top and bottom bounds. The ruler's vertical padding tightens from ten to six points so the transition from the list to time travel feels deliberate rather than double-ruled. Native evidence is `.build/review/m10-5/expanded-places/40-ruler-without-section-divider.jpeg` and `41-final-row-closing-separator.jpeg`. The complete suite passes 131 tests, followed by a clean universal `arm64 x86_64` warnings-as-errors Release build with only the expected App Intents metadata-extraction skip.

### 6. Screen-level acceptance gate

The expanded Places anchor is ready to propagate only when:

- Lance accepts the normal-size visual result and its intentional differences from the generated frame.
- Every existing action remains reachable and works: view switch, World context, Find Place, Edit Places, row selection, scrubbing, keyboard increments, Return to Now, offset mode, and weather retry. The product-level Apple Weather attribution obligation has an accepted home outside this screen.
- Live, past/future, current/forecast/loading/stale/unavailable/retrying/recovered weather, one/five/eight/overflow places, long labels, minimum/wide geometry, accessibility text, increased contrast, and Reduce Motion have an accepted or explicitly waived result.
- Focused layout/state/accessibility tests and the complete test suite pass, followed by a clean universal warnings-as-errors Release build on Hooli.
- The static Earth adds no new timer, renderer, network activity, or material idle-resource regression.
- Rejected visual experiments, temporary selectors, duplicate literals, unused assets, and debug-only presentation paths are removed.
- Personal-Mac and Hooli changed files are byte-identical, `git diff --check` passes, and the work remains uncommitted and unpushed until Lance explicitly accepts this anchor and authorizes the next boundary.

Only after this gate should repeated, proven choices be extracted into shared palette, typography, symbol, spacing, and control owners and deliberately propagated to the compact panel, Globe, Ambient, management, sharing, import, Settings, and transient native surfaces.

## Surface coverage ledger

Every row requires current native evidence, an explicit design disposition, implementation when approved, and final native evidence.

| ID | Surface | Required presentations and states | Baseline | Direction | Final QA |
| --- | --- | --- | --- | --- | --- |
| S01 | Menu-bar item | Quiet globe, local-time, and named remote-time modes; active/inactive appearance; compact panel open/closed; legibility against representative menu-bar backgrounds. | [x] | [x] | [x] |
| S02 | Compact panel | Live, past/future exploration, Return to Now, active Relative-to-home or UTC preference, one/five/eight/overflow places, short-height scrolling, footer destinations, current/forecast/loading/stale/unavailable/retrying/recovered weather, and all control states. | [x] | [x] | [x] |
| S03 | Expanded Places window | Live/past/future, selected and unselected rows, default/minimum/tall/wide windows, one/five/eight/overflow places, long labels and dates, all weather states, toolbar actions, shared ruler, and footer/legal-link routing. | [x] | [x] | [x] |
| S04 | Time and daylight graphics | Dawn/day/dusk/night, polar or unavailable boundaries where applicable, 12/24-hour labels, current and forecast moments, scrub hover/drag/focus, keyboard increments, range ends, distance from Now, and Return to Now. | [x] | [x] | [x] |
| S05 | Globe | Day/night terminator, home/selected/saved/unsaved places, label collision and edge placement, hover/click/focus targets, zoom/rotation, search focus, local-detail sidebar, time travel, ordinary and constrained window sizes, and loading/idle transition states. | [x] | [x] | [x] |
| S06 | Find Place | Empty invitation, field focus, rapid typing, loading, multiple suggestions, selected result, no results, bounded provider failure, long names, keyboard path, close/cancel, and the single Add Place action. | [x] | [x] | [x] |
| S07 | Edit Places | Normal list, home designation, reorder, rename, delete, protected/disabled removal, undo, add, long labels/timezones, one/five/eight/overflow rows, keyboard/focus states, and constrained geometry. | [x] | [x] | [x] |
| S08 | Worlds | Compact active-World switcher, manager, protected Personal World first, stable creation/import order, create, rename, switch, delete, share, long names, many Worlds, keyboard/focus states, confirmation/cancellation, and safe empty/minimum content. | [x] | [x] | [x] |
| S09 | Share and World Card | Share preview, native share picker, successful and failed generation if exposed, representative and maximum-density Worlds, long names, current and explored instants, and 1600×1000, 800×500, and 400×250 output legibility. | [x] | [x] | [x] |
| S10 | World import | Valid preview, duplicate-name result, invalid/unsupported/oversized document, long content, Import World enabled/disabled, cancel, failure, success, and keyboard/focus states. | [x] | [x] | [x] |
| S11 | Living Clock | Existing day/twilight/night foundation; live and explored instants; current/forecast/loading/stale/unavailable home and remote weather readings; one/five/eight/overflow remote places; compact/landscape/panorama/full screen; long labels; accessibility sizes; increased contrast; and Reduce Motion. The 30 generated environments, featured-place rotation, and video proof belong to M10.7. | [x] | [x] | [x] |
| S12 | Settings/About | Menu-bar display alternatives, active-World clock format, temperature units and time differences, shortcut default/recording/conflict/disabled/reset states, product identity and version, the single Apple Weather trademark/legal home, normal/hover/focus/disabled controls, constrained window geometry, and a branded but recognizably native Mac composition. | [x] | [x] | [x] |
| S13 | Native shell and transient UI | Main and auxiliary title bars, window controls, application menus, sheets, alerts, confirmation dialogs, undo messaging, attribution links, disabled/loading states, app activation, and transitions between compact, standard, Globe, Living Clock, Find Place, management, sharing, import, and Settings surfaces. | [x] | [x] | [x] |

First-run home-city confirmation, final public document branding, final store identity, and clean-install distribution presentation must be reviewed when those M11 surfaces exist. M10.5 must define their visual direction but must not invent or implement M11 product and distribution work early.

## Cross-cutting state matrix

Do not multiply every screen by every possible state. Build a compact set of deterministic scenarios that collectively covers these axes, then note which scenario proves each ledger requirement.

| Axis | Required coverage | Evidence scenario(s) |
| --- | --- | --- |
| Time | Live; near future; farther future; past; Yesterday/Today/Tomorrow; DST/date boundary; Return to Now. | TBD |
| Light | Dawn; day; dusk; night; different hemispheres; unavailable solar data where supported. | TBD |
| Weather | Current; forecast; loading; stale current; stale forecast; unavailable; retrying; failed; recovered. | TBD |
| Density | One, typical five, eight, and overflow content; representative and long names; short and long localized time/date strings. | TBD |
| Geometry | Default, supported minimum, short-height scrolling, wide, large, and full screen where supported. | TBD |
| Interaction | Resting, hover, pressed, selected, focused, disabled, dragging, keyboard activation, error, and successful completion. | TBD |
| Preferences | From home/UTC; 12/24 hour; metric/imperial; representative locale; menu-bar display modes. | TBD |
| Accessibility | Larger text, increased contrast, Reduce Motion, complete keyboard navigation, meaningful VoiceOver semantics, and no colour-only state. | TBD |

## Experiment and decision protocol

- Start significant identity, palette, typography, icon, or component changes with two or three materially different directions, not cosmetic variations.
- Compare concepts using the same native content, selected instant, window geometry, display scale, and accessibility setting.
- Use one representative anchor surface first, then at least one dense surface and one atmospheric surface before accepting a global direction.
- Keep accepted values in the smallest coherent shared owner. Centralize repeated decisions, but do not add a generic theme framework or abstraction that the product does not need.
- Keep temporary comparison controls and review fixtures DEBUG-only. Remove them and all rejected assets before closeout.
- A screenshot is evidence only after the correct native build, surface, state, and geometry are confirmed. Whenever possible, compare before and after at matched size.
- Record the reason for each durable decision, including what was rejected and why, without preserving rejected production branches.

## QA for global visual changes

A global change such as a font, colour, icon mapping, spacing token, button style, or row graphic requires:

1. A repository search showing every production owner and use site before the change.
2. Matched native captures of the affected anchor surfaces at ordinary size.
3. Stress captures covering dense content, minimum geometry, long text, and the relevant accessibility state.
4. Verification of hover, focus, selected, pressed, disabled, loading, error, and reduced-motion behavior where the changed element supports them.
5. Focused tests for any layout, state, accessibility, or interaction contract that changed.
6. A complete test suite and clean universal warnings-as-errors Release build at each accepted integration checkpoint, not after every throwaway experiment.
7. Idle-resource checks only when motion, rendering cadence, or asset loading changes.
8. A final search for obsolete literals, duplicate styles, temporary selectors, review arguments, unused assets, placeholders, and dead branches.

Visual comparisons should be stored under ignored `.build/review/m10-5/`. The durable review record belongs in `docs/m10-5-review.md` at implementation time. Generated or third-party assets require provenance; credentials, signing material, Derived Data, and review builds remain excluded.

## Acceptance gate

M10.5 is accepted only when:

- Lance approves one coherent identity, colour, typography, icon, information-graphic, control, and motion system.
- Every surface ledger row and cross-cutting axis has an accepted native result or an explicit, reasoned waiver.
- The compact panel, expanded Places view, Globe, and Living Clock feel like one product while retaining their distinct purposes.
- Weather, time travel, daylight, selection, stale/offline state, and primary actions are more legible and discoverable, not merely more decorative.
- The final product remains Mac-native, keyboard- and VoiceOver-usable, responsive at supported sizes, and respectful of accessibility preferences.
- Rejected experiments and temporary comparison infrastructure are removed; repeated accepted styles have clear, compact ownership without a speculative theme system.
- Focused and complete tests, a clean universal Release build, relevant idle checks, native Screen Sharing review, and checkout parity pass on Hooli.
- Lance explicitly accepts the milestone before documentation closeout, commit, push, or M11 work.

## Living Clock foreground candidate

The Living Clock now carries the accepted Meridian typography and information hierarchy over its existing M8 day, twilight, night, Sun, and Moon foundation. The home clock uses the shared Rajdhani time treatment and a deliberately more human identity hierarchy: a saved label leads, with city and date together beneath it; an unlabelled home shows the city and date without duplication or `Now in`. Every visible remote place presents its saved identity, local time, relative day, daylight phase, and a restrained weather line with temperature and condition. Current, forecast, stale, loading, and unavailable meanings derive from the existing `WeatherCoordinator` presentation; no second weather path, request loop, timer, scene catalogue, or featured-place rotation was added.

Responsive behavior now has three deliberate forms rather than scaling one canvas. Each opening fills the selected display's usable windowed area with a 12-point outer margin while preserving optional native full screen and in-session manual resizing. Panorama keeps the home as the dominant cinematic reading and distributes as many as five remotes along the lower field. Landscape places the home beside a vertical remote ledger and falls back to a scrollable composition when required. A minimum-height ultrawide window uses a horizontal strip with the home and five complete remote readings instead of exposing a clipped vertical card. Ordinary compact windows retain a vertical, scrollable home-first reading.

Native Hooli inspection covered deterministic day, twilight, and night panoramas, the minimum supported compact window, the minimum-height ultrawide strip, and the final large-window nine-place presentation. The final windowed Release opens at the usable display bounds and shows `LANCE` over `VANCOUVER · THURSDAY, SEPTEMBER 3` with five complete remote readings. The accepted celestial artwork placement and phase palettes remain unchanged. The final polish uses the active World's clock-format preference for solar transition times and increases only the subordinate home context and remote day/weather type by a restrained step. Focused Living Clock tests pass 14 tests; the complete suite passes 145 tests; and a clean warnings-as-errors universal Release passes for `x86_64 arm64`, with the DEBUG review argument absent from the Release executable. The clean-runtime full-suite pass contains no layout-recursion or Swift compiler warning. M10.7 still owns the later-expanded 30-state environmental catalogue, 60-second featured-place rotation, generated scene masters, and any optional local video proof.

Lance accepted and locked the complete Living Clock foreground checkpoint on September 3, 2026 after hands-on review of its composition, information hierarchy, responsive place count, human identity treatment, weather and solar context, clock-format behavior, and final supporting-type refinement. This checkpoint acceptance does not accept M10.5 as a whole, begin M10.7, commit, or push.

## Find Place candidate

Find Place now presents search as a focused Meridian task instead of a bright paper sheet over the dark application. The 760×620-point preferred composition uses the canonical deep-ink surface, system-sans hierarchy, and restrained cyan focus and selection treatment. The header, 52-point search field, and content state occupy distinct regions without decorative divider lines. Suggestion rows use row dividers only and keep place identity, geographic context, selection, and the single Add Place action legible as one compact unit.

The existing canonical saved-place mutation path and Globe selection remain unchanged. The sheet deliberately exposes one action: `Add Place`. Clicking a suggestion selects it without closing the sheet; clicking `Add Place` or pressing Return resolves only that selected MapKit completion, saves the resulting place to the active World, focuses it on the Globe, and closes the sheet. The duplicate row/footer save actions and the temporary unsaved `Focus on Globe` path are absent.

Partial text now uses MapKit autocomplete as the visible result source instead of launching up to fifteen concrete searches for every intermediate query. That former request burst caused the observed indefinite `Searching` state and provider failures for ordinary input. Meridian displays as many as ten filtered city, region, country, or airport suggestions immediately and performs one concrete search only when the user adds a selection. A five-second completion bound prevents the spinner from persisting indefinitely. Provider failures and genuine empty responses intentionally collapse to the same quiet `No places found` state; the Wi-Fi warning, `Search couldn't complete`, retry copy, and automatic-retry explanation are absent.

Native Hooli checks confirmed that rapid incremental typing returns promptly; `San` produces multiple suggestions; `Palo Alto` returns Palo Alto, California first; `GE` returns Genoa, Georgia, Germany, and Geneva; and nonsense input shows only `No places found`. Thirty-one focused tests and the complete 148-test suite pass, followed by a clean universal `x86_64 arm64` warnings-as-errors Release build. Native Hooli evidence is under `.build/review/m10-5/find-place/`.

On September 3, 2026, Lance completed hands-on review and accepted the Find Place checkpoint, including its visual treatment, result breadth, single-action add flow, automatic recovery, and unified no-results state. S06 Final QA is complete. This checkpoint acceptance does not accept M10.5 as a whole, begin another surface or milestone, commit, or push.

## Edit Places accepted checkpoint

Edit Places now carries the accepted Meridian visual system as one continuous deep-ink sheet rather than the former light paper header and footer surrounding a dark list. Its title, current-World context, Close action, Add Place action, rows, rename sheet, and removal Undo treatment use the shared system-sans hierarchy, Rajdhani clock typography, cyan interaction colour, and row-only separators. The actual home place uses the accepted simple cyan outline house in a fixed gutter; solar yellow is no longer borrowed for management identity.

The list retains the proven native reorder path and the canonical `ApplicationState` mutations for add, rename, remove, home repair, Undo, and persistence. Each row keeps a generous complete hit layout: reorder handle, home or quiet place marker, primary saved identity, city/timezone context, live local time with the accepted two-point AM/PM gap, a restrained labelled Make Home action for non-home entries, a labelled Rename action, and a restrained trash action. Make Home updates the active World’s single canonical `homeEntryID`, persists immediately, focuses the chosen place, and leaves other Worlds unchanged; the current home keeps its cyan house status without a redundant action. A one-place World keeps deletion disabled with its existing explanation. Overflow remains inside the list at the sheet's 720×560 minimum and 820×680 preferred geometry; standard and accessibility row heights are explicit instead of relying on unconstrained natural growth.

Windowed Hooli inspection covered the ordinary nine-place list, Make Home, the focused rename sheet, overflow scrolling, removal, the non-shifting Undo overlay, successful Undo restoration, and repeated sheet opening. Moving home from Lance/Vancouver to Noah/New York immediately moved the cyan house and updated the Globe identity; moving it back restored the original state. Edit Places now matches Find Place with a quiet `Close` plus X affordance and Escape dismissal. Removing its incorrect default Return role corrects the action semantics, while an explicit post-mount focus reset prevents SwiftUI from automatically assigning first focus to Close. Opening and reopening are visually quiet; Return leaves the sheet open; Escape and the visible Close action dismiss it; and pressing Tab still displays the standard blue keyboard-focus indicator. Ten focused management and visual-system tests pass. The complete suite passes 150 tests with zero failures and no Swift or source warnings; Xcode emits only its signed-XCTest stripping and App Intents metadata-extraction diagnostics. A universal `x86_64 arm64` warnings-as-errors Release build passes with only the expected App Intents metadata-extraction skip, and its exact binary is installed at `/Users/clockdev/Applications/Meridian Review.app`. Lance completed hands-on review and accepted the Edit Places checkpoint on September 3, 2026, including its visual treatment, Make Home behavior, management actions, and dismissal behavior. S07 Final QA is complete. This checkpoint acceptance does not accept M10.5 as a whole, authorize a commit or push, or begin another surface or milestone.

## Worlds management accepted checkpoint

Worlds management now presents each World as a complete, legible row on the accepted deep-ink surface. The active check and `ACTIVE` label stay in the fixed identity gutter. Inactive rows expose the direct `Switch to` action; every row keeps a labelled Rename action and a restrained trash icon. The protected Personal World retains its visible lock and disabled deletion explanation. The footer contains only the focused `New World` action, while create and rename editors use the same dark surface, typography, focus, Return, Escape, Save, and Cancel conventions as the accepted supporting sheets.

Creating a World now leaves a clear continuation in the active row instead of ending at an empty action slot. A World containing only its inherited Home shows `Add Places`; once it contains another place, the same control becomes `Edit Places`. Both labels open the existing Edit Places surface after Worlds dismisses, including when Worlds originated in the compact panel, so there is still one owner for place management and no stacked sheets. After creation, keyboard focus lands on `Add Places` without opening it automatically.

Windowed Hooli inspection confirmed the compact-panel route with an active Home-only World: `Add Places` fit cleanly in the active row, dismissed Worlds, opened the retained standard window, and presented Edit Places for the same active World. The focused Worlds/style/native-interaction regression passed 42 tests, the complete suite passed 153 tests, and a clean universal `x86_64 arm64` warnings-as-errors Release build succeeded. The installed review executable is byte-identical to that Release product.

Lance determined that manual World ordering does not earn its interface cost in version 1.0: it changes only selector presentation and does not affect a World's people, places, Home, sharing, or behaviour. The misleading three-line affordance, temporary up/down replacement, and `ApplicationState.reorderWorlds` mutation path are removed. Personal is always first; newly created or imported Worlds append in stable local arrival order. Legacy persisted arrays are normalized once by moving Personal to the front without disturbing the relative order of every other World. Keyboard up/down continues to move selection through the manager rather than mutating the collection.

The final Personal-first simplification passed 41 focused World, visual-style, and native-interaction tests; the complete suite passed 152 tests with zero failures. The focused coverage includes a legacy-order migration test proving Personal moves to the front while every other World keeps its relative order through persistence. A clean warnings-as-errors universal Release passed for `x86_64 arm64`; the only Release warning was the expected App Intents metadata-extraction skip. The exact Release is installed at `/Users/clockdev/Applications/Meridian Review.app`. Logs are under `.build/review/m10-5/worlds/personal-first/`. On September 4, 2026, Lance completed hands-on review and accepted the Worlds checkpoint, including World creation, the Add/Edit Places continuation, switching, stable Personal-first ordering, management actions, the more prominent selector, and the final Globe-label collision correction. S08 Final QA is complete. Nothing was committed, pushed, accepted for M10.5 as a whole, or advanced into another milestone.

## Globe label stability and World-selector refinement

- The compact and expanded World selectors now share one more prominent `WORLD · NAME` treatment. The control keeps the native menu disclosure and accessibility behavior, has a dedicated 42-point expanded height and 40-point compact treatment, and scales unusually long World names without disturbing the neighboring navigation cluster. Windowed Hooli inspection covered both `TOYO CREW` and `NINE PLACES AROUND THE CLOCK`.
- Globe label side and visibility decisions persist while a marker remains on the visible hemisphere. During drag and focus animation they are fixed; after settling a label changes sides only when the alternative is materially better. Every label reserves its bold emphasized width even while unselected, so clicking does not change collision geometry.
- Selection is presentation only: it raises and emphasizes the chosen marker but does not reorder collision priority. Once a nearby label such as Paris or Mum/London is visible, repeatedly switching selection between the pair cannot hide either label. Newly front-facing crowded labels may still begin suppressed, preserving legibility rather than displaying an uncontrolled pile of overlapping names. A final windowed Release check repeated the Mum/London → Paris → Mum/London selection cycle and kept both labels visible through every focus animation.
- The final focused Globe, shared-style, and native-interaction suite passed 44 tests. The complete suite passed 157 tests with zero failures. A clean warnings-as-errors universal Release passed for `x86_64 arm64`; the only warning was the expected App Intents metadata-extraction skip. The exact installed executable matches that Release product at SHA-256 `7d1e71aeadc6a1c871e9b1e1d09c400fd53672504f553a75850d1f299fa8e208`.

This correction remains part of the open M10.5 checkpoint. Nothing was accepted for M10.5 as a whole, committed, pushed, or advanced into M10.6, M10.7, or M11.

## World Import accepted checkpoint

World Import now uses one continuous deep-ink surface, the accepted system-sans hierarchy, restrained cyan actions, and row-only separators. The 820×660 preferred window shows a five-place preview, the independent-copy contract, and its actions together; smaller supported windows retain scrolling. The former light paper surface, serif headings, decorative header/footer rules, editable-elsewhere preference summary, and technical-manifest density are absent.

Each entry shows the identity a recipient will actually recognize, its canonical city, and the familiar season-aware timezone abbreviation Meridian uses elsewhere, such as `PDT`, `BST`, or `JST`. Matching display, person, place, or city labels collapse rather than repeating text such as `Lance` and `Person: Lance`. A distinct person or place label remains visible when it adds information. The actual home uses one warm home glyph without a second `HOME` label. Raw coordinates and full IANA identifiers remain strictly bounded and validated by the document codec but are not exposed as interface clutter. The document's clock, units, time-difference, and preferred-view settings still import faithfully; they are omitted from this accept-or-decline preview because the recipient cannot edit them here. Ordered entries and independent-copy behavior remain explicit.

The invalid-document state uses the same visual system, states plainly that nothing changed on the Mac, and offers `Close` rather than the misleading `Cancel`. The valid state retains `Cancel` and one `Import World` action; successful import still uses the canonical collision-safe independent-copy mutation, activates the imported World, and changes the final action to `Done`. No document-format, validation, persistence, duplicate-name, or open-routing behavior changed.

Windowed Hooli inspection covered the prior light baseline, the complete five-place candidate, and an unsupported-version failure. Twenty-six focused visual/import/document tests and the complete 160-test suite pass. A clean warnings-as-errors universal Release build passes for `x86_64 arm64`; its only warning is the expected App Intents metadata-extraction skip. On September 4, 2026, Lance completed hands-on review and accepted World Import, including its visual hierarchy, independent-copy explanation, timezone presentation, valid import, numbered duplicate, success state, keyboard path, and long-name compact-panel follow-through. S10 Final QA is complete. M10.5 as a whole remains open; nothing was committed, pushed, or advanced into M10.6, M10.7, or M11.

## Share World candidate

Share World now uses one uninterrupted deep-ink surface and the accepted supporting-screen hierarchy. Its header says what the surface does, then gets out of the way. The former ivory sheet, serif heading, decorative section rules, raw PNG dimensions, and attachment-oriented footer hierarchy are removed. Close uses the shared quiet X-labelled action, retains Escape, and clears automatic initial focus after mounting so it does not open with the stray blue default-focus outline seen in earlier supporting sheets.

The World Card is now a deliberate extension of the product rather than a legacy light-theme artifact. It uses the accepted system sans for identity, Rajdhani for clocks with restrained periods, semantic daylight and relative-day colour, row-only dividers, a quiet Earth presence, and the exact deep-ink surface. It still renders deterministically at 1600×1000, shows eight complete ordered entries before a truthful remainder count, and remains legible at the 800×500 preview and 400×250 thumbnail sizes.

The preview already communicates the World being shared, so the technical footer disclosure was removed after native review. The surface now ends with one quiet, unambiguous `Share World…` action rather than repeating the place count, document semantics, included fields, or privacy exclusions. That action still opens the proven M9 native share picker with exactly one image and one importable document. M10.6 will replace that temporary two-item delivery mechanism with one shared link; this M10.5 candidate does not begin link transport, hosting, or the web viewer.

The native picker now owns a retained dismissal delegate and listens for the AppKit menu's end-of-tracking event. AppKit can restore a first responder after invoking the delegate—particularly when Escape dismisses the picker—so Share World clears that restored focus at the actual end of menu tracking, with the delegate retained as a fallback for service-selection paths. This covers the complete open-picker-dismiss-return path rather than only suppressing the automatic focus ring on the sheet's initial appearance; deliberate Tab focus and Escape dismissal remain intact.

Windowed Hooli inspection covered a four-place representative World, a ten-place dense World with eight visible entries and `+2 more`, sheet close and reopen, the quiet initial Close state, and the native picker reporting one image and one document. The final picker-return correction additionally covered open picker, Escape cancellation, a quiet returned Close control, and deliberate Tab focus. Twenty-eight focused sharing/style tests and the complete 162-test suite pass with zero failures. A clean warnings-as-errors universal Release build passes for `x86_64 arm64`; its only warning is the expected App Intents metadata-extraction skip. On September 4, 2026, Lance completed hands-on review and accepted the Share World checkpoint. S09 Final QA is complete. This does not accept M10.5 as a whole or advance work into M10.6, M10.7, or M11; nothing was committed or pushed.

## Settings/About candidate

The generic light grouped form is replaced by one resizable Meridian window with the accepted deep-ink surface, system-sans hierarchy, cyan interaction treatment, quiet cards, and dividers only between actual setting rows. Settings and About are two destinations within the same native window; the standard application About command opens the About destination rather than a second unrelated panel.

Settings keeps only behavior that already has a durable owner. Menu Bar controls the existing app-wide status-item presentation. Time & Weather exposes the active World's persisted clock format, temperature units, and relative-to-home or UTC difference mode; all clock surfaces continue to read those canonical World preferences. Keyboard shows the existing global shortcut once in its recorder. The redundant Disable/Restore row, repeated current-value prose, specialist explanations, active-World footnotes, and instructional text are removed. Native focus effects are suppressed throughout Settings and About so returning from the Option–Space panel does not leave blue focus surrounds; keyboard operation remains intact.

About contains Meridian's name, bundle version, product promise, and the single product-level Apple Weather attribution and legal destination. Cached or freshly requested WeatherKit attribution supplies Apple's combined mark when available; a plain Apple Weather legal link remains available when it is not. No account, update, diagnostics, release, support, or privacy dashboard was added.

The intended 680×640-point opening repairs older small or corrupt saved frames, remains resizable, and clamps to the active display. Native Hooli inspection covered Settings, About, the Apple Weather mark, the simplified shortcut recorder, and a 12-hour → 24-hour → 12-hour round trip visibly updating the already-open Expanded Places surface. Final verification passes 50 focused tests, the complete 165-test suite, and the universal `x86_64 arm64` Release build. The exact final Release is installed at `/Users/clockdev/Applications/Meridian Review.app`. Lance completed hands-on visual and interaction review and accepted Settings/About on September 4, 2026.

## Final interface integration pass

The menu-bar item now uses the filled Americas globe at a near-maximum practical 17-point size and semibold weight. A restrained cyan-to-blue native symbol palette gives Meridian a recognizable colour signature without creating a custom status-item view or reducing the native click target. Local-time and named-saved-place modes use the same symbol with a 12-point medium monospaced-digit label. Windowed Hooli inspection covered icon-only, local-time, and `Noah 4:09 PM` saved-place presentations, the selected/open-panel state, and restoration to the icon-only default.

The final information-graphics and transient-state sweep found no additional production change necessary. Dawn, day, dusk, night, polar, unavailable, 12/24-hour, current, forecast, explored, Return to Now, and keyboard-increment behavior remain derived from the canonical selected instant. Loading, no-result, retry, unavailable, disabled, Undo, native confirmation, share-picker dismissal, sheet close/reopen, and cross-surface activation retain the accepted Meridian hierarchy while recognizably native destructive confirmations remain native. The 126-test cross-state suite covers the relevant time, daylight, weather, Globe, compact, responsive, search, management, sharing, import, persistence, and Living Clock contracts.

The obsolete `-MeridianM10_5Review` automatic-launch and forced-window path is removed from both app startup and standard-window restoration. Release builds retain only the intentionally scoped Weather, M10 accessibility, and Living Clock fixture parsers under `#if DEBUG`; no accepted surface relies on a review launcher. The complete suite passes 166 tests with zero failures, followed by a clean universal `x86_64 arm64` warnings-as-errors Release build whose only warning is the expected App Intents metadata skip. The installed Release matches the build product, contains no M10.5 review-launcher string, and with the compact panel visible settles at 0.0% CPU, about 119 MiB RSS, five threads, and zero Internet sockets. Evidence and logs are under `.build/review/m10-5/final-pass/`. This closes S01, S04, S12, and S13 final QA.

## M10.5 closeout — accepted September 4, 2026

Lance completed hands-on review of the final menu-bar treatment and complete integrated product and explicitly accepted M10.5. **Meridian** is the accepted product name; the restrained cyan-blue filled globe is its native menu-bar signature. The accepted visual system, interaction language, supporting-screen hierarchy, native evidence, and regression contracts now form the product baseline for later milestones. Final App Store application and `.meridianworld` document icon production remains an M11 packaging responsibility rather than unfinished M10.5 interface work.

The acceptance gate closes on the verified 166-test suite, clean universal warnings-as-errors Release build, exact installed-product match, removal of the M10.5 review launcher, settled compact-panel resource sample, clean diffs, and byte-identical personal-Mac/Hooli changed files. M10.6 is the single next milestone and remains unstarted. M10.7 and M11 also remain unstarted; this acceptance does not authorize a push or begin later work.
