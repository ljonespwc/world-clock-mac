# M7 Native Mac Interaction Review

## Status

M7 is accepted and complete after Lance's hands-on QA and final Hooli verification. M7.1 and M8 have not begun.

The implementation preserves the accepted product architecture: one root `ApplicationState`, one selected instant, one active World, one focused-place model, one `WeatherCoordinator`, the accepted clock/daylight hierarchy, the existing MapKit search path, local persistence, and the on-demand Metal globe.

## Product result

- The default menu-bar presence is a template `globe.americas.fill` icon with an accessible Meridian label and tooltip.
- Settings can change the status item to icon-only, local time, or one named remote saved place and its time. Remote labels are bounded and keep the World's 12/24-hour preference.
- Option–Space is the default global shortcut. Users can record a replacement, disable it, or reset it without granting Accessibility permission.
- The compact surface is a native anchored panel. It toggles from the status item or global shortcut, becomes interactive immediately without a presentation delay, supports keyboard movement through saved places, dismisses with Escape or an outside click, and routes to Search, Settings, and one reusable standard window. Its three footer actions each own a full-width 36-point hit target rather than only their visible text or glyph.
- The native Navigate menu exposes Search (Command–F), Places (Command–1), Globe (Command–2), and Return to Now (Command–R). File exposes Open Meridian (Command–O).
- Search accepts a query immediately, supports arrow result movement, uses Return to focus an unsaved result on the globe, and uses Command–Return to add and focus it. The accepted MapKit search and canonical focused-place state remain unchanged.
- The standard window restores its frame, moves to the active Space when opened, supports ordinary macOS full screen, and is reused rather than duplicated.

## Acceptance corrections after hands-on review

The six findings from Lance's first M7 hands-on pass were implemented inside the acceptance gate and are included in the accepted milestone:

- AppKit-hosted compact, Places, and Globe surfaces register their visible weather locations directly from view appearance rather than relying on SwiftUI `scenePhase`. The Settings-only scene reports background for these custom AppKit windows, which had left the coordinator with no active request keys and made retry look inert.
- One coordinator-owned retry batch now publishes `refreshing`, `failed`, or idle state to every surface. It forces every active location, suppresses duplicate concurrent retries, preserves usable stale cache on failure, and clears stale/failure state after a valid response. The footer adapts from a horizontal row to a compact vertical layout in the Globe sidebar.
- Search's empty-state group fills and centers within the complete content region.
- The standard window clamps both ideal and restored frames to the selected screen's visible frame with a 16-point margin. Its supported minimum is 900 by 600 points, and the Places surface scrolls vertically when the display is shorter than the ideal 820-point height. Expanded place names receive 180 points plus a single-line tail-truncation fallback.
- Each globe marker is one semantic button whose composed label includes both its dot and visible city-name capsule. Clicking the New York and London labels selected the corresponding canonical focused place during Hooli review.
- List and management rows use the same restrained house glyph with no visible `Home` word, while their combined accessibility descriptions still say home. The redundant place-management instruction footer is removed.

The ordinary unsigned build preserved stale cache and could not prove live WeatherKit. A properly signed Hooli Debug build, produced with the existing private M6 procedure and no repository signing changes, refreshed all five live locations at `2026-09-01 21:13:34` local time. The weather-cache modification time changed from `1788298501` to `1788322414`, all five `fetchedAt` values advanced together, and the native Places surface replaced the stale 22/27/18/24/18 °C readings with fresh 18/21/16/31/18 °C readings and removed every stale label. This evidence came from the live provider, not review fixtures. The stale-offline fixture was used only to inspect explicit failure copy and adaptive layout.

## Menu-bar settings and persistence

Native interaction preferences are intentionally separate from portable World persistence. The version-2 JSON payload in `UserDefaults` stores:

- the optional global shortcut key code, printable name, and supported modifier bit set;
- the menu-bar display mode;
- the optional saved-place UUID used by remote-time mode.

Missing, corrupt, invalid, or unsupported data repairs to icon-only plus Option–Space. The persistence layer migrates the version-1 raw-modifier shape. A replacement shortcut is persisted only after macOS registration succeeds. If registration or persistence fails, the registrar removes the attempted value and restores the previous working shortcut and preference.

The default is icon-only because it is the quietest stable identity and does not duplicate the system clock. Local-time and saved-place-time modes remain explicit user choices.

## Shortcut validation and conflicts

`RegisterEventHotKey` supplies event-driven system registration. It adds no polling loop and requires no Input Monitoring or Accessibility permission.

