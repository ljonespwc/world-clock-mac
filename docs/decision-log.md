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
- On first run, Meridian should infer a suggested home city from the system timezone without requesting location permission, then ask the user to confirm that city or choose another.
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
- **M10.7 — Living Clock scenes and featured-place rotation** follows M10.6 and precedes M11. It owns the 15-state clear/cloud/rain/storm/snow by day/twilight/night catalogue, calm automatic place rotation, manual navigation, environmental transitions, generated-asset provenance, and any accepted AI-generated video loops.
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

## 2026-09-04 — Permit quarantined M10.7 visual research alongside M10.6

- A separate projectless GPT-6 Astra task may run M10.7 Gate A visual research while M10.6 remains the current implementation milestone. It has read-only access to Meridian and owns only its external task workspace; it cannot alter the repository, Hooli, M10.6, or production resources.
- Gate A produces three coherent visual families, each demonstrated through clear day, rainy twilight, and cloudy night. Lance selects one family before the task may generate the remaining 12 static scenes. Motion remains blocked until the complete static catalogue is accepted.
- Background plates are opaque, full-bleed, free of text and interface chrome, composition-safe around the accepted native foreground, and must not duplicate the accepted Sun or Moon overlays. Prompts, source generations, crops, provenance, transformations, dimensions, checksums, and file sizes remain preserved.
- This parallel research exception does not begin M10.7 code or asset integration, change M10.6's priority, authorize a commit of imagery, or allow M10.7 acceptance before M10.6. The full quarantine and selection gates live in `docs/m10-7-visual-production-contract.md`.
