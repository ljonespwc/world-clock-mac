# M10 review — Accessibility, offline behaviour, and quality

M10 is accepted and complete after the automated, native Screen Sharing, and Lance hands-on verification described below. M11 has not begun.

The pass started from accepted M9 at `00bcb1d3727d54564477f32b8fc1664ac390e711`. Before implementation, the personal checkout, Hooli checkout, and `origin/main` were clean and synchronized at that commit. The pre-change complete Debug suite passed 120 tests.

## Verification matrix

The pre-implementation matrix is preserved at `.build/m10-verification-matrix.md`. This is the concise result summary.

| Surface or condition | Expected result | Evidence | Result |
| --- | --- | --- | --- |
| Compact panel | Readable home and place hierarchy; reachable actions; explicit stale/unavailable weather | Hooli accessibility-size offline fixture and native screenshots | Passed within Screen Sharing boundary |
| Expanded Places | Reflow without clipped clock data; visible selected state; stable ordering | Hooli accessibility-size/high-contrast fixture, focused tests, screenshot | Passed |
| Globe | Useful place controls, selected state, no developer-facing motion copy | Source review, native fixture, Globe tests, screenshot | Passed |
| Worlds and place management | Named actions, ordered rows, safe changes and cancellation | Native sheets, persistence/sharing tests, screenshots | Passed |
| Share and World Card | Understandable image semantics and deterministic export | New summary coverage, sharing tests, native preview | Passed |
| Import | Exact preview; invalid or unsupported documents never mutate Worlds | Sharing tests and native valid-document preview | Passed |
| Ambient Display | Large-text composition; weather-unavailable language; decorative art hidden | Existing accessibility fixture/tests and native screenshot | Passed within Screen Sharing boundary |
| Larger text | Core compact/expanded rows reflow instead of relying on fixed horizontal columns | DEBUG-gated review overrides over production views and screenshots | Passed for representative sizes |
| Increased contrast | Selected row remains distinguishable without color alone | Production environment handling plus high-contrast fixture | Passed visually |
| Reduce Motion | Surface switching and Ambient drift respect the system value | Source review and existing Ambient accessibility coverage | Passed by deterministic code path; physical observation remains open |
| 12/24-hour, locale, units | No hard-coded English day period; date/time and weather units follow preferences | New `WorldTimeTests` coverage, existing weather-copy tests | Passed |
| DST and non-DST zones | Spring-forward and ordinary-zone behavior remain Foundation-derived and correct | New Sydney/Tokyo coverage plus existing DST suite | Passed |
| Offline and retry | Cached weather remains labeled stale; missing data says unavailable; retry remains usable | Injected stale-offline/unavailable providers, Weather tests, screenshots | Passed |
| Damaged weather cache | Corrupt/unsupported cache repairs to empty; valid records survive partially damaged data | Existing and new `WeatherCacheTests` | Passed |
| Damaged application data | Valid Worlds survive a partially invalid store and the personal World is repaired if missing | New persistence repair and tests | Passed |
| First run and relaunch | Seed World exists and saved Worlds/preferences restore | Persistence and interaction tests | Passed |
| Window reuse and display safety | Primary windows reuse; saved frames clamp to a visible display | Existing interaction/Ambient tests and native open-close pass | Passed within Screen Sharing boundary |
| Idle resources | No continuing renderer, timer, or runaway network work while settled | Installed Release sampling and source sweep | Passed |
| Release hygiene | No placeholder/debug wording, DEBUG fixture, accidental backend, or new background loop | Source search, Release binary search, clean build | Passed |

## Material findings and corrections

### High — partially damaged saved data discarded valid Worlds

`WorldPersistence.restore()` previously replaced the entire store with the seed World when any one persisted World was invalid. It now repairs the current version in place: valid uniquely identified Worlds survive, a missing personal World is reinserted, and an invalid active identifier falls back safely. Malformed or unsupported envelopes still repair to the seed data.

### Medium — selected place state was visual only in key surfaces

Place rows and Globe markers now expose the selected accessibility trait. Selected rows also receive an outline or leading marker, strengthened in increased-contrast mode, so the state does not rely only on a subtle fill color.

### Medium — core clock layouts did not reflow at accessibility text sizes

The compact surface can now scroll vertically at accessibility sizes. Home clocks and place rows switch from fixed horizontal columns to stacked layouts, and the expanded toolbar splits into two rows. Ordinary-size composition is unchanged.

### Medium — the World Card image lacked a meaningful semantic equivalent

The native share-preview image now has a deterministic summary naming the World, date, visible places, home status, times, daylight states, and any hidden-place count. The summary is covered by a focused test.

