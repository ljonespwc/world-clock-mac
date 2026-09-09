# World Clock Decision Log

Durable decisions for the product and its development environment. The product brief remains authoritative for detailed scope.

## 2026-08-31 — Naming

- Private repository: `ljonespwc/world-clock-mac`.
- Xcode project and target: `WorldClock`.
- Provisional customer-facing display name: `Meridian`.
- The repository and code target remain neutral if the display name changes.

## 2026-08-31 — Development environment

- Hooli is the dedicated native build host.
- Native work runs under the separate standard macOS user `clockdev` at `/Users/clockdev/Developer/world-clock-mac`.
- The personal Mac remains the Codex control, documentation, review, and publishing machine, with a checkout at `/Users/lancejones/projects/world-clock-mac`.
- Xcode, Derived Data, signing credentials, platform components, and build artifacts stay on Hooli.
- SSH is the normal development path. Screen Sharing with one virtual display is used for visual inspection and private GUI prompts; High Performance is preferred when available and useful.
- Gavin and OpenClaw remain outside the initial build loop. Any later testing role must be constrained and must not receive signing credentials or direct access to the `clockdev` working tree.

## 2026-08-31 — Development access and toolchain isolation

- The personal Mac connects to the World Clock account with the dedicated SSH alias `hooli-clockdev`; `ssh hooli` remains the separate `lanceclone` operational connection.
- Hooli accesses only this private repository through a repository-scoped GitHub deploy key. Personal GitHub credentials are not copied to Hooli.
- Xcode 26.6 is installed system-wide, but `/Users/clockdev/.zshenv` sets `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` only for `clockdev`.
- Hooli’s base command-line tool selection remains `/Library/Developer/CommandLineTools` so Gavin’s environment is not changed.
- Install and use only macOS development support for version 1.0. Mobile, Watch, TV, and Vision simulators and the optional predictive-code model are omitted.
- Run native builds and tests with reduced process priority.

## 2026-08-31 — Platform and distribution

- Native Swift and SwiftUI Mac application.
- Provisional minimum deployment target: macOS 15 on Apple silicon.
- Mac App Store distribution with a paid-upfront model.
- No iPhone, iPad, Apple Watch, Apple TV, or Vision Pro targets in version 1.0.

## 2026-08-31 — Globe rendering

- The globe is a custom Metal renderer hosted in SwiftUI through `NSViewRepresentable` and `MTKView`.
- Begin with bundled compressed 4K daytime and static nighttime-light textures; evaluate 8K only after measuring visible benefit and resource cost.
- Derive the day/night terminator from the shared selected instant and a shader sun-direction vector.
- Render accessible city labels and interaction state as sharp SwiftUI overlays.
- Redraw continuously only during manipulation or animation.
- Do not introduce Unity or another general-purpose game engine.

## 2026-08-31 — Globe scope

- The globe communicates geography, time, daylight, and human presence.
- It does not visualize live or forecast weather.
- No satellite feed, radar, precipitation tiles, cloud maps, or licensed meteorological raster service is required.
- WeatherKit remains place-level information for saved-city rows and selected-city details.

## 2026-08-31 — Product differentiation and Worlds

- The product hierarchy is: the living world experience first, Worlds second, and sharing-led distribution third.
- A World is a named local collection of people and places such as Family, Toyo, Clients, or a project team.
- Version 1.0 supports multiple local Worlds and snapshot sharing without changing the no-account, no-backend product boundary.
- A share contains a beautiful World Card image for immediate preview and a versioned portable `.meridianworld` file for import. The recipient receives an independent local copy, not membership in a live workspace.
- The primary acquisition loop is: create a World, share it in Slack, let a teammate preview it, lead them to install Meridian, and import the World.
- Version 1.0 uses the standard macOS share sheet. Slack is a high-value destination, not an API integration or required dependency.
- World exports contain only the explicit World definition: display names, cities, IANA timezones, coordinates, ordering, and necessary metadata. They do not require email addresses, Slack IDs, weather caches, device location, accounts, or employee-status data.
- Live synchronization, shared editing, roles, permissions, presence, team administration, a hosted web builder, hosted preview pages, and direct Slack integration come later, if the native snapshot loop proves valuable.

## 2026-08-31 — M2 application foundation

- Meridian uses one native SwiftUI `MenuBarExtra` and one detachable standard `Window` backed by the same `ApplicationState` instance.
- `ApplicationState` owns the single live-clock task and canonical selected `Date`; presentations observe that state and do not start independent update loops.
- Closing the standard window leaves the menu-bar application running. The menu-bar extra uses an explicit insertion binding, and the application delegate declines termination when the last window closes.
- Worlds and entries are versioned `Codable` value models stored as JSON data in `UserDefaults`. Invalid, corrupt, missing, or unsupported local data repairs safely to the restrained personal seed World.
- The seed World is `My World`, with Vancouver as home followed by New York, London, Tokyo, and Sydney. Models support multiple local Worlds, but M2 exposes no Worlds-management or sharing interface.
- Foundation `TimeZone`, `Calendar`, and locale behavior remain authoritative for offsets, civil dates, daylight-saving transitions, and formatting.
- Retain the macOS 15 deployment target. The M2 lifecycle, persistence, and time APIs compile cleanly for macOS 15 in the Hooli Release build.

## 2026-08-31 — Default surface and first-run home city

- The menu-bar panel is Meridian's normal and default surface.
- **Open Meridian** reveals the expanded standard window. Both surfaces continue to present the same active World and selected instant from the shared `ApplicationState`.
- On first run, Meridian should infer a suggested home city from the system timezone without requesting location permission, then ask the user to confirm that city or choose another. This first-run suggestion was superseded by the explicit M11 choice recorded on 2026-09-06 below.
- The inferred city must not become permanent until the user confirms it.
- Vancouver remains only the development seed until the first-run confirmation flow exists.
- Place search and first-run onboarding are not part of M3 and remain deferred to their later milestones.

## 2026-08-31 — M4 shared time travel

- Every expanded daylight lane maps the pointer to that place’s local civil day, then resolves it through Foundation `Calendar` and `TimeZone` into the one canonical selected `Date` owned by `ApplicationState`. Daylight-saving gaps resolve forward and repeated hours use the first occurrence deterministically.
- Entering exploration stops the single live clock from mutating the selected instant. Return to Now restores live mode, selects the current instant, and resumes that same clock; no parallel timer or presentation-owned date model exists.
- The shared ruler is symmetric around Now so past and future exploration have equal orientation. The expanded window is the primary time-travel workspace; the compact menu-bar panel reflects the same explored instant and retains direct routes to the expanded window and back to Now.
- Command–R is the app-local Return to Now shortcut. Control–Option combinations are reserved for VoiceOver and must not be used for Meridian commands.
- Haptic ticks were evaluated and intentionally omitted. The ruler, distance language, and synchronized movement provide sufficient orientation, while ticks during rapid dragging would add excessive feedback.
- Relative-to-home versus UTC remains a persisted per-World preference. During M10.5 refinement, the compact segmented control was removed from the home hero: Relative to home is the everyday default, UTC remains available in Settings under Time differences, and compact and expanded rows continue to reflect the active preference.
- M4 does not integrate the globe. It preserves the canonical selected instant that M5 globe lighting and coordination will consume.

## 2026-08-31 — Post-M5 architecture review gate

- M5 must keep compact and expanded clock surfaces, place search and editing, globe presentation, Metal coordination, and shared state in focused files rather than extending `WorldSurfaceView.swift` as a catch-all implementation file.
- File separation must preserve one canonical `ApplicationState` and selected instant. It must not create parallel clocks, presentation-owned state stores, search stores, globe stores, or persistence paths simply to make files smaller.
- After M5 is accepted, Meridian pauses for M5R: a complete code, architecture, accessibility, correctness, and native performance review of the local product foundation built through M5.
- M5R resolves material findings and records genuinely lower-priority work durably. M6 WeatherKit and caching work cannot begin until the review gate is accepted.
- The review should improve boundaries that the implemented product proves necessary, while avoiding speculative frameworks, generic architecture, or abstractions for later milestones.

## 2026-09-01 — M5 personal places and integrated globe

- Apple `MKLocalSearch` provides local city, region, airport, and timezone-oriented search without a Meridian backend. A result can become the shared focused place before it is saved, then be added explicitly to the active World.
- Saved-place add, rename, reorder, remove, undo, home repair, persistence, list selection, globe focus, and local details all flow through the canonical `ApplicationState`; search and globe presentation do not own alternate World or clock state.
- The integrated globe uses the accepted 4K NASA daytime and nighttime-light textures documented in `globe-asset-provenance.md`. The evaluated 8K pair is rejected for version 1.0 because it materially increases payload, memory, and load time without a meaningful visible improvement at the rendered Retina scale.
- Saved places use geographically anchored dots. Labels remain restrained and become prominent for the focused place, home, hover, or keyboard focus rather than turning the globe into a permanently labelled map.
- Globe lighting, place details, and clock surfaces consume the same selected instant. Globe mode visibly identifies exploration and provides the same Command–R Return to Now action as the clock surfaces.
- The renderer remains demand-driven and idle at rest. Formal panel-open, panel-closed, globe-idle, globe-manipulation, memory, and energy baselines remain an explicit M5R acceptance requirement.
- M5 is accepted after 52 passing Hooli tests, a clean Release build with compiler warnings treated as errors, native visual inspection, live representative MapKit searches, and byte-identical personal-Mac and Hooli source trees. M5R is now the mandatory next milestone; M6 remains blocked.

## 2026-09-01 — M5R local-foundation review

- `ApplicationState` remains the sole mutable application owner and clock owner. Its production clock advances at minute boundaries because every implemented surface presents minute precision; tests may still inject a short interval deterministically.
- Globe camera, projection, and interaction remain derived coordination in `GlobeViewModel`. Its selected renderer instant is published so the `NSViewRepresentable` and Metal surface reliably consume changes to the canonical application instant, including Return to Now; this does not establish a second clock or persistence path.
- Shared clock presentation is separated only by current cohesive responsibilities: clock rows and headers, time-travel/daylight controls, and the native Settings preference for offset presentation. The M1 proof surface, proof-only globe API, and obsolete compact offset-control bridge are removed rather than preserved as milestone leftovers.
- A shared-ruler gesture freezes its reference instant and long-range scale through pointer-up. The scale may adapt between gestures, never during one gesture.
- The minute-boundary clock task does not retain `ApplicationState` while sleeping. Saved-place rows expose the same selection through mouse, Return, Space, and the default VoiceOver action.
- The M5R Hooli baseline and verification record lives in `docs/m5r-review.md`. The Metal renderer remains render-on-demand and quiet at rest. Direct Energy Impact could not be captured without unsupported or elevated tooling, so CPU, idle wakeups, disk activity, sleep prevention, and renderer state are the durable energy proxies until M10's wider quality pass.
- M5R is accepted and complete after Lance's review, the coordinator's final audit corrections, 54 passing Hooli tests, a clean Release build, and checkout synchronization. M6 is the single next milestone and has not begun.

