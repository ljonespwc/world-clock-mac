# M8 Ambient Display Review

## Status

M8 is accepted and complete. Lance selected one adaptive visual system, the cinematic Moon, and the warm cinematic Sun with its refined scale, placement, and opacity. M9 has not begun.

The implementation preserves Meridian's accepted ownership model: one root `ApplicationState`, one canonical selected instant and live minute-boundary clock, one active World, one `WeatherCoordinator`, the existing place models, and `SolarAlmanac`. Ambient adds a presentation, not another product state or persistence path.

## Product result

- Ambient is a separate, freely resizable `NSWindow` with a 640 by 420-point supported minimum, native macOS full screen, frame restoration, and display-aware off-screen repair.
- File > Open Ambient Display (Shift-Command-A), the compact panel, and the expanded window all route through the existing native presentation coordinator. Reopening raises the same retained window instead of creating another instance. Closing it leaves Meridian and the menu-bar app running.
- The resting composition has no permanent dashboard chrome. Pointer activity reveals only the shared Return to Now action when Meridian is exploring another instant; the ordinary live state has no ambient-only controls.
- The home time, place, date, honest weather state, and daylight state form the primary reading. Up to four ordered remote places retain local time, relative day, and a non-colour day/twilight/night symbol.
- Ambient contains no globe and makes no changes to the accepted M7.1 shader, atmosphere, markers, or home halo.

## Architecture and file ownership

| File | Responsibility |
| --- | --- |
| `AmbientDisplayView.swift` | SwiftUI composition, canonical-state consumption, responsive hierarchy, weather visibility lifetime, exploration copy, and accessibility order |
| `AmbientPresentation.swift` | Derived daylight phase, layout decisions, weather/daylight copy, drift bounds, and composed accessibility labels |
| `AmbientMaterials.swift` | The one phase-adaptive palette and background, typographic/light materials, and visibility-bound drift task |
| `AmbientCelestialArtwork.swift` | Static cinematic asset loading plus deterministic phase-specific sizing, placement, blending, and contrast treatment |
| `AmbientWindowPositioning.swift` | Restored-frame screen selection, useful minimum sizing, and available-display clamping |
| `AmbientReviewFixtures.swift` | Explicit DEBUG-only deterministic review scenarios |
| `NativePresentationCoordinator.swift` | Sole ownership of the reusable ambient `NSWindow` and hosting controller |
| `AmbientDisplayTests.swift` | Focused derivation, layout, drift, geometry, reuse, accessibility, and fixture regression tests |

The implementation outline written before UI work is retained at `.build/m8-implementation-outline.md`.

## Adaptive visual system

The three compositions are phases of one system rather than permanent themes:

- **Day** uses a warm paper field, a luminous semi-photorealistic Sun, a left-led home reading, and a generous solar arc. The final Sun is 20 percent smaller than the initial native comparison, shifted farther beyond the upper-right edge, and softened to 0.74 base opacity so it supports rather than dominates the time.
- **Civil twilight** uses a centered reading, a restrained version of the same Sun in the upper-right atmospheric region, and violet-to-ink depth. It is an intentional transition composition rather than an interpolated colour inversion; the artwork remains clear of the remote-place row at every reviewed size.
- **Night** uses the accepted Meridian family of deep ink, blue, and violet, moves the home reading opposite a large semi-photorealistic ivory-copper Moon, and preserves high-contrast warm numerals. It follows `docs/visuals/09-ambient-night.png` in its hushed, spatial quality without adding stars, a globe, or continuous animation.

The selected celestial treatment emerged from the M8 option studies and subsequent native comparisons. `WorldClock/Resources/ambient-sun-cinematic.png` and `WorldClock/Resources/ambient-moon-cinematic.png` are separate 1,254-pixel transparent production assets rather than rasterized UI screenshots. Rejected engraved variants and experiment selectors are absent from the production bundle. SwiftUI continues to own all live typography and canonical content. Day uses multiply blending into the warm paper field, twilight uses screen blending so the same Sun remains luminous against the dark transition field, and the Moon uses normal blending against deep ink. The artwork is decorative, hidden from VoiceOver, non-interactive, and entirely static.

Home daylight comes from `SolarAlmanac` at the active World's home coordinates and the canonical selected instant. A sun marker yields day. A below-horizon instant within 45 minutes of a real sunrise or sunset event yields civil twilight; other below-horizon instants yield night. Polar day, polar night, and unavailable solar conditions retain explicit deterministic behavior.

Weather affects supporting copy, not the background renderer. Live, selected-instant forecast, stale current, stale forecast, loading, and unavailable states all have distinct visible language. With no weather, the surface explicitly says that weather is unavailable while time and daylight remain live, following the completeness standard in `docs/visuals/10-accessible-offline.png`.