### Low — 12-hour parsing assumed English `AM` and `PM`

`ClockTimeText` now separates any locale-produced non-numeric day-period suffix. Arabic 12-hour output is covered alongside explicit Canadian 12/24-hour, Sydney spring-forward, and Tokyo non-DST cases.

The initial focused test run passed but exposed three Swift actor-isolation warnings at the three `ClockTimeText.pieces(for:)` calls in `WorldTimeTests`. The parser is pure, so the final acceptance correction declares that static method `nonisolated`. The clean focused Debug rerun with warnings treated as errors removed all three warnings without suppressing diagnostics or weakening concurrency checking.

### Low — Globe exposed implementation language

The visible `Rendering movement` / `Idle at rest` diagnostic was removed. The useful drag and scroll instruction remains visual but is hidden from VoiceOver because the interactive Globe exposes its own action semantics.

No unresolved blocker was found in the corrected source or automated suites.

## Changed files

- `WorldClock/ClockPresentationComponents.swift`
- `WorldClock/CompactClockSurface.swift`
- `WorldClock/GlobeMarkerPresentation.swift`
- `WorldClock/IntegratedGlobeView.swift`
- `WorldClock/NativePresentationCoordinator.swift`
- `WorldClock/WeatherReviewFixtures.swift`
- `WorldClock/WorldCard.swift`
- `WorldClock/WorldClockApp.swift`
- `WorldClock/WorldPersistence.swift`
- `WorldClock/WorldShareView.swift`
- `WorldClock/WorldSurfaceView.swift`
- `WorldClockTests/WeatherTests.swift`
- `WorldClockTests/WorldPersistenceTests.swift`
- `WorldClockTests/WorldTimeTests.swift`
- `WorldClockTests/WorldsSharingTests.swift`
- `README.md`
- `CHECKLIST.md`
- `docs/decision-log.md`
- `docs/development-runbook.md`
- `docs/m10-review.md`

The accessibility/offline launch configuration is DEBUG-only. A string scan of the final Release executable confirmed that `MeridianM10Review` is absent.

## Native verification

All commands ran on Hooli as `clockdev` at reduced priority.