## 2026-09-01 — M6 WeatherKit App ID prerequisite

- WeatherKit requires an explicit App ID during M6, earlier than Meridian's general signing and App Store work in M11.
- The durable neutral application bundle identifier is `com.lancejones.WorldClock`; the test bundle identifier is `com.lancejones.WorldClockTests`. The provisional customer-facing display name remains Meridian.
- The former proof identifiers must not be registered or provisioned. No Apple developer team identifier, provisioning profile, credential, or signing material belongs in the repository.
- M6 implementation and repository verification use unsigned builds. Its one signed request was a separate private Xcode acceptance gate; general signing, distribution, and App Store configuration remain in M11.

## 2026-09-01 — M6 WeatherKit service configuration and acceptance

- Apple WeatherKit must be enabled for the explicit App ID `com.lancejones.WorldClock` under both **App Capabilities** and **App Services** in the Apple Developer portal. The two settings are distinct; enabling only the capability does not activate the live service.
- Changing the App Services setting can invalidate an existing provisioning profile. Refresh or regenerate the Xcode-managed profile before rebuilding the signed app, then verify that both the embedded profile and app signature contain `com.apple.developer.weatherkit = true`.
- The repository preserves the canonical bundle identifier and `WorldClock/WorldClock.entitlements`. Developer-team selection, automatic-signing state, certificate identity, and provisioning-profile values remain private Hooli state and must not be synchronized or committed.
- M6 is accepted after real current and hourly WeatherKit responses for five saved locations, coherent shared-instant forecast presentation, Return to Now, genuine Apple Weather attribution and legal-link validation, 74 passing tests, a clean warnings-as-errors Release build, and idle request/performance verification. M7 is the single next milestone and has not begun.

## 2026-09-01 — M7 native Mac interaction implementation gate

- Meridian defaults to a restrained template globe icon in the menu bar. Settings may instead show local time or one identifiable saved remote place and time. The mode and remote-place identity use a separate version-2 native-interaction preference payload; they do not enter portable World data.
- Option–Space is the default global open/dismiss shortcut. A native recorder supports replacement, disable, and reset; modifierless and VoiceOver-reserved Control–Option combinations are rejected. Carbon hot-key registration is event-driven, requires no Accessibility permission, and rolls back to the previous registration and persisted value after a conflict or save failure.
- The menu-bar surface uses one `NSStatusItem` and a focused `NSPanel` bridge because SwiftUI `MenuBarExtra` exposes no supported programmatic open/dismiss operation for the global shortcut. The panel and one reusable standard `NSWindow` still host the same SwiftUI surfaces, root `ApplicationState`, `WeatherCoordinator`, selected instant, World, focused place, and persistence paths.
- Meridian retains the regular native application lifecycle and standard Dock/menu presence. An accessory-only activation policy was rejected because it prevented reliable key-window activation in native review and was not required by the product brief. A native Navigate menu exposes Search, Places, Globe, and Return to Now with Command key equivalents.
- The compact panel anchors to the status item's actual screen, clamps to that screen's visible frame, joins all Spaces, and can appear beside a full-screen app. The standard window is reused, restores its frame, moves to the active Space when reopened, supports ordinary macOS full screen, and does not create duplicate application state or windows.
- Dismissing the compact panel destroys its hosted surface, and closing the standard window removes its hosted surface, so weather consumers deactivate while the process and event-driven shortcut remain available. Panel-closed Release sampling found 0.0% CPU, no process Internet sockets, and no weather-cache modification during the observation interval.
- Compact-panel destinations are routed by the native presentation coordinator before the hosted panel surface is released. Search opens on the reusable standard window, and Settings uses one reusable native settings window; unsupported responder-chain selectors and a panel-owned search sheet are not used. The panel becomes key synchronously without an opening animation, and each footer destination owns a full 36-point target so the visible controls accept input immediately and do not depend on precise text acquisition.
- At the initial implementation gate, M7 had 84 passing tests and a clean unsigned universal warnings-as-errors Release build but remained unaccepted and uncommitted pending Lance's hands-on review. M8 had not begun.

## 2026-09-01 — M7 acceptance corrections

- Custom AppKit-hosted SwiftUI surfaces use their own appearance lifetime to register and unregister weather consumers. They do not gate visible-window requests on environment `scenePhase`, because the Settings-only app scene remains background for these separately owned AppKit windows.
- Weather retry state remains coordinator-owned and event-driven. One published batch state serves compact, Places, and Globe surfaces; duplicate retries are suppressed, and no polling or additional coordinator is introduced.
- Standard-window initial and restored frames use a deterministic selected-screen `visibleFrame` clamp with an ordinary margin. The supported minimum is 900 by 600 points, with native vertical scrolling for shorter content areas.
- A globe place marker is one accessibility button containing both the dot and its visible label; collision selection and marker semantics remain unchanged.
- A global outside-click monitor must classify the click against the compact panel's current screen frame before dismissing it. AppKit can deliver that monitor callback for a click that also landed inside the panel; dismissing immediately destroys the hosted SwiftUI surface before its button action runs.
- Reusable auxiliary windows validate and clamp their autosaved frames every time they are presented. Settings repairs corrupt or zero-width saved geometry to its intended 520 by 390-point size instead of trusting AppKit autosave data blindly.
- M7 is accepted after Lance's full hands-on review of the screenshot-led corrections and physical validation of the compact footer routes, 93 passing Hooli tests, a clean universal warnings-as-errors Release build, a fresh signed smoke pass, and removal of the temporary diagnostic trace. The quiet globe icon remains the default menu-bar treatment; local time and one named remote place remain optional Settings modes.

## 2026-09-01 — M7.1 globe marker and background study

- The accepted atmospheric limb, colour, density, rim, haze, and outward falloff are frozen. M7.1 does not add stars or compare atmosphere variants.
- Marker geometry is corrected before visual comparison: the dot remains precisely on the geographic coordinate, the city name sits beside it with a deliberate gap and collision-aware side placement, and dot plus label remain one semantic clickable target that focuses and rotates to the city.
- Home uses a stable core dot with only a slow breathing outer halo. The halo stops when the globe is not visible and becomes static under Reduce Motion; selected-place highlighting remains distinct.
- Background evidence compares the existing gray-blue baseline, a deep ink blue-charcoal gradient with a subtle lift behind the globe, and a warm off-white matching the surrounding Meridian surface. Globe geometry, selected instant, lighting, atmosphere, markers, and display conditions stay identical.
- The comparison selector is developer-only and temporary. M7.1 closes with one chosen background, every rejected variant and experiment path removed, focused and complete verification passing, and no measurable idle regression.
- On 2026-09-02 Lance selected the deep ink blue-charcoal gradient and accepted the corrected marker geometry and restrained home halo. The production shader keeps only that background: a subtle lift behind the globe and darker outer edges, with the accepted atmosphere and no stars unchanged. The temporary selector, gray-blue branch, warm off-white branch, and selector-specific test were removed.

## 2026-09-02 — M8 ambient display implementation gate

- Ambient is one reusable coordinator-owned `NSWindow` hosted from the accepted `NativePresentationCoordinator`. It consumes the root `ApplicationState`, canonical selected instant, active World, `SolarAlmanac`, and existing `WeatherCoordinator`; it introduces no alternate clock, world, weather owner, or persistence model.
- The 1.0 direction is one adaptive visual system rather than a theme picker. Home-place solar state at the canonical instant selects a warm editorial day composition, an astronomical-print civil-twilight bridge, or a spatial deep-ink night composition. Civil twilight is the below-horizon interval within 45 minutes of a real sunrise or sunset event.
- Ambient's celestial signature uses two bundled transparent cinematic raster plates: a warm luminous Sun and a semi-photorealistic ivory-copper Moon. The accepted day treatment is 20 percent smaller than the initial comparison, sits farther beyond the upper-right edge, and uses 0.74 base opacity so it remains atmospheric rather than competing with the home time. One focused placement component selects, sizes, crops, and blends the static assets for day, twilight, and night; it adds no renderer, animation loop, theme state, or alternate clock. The imagery is hidden from accessibility and does not intercept input.
- Responsive layout uses panorama, landscape, and compact compositions instead of scaling one canvas. Accessibility text sizes select larger vertical structures and fewer remote places. Weather live, forecast, stale, loading, and unavailable states remain explicit in copy; time and daylight stay complete without weather.
- Protective drift is a fixed path bounded to seven points per axis and advances once every 11 minutes only while Ambient is visible. Reduce Motion uses the static zero position. No display link, continuous timeline, Metal renderer, second clock, or weather polling loop was added.
- Ambient restoration selects the available display with the greatest overlap with the saved frame and clamps disconnected or off-screen geometry into a current visible frame. Deterministic tests cover negative-origin secondary displays. Lance accepted M8 with physical multi-display lifecycle, direct VoiceOver navigation, and the broader keyboard/accessibility matrix retained for M10 quality verification rather than claimed from Screen Sharing.
- Explicit day, twilight, night, stale/offline, accessibility, and exploration fixtures exist only in DEBUG builds and cannot activate from a missing or unknown argument. The Release executable contains no review-argument string.
- Lance accepted the one-system day–twilight–night direction and the final cinematic Moon plus refined warm-Sun treatment on 2026-09-02. M8 is complete after final Hooli tests, a clean unsigned universal warnings-as-errors Release build, native refined-Sun review, idle verification, synchronized source, and commit/push closeout. M9 is next and has not begun.

## 2026-09-02 — M9 Worlds and sharing implementation gate

