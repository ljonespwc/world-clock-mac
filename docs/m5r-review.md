# M5R core code and architecture review

**Status:** Accepted by Lance and complete after final closeout verification on Hooli as `clockdev`. M6 is the single next milestone and has not begun.

## Scope and method

This review covers the complete accepted M1-M5 production and test foundation. It started from synchronized, clean personal-Mac and Hooli checkouts at `6bfe262062469e9e927497003f7186cf764fface`, then reviewed the SwiftUI surfaces, application state, persistence, time travel, solar calculations, place search and management, globe coordination, Metal bridge and renderer, and deterministic tests.

All native builds, tests, process sampling, and visual inspection ran in `/Users/clockdev/Developer/world-clock-mac` on Hooli as `clockdev`. The personal Mac was used only as the control and documentation checkout.

## Ownership and component boundaries

- `WorldClockApp` creates the sole live `ApplicationState`. It is shared by the menu-bar panel and standard window.
- `ApplicationState` is the only mutable owner of Worlds, the active World, saved places, focused saved or unsaved place, preferences, removal Undo, the live/exploring mode, and the canonical selected `Date`. It is also the only caller of `WorldPersistence` for application mutations.
- The one live-clock task is owned by `ApplicationState`. In production it sleeps to the next minute boundary; tests may inject a short interval. Presentation components do not own clocks or timers.
- `SolarAlmanacCache` instances are presentation-local derived caches. They calculate from the canonical selected instant, coordinates, and timezone and own no time, World, or persistence state.
- `PlaceSearchView` owns only transient query, result, selection, and request state. A result becomes the canonical `ApplicationState.focusedPlace`; saving still goes through `ApplicationState`.
- `GlobeViewModel` is a focused rendering coordinator for camera rotation, projections, interaction/animation state, derived places, and the selected renderer instant. Publishing that renderer instant is necessary for the `NSViewRepresentable` bridge to refresh Metal lighting; it is not an independent clock or store.
- `MetalGlobeView` consumes `GlobeViewModel.renderInputs`. Its `MTKView` is paused, uses `enableSetNeedsDisplay`, and renders continuously only during manipulation or focus animation.

`WorldSurfaceView.swift` remains a small composition surface. The former 882-line `SharedClockComponents.swift` was split along implemented responsibilities into `ClockPresentationComponents.swift` (clock rows and headers), `TimeTravelControls.swift` (shared ruler and daylight lanes), and `OffsetModeControl.swift` (the native segmented-control bridge). No framework, dependency container, generic protocol layer, alternate store, or later-milestone abstraction was added.

The obsolete M1 proof surface and its proof-only globe model API were removed. The trivial render-policy wrapper was also removed so the UI directly expresses the two real continuous-render conditions.

## Material findings resolved

1. **Panel-closed clock churn.** The selected instant was updating every second although all implemented clock surfaces show minute precision. The single canonical live clock now aligns to the next minute boundary, including exact and pre-reference-date boundaries. This reduced a closed-panel Release process from roughly 2.6-3.1% CPU and about ten idle wakeups per second to 0% in ordinary samples, with one intentional update at a minute boundary.
2. **Long-range ruler scale drift.** The shared ruler could recalculate a smaller span during the same drag, making a continuous gesture nonlinear. The gesture now freezes both its reference instant and scale until pointer-up, including the drawn scale.
3. **Stale Metal lighting after Return to Now.** Clock details returned to live time, but the `NSViewRepresentable` bridge was not guaranteed to observe the derived globe date change. `GlobeViewModel.selectedDate` is now published, so the shared selected instant invalidates the Metal surface. Native inspection verified a +2-day night view immediately returning to current daylight.
4. **Keyboard activation gaps.** Compact place rows were focusable but did not activate from Return or Space. Both keys now select the row's canonical place.
5. **Reduce Motion gap.** Place-removal Undo animation now becomes non-animated when Reduce Motion is enabled.
6. **Misleading focus affordance.** A no-op focus target on the expanded home header was removed so keyboard focus stays on actionable controls.
7. **Live-clock task lifetime.** The minute-boundary optimization initially held `ApplicationState` strongly across its sleep. The clock task now retains no application owner while sleeping, and a regression test proves the state can deallocate and cancel cleanly.
8. **VoiceOver row activation.** Saved-place rows now expose an explicit default accessibility action and button trait matching their mouse, Return, and Space activation.

