# World Clock Build Checklist

This is the durable implementation tracker for World Clock for Mac. The product scope and user stories remain authoritative in [`docs/product-brief.md`](docs/product-brief.md); durable product and technical decisions belong in [`docs/decision-log.md`](docs/decision-log.md); the two-machine operating procedure lives in [`docs/development-runbook.md`](docs/development-runbook.md).

## How we use this checklist

- Work on one milestone at a time. Do not begin the next milestone until the current acceptance gate is met.
- Check an item only after verifying the real result on Hooli as `clockdev`.
- Keep visual studies directional. Judge native implementation in Screen Sharing rather than treating screenshots as pixel-perfect specifications.
- Run native builds and tests on Hooli with reduced priority, for example `nice -n 10 xcodebuild ...`.
- Keep the personal-Mac and Hooli checkouts clean and synchronized before beginning a milestone.
- Record any product or architecture decision that should survive future Codex tasks in `docs/decision-log.md`.
- Do not add out-of-scope features to complete a milestone.

## Current state

**Current milestone:** M11 — App Store release candidate (next; not begun)

- [x] Product direction, user stories, version 1.0 scope, and light architecture documented.
- [x] Ten visual studies created and connected to the relevant user stories.
- [x] Private GitHub repository and personal-Mac control checkout established.
- [x] Isolated Hooli user, SSH access, repository-scoped GitHub access, and remote checkout established.
- [x] Xcode 26.6 and Swift 6.3.3 installed and isolated to `clockdev`.
- [x] SwiftUI and MetalKit compiler smoke test passed on Hooli.
- [x] M1 native globe proof accepted after direct Hooli visual and interaction review.
- [x] M2 application foundation and local World state accepted after Screen Sharing review.
- [x] M3 world-now clock experience accepted after native panel and standard-window review.
- [x] M4 shared time travel accepted after native visual review and Lance’s hands-on multi-lane drag and Return-to-Now review.
- [x] M5 personal places and integrated globe accepted after native review, full search and place-management verification, and final Hooli test and Release-build validation.
- [x] M5R core code and architecture review accepted after final audit corrections, 54 passing Hooli tests, a clean Release build, and synchronized checkout verification.
- [x] M6 place-level weather accepted after signed live WeatherKit current/hourly validation, native current/forecast/attribution review, 74 passing tests, a clean Release build, and idle request/performance verification.
- [x] M7 native Mac interaction accepted after complete hands-on review of the menu-bar panel, footer destinations, keyboard routes, search, window behaviour, weather recovery, and the six screenshot-led acceptance corrections.
- [x] M7.1 globe marker and background study accepted after Lance selected deep ink blue-charcoal, accepted the corrected marker geometry and restrained home halo, and Hooli closeout verification passed.
- [x] M8 Ambient Display accepted after Lance selected the cinematic Sun and Moon, approved the refined day placement, and Hooli closeout verification passed.
- [x] M9 Worlds and sharing-led distribution accepted after Lance's ordinary-Slack preview, downloaded-document open/import, collision-safe duplicate test, and final Hooli closeout verification.
- [x] M10 accessibility, offline behaviour, and quality accepted after automated and native verification plus Lance's physical-keyboard, practical VoiceOver, and sleep/wake review.

## Milestone definition of done

Every implementation milestone must satisfy all of these before it is marked complete:

- [ ] The milestone acceptance gate is demonstrated on Hooli.
- [ ] Relevant automated tests pass.
- [ ] A clean reduced-priority Release build passes on Hooli.
- [ ] Idle resource behaviour is checked when the milestone adds animation, rendering, or networking.
- [ ] Native visual behaviour is inspected through Screen Sharing when the milestone changes the interface.
- [ ] Accessibility labels and keyboard behaviour are included with the feature, not postponed by default.
- [ ] The checklist and decision log are updated where needed.
- [ ] After Lance approves the milestone, its scoped changes are committed and pushed; both checkouts end clean and synchronized.

## M1 — Native shell and Metal globe proof

**Status:** Accepted on Hooli after direct monitor review.

**Purpose:** Retire the largest technical and visual risk before building the surrounding product.

**User stories informed:** US-17, US-18, US-20, US-23