- M9 extends the existing persisted `World` collection and root `ApplicationState`; switching, importing, or creating a World changes only the active World and focused place. The one canonical selected instant, minute clock, weather coordinator, globe, clock surfaces, and Ambient presentation remain shared.
- The provisional portable type is `.meridianworld`, exported as `com.lancejones.meridian.world`. Version 1 is a Codable JSON envelope containing only `format`, `version`, and the World definition. It excludes weather caches, usage data, device state, credentials, accounts, paths, and presentation state outside applicable World preferences.
- Imports are bounded and untrusted: 256 KiB maximum file size, 64 entries, an 80-character World name, 100-character city and labels, a 128-character IANA timezone identifier, canonical UUID strings, valid coordinates, complete contiguous entry order, and a valid home reference. Invalid or unsupported documents never reach persistence.
- Every accepted import creates fresh World and entry identifiers and becomes an independent local copy. Existing Worlds are never replaced or merged; case-insensitive name collisions receive a numbered suffix such as `Toyo (2)`.
- The deterministic World Card is an 800 by 500-point SwiftUI composition rendered at 2x as a 1,600 by 1,000 PNG. It derives all local times, date relationships, and daylight state from the shared World and selected instant, uses Meridian's warm ivory, ink, amber, and plum family, and carries an explicit Meridian-for-Mac invitation.
- Native sharing uses `NSSharingServicePicker` with exactly the generated card and document. Native document registration and application-open routing lead to an exact import preview. No Slack SDK, OAuth, backend, upload, account, sync, hosted preview, analytics, polling loop, or continuing sender relationship was added.
- Lance accepted M9 after an ordinary Slack message showed the World Card correctly, both attachments arrived, the downloaded `.meridianworld` document opened in Meridian, the exact preview was understood, and import created a collision-safe numbered independent copy without overwriting the original. Clean installation through the finished Mac App Store listing remains an M11 distribution check.
- The import confirmation button uses the direct action label **Import World**. The surrounding preview explains that the result is an independent local copy; that implementation detail does not belong in the button label.
- M9 closes with 12 focused tests, 120 complete tests, a clean unsigned universal warnings-as-errors Release build, and byte-identical personal-Mac and Hooli source. M10 is next and has not begun.

## 2026-09-02 — M10 version 1.0 scope decisions

- Multilingual or local greetings do not earn version 1.0 scope. Reconsider them after launch only if there is evidence that they materially improve the product.
- Sharing the selected instant separately from a World does not earn version 1.0 scope. The whole World remains the unit of sharing. The September 3 shared-link decision below supersedes the earlier two-attachment delivery mechanism without changing that boundary.

## 2026-09-02 — M10 accessibility, offline behaviour, and quality closeout

- Partially damaged current-version persistence is repaired in place so valid Worlds survive; malformed or unsupported envelopes still fall back safely.
- Selected rows and globe markers expose selected accessibility state, core clock layouts reflow at accessibility sizes, increased contrast does not rely on colour alone, World Card previews have a meaningful summary, and locale-safe time parsing remains a pure nonisolated helper.
- M10 closes with 38 focused and 127 complete passing tests, a clean unsigned universal warnings-as-errors Release build for `x86_64 arm64`, and settled resource checks across the compact panel, Places, Globe, Ambient, and weather-cache reuse states.
- Lance's physical-keyboard review passed after macOS Keyboard Navigation was enabled; Tab and Shift-Tab then reached all compact-panel controls, and row arrows and shortcuts worked. Practical VoiceOver and physical sleep/wake checks also passed.
- A physical secondary-display check was unavailable and explicitly accepted on deterministic negative-origin selection, restoration, disconnection, and clamping coverage. A forced network outage, temporary timezone mutation, and repeat signed WeatherKit proof were not required for M10 acceptance because their deterministic coverage and earlier signed-service evidence remain intact.
- M10 is accepted and complete. M11 App Store release-candidate work is next and has not begun.

## 2026-09-02 — Insert M10.5 visual identity and interaction refinement before release packaging

- M10.5 is a dedicated creative refinement milestone between accepted M10 and M11. It establishes the final product identity, colour, typography, icon, information-graphic, control, composition, and motion systems across every implemented native surface and meaningful state.
- M10.5 uses a flexible coverage ledger rather than a rigid screen-by-screen sequence. Work may move among global concepts and individual surfaces, but global decisions must be tested on representative anchor, dense, atmospheric, and accessibility surfaces before rollout, and every ledger item must be resolved or explicitly waived before acceptance.
- The current native application is the design surface. The ten Solar Almanac studies remain directional. Accepted globe atmosphere, deep ink background, marker geometry, home halo, and cinematic Living Clock Sun and Moon remain starting constraints unless Lance explicitly reopens them.
- Experiments stay isolated and reversible. Rejected variants, temporary selectors, review assets, and dead branches are removed; only repeated accepted decisions receive shared ownership, without adding a speculative theme engine.
- M10.6 now follows M10.5 to implement the shared World web viewer and link-distribution flow. M10.7 then implements the richer Living Clock scene system and featured-place rotation. M11 remains the final release-candidate milestone and packages the accepted identity, sharing, and Living Clock systems while completing onboarding, signing, store presentation, clean-install testing, beta, archive validation, and submission readiness.

## 2026-09-03 — M10.5 customer-facing navigation vocabulary

- The reusable main window is titled **Meridian World Clock**. The active-World control displays that World's actual name with the single native macOS disclosure indicator; `My World` is user content, not a fixed navigation label.
- The two primary views remain **Places** and **Globe**. Customer-facing actions are **Find Place**, **Edit Places**, **Share World**, and **Living Clock**. **Manage Worlds…** remains the collection-management command in the active-World menu and the macOS World menu.
- These labels are the product vocabulary across the compact panel, expanded window, application menus, sheets, help, and accessibility copy. Existing internal names such as `AmbientDisplayView` remain implementation details; renaming types and files would add churn without improving the interface.

## 2026-09-03 — M10.5 Expanded Places visual anchor

- Lance accepts the complete Expanded Places presentation as M10.5's visual anchor: layout, deep blue-charcoal palette, Rajdhani clock typography, tight AM/PM treatment, system-sans hierarchy, semantic colour, SF Symbol iconography, row structure, weather presentation, daylight lanes, Shared Time Travel, spacing, selection, and responsive rows-only scrolling.
- The accepted native capture and exact contract live in `docs/design/expanded-places-anchor-native.png` and `docs/visual-system.md`. The high-resolution generated direction remains supporting context, not a replacement for native evidence.
- Reusable colour, clock typography, semantic-state, and interaction decisions receive narrow shared ownership. Expanded Places hero dimensions, column geometry, Earth placement, and rows-only composition remain screen-specific.
- The next visual checkpoint is the compact panel. Later surfaces adapt the shared system to their purpose and geometry; they do not copy the Expanded Places layout or introduce a speculative theme engine.

## 2026-09-03 — M10.5 compact-panel simplification

- The compact panel omits Apple Weather attribution. Meridian still requires one clear, compliant product-level Apple Weather trademark and legal-link location; the intended Settings/About home must be finalized and confirmed before M11 release acceptance rather than repeated across operational clock surfaces.
- Routine stale cached weather remains visible in each reading but does not create a transient footer during automatic refresh. The footer appears only for an active manual refresh or an actionable refresh failure, preserving retry and recovery without layout flicker.
- The active World control is text-only with one native disclosure chevron, matching the expanded-window convention. The compact-only leading stack icon is removed.
- Relative to home remains the everyday default. UTC remains a persisted per-World option in Settings and propagates through both compact and expanded presentations; the compact segmented control and its dedicated bridge file are removed.
- The compact panel shows the full date once in the home summary. Remote rows keep relative-day, familiar date-aware timezone abbreviation, and relative offset; their exact local date remains in VoiceOver rather than repeating visibly. Weather occupies the lower-right information position.
- Standard remote rows have one explicit 128-point height. The panel measures its complete five-row presentation against the active display, falls back to four complete rows when needed, and scrolls only the remote ledger beyond that limit. It never reserves an empty row when a World contains fewer remotes.
- The active-World selector shares the expanded selector's rounded container, quiet fill, and hairline, without restoring the removed leading stack icon. Opening or switching Worlds clears stale row focus and restores the canonical row only after the new content mounts, preventing a persistent square focus ring while preserving deliberate keyboard focus.
- Lance accepted the complete compact-panel visual and functional checkpoint on 2026-09-03 after hands-on review. This checkpoint acceptance does not close M10.5, authorize commit or push, select the next surface, or begin M11.

## 2026-09-03 — Shared World links replace the two-attachment acquisition flow

- The target sharing experience is one ordinary link to a read-only web presentation of the specific World being shared. The separate World Card PNG plus `.meridianworld` attachment flow proved portability in M9 but is no longer the intended customer-facing acquisition experience.
- The shared page exposes only Meridian's two core views: Places and Globe. A recipient may select places, rotate or zoom the globe, and scrub one synchronized instant, but cannot find, add, rename, reorder, remove, save, switch Worlds, open Settings, or use Living Clock.
- The shared World is an immutable snapshot, not a live workspace. Current time, local dates, offsets, daylight, solar transitions, and globe lighting may continue to calculate in the browser without creating any ongoing relationship to the sender.
- The page prominently leads to Meridian in the Mac App Store and offers the validated `.meridianworld` snapshot for download and independent import. It requires no recipient account and never overwrites an existing World silently.
- Sharing remains an explicit privacy boundary. The Mac preview must identify the World name, display names, cities, and any optional time-stamped weather snapshot that will leave the device.
- The transport is deliberately unresolved until implementation validates URL-size limits, browser/link-preview behaviour, privacy, revocation expectations, and operating cost. A client-readable payload is preferred; any hosted option must be a narrow immutable-snapshot service, not a general application backend.
- WeatherKit credentials never enter browser code. The shared viewer may show an explicitly time-stamped weather snapshot or a graceful weather-unavailable state; live browser WeatherKit is not assumed.
- This decision creates **M10.6 — Shared World web viewer and link distribution**, after M10.5 and before M11. It does not retroactively alter M9's accepted evidence, start web implementation during M10.5, authorize a general backend, or begin M10.6 or M11.

## 2026-09-03 — Separate Living Clock layout finish from weather-reactive scenes