- Unmodified baseline complete Debug suite: **120 passed, 0 failed**.
- Initial focused persistence/time/sharing/weather-cache suite: **38 passed, 0 failed**, with **three Swift actor-isolation warnings** at the `ClockTimeText.pieces(for:)` test calls.
- Final clean focused persistence/time/sharing/weather-cache Debug suite with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`: **38 passed, 0 failed**, with **zero Swift compiler warnings**; Xcode emitted the expected App Intents metadata-extraction skip twice while processing the app and test products.
- Final complete Debug suite with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`: **127 passed, 0 failed**, with **no warning lines**.
- Clean universal Release build with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`: **passed**, with **zero Swift compiler warnings** and one expected App Intents metadata-extraction skip.
- Release architectures: **`x86_64 arm64`**.
- `git diff --check`: passed in both checkouts.
- Personal-Mac and Hooli copies of all 18 changed source, test, checklist, and review files: byte-identical.
- `Info.plist` and `WorldClock.entitlements`: valid property lists.
- Across the final focused, complete Debug, and Release logs, the only warning text is the expected App Intents metadata-extraction skip: twice in the focused log, none in the complete Debug log, and once in the Release log. There are no Swift compiler warnings.
- Installed review product: `/Users/clockdev/Applications/Meridian Review.app`.
- Installed bundle identity: `com.lancejones.WorldClock`; it is the only indexed World Clock/Meridian application bundle outside Trash and internal `.build` products.

The project build was produced with code signing disabled. The Mach-O contains only Xcode's linker-generated ad-hoc signature: no Team identifier, provisioning profile, sealed resources, or embedded WeatherKit entitlement. This is not a distribution-signed build. Local clocks, Worlds, time travel, World Card rendering, export, and import are available. Live WeatherKit is not expected to authenticate in this installed review product; cached weather can still be shown explicitly as stale and absent data remains explicitly unavailable. The private signed-service proof from M6 was not repeated or altered.

Prior installed review copies and seven old indexed M8/M9 Derived Data directories were moved to Hooli's Trash and remain recoverable.

## Performance and resource check

The exact installed Release product was relaunched with state restoration suppressed and left settled with its windows hidden. Five samples at two-second intervals showed:

- CPU: **0.0% in all five samples**.
- Memory: **17 MB**.
- Threads: **5** in all five settled samples.
- Process Internet sockets: **0**.

A second practical pass measured each requested Release condition with non-elevated `top` process statistics. `POWER` is macOS `top`'s Energy Impact field.

| Condition after settling | CPU | Memory | Threads | Energy Impact | Internet sockets |
| --- | ---: | ---: | ---: | ---: | ---: |
| Panel closed after visual pass | 0.0% | 57 MB | 5 | 0.0 | 0 |
| Compact panel open | 0.0% | 80 MB | 6 | 0.0 | 0 |
| Expanded Places | 0.0% | 82 MB | 6 | 0.0 | 0 |
| Globe idle | 0.3% | 191 MB | 5 | 0.3 | 0 |
| Globe after manipulation and long settle | 0.3% | 192 MB | 5 | 0.3 | 0 |
| Ambient full screen | 0.0% | 206 MB | 5 | 0.0 | 0 |
| Post-launch weather activation and settled cache reuse | 0.0% | 44 MB | 5 | 0.0 | 0 |

The first post-manipulation sample was 0.4% CPU, 192 MB, seven threads, and 0.5 Energy Impact; it returned to the long-settled values above without intervention. Per-process GPU counters were not available through supported non-elevated tooling, so no GPU number is claimed. Visual observation showed the Globe stopped moving after interaction and Ambient remained static apart from minute-driven clock updates.

The source sweep found no new `URLSession`, network connection, timer, `TimelineView`, display link, renderer, or background task. Globe rendering remains demand-driven and Ambient remains ordinary SwiftUI content.

Raw verification evidence is retained locally at:

- `.build/m10-verification-matrix.md`
- `.build/m10-baseline-full-tests.log`
- `.build/review/m10/initial-focused-tests.log`
- `.build/review/m10/focused-tests.log`
- `.build/review/m10/full-tests.log`
- `.build/review/m10/release-build.log`
- `.build/review/m10/resource-samples.log`
- `.build/review/m10/resource-scenarios.log`

## Native screenshots

These ten restrained captures are local review evidence under `.build/review/m10/`. They intentionally show the connected Screen Sharing window so the inspection boundary is visible.

### Compact accessibility-size offline state

![Compact accessibility-size offline state](../.build/review/m10/01-compact-accessibility-offline-windowed.jpeg)

### Expanded accessibility-size offline state

![Expanded accessibility-size offline state](../.build/review/m10/02-expanded-accessibility-offline-windowed.jpeg)

### Globe accessibility-size offline state

![Globe accessibility-size offline state](../.build/review/m10/03-globe-accessibility-offline-windowed.jpeg)

### World management

![World management](../.build/review/m10/04-world-management-windowed.jpeg)

### Share preview and World Card

![Share preview and World Card](../.build/review/m10/05-share-preview-windowed.jpeg)

### Place management

![Place management](../.build/review/m10/06-place-management-windowed.jpeg)

### Compact footer after large-text scrolling

![Compact footer after large-text scrolling](../.build/review/m10/07-compact-accessibility-footer-windowed.jpeg)

### Ambient accessibility-size unavailable-weather state

![Ambient accessibility-size unavailable-weather state](../.build/review/m10/08-ambient-accessibility-unavailable-windowed.jpeg)

### Import preview

![Import preview](../.build/review/m10/09-import-preview-windowed.jpeg)

### Settings

![Settings](../.build/review/m10/10-settings-windowed.jpeg)

## Evidence limits and Lance hands-on acceptance

Screen Sharing was sufficient to inspect native rendering, scrolling, pointer activation, sheets, window creation/closing, import routing, and deterministic offline fixtures. Lance completed the reserved physical checks on the `clockdev` desktop before accepting M10.

- Physical-keyboard traversal and activation passed across the core surfaces. The initial compact-panel Tab limitation was traced to macOS Keyboard Navigation being disabled, not to an application focus defect. After enabling that system setting, Tab and Shift-Tab reached all controls; row arrows and documented shortcuts also passed.
- A practical VoiceOver traversal passed for the core surfaces Lance inspected, with no blocking speech, focus, selection, action, ordering, or trap issue found.
- Physical sleep and wake passed.
- A physical secondary-display lifecycle check was skipped because no secondary display was available. Deterministic negative-origin selection, restoration, disconnection, and frame-clamping coverage passed and Lance accepted that evidence for M10.
- A forced real-network outage, temporary system-timezone mutation, and a repeat of the signed WeatherKit proof were not required for acceptance. Deterministic offline/cache, locale/timezone/DST, and window-restoration coverage passed; M6 already preserves the separate private signed-service proof.

Lance explicitly accepted M10 after these checks. Closeout documentation changes after the final 127-test and universal-Release verification are documentation-only. M11 is the single next milestone and has not begun.