- [x] Create the native macOS Xcode project and `WorldClock` target in the Hooli checkout.
- [x] Use SwiftUI with the provisional display name `Meridian` and provisional macOS 15 deployment target.
- [x] Create a standalone SwiftUI development window that hosts an `MTKView` through `NSViewRepresentable`.
- [x] Render a Retina-sharp sphere with a provisional bundled surface treatment.
- [x] Add accurate perspective, lighting, and an atmospheric edge treatment without pursuing photorealism.
- [x] Derive a visible day/night terminator from a supplied `Date` and sun-direction vector.
- [x] Support direct drag rotation and restrained trackpad or scroll zoom.
- [x] Demonstrate a SwiftUI city marker and accessible label projected above the Metal view.
- [x] Redraw continuously only during manipulation or animation; verify the still globe becomes idle.
- [x] Add focused tests for deterministic sun direction, coordinate projection, and rotation state.

**Acceptance gate:** A signed-off native proof can rotate smoothly, shows the day/night boundary for a known instant, keeps an overlaid city label aligned, becomes quiet at rest, and passes a clean build and tests on Hooli.

## M2 — Application foundation and local World state

**Status:** Accepted on Hooli after Screen Sharing review.

**Purpose:** Establish the smallest durable model that can drive every product surface.

**User stories informed:** US-01–US-04, US-07, US-08, US-10, US-16, US-25–US-27

- [x] Add the native application lifecycle, `MenuBarExtra`, and detachable standard window.
- [x] Define one observable application state with an active World, a canonical selected `Date`, and explicit live-versus-exploring state.
- [x] Define a local World store with stable IDs, names, ordered entries, a home/reference place, and view preferences.
- [x] Define World entries using stable IDs, IANA timezone identifiers, coordinates, order, and optional person/place labels.
- [x] Use Foundation `TimeZone`, `Calendar`, and locale APIs rather than hand-written timezone offsets.
- [x] Seed one private personal World with a restrained default set of five places for development and first-run evaluation.
- [x] Persist Worlds, active World, entries, home/reference city, clock format, units, offset mode, and last-used view locally.
- [x] Add deterministic tests for daylight-saving transitions, date boundaries, relative-day labels, and offset calculations.

**Acceptance gate:** The menu-bar app and standard window show the active World’s same five places from one shared selected instant, preserve local World state across relaunch, and pass timezone boundary tests. No sharing UI is required yet.

## M3 — The world now

**Status:** Accepted on Hooli after Screen Sharing review.

**Purpose:** Deliver the first genuinely useful daily clock before adding time travel or weather.

**User stories covered:** US-01–US-04, US-06

- [x] Design the world-panel hierarchy around home/reference place and saved-place rows.
- [x] Show local time, date, Today/Tomorrow/Yesterday, and relative-to-home offset for every place.
- [x] Add the persistent relative-offset versus UTC presentation toggle.
- [x] Build accurate sunrise-to-sunset daylight lanes with sun or moon markers.
- [x] Reflect lunar phase when the marker is in nighttime, if it remains visually quiet.
- [x] Support personal labels such as “Mum” or “Tokyo office.”
- [x] Ensure the panel opens immediately and reads clearly at its default size.

**Acceptance gate:** In three seconds, a user can understand the time, date relationship, offset, and light state of five saved places without doing timezone arithmetic.

## M4 — Shared time travel

**Status:** Accepted on Hooli after native review and Lance’s hands-on interaction check.

**Purpose:** Make synchronized exploration the product’s defining interaction.

**User stories covered:** US-07–US-11

- [x] Add direct scrubbing from a place’s 24-hour lane.
- [x] Update every place from the same selected instant without drift.
- [x] Keep the home time, distance from now, and live-versus-exploring state unmistakable while scrubbing.
- [x] Add an obvious Now action and the app-local Command–R keyboard shortcut.
- [x] Drive dates, daylight lanes, celestial markers, and every current clock presentation from the selected instant while preserving that canonical instant for M5 globe lighting.
- [x] Evaluate restrained haptic ticks and intentionally omit them: the ruler and shared visual movement provide sufficient orientation, while rapid dragging would risk excessive feedback.
- [x] Test date-boundary, daylight-saving, rapid-drag, keyboard-increment, and return-to-now behaviour.