- M10.5 finishes Living Clock's native foreground: accepted typography, information hierarchy, controls, responsive geometry, time travel, accessibility, and weather readings for the featured home and smaller remote places. Its current day, twilight, night, Sun, and Moon compositions remain a working visual foundation rather than the final weather-reactive scene catalogue.
- The regular compact panel, expanded Places view, and Globe keep their stable deep backgrounds. Whole-surface weather-reactive colour, imagery, and motion belong only to Living Clock.
- **M10.7 — Living Clock scenes and featured-place rotation** follows M10.6 and precedes M11. It owns the 30-state ten-weather-family by day/twilight/night catalogue, calm automatic place rotation, manual navigation, environmental transitions, generated-asset provenance, and any accepted AI-generated video loops.
- One place is featured at a time. Its local solar phase and weather drive the hero and environment while the remaining World entries stay visible with their own times and weather. The provisional automatic interval is 60 seconds; direct interaction or time exploration pauses it, and rotation never creates another selected instant or changes persisted order.
- Full-window static background masters are opaque. Transparency is reserved for independently composited atmospheric or celestial overlays. All names, times, weather readings, controls, focus, and accessibility semantics remain native content above the scene.
- Static scenes are the required foundation. Video remains evidence-gated: first prove clear day, rainy twilight, and cloudy night at representative native sizes. Accepted loops must be local, silent, seamless, paused while hidden, and paired with still posters for loading, failure, and Reduce Motion; runtime generation and downloaded scene media remain out of scope.
- This decision defines M10.7 but does not begin it, authorize generated asset production, reopen accepted non-Living-Clock surfaces, accept M10.5 or M10.6, commit or push, or begin M11.

## 2026-09-03 — Living Clock foreground identity and opening geometry

- Living Clock deliberately uses a more human home hierarchy than the operational Places and Globe screens. A saved identity leads, followed by city and local date; an unlabelled home leads with the city. It does not use `Now in`.
- Each new or reopened Living Clock fills the selected display's usable windowed bounds with a 12-point margin. Native full screen remains an explicit user choice, and the open window remains resizable.
- The large panorama and minimum-height ultrawide strip show the featured home plus as many as five remote readings. Smaller landscape, accessibility, and compact forms keep their responsive lower limits.
- This M10.5 foreground decision does not begin M10.7 rotation or weather-scene work, accept M10.5, or authorize commit or push.

## 2026-09-03 — M10.5 Living Clock foreground checkpoint accepted

- Lance accepts and locks the Living Clock foreground: Rajdhani clock typography, person-first home identity with city fallback, home weather and solar context, five supporting places in large presentations, responsive windowed layouts, existing cinematic Sun/Moon foundation, and the final supporting-type hierarchy.
- Solar transition times follow the active World's 12/24-hour preference. The accepted foreground remains a presentation over the canonical World, selected instant, solar data, and weather state; it adds no second clock, weather path, or background-scene engine.
- This checkpoint acceptance does not accept M10.5 as a whole, begin M10.7, commit, or push.

## 2026-09-04 — Keep Worlds in Personal-first creation order

- Manual World reordering is removed from version 1.0. It changed only selector and manager order and did not justify a drag affordance or permanent move controls on every World row.
- The protected Personal World is always presented first. Additional Worlds retain stable local creation or import order; creating or importing a World appends it after existing non-Personal Worlds.
- Existing persisted collections are normalized by moving Personal to the front while preserving the relative order of all other Worlds. World switching, naming, deletion, contents, Home, view preferences, sharing, and keyboard selection remain unchanged.
- This M10.5 simplification supersedes M9's manual World-ordering interface without reopening M9 acceptance or affecting place reordering inside a World.

## 2026-09-04 — M10.5 visual identity and interaction refinement accepted

- Lance accepts the complete M10.5 native result: Expanded Places, compact panel, Globe, Find Place, Edit Places, Worlds, World Import, Share World, Living Clock foreground, Settings/About, menu-bar presentation, information graphics, transient states, responsive behavior, and cross-state integration.
- **Meridian** is the accepted product name. Its native menu-bar signature is the restrained cyan-blue filled Americas globe; the deep ink visual system, Rajdhani clock face, system-sans hierarchy, semantic colour, row-only dividers, quiet controls, and native interaction language remain the baseline for all subsequent work.
- Final App Store application-icon and `.meridianworld` document-icon production remains an M11 packaging responsibility. Deferring those deliverables does not leave an M10.5 interface or identity gate open.
- M10.5 closes on 166 passing tests, a clean universal `x86_64 arm64` warnings-as-errors Release build, installed-product equality, review-launcher removal, settled resource checks, clean diffs, and byte-identical personal-Mac/Hooli changed files.
- M10.6 shared World web viewer and link distribution is the single next milestone and has not begun. M10.7 and M11 also remain unstarted. This decision authorizes the M10.5 closeout commit but not a push or later-milestone implementation.

## 2026-09-04 — Split M10.6 native authority from isolated web execution

- M10.6 begins with a dedicated GPT-6 Astra task in an isolated worktree. That task owns only `web/shared-world-viewer/**`: the complete local read-only website, its toolchain, fixtures, tests, evidence, and transport investigation.
- The primary Meridian task retains all Swift/Xcode work, `.meridianworld` and web-envelope authority, native privacy preview and sharing integration, milestone documentation, scope decisions, acceptance, Git integration, hosting, and release operations.
- The existing `site/landing/` marketing page is not the Shared World viewer and remains untouched. Astra may read native sources and accepted visual anchors, but it must propose rather than make changes outside its owned directory.
- Local web implementation does not authorize a backend, deployment, domain, public link, account, analytics, browser WeatherKit credentials, commit, push, acceptance, M10.7, or M11. The durable boundary and handoff gate live in `docs/m10-6-web-execution-contract.md`.

## 2026-09-04 — Keep Shared World weather live through WeatherKit REST

- This decision supersedes the September 3 assumption that M10.6 would show only a weather snapshot captured at share time.
- M10.6 uses live Apple Weather for the Shared World viewer rather than freezing weather at share time. The World definition, share snapshot, and downloadable `.meridianworld` document remain immutable; weather is ephemeral presentation data obtained for the places already contained in that World.
- Apple WeatherKit REST is the approved provider so native and web presentations share one source and condition vocabulary. A narrowly scoped Meridian service holds the private signing material, normalizes only the current/hourly fields the viewer needs, and caches responses provisionally for 20–30 minutes. No Apple credential enters browser code, a shared payload, fixtures, logs, or Git.
- The service is an explicit exception to the no-general-backend rule. It is stateless apart from bounded caching and may serve only validated places from one shared World, with a 64-entry maximum, coordinate validation and deduplication, request and response limits, and public abuse controls. It does not create accounts, editable storage, profiles, analytics, synchronization, or a continuing sender-recipient relationship.
- Current, forecast, stale, out-of-range, loading, and unavailable states remain explicit. Weather failure never compromises time, daylight, Globe interaction, Return to Now, App Store acquisition, or the matching World download. The viewer never invents historical weather or extends a provider forecast beyond its honest window.
- The web presentation carries one restrained but visible Apple Weather trademark and legal data-sources link. Before link creation, the native privacy preview explains that the World name, display names, cities, and coordinates leave the Mac and that opening the link may send those shared-place coordinates to Apple Weather through Meridian's service.
- The already-running first Astra task is not interrupted or retroactively expanded. It completes the local no-backend viewer, deterministic weather fixtures, no-weather behavior, and provider seam. Live service work begins only as a bounded follow-up after primary review; this decision does not authorize credentials, deployment, domain purchase, acceptance, commit, push, M10.7 implementation, or M11.

## 2026-09-04 — Permit quarantined M10.7 visual research alongside M10.6

- A separate projectless GPT-6 Astra task may run M10.7 Gate A visual research while M10.6 remains the current implementation milestone. It has read-only access to Meridian and owns only its external task workspace; it cannot alter the repository, Hooli, M10.6, or production resources.
- Gate A produces three coherent visual families, each demonstrated through clear day, rainy twilight, and cloudy night. Lance selected **C — Deep Vapour** and retained its refined three-state family lock as catalogue anchors. The task may generate the remaining 27 static scenes only after M10.6 is accepted and Lance separately authorizes Gate B. Motion remains blocked until the complete static catalogue is accepted.
- Background plates are opaque, full-bleed, free of text and interface chrome, composition-safe around the accepted native foreground, and must not duplicate the accepted Sun or Moon overlays. Prompts, source generations, crops, provenance, transformations, dimensions, checksums, and file sizes remain preserved.
- This parallel research exception does not begin M10.7 code or asset integration, change M10.6's priority, authorize a commit of imagery, or allow M10.7 acceptance before M10.6. The full quarantine and selection gates live in `docs/m10-7-visual-production-contract.md`.

## 2026-09-04 — Expand the M10.7 static catalogue to 30 scenes

- The earlier five-family, 15-scene plan is superseded. It compressed visibly different WeatherKit conditions too aggressively and did not explicitly handle `blowingDust`, `breezy`, `windy`, `hail`, or `frigid` in the existing five-case atmosphere mapping.
- M10.7 now uses ten visual families—clear, partial cloud, overcast, low visibility, wind, rain, storm, snow, ice or wintry conditions, and extreme heat—each crossed with day, twilight, and night. The resulting 30 static scenes explicitly cover all 34 current WeatherKit conditions without requiring a separate background for every enum value.
- Exact weather names, temperatures, and WeatherKit symbols remain native foreground information. The generated scene communicates the broader environmental character; it never relabels or replaces the provider's precise condition.
- **C — Deep Vapour** remains the selected visual foundation. Its refined clear-day, rainy-twilight, and cloudy-night images are retained as the clear/day, rain/twilight, and overcast/night anchors, leaving 27 catalogue scenes to generate. Their proof-resolution files require faithful production-resolution preparation and native full-screen crop and contrast review rather than creative replacement.
- This scope correction changes only the future M10.7 catalogue contract. It does not authorize Gate B, motion, Swift integration, repository asset insertion, M10.7 implementation, or work ahead of M10.6 acceptance.

## 2026-09-04 — Pause M10.6 and authorize M10.7 Gate B static production

- Lance paused the separate M10.6 Shared World viewer stream with its local candidate preserved for later continuation. Its product direction and ownership contract remain intact; no M10.6 acceptance, integration, deployment, or release claim follows from the pause.
- Gate B may now proceed only inside the existing projectless M10.7 visual quarantine. This sequencing exception does not authorize Swift changes, repository asset insertion, Hooli work, motion, M11, commit, push, publication, or deployment.
- Freeze and review all 27 remaining prompts before generation. Produce three solar-phase groups of nine: remaining day states against clear day, remaining twilight states against rainy twilight, and remaining night states against cloudy night. Stop after each group for primary-task quality review before beginning the next.
- The three selected Deep Vapour anchors remain unchanged. Every new plate must match their realism, atmospheric depth, colour science, cinematic restraint, foreground-safe composition, and clean full-bleed no-UI contract while truthfully differentiating its assigned weather family.