## Responsive composition

Ambient recomposes rather than proportionally scaling one canvas:

- At 1,180 points wide by 680 high and above, panorama places the home reading spatially according to daylight phase and uses a horizontal row of up to four remote places.
- From 760 by 500, landscape places home and a restrained remote list side by side, with a vertical fallback when content needs more height.
- Below that, compact uses a scrollable vertical hierarchy, two remote places, and a complete 122-point home time at the supported minimum.
- Accessibility text sizes bypass panorama, reduce the remote-place count to two, increase the landscape home time from 164 to 200 points, and choose vertical structure instead of shrinking all content.

Native review covered full screen, a display-filling but non-full-screen window, the 640 by 420 minimum, and the accessibility recomposition. The home time remained complete and remote times retained place and relative-day context.

## Motion and long-running behavior

- Phase changes use one restrained 0.7-second cross-state transition when Reduce Motion is off.
- Protective drift advances through a fixed bounded path once every 11 minutes. Each axis is limited to seven points, the path returns to zero, and content padding absorbs the complete range.
- The drift task exists only with the visible Ambient view and is cancelled on disappearance. It is independent of the selected instant, weather, and canonical clock.
- Reduce Motion resets drift to zero and installs no animation or discrete repositioning. This intentionally chooses a safe static composition.
- There is no display link, `TimelineView`, continuous Metal work, canvas renderer, pulsing, parallax, breathing effect, or second clock.

## Accessibility

- The home reading is one high-priority semantic element whose ordered label includes home identity, complete local time, full date, live or exploration state, daylight meaning, and weather meaning.
- Remote readings follow in World order and include place, complete time, relative day, and daylight phase. Symbols and copy carry the state in addition to colour.
- Increase Contrast strengthens secondary and faint information without introducing a separate theme.
- Accessibility text sizes trigger a larger, vertical composition. The deterministic accessibility/offline state combines larger text, increased contrast, Reduce Motion, and unavailable weather.
- Return to Now remains the one shared action while exploring; it invokes `ApplicationState.returnToLive()` and restores the same selected instant across all surfaces.
- The native window retains ordinary focus and macOS full-screen behavior. Direct VoiceOver navigation and physical keyboard full-screen transport remain Lance hands-on acceptance checks; Screen Sharing does not expose the hosted SwiftUI accessibility tree well enough to claim those as physically verified.

## Window restoration and displays

`NativePresentationCoordinator` owns one retained Ambient window and one hosting controller. The window uses native full-size content, `fullScreenPrimary`, disabled tab duplication, and the autosave name `MeridianAmbientWindow`. Presentation repairs the restored frame every time it opens.

Frame repair chooses the available display with the greatest overlap with the saved frame, including displays with negative origins. If the saved display is disconnected, the frame moves and clamps into the current preferred display with a 12-point visible-frame margin. Width and height are clamped between the supported minimum and that display's usable bounds.

Hooli's Screen Sharing session exposed one 3,072 by 1,280 display. Native review therefore proved restoration, minimum and large resizing, window reuse, and native full-screen entry on that display. Deterministic AppKit tests proved negative-origin secondary-display restoration and disconnected-monitor clamping. Physical movement to and restoration on a second attached display remains a hands-on acceptance check and is not claimed from automation.

## Deterministic review mechanism

Debug launches accept exactly one explicit pair: `-MeridianAmbientReview` followed by `day`, `twilight`, `night`, `staleOffline`, `accessibility`, or `exploring`. The fixture supplies a frozen canonical instant and deterministic weather only inside `#if DEBUG`; it does not add product preferences or persistence. Missing, partial, and unknown arguments activate nothing. The Release executable contains no `MeridianAmbientReview` string.

## Performance and weather evidence

Measurements were taken on Hooli as `clockdev`. Release figures use the unsigned universal Release application; day/night transition figures use the deterministic Debug review build.

| State | CPU | Memory | Threads | Network | Weather cache / render behavior |
| --- | ---: | ---: | ---: | ---: | --- |
| Release, Ambient hidden for 12 seconds | 0.0% | 64,656 KB RSS | settled process | 0 sockets | Cache mtime stayed `1788335652`; no visible view or drift task existed |
| Release, small Ambient settled | 0.0% | 57 MB in `top` / 119,344 KB RSS | 7 | 0 sockets | Live cached weather rendered; no continuing request or Metal surface |
| Release, full-screen night settled | five samples at 0.0% | 190 MB in `top` / 199,680 KB RSS | 5 | 0 sockets | Cache mtime stayed `1788336638` throughout sampling; Ambient contains no Metal view |
| Debug, night to day through Return to Now | 0.0% before; 0.3% transition peak; 0.0% after | 161 MB | 3 settled / 5 during transition | 0 sockets at rest | One bounded SwiftUI state transition; no continuing renderer |