**Acceptance gate:** Scrubbing any row moves the entire world smoothly and correctly, and the user can never mistake the explored instant for now.

## M5 — Personal places and integrated globe

**Status:** Accepted on Hooli after native review and final acceptance audit.

**Purpose:** Turn the globe proof and clock list into one coherent personal world.

**User stories covered:** US-12–US-20

- [x] Search cities, regions, airports, and timezone abbreviations without requiring timezone expertise.
- [x] Add, rename, reorder, remove, and briefly undo removal of saved places.
- [x] Replace provisional globe surfaces with the approved bundled 4K daytime and nighttime-light texture set; record asset provenance.
- [x] Plot saved places accurately and keep labels legible without overwhelming the globe.
- [x] Rotate to home on first open and to a selected place on demand.
- [x] Search and jump to an unsaved city, then optionally add it.
- [x] Synchronize list selection, globe focus, local details, and selected instant.
- [x] Create an original, meaningful transition between list and globe views.
- [x] Evaluate 8K textures only after measuring visible Retina benefit, memory cost, and load time.
- [x] Keep compact and expanded clock surfaces, place search and editing, globe presentation, Metal coordination, and shared state in focused files with clear ownership; do not continue growing `WorldSurfaceView.swift` into a catch-all implementation file.
- [x] Preserve one canonical `ApplicationState` and selected instant. Do not create parallel view-owned clocks, globe state stores, search stores, or persistence paths merely to split files.

**Acceptance gate:** A user can build the active World’s list, move fluidly between list and globe, and explore any saved or searched place without the two views feeling like separate products. The implementation also has understandable component boundaries and does not concentrate the new globe and search work in the existing surface file.

## M5R — Core code and architecture review

**Purpose:** Review and strengthen Meridian’s complete local product foundation before adding WeatherKit, caching, and network-dependent states.

**Entry gate:** M5 is accepted, committed, pushed, and synchronized across both checkouts. M6 must not begin until this review is accepted.

**Status:** Accepted and complete after Lance's review and final Hooli closeout verification. See [`docs/m5r-review.md`](docs/m5r-review.md). M6 is the single next milestone and has not begun.

- [x] Review all production and test changes from M1 through M5 for correctness, unnecessary complexity, duplicated ownership, dead code, fragile assumptions, and accidental milestone leftovers.
- [x] Review the boundaries among SwiftUI surfaces, focused presentation components, `ApplicationState`, World persistence, time travel, solar calculations, place search and editing, globe coordination, and the Metal renderer.
- [x] Confirm `WorldSurfaceView.swift` is no longer a catch-all file. Extract only cohesive components justified by the implemented product; do not introduce speculative layers, generic frameworks, or architecture for later milestones.
- [x] Verify one canonical selected instant and one clear owner for mutable application state, with no independent timers, clocks, globe state stores, or persistence paths hidden inside presentation components.
- [x] Review timezone, daylight-saving, civil-date, solar, search-result, coordinate, and globe-selection correctness at representative boundaries.
- [x] Review keyboard and VoiceOver behaviour, focus order, Reduce Motion handling where applicable, and native AppKit bridges added through M5.
- [x] Establish and record a native performance baseline for panel open and closed, globe idle and manipulation, memory, and energy use. Resolve regressions introduced through M5 before adding weather.
- [x] Run the complete test suite, `git diff --check`, and a clean reduced-priority Release build on Hooli; inspect the compact surface, expanded surface, place-management flow, search, and integrated globe through Screen Sharing.
- [x] Resolve all correctness, ownership, accessibility, and material performance findings before M6. Record any genuinely lower-priority quality work explicitly in this checklist or the decision log rather than leaving informal TODOs.

**Acceptance gate:** Meridian’s local clock, time travel, places, search, persistence, and integrated globe form a coherent, maintainable foundation; material review findings are resolved; remaining lower-priority work is durably recorded; and both checkouts finish clean, synchronized, tested, and buildable before M6 begins.

## M6 — Place-level weather

**Purpose:** Add atmosphere and practical context without turning the product into a forecast dashboard.

**Entry gate:** M5R — Core code and architecture review is accepted. Do not add WeatherKit, caching, attribution, or weather-state complexity before that gate is complete.