## 2026-09-04 — Integrate the complete M10.7 static catalogue and rotate featured places

- Lance deferred faithful production-resolution upscaling and authorized the complete 30-scene proof-resolution Deep Vapour catalogue to be wired into native Living Clock now. Repository copies remain byte-identical to the accepted projectless catalogue sources; no regenerated or approximate replacements are used.
- Scene selection is deterministic: the featured place's canonical solar phase is crossed with one of ten explicitly mapped WeatherKit families. All 34 currently supported condition codes are covered. Missing, unavailable, or unknown weather keeps M10.5's neutral phase composition rather than inventing a condition.
- Living Clock starts from the active World's canonical home, advances through every saved place in stable order every 60 seconds, and uses a restrained 1.2-second dissolve. Every visible supporting place is a direct button; manual selection immediately makes it the feature and restarts its full interval.
- Automatic advance pauses while the Living Clock is hidden, hovered, keyboard-focused, or exploring time. Reduce Motion changes scenes without an animated dissolve. Rotation never changes the canonical selected instant, persists a selection, or alters World order.
- The full-bleed environmental plate replaces the old standalone celestial artwork and ornamental phase lines only while a known scene is active. The accepted Sun/Moon neutral compositions remain the honest weather-unavailable fallback.
- This is a static native implementation checkpoint awaiting Lance's hands-on acceptance. It does not accept M10.7, authorize production-resolution asset replacement, begin Gate C video, resume or alter M10.6, begin M11, or authorize commit, push, publication, or deployment.

## 2026-09-04 — Preserve Living Clock scene colour with type-level contrast

- Every known environmental scene keeps the featured reading on one stable leading anchor. Solar phase no longer moves the hero between left, centre, and right; the older phase-specific placement remains only for the honest weather-unavailable fallback.
- Broad gradient or opacity scrims are rejected because they flatten the clear-day colour and create a foggy lower rail. Day scenes instead use deep-ink type. Twilight and night use warm ivory with a restrained two-point glyph shadow. No canvas-level legibility layer is added.
- Weather and solar words use the neutral foreground hierarchy while their small native symbols carry semantic colour. Hero and supporting weather readings use one temperature-first order: temperature, weather symbol, separator, then the exact condition or state description.
- This refinement does not accept M10.7, change the 30 catalogue assets, authorize production-resolution upscaling or motion, resume M10.6, begin M11, or authorize commit, push, publication, or deployment.

## 2026-09-04 — Separate icon colour by meaning and balance the Globe rail

- WeatherKit symbols retain Apple's native multicolour layers. Real sunrise, sunset, daylight-lane, and celestial data retain Meridian's solar amber and lunar blue. Cyan remains the control and selection role.
- Living Clock's small supporting-place day, twilight, and night glyphs are adaptive neutral status marks rather than solar-data graphics. They do not inherit the currently featured scene's accent/celestial pair; the active-place underline alone carries the scene accent.
- The Globe marker expresses selection with the accent ring and real daylight state with a solar or lunar centre. Home identity in import and management surfaces uses accent rather than borrowing solar amber.
- The main Globe's complete detail rail centres vertically beside Earth when it fits. Shorter windows retain a 30-point safe inset and scroll the natural-height hierarchy rather than clipping or compressing it.
- This refinement does not accept M10.7, alter the globe renderer or 30 scene assets, authorize upscaling or motion, resume M10.6, begin M11, or authorize commit, push, publication, or deployment.

## 2026-09-04 — Accept M10.7 at the static V1 boundary

- Lance accepts the complete M10.7 native result: the 30-scene Deep Vapour catalogue, deterministic mapping of all supported WeatherKit conditions, honest neutral fallback, 60-second saved-place rotation, direct manual selection, pause behavior, restrained native dissolve, responsive composition, accessibility behavior, stable supporting-place rail, semantic icon colours, and vertically balanced Globe detail rail.
- The current 1672×941 assets are accepted for V1 after native crop, contrast, performance, and Release-bundle verification. M11 will inspect them on final target displays and prepare faithful higher-resolution versions only if a visible improvement justifies the added bundle cost; this is not a mandatory redesign or automatic upscale.
- Gate C video motion is omitted from V1. The static catalogue and native transitions provide sufficient life without video size, looping, or energy cost. Motion may be reconsidered after V1 only as a separate product decision.
- M10.7 closes on 69 focused integration tests, 177 complete tests, a clean universal `x86_64 arm64` warnings-as-errors Release build, a 65 MB bundle, 0.0% settled CPU, approximately 120 MB RSS, three threads, zero Internet sockets, clean diffs, and byte-identical personal-Mac/Hooli changed files.
- M10.6 remains paused with its isolated local candidate preserved and is the single next milestone to resume. M11 has not begun.

## 2026-09-05 — Resume M10.6 and lock the simplified native daylight lane

- Lance resumed M10.6 from its preserved isolated Shared World viewer candidate. M10.6 is again the single current milestone; M11 has not begun.
- Expanded and compact native Places views now use the same restrained daylight-lane grammar selected in the web study: one current celestial marker directly on the track, short hourly ticks through day and night, and no duplicate sunrise, sunset, endpoint-moon, or vertical-needle markers.
- The night marker is a consistent lunar-blue crescent. The solar marker retains solar amber and receives a tiny deep-ink circular knockout so it remains legible while crossing the amber daylight span; the crescent receives no knockout against the darker night span.
- The lane remains presentation over the existing canonical selected instant and solar calculations. Exact sunrise, sunset, lunar phase, and time information remain available through the surrounding interface and accessibility descriptions; no new state, timer, or renderer was introduced.
- Lance accepted the native result after reviewing both expanded and compact Places views on Hooli. Final verification passed 177 tests and a warnings-as-errors universal `x86_64 arm64` Release build, with matching changed-file hashes between the personal and Hooli checkouts.
- This acceptance locks only the native lane refinement and resumes M10.6. It does not accept M10.6, authorize deployment, begin M11, or change the accepted M10.7 Living Clock boundary.

## 2026-09-05 — Select short opaque links backed by immutable World snapshots

- M10.6 will use one ordinary short HTTPS link containing a high-entropy opaque snapshot identifier. This supersedes the September 3 preference for a client-readable payload and resolves the transport choice after local evidence showed that full-document URLs become unsuitable for dense Worlds, cannot produce World-specific link previews, and cannot safely authorize public live-weather requests by themselves.
- The native app first shows the exact sharing privacy preview, then sends one bounded, versioned World snapshot to a narrowly scoped Meridian service and receives the short link for the standard macOS share sheet. No Slack SDK or destination-specific integration is added.
- The service validates before storage and holds only immutable snapshots. The viewer, World-specific link-preview metadata, exact `.meridianworld` download, and imported independent copy all derive from the same frozen snapshot. Link-preview crawlers do not trigger WeatherKit requests.
- The weather service resolves the opaque identifier and derives the permitted place coordinates from the stored snapshot. It never becomes an unrestricted proxy accepting arbitrary caller coordinates.
- Existing links never track later edits on the sender's Mac. Sharing an edited World creates a new snapshot and link. Anyone holding the bearer link can view the disclosed World, so retention, expiry, revocation, deletion limitations, abuse controls, minimal logging, cost ceilings, and rollback remain explicit pre-deployment decisions.
- This is a transport and sequencing decision, not authorization to choose a provider, purchase a domain, deploy publicly, accept M10.6, push changes, or begin M11. The service remains an exception bounded to immutable snapshot delivery, safe link previews, exact download, and WeatherKit authorization—not accounts, editable storage, analytics, synchronization, presence, or collaboration.

## 2026-09-05 — Adopt Meridian's satin-enamel globe identity in native and web

- Lance selected and authorized local adoption of the softer satin-enamel globe: deep cobalt oceans, turquoise shallows, jade land, apricot deserts, pearl ice, restrained terrain relief, warm measured night illumination, and the existing subtle blue atmosphere.
- Native and web use renderer-appropriate implementations of the same four-map identity: authored geographic colour, separate historical night emission, tangent-space normal, and roughness. Runtime Sun position, terminator, material response, atmosphere, coordinates, marker projection, selection, and time travel remain live presentation behavior rather than baked imagery.
- Night emission is derived from warm-tinted NASA Black Marble 2016 measured illumination and is documented as historical—not current population, a live feed, or invented settlement data. Day geography and colour are Meridian-authored from documented Natural Earth, GMT SRTM15+, and historical climate inputs.
- The old satellite day/night pair and comparison switch do not ship beside the adopted native assets. The web viewer uses optimized 2K derivatives and may simplify material fidelity without requiring pixel identity with Metal.
- Local integration verification passed all 177 native tests and the universal signed Hooli Release review, plus all 81 browser tests across Chrome, Firefox, and WebKit and actual in-app-browser review with real WeatherKit. Lance's final cross-surface visual acceptance remains open.
- This decision does not accept M10.6, authorize a commit, push or deployment, change the bounded sharing/service contract, or begin M11.

## 2026-09-05 — Give native Places and Globe one fixed time-travel footer

- The expanded Meridian window owns one `SharedTimeTravelRuler` below the animated Places/Globe content switch. Both views therefore use the exact same component, padding, height, keyboard behavior, accessibility semantics, and physical window position without duplicating layout or state.
- Globe scrubbing changes the existing canonical selected instant, which already drives its lighting, marker daylight state, detail time, solar data, and forecast presentation. Return to Now is provided once by the shared ruler; the former duplicate Globe-rail action is removed.
- The visible “Drag to turn · Scroll to zoom” note is removed from the Globe canvas. Its VoiceOver hint remains on the interactive globe, including rotation, zoom, and marker-selection guidance.
- Native verification passed 45 focused Globe, time-travel, and visual-system tests; all 177 tests; a warnings-as-errors universal `x86_64 arm64` Release build; and a signed Hooli interaction pass covering Globe scrub, lighting change, Places/Globe switching, and Return to Now. Lance accepted this native refinement and authorized its scoped commit and push. M10.6 itself remains open, and M11 has not begun.

## 2026-09-06 — Deploy the minimal Shared World transport and replace PNG sharing