The remaining proof-only Metal error strings were also replaced with product-level renderer diagnostics. The provisional `.Proof` bundle identifiers remain intentionally unchanged because M11 owns the final product name, bundle identifier, signing, and migration decision.

Focused tests were added only for the production minute-boundary schedule, clock-task lifetime, and frozen long-range ruler mapping. Existing deterministic coverage was retained for live-clock ownership, canonical selected-instant propagation, DST gaps and repeats, civil-date boundaries, solar extremes, search normalization, coordinates, marker collision and anchoring, saved and unsaved selection, persistence repair, place Undo, Return to Now, globe lighting inputs, and render-idle transitions.

## Correctness review

| Area | Evidence and result |
| --- | --- |
| Timezone, DST, and civil dates | Foundation `TimeZone` and `Calendar` remain authoritative. Deterministic tests cover Vancouver spring-forward, London fall-back, missing and repeated civil times, fractional offsets, and International Date Line relationships. |
| Solar state | Deterministic fixed-instant tests cover representative Vancouver and equatorial dates, Tromso polar day/night, invalid coordinates, and marker position. Every cache request uses the shared selected instant. |
| Search results | Normalization rejects invalid coordinates/timezones, deduplicates stable identities, preserves useful context, and is tested with a controlled provider independent of the network. Live MapKit searches for Paris and Kathmandu returned one canonical unsaved selection without changing saved data. |
| Coordinates and markers | Projection front/back visibility, disk bounds, camera rotation, drag direction, focused rotation, dot anchoring, label-side selection, and collision priority are deterministic. Selected and home dots are never suppressed by label collision. |
| Globe lighting | The shader sun vector is deterministic and normalized. Native time travel changed the day/night texture and Return to Now restored current lighting after the published-date fix. |
| Persistence and Undo | One versioned JSON path through `WorldPersistence` handles round trips and repair of missing, corrupt, invalid-timezone, and missing-active-World data. Add, rename, reorder, remove, home repair, Undo, and relaunch persistence remain covered. |
| Return to Now | One `ApplicationState.returnToNow` restores live mode, sets the canonical date, and resumes the same clock. Clock rows, details, solar state, globe coordination, and Metal lighting consume that result. |

## Accessibility, keyboard, and native bridges

- Clock rows, daylight lanes, the time ruler, globe, markers, search results, place-management controls, Undo, and the native offset control have explicit accessibility labels; interactive controls also have values or hints where context is not self-evident.
- Expanded ruler and daylight lanes accept arrows, Shift-arrow, and Command-arrow at the documented increments. Compact rows accept Return and Space. Search accepts Return and Escape. Command-R is wired to Return to Now in compact, expanded, and globe contexts; Command-Z is wired to the active removal Undo.
- Screen Sharing showed native focus routing into Search and its text field and a native focus ring on the focused expanded place row, but did not expose the remote app's full accessibility tree. Command-key transport and hover transmission were intermittent, as expected for the transport. Direct native buttons and deterministic state tests verified the underlying actions; hover-only label promotion and exact full keyboard focus order could not be proven through this Screen Sharing session.
- The `NSSegmentedControl` bridge remains a single-purpose AppKit bridge with native selection, focus ring, accessibility label/help/value, and one binding back to `ApplicationState.offsetMode`.
- Globe focus animation already observes Reduce Motion; place-management Undo now does as well.

Complete VoiceOver rotor order, larger text, higher contrast, all locale variants, lifecycle cases, and offline product QA remain explicitly owned by M10. M7 still owns exhaustive menu-bar hover, dismissal, and keyboard navigation across Mac contexts. These later gates do not defer a known M5R correctness or ownership defect.

## Native performance baseline

Baseline environment: Hooli Apple silicon, macOS 26.6, Release configuration, 4K day and night textures, large standard window visible through Screen Sharing, no WeatherKit or later-milestone network work. CPU values are one-second `top` samples unless noted; memory is Activity Monitor physical footprint and includes Metal/IOSurface allocations.