**Status:** Accepted and complete after signed live WeatherKit validation and final Hooli closeout verification. See [`docs/m6-review.md`](docs/m6-review.md).

**User stories covered:** US-05, US-09, US-11, US-24

- [x] Configure WeatherKit capability and required attribution without adding a backend.
- [x] Show current temperature and condition for saved and selected places.
- [x] Transition to hourly forecast data when the selected instant is forecastable.
- [x] Distinguish current, forecast, unavailable, and stale weather states.
- [x] Cache the last successful response per location for offline display.
- [x] Refresh conservatively only when the product is active and data is stale.
- [x] Keep all live and forecast weather off the globe surface.
- [x] Verify the clock remains fully usable when WeatherKit is unavailable.

**Acceptance gate:** Weather makes each place feel alive at now and during time travel, while failure or disconnection never compromises the clock.

## M7 — Native Mac interaction

**Purpose:** Make the product feel immediate and inevitable on macOS.

**Status:** Accepted and complete after Lance's hands-on QA and final Hooli closeout verification. See [`docs/m7-review.md`](docs/m7-review.md). M7.1 is also accepted and complete; M8 is next and has not begun.

**User stories covered:** US-01, US-10, US-12, US-19, US-21

- [x] Finalize the menu-bar icon and label behaviour.
- [x] Add a configurable global shortcut to open or dismiss the clock.
- [x] Add complete keyboard navigation for places, search, add, view switching, scrubbing, and Now.
- [x] Refine panel positioning, focus, hover, and dismissal using minimal AppKit bridging only where needed.
- [x] Verify multiple-display, Space, full-screen-app, and menu-bar-placement behaviour.
- [x] Keep panel-closed CPU and network activity negligible.

Implementation and verification evidence lives in [`docs/m7-review.md`](docs/m7-review.md). The Hooli Screen Sharing host exposed one physical display, so secondary-display arrangements are covered by deterministic negative- and lower-origin geometry tests while the native single-display, active-Space, menu-bar-placement, and standard-window paths were inspected directly. Lance completed the remaining hands-on checks on Hooli, including every screenshot-led correction and repeated physical use of Settings, Search, and Open Meridian from the compact panel.

**Acceptance gate:** Every primary action works naturally from the keyboard, the panel behaves correctly across ordinary Mac display configurations, and the app is quiet while closed.

## M7.1 — Globe marker and background study

**Purpose:** Improve marker clarity, establish a quiet home identity, and choose the interactive globe's final background through native coded comparisons before ambient-mode work begins.

**Status:** Accepted and complete after Lance selected the deep ink blue-charcoal background and accepted the marker and home treatment. The selector and rejected variants are removed, and closeout verification passes on Hooli. See [`docs/m7-1-review.md`](docs/m7-1-review.md). M8 has not begun.

- [x] Freeze the accepted atmosphere completely. Do not change its colour, density, illuminated limb, rim, haze, or outward falloff, and do not add stars.
- [x] Fix marker geometry before judging backgrounds: keep each dot precisely over its geographic coordinate, place the city name beside it with a deliberate gap, and flip the label left or right when needed to avoid collisions and globe edges.
- [x] Keep each dot and adjacent label as one generous semantic and clickable target. Clicking either must focus the city and rotate it into view.
- [x] Add a restrained home treatment whose central dot remains stable while only an outer halo follows a slow breathing cycle of approximately four seconds. Keep selected-place highlighting visually distinct from home.
- [x] Stop the breathing animation whenever the globe is not visible. Under Reduce Motion, show the same home halo at a quiet static opacity.
- [x] Add one temporary, developer-only background selector so each candidate can be shown individually by changing one line; do not add a user-facing preference or permanent product state.
- [x] Compare exactly three backgrounds with the same globe position, scale, selected instant, lighting, atmosphere, markers, and display conditions: the existing gray-blue baseline; a deep ink blue-charcoal gradient that is slightly lighter behind the globe and darker toward the edges; and a warm off-white matching the surrounding Meridian surface.
- [x] Review the three native backgrounds on Hooli at matching geometry, choose one direction, and record the visual decision.
- [x] Remove the temporary selector and all rejected variants. Keep only the chosen production values and components, with no experiment scaffolding or dormant branches in the app.
- [x] Re-run focused globe tests, the complete suite, `git diff --check`, a clean reduced-priority Release build, and idle performance verification before closeout.