- Lance authorized the smallest complete hosted M10.6 service. The temporary production origin is Vercel project `world-clock-shared-viewer`; immutable snapshots and distributed rate buckets use Supabase project `world-clock-shared-viewer` in `us-west-1` on free Nano compute.
- The database has exactly two private, row-level-security-protected tables: expiring immutable snapshot bytes and rate buckets. There are no user accounts, editable Worlds, listing/search endpoints, synchronization, presence, analytics, or client table access.
- A share is the exact validated `.meridianworld` v1 bytes stored for 30 days behind a 192-bit opaque bearer code. World-specific metadata, viewer data, exact download, and server-authorized WeatherKit coordinates all resolve from that frozen snapshot. Preview crawlers do not invoke WeatherKit.
- Native Share World now presents the disclosed World, creates one link, and offers Preview in Browser, Copy Link, and the standard macOS Share Link picker. The picker receives only the URL. The superseded production World Card/PNG renderer was removed; M9's historical evidence remains valid.
- The provisional product name and temporary origin are presentation/deployment inputs. A future rename changes configuration and future URLs rather than the version 1 document schema; domain selection remains an M11 gate.
- This deployment and integration do not accept M10.6, authorize a commit or push, purchase a domain, begin M11, or claim final App Store acquisition verification.

## 2026-09-06 — Accept M10.6 Shared World link distribution

- Lance accepted the native Create Link, Preview in Browser, Copy Link, and Share Link flow; the read-only Places/Globe viewer; live WeatherKit presentation; and the World-specific Slack and Messages unfurls after hands-on review.
- Closeout verification passed 60 web unit/integration tests, 126 browser tests across Chrome, Firefox, and WebKit, 29 focused native sharing/visual tests, all 176 native tests, and a warnings-as-errors universal `x86_64 arm64` Release build. A final production smoke verified snapshot creation, exact-byte download, current weather, Globe, synchronized time travel, crawler metadata, the intentional 1200×630 preview image, and rejection of malformed or private-range requests.
- M10.6 remains the narrow exception recorded above: immutable bearer-link snapshots, read-only presentation, exact independent download/import, bounded live WeatherKit, and acquisition. It does not authorize accounts, editing, synchronization, presence, analytics, or a general browser product.
- Final product naming, custom domain, App Store destination, signed clean-install acquisition verification, beta, archive validation, and submission readiness remain M11 work. M11 has not begun.

## 2026-09-06 — Begin M11 with one shared Home-confirmation foundation

- M11 begins with one bounded onboarding slice rather than the complete release-candidate checklist. Packaging, store presentation, signing, beta, archive, submission, and final-domain work remain separately gated.
- On an ordinary clean launch, Meridian does not guess a city from the Mac's timezone. The welcome screen leads with one bright **Choose My City** action, and the person chooses Home through the existing place-search path without precise-location permission.
- Confirmation replaces the five-place development seed with a protected private `My World` containing only the confirmed Home. Meridian then offers **Add People and Places** or **Not Now**; Find Place adds to that existing World and never creates a World implicitly.
- Find Place is an explicit two-step interaction with one save: first choose a geographic result, then optionally enter a name used only in that World, such as a person, family role, or office. The final Add action persists both together; leaving the name blank keeps the city as the display name. This removes the need to discover Edit Places immediately after adding someone.
- Every incoming `.meridianworld` keeps its untrusted-file validation and exact preview, then adds a required **Which one is you?** step. A recipient selects an existing entry or uses **I'm not listed** to find a place. The resulting independent copy gives that entry fresh local identity, puts it first, makes it Home, focuses it, and sets offsets to Relative to Home.
- If a shared import is the clean installation's first interaction, that single recipient choice atomically creates the one-place private `My World` and the personalized imported World. The imported World becomes active; the hosted snapshot and downloaded document remain unchanged.
- Existing users keep their private `My World` unchanged when importing. No account, sender-recipient link, synchronization, location permission, second mutable state owner, or alternate persistence path is introduced.
- Acceptance for this slice requires focused and complete Hooli tests plus native review of four journeys: ordinary clean launch, clean launch through import, existing-user import with a listed recipient, and existing-user import with an unlisted recipient. This decision does not accept the slice, authorize a commit or push, or complete M11.

## 2026-09-06 — Replace the unused public World file with direct shared-link import

- No external user depends on the provisional `.meridianworld` handoff, so version 1 does not carry backward-compatibility work for that unused public format. The versioned bounded codec remains an internal snapshot contract; Meridian no longer registers the extension or exposes a file picker, website download, or recipient-facing file workflow.
- The ordinary HTTPS share remains the single thing a sender sends and a recipient retains. A shared page offers **Open in Meridian**, which hands only the opaque code to the installed app through the provisional `meridian://share/<code>` scheme. The final product name and domain may replace that scheme during release packaging.
- A recipient may instead paste the complete HTTPS link from the first-launch **Open a Shared World** action or **File → Open Shared World…**. Meridian accepts only its exact production share origin or app scheme, validates the 32-character opaque code, retrieves one bounded immutable JSON snapshot with an ephemeral request, and runs the existing strict preview and recipient-personalization flow.
- Someone who does not yet have Meridian explores the World on the web and uses the Mac acquisition action. After installation, they revisit the same link or paste it into Meridian; they never download or locate a World document.
- The hosted raw-snapshot endpoint remains necessary for the native app and viewer. Removing the attachment route does not add accounts, editable server state, synchronization, presence, or a continuing sender-recipient relationship.
- This decision authorizes the bounded native/web implementation and verification only. It does not accept the M11 slice, commit, push, deploy, select the final name or domain, or begin another release task.

## 2026-09-07 — Accept M11 Home onboarding on native surfaces

- Lance accepts the native part of the first bounded M11 slice after hands-on Hooli review of ordinary first launch, explicit Home selection, optional person/place naming, a real shared-recipient journey, restored local state, and the Settings **Quit Meridian** action.
- A missing local store no longer persists the development seed. Ordinary onboarding creates a protected one-place private `My World`; import-led onboarding uses one recipient choice to create that private World and personalize an independent imported copy.
- The public `.meridianworld` file association and website download are removed. Shared pages hand their opaque code directly to `meridian://share/<code>`, while first launch and **File → Open Shared World…** also accept the complete production HTTPS link. The bounded version 1 codec remains the private immutable snapshot contract.
- Verification closes on 185 native tests, a clean universal `x86_64 arm64` Release build, signed WeatherKit and URL-scheme checks, 60 web tests, and 126 browser checks across Chrome, Firefox, and WebKit. The installed signed build is the sole Meridian application exposed to Lance on Hooli and is left quit for an ordinary restart.
- Final interactive-web feedback, deployment of the direct-link revision, and one production-link recipient pass remain open before the cross-surface slice closes. This native acceptance does not complete M11. Final name/domain resolution, application and document identity, sandbox and distribution signing, privacy/legal surfaces, App Store assets and metadata, a focused release code audit, clean-install beta, archive validation, and submission remain separately gated.

## 2026-09-07 — Adopt Mondo Clock and begin the bounded M11 identity migration

- Lance adopts **Mondo Clock** as the complete product name and **Mondo** as the short application name. The product name is always two title-cased words without a dash; `MondoClock` and `mondoClock` are incorrect display forms.
- The accepted surface map, exact CTAs, public domain, native scheme, stable technical boundaries, sequencing, and verification gate are authoritative in [`docs/m11-mondo-identity-migration.md`](m11-mondo-identity-migration.md).
- The App Store name is **Mondo Clock** and the subtitle is **Time zones, daylight & weather**. The website title is **Mondo — A world clock for Mac**; acquisition and handoff actions are **Get Mondo for Mac** and **Open in Mondo**.
- Public shared links will use `https://mondoclock.com/s/CODE` and native handoff will use `mondoclock://share/CODE`. The repository, `WorldClock` target/module, `com.lancejones.WorldClock` bundle identifier, internal snapshot schema, stored data, and non-visible internal type names remain stable.
- There is no customer-facing World file to rename. Historical evidence may retain Meridian; current user-visible and externally emitted branding may not.
- This decision authorizes local implementation and verification of this bounded M11 slice. It does not accept the migration, authorize commit or push, attach the domain, change DNS, deploy production, create App Store assets, submit a build, or begin another M11 release slice.

## 2026-09-07 — Complete Mondo identity implementation for review

- Current customer-visible native and web presentation now uses **Mondo Clock** or **Mondo** according to the accepted surface map. Native and web handoff emits and accepts `mondoclock://share/CODE`; new shared links use `https://mondoclock.com/s/CODE` in local configuration without attaching or deploying the domain.
- The built application, executable, display metadata, Dock/application-menu identity inputs, windows, onboarding, Settings/About, sharing, errors, accessibility text, web metadata, CTA copy, server defaults, and current branded asset names migrated together. One native `ProductIdentity` owner and the existing web product-name seam keep the runtime names bounded.
- The `WorldClock` Xcode target/module, `com.lancejones.WorldClock` bundle identifier, WeatherKit entitlement, `com.lancejones.meridian.world` private schema, stored snapshots, internal state keys, and non-visible implementation identifiers remain stable.
- Verification passed 63 web tests, a production web build, 144 browser checks across Chrome, Firefox, and WebKit, 53 focused native identity/onboarding/share/settings/menu tests, all 186 native tests, and a clean warnings-as-errors universal `x86_64 arm64` Release build. The exact unsigned Release is installed and running as `/Users/clockdev/Applications/Mondo Review.app` for Lance's review.
- This implementation checkpoint is not acceptance. No commit, push, production deploy, domain/DNS change, Vercel/Supabase production change, Apple submission, or later M11 work is authorized by it.

## 2026-09-07 — Attach the Mondo domain and authorize the identity cutover

- Lance authorized attaching `mondoclock.com` and `www.mondoclock.com` to the existing Vercel project while retaining GoDaddy nameservers. Only the GoDaddy parking A record and existing `www` CNAME were replaced; unrelated nameserver, DMARC, and Domain Connect records were preserved.
- The authoritative apex records are `216.150.1.1` and `216.150.16.1`; `www` points to `ba298bdda7af5761.vercel-dns-016.com`. Vercel reports both names correctly configured and verified, HTTPS certificates are active for both, and Lance independently confirmed the domain resolves.
- Lance then authorized a systematic commit, push, and production deployment of the reviewed Mondo identity source. This authorization does not by itself mark the identity migration accepted, complete the final production-link recipient pass, submit to Apple, or begin another M11 slice.
- Commit `9b41b05` carried the coordinated native, web, server, asset, test, evidence, and documentation migration to `origin/main`. Vercel production deployment `dpl_4C94uiyAoTkJNDdkNmtdz4hvR7jP` then served the Mondo revision at both final HTTPS names after the three non-secret production identity values were updated.
- A fresh fictional five-place production World proved the final-domain URL, Mondo-specific metadata and preview asset, exact immutable retrieval, live weather response, removed download route, and `mondoclock://share/CODE` handoff. The remaining gate is Lance's installed-app recipient journey and explicit identity acceptance.