- At least one of Command, Option, Control, or Shift is required.
- Escape and keys without a usable identity are rejected.
- Any Control–Option combination is rejected to protect the VoiceOver modifier chord.
- A system registration conflict remains visible in Settings and leaves the previous shortcut active.
- Replacing a shortcut with its existing value does not register a duplicate.
- Disable unregisters and persists `nil`; reset restores Option–Space.
- The registrar callback holds the controller weakly, and a focused deallocation test proves it does not create a retained controller graph.

## Keyboard mapping

| Action | Keyboard behavior | State owner |
| --- | --- | --- |
| Open or dismiss compact clock | Configurable global shortcut; default Option–Space | Native presentation coordinator only toggles presentation |
| Move through saved places | Up/Down, clamped at the visible edges | `ApplicationState.focusedPlace` |
| Activate a row | Return or Space | `ApplicationState.focusedPlace` |
| Search | Command–F or native Navigate menu | Existing `PlaceSearchView` |
| Move through search results | Up/Down, clamped at the result edges | Search view selection only |
| Jump to unsaved result | Return | Canonical focused place plus World globe view |
| Add and jump | Command–Return | Existing `ApplicationState.addPlace` and focused place |
| Places / Globe | Command–1 / Command–2 | Active World's existing view preference |
| Open standard window | Command–O | One reusable standard window |
| Return to live time | Command–R | Canonical selected instant and live clock |
| Scrub or increment time | Existing pointer and keyboard controls retained | Canonical selected instant |
| Close compact panel | Escape or outside click | Presentation only |

The native command menu prevents Command shortcuts from depending on whichever SwiftUI child happens to own focus. Text fields keep their own arrow and editing events; the panel-level arrow handler runs only when a text editor is not first responder.

## Presentation, display, and Space behavior

The focused AppKit bridge is limited to the system facilities SwiftUI does not expose for this milestone: status-item control, programmatic panel toggle, exact screen placement, global hot-key registration, key-window activation, and reusable standard-window ownership.

- The panel uses the status item's actual `NSScreen`, not `NSScreen.main` by default.
- Its proposed frame is clamped with an eight-point horizontal margin and to the selected screen's complete visible frame.
- Deterministic tests cover a secondary display with a negative horizontal origin and a display below the primary with a negative vertical origin.
- The compact panel uses `canJoinAllSpaces`, `fullScreenAuxiliary`, and `transient` collection behavior.
- The standard window uses `moveToActiveSpace` and `fullScreenPrimary`, restores one autosaved frame, disallows tab duplication, and retains its controller only while visible.
- Compact-panel actions finish before the hosted surface is released. Search routes through the reusable standard window, while Settings uses one reusable coordinator-owned native window instead of an unsupported responder-chain selector. Panel activation is synchronous and unanimated so a visible footer cannot briefly appear before it accepts input.
- Initial and restored standard-window frames pass through one deterministic visible-frame clamp. Short, negative-origin, and lower-origin display cases are covered directly.
- Status-item action monitoring is installed after the originating click completes. Its outside-click path also compares the pointer with the panel's current screen frame, so a click delivered to the panel cannot dismiss the hosted surface before its SwiftUI button action runs.
- Settings validates its autosaved frame every time it is presented, restores the intended 520 by 390-point size, and clamps the result to the current visible display. This repairs corrupt zero-width or offscreen AppKit autosave data rather than presenting an apparently inert invisible window.

Hooli's Screen Sharing session exposed one 3072 by 1280 remote display. Native inspection proved right-edge status placement, visible-frame clamping, the panel-to-window route, window reopening on the active desktop Space, and the full-screen-capable standard window configuration. A physical secondary display and a separate full-screen-app Space were not available in this session; the deterministic geometry tests and collection-behavior inspection cover those arrangements pending Lance's acceptance review.

## Accessibility

- The status item exposes a stable Meridian label, a current value for its icon/time mode, and an explanatory tooltip.
- The shortcut recorder exposes label, value, recording state, cancellation, and conflict feedback.
- VoiceOver's Control–Option chord is explicitly excluded from global shortcut recording.
- Saved-place rows keep complete spoken time, date, relative day, offset, weather, daylight, selection action, and Return/Space behavior.
- Native pickers label menu-bar display and remote-place choices.
- The accepted Reduce Motion transitions remain unchanged.
- The menu and panel use native focus and key-window behavior; no custom key polling or accessibility permission is introduced.

## Lifecycle, performance, and network evidence

All figures below came from the unsigned universal Release or deterministic Debug app on Hooli as `clockdev` after the initial M7 implementation shape. The acceptance-correction closeout repeats the panel-closed idle sample before this review is handed back.