**Acceptance gate:** City dots remain geographically exact and easy to select through either dot or label; the home marker communicates “home” without distraction or Reduce Motion regressions; one background is chosen from matched native evidence without altering the accepted atmosphere; and production code contains only the selected treatment with no measurable idle regression.

## M8 — Ambient day and night

**Status:** Accepted and complete after Lance selected one adaptive visual system, chose the cinematic Sun and Moon, approved the refined day placement, and authorized closeout. See [`docs/m8-review.md`](docs/m8-review.md). M9 has not begun.

**Purpose:** Create the emotionally distinctive surface that can carry the product’s marketing.

**User stories covered:** US-22, US-23

- [x] Build a detachable, resizable, full-screen ambient window with minimal chrome.
- [x] Create one exceptional adaptive visual system with deliberately tuned day and night compositions.
- [x] Treat typography, numerals, colour, light, and motion as core product materials.
- [x] Make time, weather, daylight, and remote places readable from across a room.
- [x] Add restrained positional drift for long-running display protection.
- [x] Respect Reduce Motion and avoid continuous expensive rendering at rest.
- [x] Cover secondary-display selection, restoration, disconnection, and clamping deterministically; retain physical multi-display lifecycle verification for M10.

**Acceptance gate:** The ambient view is useful at a distance, beautiful enough to anchor the App Store presentation, and safe to leave running for extended periods.

## M9 — Worlds and sharing-led distribution

**Status:** Accepted and complete after Lance's ordinary-Slack preview, downloaded-document open/import, collision-safe duplicate test, and final Hooli closeout verification. See [`docs/m9-review.md`](docs/m9-review.md). Clean App Store installation remains an M11 distribution check. M10 is also accepted and complete; M11 is next and has not begun.

**Purpose:** Turn a personal clock into a meaningful, portable view of a family or team without adding collaboration infrastructure.

**User stories covered:** US-25–US-30

- [x] Create, rename, switch, reorder, and delete multiple named Worlds while preserving one private personal World.
- [x] Add people and places to a World using a display name, city, IANA timezone, and coordinates without requiring email addresses or Slack identities.
- [x] Preserve each World’s entry order, home/reference place, and preferred view locally.
- [x] Define and register a versioned provisional `.meridianworld` document type containing only the World definition and required format metadata.
- [x] Treat imported files as untrusted: validate schema and size limits, present an exact preview, and never silently overwrite an existing World.
- [x] Import a shared World as an independent local copy with no account, backend, or continuing relationship to the sender.
- [x] Generate a polished World Card image from the same selected instant and World state shown in the app.
- [x] Make the World Card legible at ordinary Slack preview sizes and include a clear Meridian and Mac App Store invitation.
- [x] Share the card and portable file through the standard macOS share sheet without a Slack SDK or API integration.
- [x] Verify the complete acquisition loop using an ordinary Slack message: create, share, preview, open Meridian, and import. Clean App Store installation remains an M11 distribution check.
- [x] Keep a hosted World builder, hosted preview page, live sync, shared editing, team administration, and direct Slack support out of version 1.0.

**Acceptance gate:** From a clean installation, a recipient can understand a shared World from its Slack preview, open the attached file in Meridian, inspect exactly what it contains, and reproduce the sender’s snapshot locally without creating an account or overwriting existing data.

## M10 — Accessibility, offline behaviour, and quality

**Status:** Accepted and complete after focused and complete automated verification, native Screen Sharing inspection, and Lance's hands-on physical-keyboard, practical VoiceOver, and sleep/wake review. See [`docs/m10-review.md`](docs/m10-review.md). M11 is next and has not begun.

**Purpose:** Meet the version 1.0 quality bar under real constraints.

**User stories covered:** US-21, US-23, US-24

- [x] Complete VoiceOver names, values, actions, rotor order, and focus behaviour.
- [x] Verify larger text, higher contrast, Reduce Motion, locale, temperature units, and 12/24-hour settings.
- [x] Verify saved time, date, daylight, persistence, and globe interaction with the network disabled.
- [x] Profile panel-open, panel-closed, globe-manipulation, and ambient idle CPU, GPU, memory, energy, and network use.
- [x] Verify time correctness through representative daylight-saving transitions and date boundaries.
- [x] Test first run, relaunch, sleep/wake, display changes, timezone changes, and damaged or missing cached weather.
- [x] Remove generic placeholder UI, accidental debug affordances, and unfinished states.