## 2026-09-07 — Select the Mondo day-and-night globe mark

- Lance selected the Atlantic-centred blue-and-gold globe with an S-shaped terminator and one New York beacon as Mondo's source identity artwork. The reviewed 1254 x 1254 RGBA master is preserved unchanged at `docs/design/mondo-identity/mondo-globe-mark-master.png`.
- The selected file is source artwork, not a finished universal icon. M11 will derive the macOS application icon, website favicon and touch icon, and any accepted About or acquisition-button mark from this one master with deterministic, size-specific treatment and rendered-size review.
- The existing native Metal globe, Living Clock imagery, Shared World preview art, weather symbols, and product wordmark are separate presentation assets and are not replaced by the logo master. The accepted coloured SF Symbol remains the menu-bar item unless direct native review shows the derived mark is clearer at menu-bar size.
- Do not regenerate the core globe for each destination. Preserve its geography, blue-gold relationship, terminator, marker, and genuine transparency while simplifying glow and detail only where small sizes require it.

## 2026-09-07 — Integrate the Mondo globe mark across release surfaces

- The selected master now owns the macOS application icon family, the About mark, both website favicons, the Apple touch icon, and all three `Get Mondo for Mac` acquisition buttons. The buttons use a 38-point globe with an 18-point label on desktop and a 34-point globe with a 17-point label in the narrow layout.
- The application asset catalogue contains every required macOS rendition from 16 x 16 through 1024 x 1024 and compiles into `AppIcon.icns`. The exact master remains unchanged and every derivative retains real alpha.
- The website's interactive Places and Globe header uses the same real globe asset beside the Mondo wordmark instead of an ambiguous blue marker dot. It renders at 26 points on desktop and 23 points in the narrow layout.
- The menu-bar SF Symbol, native Metal globe, Living Clock art, weather glyphs, and World-specific social preview remain intentionally independent. They solve different scale and information problems and are not generic logo placements.
- Web unit tests, the production web build, the complete 186-test native suite, and a clean warnings-as-errors universal `x86_64 arm64` Release build passed. Direct rendered review covered all three acquisition placements; native packaging review confirmed the named icon catalogue and compiled icon resource. Lance's final native visual acceptance remains part of the M11 gate.

## 2026-09-07 — Complete the focused M11 release code audit

- Apple Weather attribution remains in the single accepted Settings/About location. It is not repeated across clock, Globe, Living Clock, search, management, sharing, or import surfaces.
- The checked-in release entitlement boundary now enables App Sandbox, outbound client networking, and WeatherKit only. No inbound server, broad filesystem, Apple Events, contacts, calendar, camera, microphone, or device-location entitlement is introduced.
- A signed sandbox build requires the intended Apple developer team and provisioning profile. Those private distribution inputs stay out of source control, so signed sandbox runtime and archive validation remain open M11 gates.
- Every newly created or edited local World must remain valid under the same bounded private snapshot contract used by Shared World links. First Home, New World, Add Place, and Rename Place now reject mutations that would later fail at Share; valid 64-place Worlds remain supported.
- The stale Share disclosure about downloading a copy is removed. Public document registration and download UI remain absent; the private versioned codec stays as transport validation rather than a customer-facing file.
- The audit and evidence are recorded in [`m11-release-code-audit.md`](m11-release-code-audit.md). It completed the source audit only; it did not commit, push, deploy, alter an Apple account, create an archive, upload a build, or complete M11.

## 2026-09-07 — Page larger Worlds through the accepted Living Clock rail

- Preserve the accepted panorama composition at a maximum of six evenly spaced rail positions, including the featured place. Do not shrink or crowd additional saved places into the available width merely because a display is very wide.
- When a World contains more than six places, provide restrained circular previous and next chevrons at the rail edges. The right control appears while later places remain; the left appears after moving forward. Native trackpad scrolling remains available.
- Paging never changes persisted World order. Manual selection and the existing 60-second rotation automatically reveal an offscreen featured place without shuffling the cards, and Reduce Motion removes the paging animation.
- Lance accepted the native nine-place proof. Focused Living Clock coverage passed 25 tests, the complete native suite passed 190 tests, and a clean warnings-as-errors universal `x86_64 arm64` Release build passed on Hooli.

## 2026-09-07 — Open the website and Shared Worlds in Places

- The ordinary Mondo website demo and every Shared World initially open in Places. A sender's saved native `lastUsedView` does not choose the recipient's initial website presentation.
- Globe remains a first-class view one explicit selection away, and switching views remains fully interactive after the initial render.
- A regression fixture whose saved view is Globe proves the Places-first rule across Chrome, Firefox, and WebKit. The complete web browser suite passes 147 checks.

## 2026-09-07 — Accept the final-domain direct-link recipient slice

- A fresh fictional five-place production snapshot proved the final `mondoclock.com` page and exact immutable retrieval. Although the source World deliberately saved Globe as its last native view, the recipient page opened in Places and retained Globe one explicit selection away.
- The installed Hooli review app accepted the final `mondoclock://share/<opaque-code>` handoff both while already running and from a cold launch. The preview exposed every entry before import.
- One listed-recipient pass made Vancouver first and Home. A duplicate unlisted-recipient pass found and added Victoria, made it first and Home, and created the collision-safe name `M11 Recipient Verification (2)`. Both independent copies use fresh identifiers and Relative to Home.
- Persistence comparison against a private pre-test backup proved that the two original Worlds and all their entries were unchanged. The additive verification Worlds remain available, and `Toyo Team` was restored as active.
- Focused warnings-as-errors verification of sharing, persistence, and place search passed 42 tests with no failures. The public weather refresh encountered the service's deliberate rate limit; the acceptance claim is limited to snapshot retrieval, web presentation, native handoff, and recipient personalization, with rate-limit behavior covered deterministically.
- This closes the bounded M11 onboarding and direct-link recipient slice. It does not configure private distribution signing, create App Store metadata, validate an archive, start an external beta, submit the app, or complete M11.

## 2026-09-07 — Use a 60-minute distributed cache for web weather

- The read-only Shared World viewer may reuse normalized place weather for 60 minutes. Provider timestamps and expiration remain authoritative, so an expired current observation is labelled Stale rather than presented as continuously fresh.
- Production caching belongs in the existing Supabase project, keyed by an HMAC of the fixed weather-query key. No World name, person label, share code, or client IP enters the weather cache. A bounded atomic lease coordinates cache misses across Vercel instances.
- Separate visitor abuse from provider cost. Production source permits 30 weather batches per client per minute and 5,000 globally per minute. A separate 5,000-coordinate global daily ceiling is charged only when a cache miss wins its lease and is about to call WeatherKit; cache hits cost no provider units.
- This decision authorizes local source, migration, documentation, and verification. It does not apply the Supabase migration, change production data, deploy Vercel, alter private WeatherKit material, commit, push, or complete M11.

## 2026-09-07 — Deploy the Shared World weather capacity correction

- After two newly created production links returned `429 limited` and showed Weather unavailable for every place, live inspection confirmed that the legacy pre-cache daily bucket had exhausted itself. The Worlds and links were valid.
- The bounded Supabase weather-cache migration and the Vercel correction are now deployed at `mondoclock.com`. Both affected Worlds immediately returned complete WeatherKit data for every place, and repeated requests remained successful through the shared cache.
- The interactive Places/Globe widget no longer adds a top-right **Open in Mondo** action. The page retains its three deliberate **Get Mondo for Mac** acquisition actions and its explanatory handoff copy without adding a fourth competing CTA.
- Sixty-seven unit/server tests, the production build, the complete 147-check Chrome/Firefox/WebKit matrix, and a focused 24-check shared-link matrix passed. The deployed cache table contained the expected ten deduplicated coordinate rows after the two-World proof. An instrumented live cold-concurrency proof remains open; this deployment does not complete M11, commit, or push source.

## 2026-09-07 — Close the Shared World weather launch-hardening gate

- An instrumented production proof created one disposable three-place World and sent eight simultaneous cold weather requests through `mondoclock.com`. All eight returned HTTP 200, with all 24 requested readings available.
- The provider budget increased by exactly three calls—one per unique coordinate, rather than one per request—and the distributed cache settled with three populated rows and no open leases. An immediate warm request returned all three readings with zero additional provider calls.
- The known leftover synthetic snapshot from the interrupted setup attempt and the proof snapshot were both revoked. The three synthetic weather-cache rows were removed. No user World or existing World entry was read, changed, or deleted.
- This evidence closes the bounded M11 Shared World weather-hardening gate. It does not complete M11 or authorize signing, App Store Connect, beta, archive, or submission work.

## 2026-09-07 — Prepare the minimal privacy, support, and App Store package

- Mondo's public release surface uses two dedicated pages: `https://mondoclock.com/privacy/` and `https://mondoclock.com/support/`. The main landing page links to them quietly without adding another product CTA or horizontal divider. Customer support uses `lancecj@gmail.com`.
- The privacy policy matches the actual product boundary: local Worlds by default; no account, advertising, analytics, behavioural tracking, contacts, or device-location permission; Apple Weather and place-search processing; explicit 30-day immutable Shared World snapshots; bounded shared-page weather caching; and Vercel/Supabase infrastructure.
- The native About view remains the single in-app Apple Weather attribution location. No WeatherKit disclosure is added to clock, Globe, Living Clock, search, management, sharing, or import surfaces.
- The field-by-field App Store draft is recorded in [`m11-app-store-package.md`](m11-app-store-package.md), including the exact 30-character subtitle, description, 91-byte keyword field, conservative data-collection answers, review notes, standard-EULA recommendation, Utilities category, and US$14.99 paid-upfront model.
- Seventy unit/server checks, a production web build, six focused Privacy/Support checks across Chrome, Firefox, and WebKit, and the complete 153-check browser matrix passed. One unrelated Firefox globe-idle timing assertion missed by one render during the full matrix and passed immediately on its focused rerun.
- This is a local review checkpoint. It does not deploy the pages, enter or publish App Store Connect metadata, settle account-specific DSA/export-compliance answers, configure signing, create an archive, start a beta, or complete M11.