| State | CPU | Memory | Threads | Internet sockets | Notes |
| --- | ---: | ---: | ---: | ---: | --- |
| Release, all Meridian surfaces closed | 0.0% | 18 MB in `top`; 65,184 KB RSS in `ps` | 5 | 0 | Weather-cache modification time stayed `1788298501` for 12 seconds |
| Release, compact panel settled | 0.0% | 63 MB | 5 | 0 | Existing stale cache remained unchanged |
| Debug review, unsaved Paris globe settled | 0.0% | 191 MB | 5 | 0 | MapKit search completed before the idle sample |
| Acceptance-corrected Release, all surfaces closed | 0.0% | 64,384 KB RSS after 12 seconds | 5 | 0 | Weather-cache modification time stayed `1788322414` for 12 seconds |

The global shortcut blocks in Carbon's event loop rather than waking a timer. Closing the panel removes its hosted SwiftUI surface; closing the standard window does the same. Those disappearances deactivate their weather consumers. No native-interaction source adds a timer, polling task, repeating dispatch source, or renderer loop. The Metal view remains `enableSetNeedsDisplay = true` and `isPaused = true`; it redraws only after state or interaction changes.

## Verification

- Focused acceptance-correction tests: 26 passed, 0 failed, including retry progress, duplicate suppression, success, stale-cache failure, and standard-window geometry.
- Complete Debug suite with signing disabled at invocation: 93 passed, 0 failed. Xcode used its local ad-hoc test-injection mechanism, not a development identity.
- Clean reduced-priority unsigned universal Release build: passed for arm64 and x86_64 with Swift warnings treated as errors.
- Release binary: confirmed universal with `lipo`.
- `git diff --check`: passed.
- Xcode project plist validation: passed.
- Native Hooli review: menu-bar panel, keyboard place movement, native command menu, search, unsaved Paris Return jump, Settings, standard window, active-Space reopening, and idle globe inspected. A temporary DEBUG-only event trace then captured two physical passes for each compact footer action: every inside click was retained, each corresponding button action fired, the panel dismissed afterward, and the destination became key at a valid 900 by 600-point standard-window frame or 520 by 390-point Settings frame. The trace instrumentation and temporary trace file were removed after diagnosis; the frame, click-dismissal, and hit-target regression tests remain. A fresh signed build then passed Settings, Search, and Open Meridian again without instrumentation.
- Informational build output: App Intents metadata extraction is skipped because Meridian has no App Intents dependency. Test postprocessing also reports that signed Xcode XCTest support libraries are not stripped; neither is a Meridian compiler warning.

Repository signing remains manual/ad hoc (`CODE_SIGN_IDENTITY = "-"`) with no developer team or provisioning profile in the project. M7 Release verification was unsigned. XCTest was also invoked with signing disabled; Xcode's harness locally reported ad-hoc signing for test injection and never selected a development identity. The separate live WeatherKit check reused the private M6 automatic-signing procedure only in an ignored Derived Data folder. It did not print or persist a team identifier in source, and no project signing setting, profile, certificate, or private signing material changed.

## Review captures

- `.build/review/m7/01-menu-bar-default.png`
- `.build/review/m7/02-global-shortcut-open.png`
- `.build/review/m7/03-keyboard-place-navigation.png`
- `.build/review/m7/04-keyboard-search.png`
- `.build/review/m7/04-native-command-menu.png`
- `.build/review/m7/05-unsaved-globe-jump.png`
- `.build/review/m7/06-shortcut-settings.png`
- `.build/review/m7/07-expanded-keyboard-state.png`
- `.build/review/m7/08-display-space-review.png`
- `.build/review/m7/interaction-evidence.md`
- `.build/review/m7-acceptance/01-signed-weather-fresh.png`
- `.build/review/m7-acceptance/02-search-empty-centered.png`
- `.build/review/m7-acceptance/03-short-window-place-row.png`
- `.build/review/m7-acceptance/04-globe-label-targets-london.png`
- `.build/review/m7-acceptance/05-globe-footer-adaptive.png`
- `.build/review/m7-acceptance/06-place-management-home.png`

## Acceptance and repository boundary

Lance accepted M7 after validating every screenshot-led correction and repeatedly exercising the compact-panel Settings, Search, and Open Meridian routes on Hooli's physical desktop. Final closeout retained the two traced root-cause fixes and their regression tests while removing all temporary tracing. At this M7 closeout gate, M7.1 had not begun; it was later accepted separately in [`m7-1-review.md`](m7-1-review.md). M8 ambient mode, Worlds, sharing, App Store work, and later milestones remained untouched by M7.