**Acceptance gate:** The complete app remains understandable, attractive, correct, and responsive across accessibility settings, offline use, and ordinary Mac lifecycle changes.

## M11 — App Store release candidate

**Purpose:** Turn the finished product into a reviewable, sellable Mac application.

- [ ] Resolve the final product name, icon, bundle identifier, default view, menu-bar treatment, home-city onboarding, and launch palette.
- [ ] Configure sandbox entitlements, WeatherKit, signing, hardened runtime, and App Store distribution under the intended developer account.
- [ ] Finalize the portable World document extension, icon, public type identifier, and safe open/import behaviour.
- [ ] Add the required privacy, weather attribution, support, and legal surfaces without adding analytics or accounts.
- [ ] Complete App Store screenshots, description, keywords, pricing, category, support URL, and privacy answers.
- [ ] Test a clean install and upgrade path outside the development account.
- [ ] Archive and validate the release candidate in Xcode.
- [ ] Complete a focused TestFlight or external beta pass with recorded findings and fixes.
- [ ] Submit only after the version 1.0 quality bar and every must-have user story are verified.

**Acceptance gate:** A clean, signed archive passes validation, the App Store presentation matches the product, and no known issue undermines the core promise: “See the world’s time, light, and weather as one living moment.”

## Product decision gates

These open decisions should be resolved only when their milestone gives us real evidence:

- [x] **Before M2 polish:** Retain macOS 15 compatibility; the M2 APIs compile cleanly with the macOS 15 deployment target.
- [x] **Before M3 completion:** Use the menu-bar panel as the default surface; infer a suggested home city from the system timezone without location permission, then require confirmation before saving it.
- [x] **Before M7 completion:** Default to the quiet globe icon; retain local time and one named remote saved-place time as explicit Settings choices.
- [x] **During M7.1:** Choose the interactive globe background and home-marker treatment from native coded comparisons while leaving the accepted atmosphere unchanged. Lance selected deep ink blue-charcoal and accepted the restrained home halo on 2026-09-02.
- [x] **Before M8 completion:** Use one adaptive day–twilight–night visual system for 1.0 rather than a theme picker.
- [x] **Before M9 completion:** Use provisional `.meridianworld` snapshots for M9. Every import is an independent duplicate; collisions receive names such as `Toyo (2)`. Final public UTI and extension presentation remain an M11 release decision.
- [x] **Before M10 completion:** Multilingual or local greetings do not earn version 1.0 scope. Reconsider them after launch only if there is evidence that they materially improve the product.
- [x] **Before M10 completion:** Sharing the selected instant separately from a World does not earn version 1.0 scope. Version 1.0 sharing remains the World Card plus the independent `.meridianworld` snapshot.
- [ ] **Before M11:** Finalize the product name and icon concept.

## Explicit non-goals for version 1.0

Do not add calendar access, events, meetings, availability scoring, AI features, accounts, live collaboration, shared editing, synchronization, presence, team administration, analytics, advertising, subscriptions, mobile or web apps, a hosted World builder, direct Slack integration, global weather layers, live satellite or radar imagery, or a Mac screensaver plug-in. Version 1.0 Worlds are explicit, portable snapshots owned locally by each recipient.

## Prompt for the next Codex task

> Read `AGENTS.md`, `README.md`, `CHECKLIST.md`, `docs/product-brief.md`, `docs/decision-log.md`, `docs/development-runbook.md`, `docs/m9-review.md`, `docs/m10-review.md`, and the accepted implementation before changing anything. M1 through M10 are accepted and complete. M11 — App Store release candidate — is the single next milestone and has not begun. Preserve the single canonical `ApplicationState`, selected instant, active World, weather coordinator, accepted clock surfaces, living globe, Ambient Display, local snapshot-sharing boundary, and M10 accessibility/offline corrections. Do not begin M11, change product identity or signing/distribution state, commit, or push without Lance's separate authorization.