## 2026-09-08 — Complete the unsigned M11 distribution preflight

- Mondo's release source now reports version `1.0` and build `1`, retains the stable `com.lancejones.WorldClock` bundle identifier and macOS 15 minimum, and declares that its ordinary Apple networking and HTTPS use no non-exempt encryption.
- The application bundles a privacy manifest aligned with the public policy and App Store package: no tracking or tracking domains; optional names, city-level locations, and Shared World content only; app functionality only.
- Hooli passed 192 complete tests and a clean warnings-as-errors universal `arm64 x86_64` Release build. The built application contains valid `1.0 (1)` metadata and the expected privacy manifest.
- An unsigned structural archive exposed a missing Release dSYM setting. The Release configuration now explicitly generates `dwarf-with-dsym`; the rebuilt archive contains universal app and dSYM binaries and no test bundle, debug dylib, review artifact, or provisioning profile.
- Hooli has a valid Apple Development identity but no Apple Distribution identity, and its installed profile does not match the Mondo bundle. Creating the distribution identity and matching WeatherKit-enabled Mac App Store profile is the next interactive account step.
- [`m11-distribution-readiness.md`](m11-distribution-readiness.md) records the non-secret evidence and remaining sequence. No Apple account, certificate, profile, signed archive, validation, upload, beta, App Store metadata, or submission state changed.

## 2026-09-08 — Deploy the minimal public release pages

- The Mondo Privacy and Support pages are deployed at `https://mondoclock.com/privacy/` and `https://mondoclock.com/support/`. The landing-page footer links to both without adding another product CTA or decorative divider.
- The ordinary homepage example no longer presents its synthetic World name in either Places or Globe. Shared-World URLs continue to display the sender's World name and open in Places.
- Vercel's Preview and Production `VITE_PRODUCT_NAME` and `PRODUCT_NAME` settings were still rewriting the built homepage to the provisional Meridian name. Both environments now use **Mondo**; the final production build and page title were verified directly.
- Production returned HTTP 200 for the landing, Privacy, and Support pages. A real-browser pass verified the homepage World-name omission across both views, retained shared-World identity, shared Places default, footer destinations, and support email. No post-deployment error logs were present.
- Support directs recipients to install Mondo and paste the complete shared link through **File → Open Shared World…**; it does not refer to the removed web-view **Open in Mondo** action. Public privacy copy distinguishes 60-minute fresh-weather reuse from the separate two-hour stale fallback.
- This deployment does not commit or push source, change native state, alter any World, configure Apple signing, enter App Store Connect data, upload a build, or submit Mondo.

## 2026-09-08 — Pass the focused signed-runtime regression

- The exact Organizer-validated `Mondo 1.0 (1)` archive application was installed separately on Hooli and passed focused runtime checks for live current WeatherKit, multi-result place search, immutable Shared World link creation and browser preview, Globe interaction and shared time travel, Return to Now, persistence across quit/relaunch, and representative bright-cloud and night Living Clock scenes.
- The existing `Toyo Team` World and its places were preserved unchanged. Find Place added nothing; the only remote write was one deliberately created immutable Shared World snapshot.
- The signed pass closes the immediate runtime-risk follow-up to archive validation. It does not complete the live App Store acquisition destination, exhaustive 30-scene/automatic-rotation review, clean-install beta, metadata, submission, or M11 acceptance.

## 2026-09-08 — Approve the final App Store screenshot set

- Lance approved six final screenshots captured from the signed `Mondo 1.0 (1)` release candidate: Places, Globe, Shared Time Travel at +12 hours, Living Clock daylight, Living Clock night and rain, and Share World.
- The operational captures retain Lance's chosen window composition; the Living Clock captures preserve the complete cinematic panorama. All exports are exactly `2880 × 1800`, 8-bit RGB PNGs with no alpha channel.
- The additive fictional **Friends Around the World** World is used throughout. No existing World or place was removed or modified, and no personal share URL is visible.
- The approved files and contact sheet are preserved under [`release/app-store-screenshots/`](release/app-store-screenshots/). App Store Connect entry, pricing and account-specific answers, clean-install beta, final acquisition verification, submission, commit, and push remain separate gates.

## 2026-09-08 — Close the M11 Living Clock release-package check

- All 30 scene files inside the exact signed `Mondo 1.0 (1)` application are byte-identical to the repository resources, and all repository resources still match the accepted external Gate B catalogue hashes.
- The focused warnings-as-errors `LivingClockSceneTests` pass 10 tests covering every WeatherKit mapping, the complete 30-cell matrix, bundle loading, foreground treatment, stable rail paging, manual selection, and the 60-second saved-order rotation contract.
- A complete [`scene contact sheet`](release/living-clock-catalogue-contact-sheet.png) and the approved daylight/night App Store captures show that the accepted `1672 × 941` imagery remains visually strong on Hooli's final target display. Higher-resolution replacement would add bundle cost without demonstrated V1 benefit, so the accepted catalogue remains unchanged.
- This closes the Living Clock M11 packaging gate. Clean-install beta, App Store Connect metadata and acquisition destination, submission, commit, and push remain separate gates.

## 2026-09-08 — Implement the M11 Build 2 Living Clock and forecast revision

- Finder launch and Dock reopen now lead to the main Places/Globe window; the menu-bar item remains the fast path to the compact panel. Unit-test hosts suppress only the automatic launch window so unrelated timing tests are not distorted; explicit Dock-reopen behavior remains covered.
- Living Clock is now a calm, wide strip rather than a near-full-screen destination. It opens at `1440 × 330`, is resizable down to its supported compact composition, keeps Home first, shows up to six places, and pages additional saved places with restrained chevrons without changing their order. Its title block aligns with the first card.
- Every Living Clock card combines the person/place identity, local time, actual local calendar date and Today/Tomorrow relationship, current weather, human daylight phase, and next sunrise or sunset. Its content is vertically centred. The selected card owns the environmental scene and uses one crisp bright blue-violet full-card outline across day, twilight, and night; selection no longer changes colour with the scene. Cards remain passive readouts until Forecast opens, when direct selection has the clear effect of updating the tray. The 60-second rotation remains while the tray is closed.
- The Living Clock Forecast control toggles one tray below the strip. The window keeps its top edge fixed, the tray follows the selected place, and calm automatic rotation pauses while the forecast is being read. Existing weather readouts elsewhere retain a focused outlook window. Both presentations reuse `WeatherCoordinator` rather than adding another network owner and provide current detail, the next 12 hours, and seven daily forecasts from one WeatherKit request/cache lifecycle. Severe-weather alerts remain outside this late V1 revision.
- One weather-scene canvas is pre-sized for the strip and forecast tray, then clipped to the compact height while closed. Opening and closing the tray therefore changes only the window's lower edge and reveals more of the same artwork, never recropping or moving it. A selected-place change reuses the mounted tray and crossfades its contents rather than inserting and removing vertically moving trays.
- The expanded World selector and Living Clock Forecast control suppress stray square AppKit focus surrounds while retaining keyboard operation and accessibility semantics.
- Living Clock's title block, place cards, paging chevrons, Forecast, and conditional Return to Now use compact dark glass whose strength follows the day/twilight/night scene. White foregrounds remain consistent across bright, grey, and dark art; contrast is localized to the content rather than imposed as a full-scene veil.
- The normal forecast tray receives a 600-point content allowance so its complete current-detail, hourly, and seven-day presentation does not show a vertical scrollbar. The window still caps to the selected display's usable height, preserving vertical scrolling as the honest fallback for short displays and accessibility text sizes.
- Forecast identity follows Living Clock's human hierarchy: a personal label leads with the city in parentheses on the same prominent line, while an unlabelled place shows only its city; the full local date occupies a distinct secondary line. Coming Days explicitly labels its aligned precipitation-probability, low-temperature, and high-temperature columns.
- Forecast time travel derives the current, hourly, and daily presentation from the canonical selected instant. Moments outside WeatherKit's forecast range remain honestly unavailable rather than silently borrowing live conditions. The environmental background remains within the modern 30-scene catalogue with a phase-appropriate clear plate; the unreachable procedural celestial renderer, its drift code, and the obsolete 3.5 MB standalone Sun/Moon assets have been removed from source and bundle.
- Release source is incremented to `1.0 (2)`. Hooli passes the focused 53-test Build 2 suite, all 200 Debug tests, and a clean warnings-as-errors universal `x86_64 arm64` Release build. The Release bundle contains no retired celestial assets. The unsigned review app has received a native visual pass; Lance's hands-on acceptance, signed archive, validation, upload, TestFlight pass, screenshot replacement, and App Store build swap remain open.

## 2026-09-09 — Restore continuous Living Clock rotation and direct card selection

- The post-TestFlight interaction decision supersedes the earlier hover/focus pause and passive-card behavior. Living Clock begins with Home and advances through every saved place every 60 seconds while visible and at live time; pointer presence and keyboard focus do not pause it. Manual card selection immediately changes the featured environment and restarts the selected place's full interval.
- Every visible card is a direct accessible button whether Forecast is open or closed. With Forecast open, the same selection also replaces the tray contents. Automatic rotation still pauses while the Forecast tray is open, while Living Clock is hidden, or while the canonical selected instant is being explored.
- Larger Worlds retain the existing fixed previous/next chevrons and saved order. Automatic or manual selection brings an off-page selected place into view without moving Home or shuffling entries.
- Verification passes 29 focused tests, all 201 tests, and a warnings-as-errors universal `x86_64 arm64` Release build. The already-uploaded `1.0 (2)` binary predates this correction, so release source is incremented to `1.0 (3)` for the next archive. No upload or submission is authorized by this decision.

## 2026-09-09 — Accept Build 4 rail navigation and US$14.99 launch price

- Living Clock overflow chevrons now move focus to the adjacent saved place rather than merely paging hidden cards. The fixed World order remains unchanged, and the rail scrolls only enough to reveal the selected place; Home stays first in the order but is not pinned on screen while navigating.
- Build `1.0 (4)` passes all 203 native tests and a clean warnings-as-errors universal `x86_64 arm64` Release build on Hooli. Its signed archive was uploaded and installed through TestFlight, and Lance accepted the final rail, rotation, direct-selection, and Forecast behavior on his personal Mac.
- The United States paid-upfront launch price is US$14.99, with Apple's storefront equivalents. The public landing page presents the same price on all three Mac acquisition calls to action.
- App Store build attachment, screenshot replacement, final account and acquisition checks, and App Review submission remain separate gates.