The first fresh Release presentation advanced the cache from the prior `00:54:12` refresh to `01:10:38`; reopening and settling in full screen did not modify it again during the sample. Ambient registers the visible locations once through the existing coordinator, calls its cache-aware `refreshIfNeeded` path as the canonical instant changes, and deactivates the consumer on disappearance. It does not own a request timer or issue a weather request per animation/frame. These measurements are evidence of the settled states, not a substitute for M10's wider Instruments energy pass.

The celestial refinement was re-sampled from the installed unsigned universal Release product on Hooli. Across five two-second settled samples, Ambient remained at 0.0% CPU, 45 MB memory, three sleeping threads, and zero process network sockets. The celestial plates are ordinary bundled images decoded by the system image stack; they add no continuing renderer or work loop.

## Verification

Performed on Hooli as `clockdev`:

- Focused M8 tests: 11 passed, 0 failed.
- Complete Debug suite: 108 passed, 0 failed.
- Clean reduced-priority unsigned universal Release build with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`: passed.
- Release executable architectures: `x86_64 arm64`.
- `git diff --check`: passed.
- Xcode project and entitlements plist validation: passed.
- Release binary review-fixture string check: passed; the explicit debug argument is absent.
- Diff inspection found no development team, provisioning profile selector, certificate, credential, Derived Data, or build artifact.
- The expected App Intents metadata extraction skip was recorded separately; Meridian has no App Intents dependency and emitted no compiler warning.
- The personal-Mac and Hooli scoped source trees were byte-identical before native review and are synchronized again at this handoff.

## Native observations and captures

Automated pointer actions in the connected, windowed Screen Sharing session opened the compact route, opened the one reusable Ambient window, resized it through native window commands, entered native full screen, selected Return to Now, and captured the settled results. Visual state, responsive composition, live weather, unavailable weather, and native window lifecycle were observed. Automated interaction is not presented as proof of physical keyboard transport, VoiceOver behavior, or an unattached secondary display.

- `.build/review/m8/01-full-screen-day-screen-sharing.png`
- `.build/review/m8/02-full-screen-night-screen-sharing.png`
- `.build/review/m8/03-full-screen-twilight-screen-sharing.png`
- `.build/review/m8/04-large-window-release-screen-sharing.png`
- `.build/review/m8/04-small-window-release-screen-sharing.png`
- `.build/review/m8/05-small-accessibility-screen-sharing.png`
- `.build/review/m8/06-full-screen-accessibility-screen-sharing.png`
- `.build/review/m8/07-release-compact-route-screen-sharing.png`
- `.build/review/m8/07-release-ambient-opened-screen-sharing.png`
- `.build/review/m8/08-release-full-screen-night-screen-sharing.png`
- `.build/review/m8/09-exploring-night-screen-sharing.png`
- `.build/review/m8/10-returned-to-now-day-screen-sharing.png`
- `.build/review/m8/11-final-release-full-screen-night-screen-sharing.png`
- `.build/review/m8/performance.md`
- `.build/review/m8/release-build.log`
- `.build/review/m8/transition-top.txt`
- `.build/review/m8-option3/01-day-fill-screen-sharing.jpeg`
- `.build/review/m8-option3/02-night-fill-screen-sharing.jpeg`
- `.build/review/m8-option3/03-source-vs-native-comparison.png`
- `.build/review/m8-option3/04-twilight-fill-screen-sharing.jpeg`
- `.build/review/m8-option3/05-final-release-full-screen-day.jpeg`
- `.build/review/m8-option3/full-tests.log`
- `.build/review/m8-option3/release-build.log`
- `.build/review/m8-option3/performance.txt`
- `.build/review/m8-cinematic-sun-native-study/refined-A/01-full-width-crop.jpeg`
- `.build/review/m8-cinematic-sun-native-study/refined-A/02-normal-wide-crop.jpeg`
- `.build/review/m8-cinematic-sun-native-study/refined-A/03-compact-crop.jpeg`
- `.build/review/m8-closeout/final-twilight-screen-sharing.jpeg`
- `design-qa.md`

## Acceptance judgment

The implementation uses one adaptive system for 1.0, with day and night as genuinely different compositions and civil twilight as the bridge. Lance approved the final visual direction after native comparison of two transparent Sun candidates and a final three-size refinement of the selected warm Sun.

The implementation, responsive behavior, canonical state, deterministic display restoration, accessibility semantics, and bounded idle behavior satisfy the M8 acceptance gate. Lance chose to move on with direct VoiceOver navigation, physical secondary-display lifecycle testing, and the broader keyboard/accessibility matrix retained explicitly for M10 rather than represented as Screen Sharing evidence. M9, sharing, onboarding, signing, and App Store work were not begun during M8.