| Surface or action | CPU | Physical footprint | Observation |
| --- | ---: | ---: | --- |
| Menu-bar panel closed, cold app | 0.0% across 5 samples | about 16 MiB | Quiet after the minute-aligned clock fix. |
| Menu-bar panel open | 0.0% across 8 samples | about 43 MiB | Clock rows and daylight lanes remain quiet between minute boundaries. |
| Expanded list, fresh process | 0.0-0.1% | about 127 MiB | One earlier 6.0% one-second sample at a minute boundary; returned immediately to 0%. |
| Globe idle, fresh | 0.0% across 8 samples | about 444 MiB | Render-on-demand; no continuous frame loop. |
| Globe idle after search/manipulation | 0.0% in ordinary intervals | about 555 MiB | Activity Monitor trace averaged about 0.6% only because it crossed one minute update; zero disk writes and not preventing sleep. |
| Globe manipulation | 4.0% peak observed one-second sample | peak about 608 MiB | Returned to 0.0% immediately after manipulation. |
| Search | 15.0% peak while MapKit returned Kathmandu | peak about 598 MiB | Returned to about 0.1% after results arrived. |
| Initial 4K globe texture pair load | 82 ms | included in globe footprint | Repeatable `MTKTextureLoader` measurement of two 4096 x 2048 textures with mipmaps. |
| Initial app process registration | 73 ms observed | cold footprint above | Final clean Release polling measurement from `open -n` to the process appearing; not a first-frame instrument. |

The globe footprint is dominated by the two 4K mipmapped textures and fullscreen Metal/IOSurface allocations. A process launched directly into the expanded list used about 127 MiB. After opening and leaving the globe, the same final-Release process retained about 328 MiB of reusable driver or allocator footprint while remaining at 0% CPU; this is below the active globe but is not the fresh-list floor. The already-rejected 8K assets were not reintroduced. M10's broader memory pass should include repeated list/globe transitions and memory-pressure observation to distinguish reclaimable graphics caching from retained growth.

An eight-second Activity Monitor trace of the settled globe showed 0.0% CPU in ordinary intervals, one 4.2% interval when the canonical minute advanced, about 0.6% average across the trace, and seven additional idle wakeups (about 0.8 per second). Direct Power Profiler capture is unavailable on this macOS version and `powermetrics` requires elevated privileges, so a direct Energy Impact number could not be proven. CPU, wakeups, disk activity, sleep prevention, and the renderer's idle state are the recorded energy proxies. M10 retains the broader signed-build GPU and energy matrix.

Repeat the baseline as `clockdev` with:

```sh
PID=$(pgrep -x WorldClock | tail -1)
top -l 8 -s 1 -pid "$PID" -stats pid,cpu,mem,time,threads,ports,state
xcrun xctrace record --template "Activity Monitor" --attach "$PID" --time-limit 8s --output /tmp/meridian-activity.trace
```

Measure the texture pair with `MTKTextureLoader`, `.generateMipmaps: true`, and the two bundled files in `WorldClock/Resources`. Capture panel closed, panel open, expanded list, globe idle, manipulation, and a representative MapKit query separately so transient work is not confused with idle behavior.

## Verification and acceptance gate

- Complete Hooli suite: 54 tests, 0 failures, with Swift warnings treated as errors.
- Clean reduced-priority Release build: passed with Swift warnings treated as errors.
- `git diff --check`: passed.
- Native Screen Sharing: compact panel, expanded list, long-range time travel, Return to Now, integrated globe, selected and unsaved locations, saved markers, collision behavior, place management, live search, time-travelled lighting, and restored live lighting inspected as `clockdev`.
- Personal-Mac and Hooli sources: byte-for-byte parity verified before closeout; final synchronization with `origin/main` is part of the accepted M5R closeout.
- Xcode emits the informational `appintentsmetadataprocessor` message that metadata extraction was skipped because this app has no App Intents dependency. There are no Swift compiler warnings or errors.

Lance accepted M5R after the final audit corrections and closeout verification. M5R is complete; M6 is the single next milestone and was not begun by this closeout. Nothing in this review begins WeatherKit, Worlds, sharing, ambient mode, global shortcuts, signing, App Store, release, or another later milestone.
