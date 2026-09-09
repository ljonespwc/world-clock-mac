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

**Current authorized work:** M1 through M10.7 are accepted and complete. M11 onboarding, direct-link sharing, Mondo identity, icon source work, the focused release code audit, Shared World weather hardening, private distribution signing, Organizer validation, signed runtime regression, public Privacy and Support pages, and the field-by-field App Store package are complete. Signed TestFlight build `1.0 (4)` passed Lance's personal-Mac review, including the final Living Clock rail navigation. App Store build replacement, screenshot replacement, final account checks, acquisition verification, and submission remain open. See [`docs/m11-app-store-package.md`](docs/m11-app-store-package.md), [`docs/m11-distribution-readiness.md`](docs/m11-distribution-readiness.md), and [`docs/m11-release-code-audit.md`](docs/m11-release-code-audit.md).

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
- [x] M10.5 visual identity and interaction refinement accepted after complete native screen/state review, final integration verification, and Lance's hands-on approval.
- [x] M10.6 shared World web viewer and link distribution accepted after native-to-browser acquisition-loop verification.
- [x] M10.7 Living Clock scenes and featured-place rotation accepted after complete static-scene, interaction, accessibility, native, performance, and build verification; optional video motion was deliberately deferred beyond V1.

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

**Status:** Accepted and complete after Lance's ordinary-Slack preview, downloaded-document open/import, collision-safe duplicate test, and final Hooli closeout verification. See [`docs/m9-review.md`](docs/m9-review.md). Clean App Store installation remains an M11 distribution check. M10 is also accepted and complete; M10.5 is next and has not begun.

**Purpose:** Turn a personal clock into a meaningful, portable view of a family or team without adding collaboration infrastructure.

**User stories covered:** US-25–US-30

- [x] Create, rename, switch, and delete multiple named Worlds while preserving one private Personal World first and additional Worlds in stable local creation or import order. M9 originally proved manual World reordering; M10.5 deliberately removed it as unnecessary version 1.0 interface.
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

M9 proves the native snapshot, preview, import, and collision-safety foundations. The release target was subsequently revised to a single shared World link in M10.6, then simplified again in M11 so the link opens or pastes directly into Meridian without a public file download. Neither revision reopens M9 acceptance.

**Acceptance gate:** From a clean installation, a recipient can understand a shared World from its Slack preview, open the attached file in Meridian, inspect exactly what it contains, and reproduce the sender’s snapshot locally without creating an account or overwriting existing data.

## M10 — Accessibility, offline behaviour, and quality

**Status:** Accepted and complete after focused and complete automated verification, native Screen Sharing inspection, and Lance's hands-on physical-keyboard, practical VoiceOver, and sleep/wake review. See [`docs/m10-review.md`](docs/m10-review.md). M10.5 is next and has not begun.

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

## M10.5 — Visual identity and interaction refinement

**Status:** Accepted and complete on September 4, 2026 after every implemented surface completed native review, the final cross-state and Release gates passed, and Lance explicitly approved the complete result. See [`docs/m10-5-design-refinement.md`](docs/m10-5-design-refinement.md). M10.6 is next and has not begun.

**Purpose:** Give the complete product one cinematic, coherent, exceptionally considered visual and interaction system before release packaging begins.

- [x] Capture the current native baseline and track every implemented surface and meaningful state in the M10.5 coverage ledger.
- [x] Accept Expanded Places as the visual anchor and preserve its native reference, exact palette, typography, icon, spacing, navigation, row, weather, and Shared Time Travel contracts in `docs/visual-system.md`.
- [x] Extract the accepted reusable tokens from Expanded Places without moving its screen-specific geometry or changing its native appearance.
- [x] Apply the accepted system surface by surface with matched native evidence. Expanded Places, the compact panel, Globe, Find Place, Edit Places, Worlds, World Import, Share World, the Living Clock foreground, and Settings/About are accepted checkpoints; rotating featured places and the generated weather-scene system remain explicitly deferred to M10.7.
- [x] Accept **Meridian** as the product name and the cyan-blue filled globe as its native menu-bar signature; carry the visual system and voice into M11 while reserving final application and document icon packaging for that release milestone.
- [x] Select a coherent palette, typography hierarchy, spacing/grid, material, divider, corner, shadow, and motion language through matched native comparisons.
- [x] Refine weather icons, daylight lanes, celestial/current-time markers, row graphics, globe markers, shared-link preview graphics, and other information-bearing assets as one family.
- [x] Refine button hierarchy, placement, labels, hover/focus/pressed/disabled states, and the affordances for scrubbing, dragging, reordering, selecting, retrying, sharing, and returning to Now.
- [x] Review and refine the menu-bar item, compact panel, expanded Places view, Globe, Find Place, Edit Places, Worlds, sharing, import, Living Clock, Settings, and native/transient UI. The read-only shared World viewer remains correctly scoped to M10.6.
- [x] Cover live/past/future time, daylight, every informational weather state, content density, window geometry, long/localized text, preferences, keyboard, VoiceOver, larger text, increased contrast, and Reduce Motion through a compact deterministic scenario set. M10.5 does not require the M10.7 30-scene environmental catalogue.
- [x] Keep work creatively reorderable: global tracks and individual surfaces may advance in parallel, but every accepted global change must be checked on representative anchor, dense, atmospheric, and accessibility surfaces.
- [x] Keep experiments isolated and reversible; centralize only accepted repeated decisions, remove rejected variants and temporary selectors, and do not add a speculative theme engine or reopen accepted functionality without approval.
- [x] Complete matched native visual QA, focused and complete tests, a clean universal warnings-as-errors Release build, relevant idle checks, and personal-Mac/Hooli parity before acceptance.

**Acceptance gate:** Every implemented surface and meaningful state has an accepted native visual disposition; the complete app feels coherent, cinematic, legible, discoverable, Mac-native, and unmistakably intentional; rejected experiments are removed; and Lance explicitly approves the final system before M10.6 begins.

## M10.6 — Shared World web viewer and link distribution

**Status:** Accepted and complete on September 6, 2026 after Lance's hands-on native/browser/messaging review and the final native, cross-browser, transport, production, and unfurl verification pass. The minimal Vercel/Supabase service has no accounts or editable user state. Native creation, browser preview, immutable retrieval, World-specific metadata, and snapshot-authorized live WeatherKit are wired and verified. Its original download handoff is superseded by the active M11 direct-link import slice. See [`docs/m10-6-review.md`](docs/m10-6-review.md).

**Purpose:** Replace the proven but cumbersome World Card plus document attachment flow with one compelling link that lets a recipient experience a specific World before installing Meridian.

**User stories covered:** US-25–US-30

- [x] Establish a durable ownership and handoff contract: the isolated GPT-6 Astra task owns `web/shared-world-viewer/**`; the primary Meridian task retains native code, schema authority, integration, milestone control, and acceptance.
- [x] Choose a short ordinary HTTPS link addressed by a high-entropy opaque identifier. A narrowly scoped Meridian service stores only the bounded, validated, immutable World snapshot required to render, preview, download, and authorize weather for that link; the complete World is not carried in the public URL.
- [x] Use the exact validated `.meridianworld` v1 bytes as the bounded share contract so the native preview, browser presentation, downloadable document, and imported local copy cannot disagree.
- [x] Implement the narrow immutable-snapshot service: validate before storage, create a non-enumerable opaque ID, return only the matching frozen snapshot, derive World-specific link-preview metadata without fetching weather for crawlers, and define retention, expiry, revocation, deletion, abuse, logging-minimization, cost, and rollback behavior.
- [x] Replace the native two-attachment Share World action with a privacy preview followed by snapshot creation and one ordinary short link delivered through the standard macOS share sheet; do not add a Slack SDK or service-specific integration.
- [x] Make the browser retrieve, validate, render, and offer the exact stored `.meridianworld` bytes for download. Editing the sender's local World never mutates an existing shared link; sharing the revised World creates a new snapshot and link.
- [x] Build a responsive, accessible, read-only web presentation with exactly two product views: Places and Globe.
- [x] Open both the ordinary website demo and every Shared World in Places, regardless of the sender's last-used native view; keep Globe one explicit selection away.
- [x] Carry Meridian's approved satin-enamel globe identity across native and web: authored geographic colour, terrain normal and roughness, measured historical night emission, runtime Sun/terminator, and the existing blue atmosphere.
- [x] Accept the native expanded-view time-travel refinement: Places and Globe use one fixed shared ruler outside their animated transition, Globe scrubbing drives the canonical selected instant and live Earth lighting, and the visible Globe interaction instructions are removed while their accessibility hint remains.
- [x] Preserve one selected instant across browser Places, daylight lanes, local dates, offsets, relative-day labels, solar transitions, and Globe lighting; support synchronized time travel, row and marker selection, globe rotation, and zoom.
- [x] Exclude Find Place, Edit Places, World management, Settings, persistence, Living Clock, accounts, editing, synchronization, presence, analytics, and continuing sender-recipient state.
- [x] Provide a prominent **Get Meridian for Mac** action plus a clear `.meridianworld` download/import route. The final Mac App Store destination remains an M11 release input.
- [x] Choose live Apple Weather through WeatherKit REST as the M10.6 production direction, behind a narrowly scoped cached Meridian weather service. The World and downloadable document remain immutable; no WeatherKit credential enters browser code or a shared payload.
- [x] Implement and verify the bounded weather service and browser provider seam: authorize requests from the opaque snapshot ID and derive the permitted coordinates from the stored snapshot rather than accepting arbitrary caller coordinates; return current/hourly fields only with provider timestamps, 20–30 minute caching, 64-entry bounds, coordinate deduplication, abuse controls, required Apple Weather attribution, and graceful stale, out-of-range, and unavailable behavior.
- [x] Show the sender an exact privacy preview before link creation, including the World name, display names, cities, and the fact that opening the shared page may send those shared-place coordinates to Apple Weather through Meridian's weather service.
- [x] Verify Chrome, Firefox, and WebKit/Safari at representative laptop, desktop, and narrow sizes, keyboard and screen-reader basics, malformed or oversized payload rejection, link-preview behaviour, deterministic timezone/daylight correctness, and graceful operation without weather.
- [x] Verify the complete acquisition loop: create a World on Mac, share one link, open it without Meridian, explore Places and Globe, follow the acquisition route, download the snapshot, and import an independent collision-safe copy. Final App Store destination and signed clean-install packaging remain M11 work.
- [x] Document deployment, WeatherKit quota and cost boundaries, privacy, logging and retention, caching, abuse controls, key rotation, failure, rollback, and operating procedures without adding credentials to the repository.

**Acceptance gate:** A recipient with no Meridian installation can open one ordinary link, understand and interact with the sender's exact immutable World through Places and Globe, reach the Mac App Store clearly, and later import the matching snapshot without an account, editing, hidden live relationship, or privacy surprise.

## M10.7 — Living Clock scenes and featured-place rotation

**Status:** Accepted and complete on September 4, 2026 at the static V1 boundary. All 30 Deep Vapour scenes are bundled and mapped; the Living Clock advances through saved places every 60 seconds and supports direct manual selection. Environmental scenes use one stable leading hero, phase-appropriate foreground tones without a canvas-dimming scrim, temperature-first weather readings, stable saved-order navigation, and role-consistent phase/weather/selection colours. The current 1672×941 assets are accepted for V1; M11 will revisit resolution only if final-target inspection demonstrates a meaningful improvement. Gate C video motion is deferred beyond V1. See [`docs/m10-7-review.md`](docs/m10-7-review.md).

**Purpose:** Evolve the visually finished Living Clock into Meridian's most alive and cinematic surface without changing the stable backgrounds of the compact panel, expanded Places view, or Globe.

**User stories covered:** US-22–US-24

- [x] Establish a projectless visual-production quarantine and a three-family proof gate covering clear day, rainy twilight, and cloudy night without repository or production-resource writes.
- [x] Preserve M10.5's accepted Living Clock typography, information hierarchy, home/remote weather presentation, controls, resizing, time travel, and accessibility semantics as the foreground contract.
- [x] Introduce one featured place at a time. The hero, solar phase, and environmental weather scene derive from that place while the remaining World entries stay visible as smaller time-and-weather readings.
- [x] Advance through every saved place in stable World order every 60 seconds with a restrained 1.2-second dissolve. Make each visible supporting place a direct manual destination; selecting one restarts its full display interval.
- [x] Keep the accepted panorama rail to six evenly spaced visible places. For larger Worlds, show contextual previous/next chevrons, preserve trackpad scrolling and stable order, and automatically reveal an offscreen featured place without shuffling the rail.
- [x] Pause automatic advance while Living Clock is hidden, Forecast is open, or time is being explored. Pointer presence and keyboard focus do not stop the ordinary 60-second sequence; manual selection restarts a full interval. Switching the featured place does not create a second selected instant or alter persisted World order.
- [x] Define a deterministic 30-state catalogue: clear, partial cloud, overcast, low visibility, wind, rain, storm, snow, ice or wintry conditions, and extreme heat crossed with day, twilight, and night. Map all 34 supported WeatherKit conditions explicitly and use the existing neutral phase composition for unavailable or unknown weather.
- [x] Select **C — Deep Vapour** as the coherent visual foundation. Preserve the refined clear-day, rainy-twilight, and cloudy-night proofs as the three catalogue anchors while treating their current 1672×941 files as proof resolution rather than final full-screen masters.
- [x] Generate, approve, and catalogue all 30 composition-safe, full-bleed proof-resolution scenes with prompts, provenance, transformations, checksums, and rights records. Repository copies match the accepted catalogue hashes exactly.
- [x] Accept the current 1672×941 catalogue for V1 after native crop, performance, and release-bundle validation. Recheck it on final target displays during M11 and prepare faithful higher-resolution versions only if the visible improvement justifies the bundle cost.
- [x] Keep all generated imagery free of text and interface chrome. Native SwiftUI remains responsible for names, times, dates, weather readings, navigation, time travel, VoiceOver, focus, and controls.
- [x] Use aspect-fill with authored focal points and sufficient overscan. Day, twilight, and night scenes passed panorama, landscape, compact, large-window, and full-screen-equivalent native inspection.
- [x] Decide the V1 motion boundary: ship the static catalogue with restrained native place-to-place dissolves and defer the optional three-state video proof and any local loops beyond V1.
- [x] Respect Reduce Motion for the static scene transition and expose supporting places as ordinary accessible buttons. Accessibility and interaction behavior passed automated and hands-on review at the accepted V1 boundary.
- [x] Verify no duplicate weather timer, polling loop, selected-instant owner, or catch-all Living Clock file is introduced. Scene selection reuses the existing canonical state, solar calculations, and weather coordinator.
- [x] Measure the accepted static build: 65 MB Release bundle, 0.0% settled CPU, about 120 MB RSS, three threads, and zero Internet sockets with Living Clock visible.
- [x] Complete Lance's hands-on crop, transition, pause, accessibility, density, icon-role, and Globe-rail review. Automated verification stands at 69 focused integration tests, 177 complete tests, a clean universal warnings-as-errors Release build, and byte-identical changed files across both checkouts.

**Acceptance gate:** Living Clock moves calmly through the active World's places, presents the correct local time and weather for each featured place, remains legible and beautiful across all 30 static environmental states and supported window sizes, respects accessibility and lifecycle limits, and includes video only if the three-state proof demonstrates a material improvement without unacceptable looping, bundle-size, or energy cost.

## M11 — App Store release candidate

**Purpose:** Turn the finished product into a reviewable, sellable Mac application.

- [x] Apply the accepted **Mondo Clock** product language and **Mondo** application identity across native UI, web presentation, metadata, sharing, and release packaging while preserving the technical boundaries in [`docs/m11-mondo-identity-migration.md`](docs/m11-mondo-identity-migration.md). `mondoclock.com` is attached with verified DNS and TLS, and the reviewed identity and icon source are committed, pushed, deployed, and accepted. Final signed packaging remains covered by the distribution gates below.
- [x] Complete first-run home-city onboarding: lead with a bright **Choose My City** action and require an explicit search choice without a timezone-derived suggestion or precise-location permission.
- [x] Let Find Place collect an optional person, family, office, or place name after the city is selected, then save the name and location together through one final Add action; a blank name keeps the city as the display name.
- [x] On shared-World import, require the recipient to choose their listed place or find an unlisted place; make it Home, first in order, initially focused, and the reference for relative offsets in the independent local copy.
- [x] Replace the unused public World-file flow with one direct link: the shared page resolves the opaque code in a read-only browser view, and first launch plus **File → Open Shared World…** accept the complete HTTPS link. Resolve and validate the same immutable snapshot before the existing preview and recipient choice. The final-domain installed-app recipient pass covered warm and cold handoff plus listed and unlisted personalization without altering existing Worlds.
- [x] If a shared import is the first interaction, use that same confirmed place to create the protected one-place private `My World` and personalize the imported World without showing a redundant generic onboarding step.
- [x] Verify four onboarding journeys on Hooli: ordinary clean launch, clean launch through import, existing-user import with a listed recipient, and existing-user import with an unlisted recipient. The final production-link pass repeated the installed-app recipient journey after the final web revision and Mondo identity deployment.
- [x] Let the user change each World’s home/reference place from Edit Places. Clearly identify the current home, preserve exactly one valid home, and verify that relative offsets, heroes, weather, Globe treatment, and Living Clock all update from the canonical `homeEntryID`.
- [x] Configure sandbox entitlements, WeatherKit, signing, hardened runtime, and App Store distribution under the intended developer account. Hooli now holds a private Apple Distribution identity and an Xcode-managed Mac App Store profile for the stable bundle identifier with WeatherKit enabled. No private signing value or team selection is committed. See [`docs/m11-distribution-readiness.md`](docs/m11-distribution-readiness.md).
- [x] Remove the provisional public World document registration and download UI. Keep the bounded versioned codec only as the private snapshot contract between the native app and sharing service; no backward-compatibility work is required before launch.
- [ ] Package and re-verify the accepted M10.6 shared-link flow against the final signed build and live App Store destination. The signed candidate now passes native link creation, browser preview, shared Places default, identity, current-time, and weather checks; the live App Store acquisition destination remains open.
- [x] Package and re-verify the accepted M10.7 Living Clock scene catalogue, rotation behaviour, and asset provenance against the final signed build. All 30 signed-bundle resources are byte-identical to the accepted Gate B sources; the focused mapping, loading, navigation, and 60-second rotation suite passes 10 tests; and the approved daylight/night App Store captures show no visible benefit that justifies increasing V1's bundle cost with higher-resolution replacements.
- [ ] Add the required privacy, weather attribution, support, and legal surfaces without adding analytics or accounts. Apple Weather attribution remains in the accepted About location; minimal public Privacy and Support pages are deployed and technically verified, with Lance's final visual and policy acceptance still open.
- [x] Complete a focused release code audit for correctness, unnecessary complexity, dead paths, duplicated state or networking, privacy boundaries, accessibility regressions, and resource behavior; resolve material findings before archive validation. See [`docs/m11-release-code-audit.md`](docs/m11-release-code-audit.md); private signing/profile runtime verification remains part of the distribution gate above.
- [x] Harden Shared World web weather for launch: reuse normalized place weather for 60 minutes in a bounded Supabase cache, coordinate cache misses across Vercel instances, charge the global WeatherKit ceiling only for real provider calls, and retain a separate per-IP request-abuse limit. Source, migration, deployment, deterministic coverage, repeated production cache-path verification, and an instrumented live eight-request cold-concurrency proof all pass.
- [ ] Complete App Store screenshots, description, keywords, pricing, category, support URL, and privacy answers. The six final signed-build screenshots, product-page metadata, US$14.99 price, manual-release choice, worldwide availability in all 175 countries and regions, conservative published privacy disclosure, sandbox explanations, and five-feature Mac accessibility draft are entered; build `1.0 (1)` is attached and the **Mondo Internal** TestFlight group is active with Lance invited. Apple enables accessibility publication only after release. Reviewer contact, completion of the processing Paid Apps Agreement, bank account, and DSA review, plus the final acquisition destination remain open. See [`docs/m11-app-store-package.md`](docs/m11-app-store-package.md).
- [x] Produce and verify the Mondo application icon and web icon family from the selected transparent globe master in `docs/design/mondo-identity/`. Keep the master unchanged; create macOS asset-catalog sizes, favicon and touch-icon derivatives, and any accepted CTA/About use as size-specific exports rather than regenerated artwork. Retain the accepted menu-bar symbol unless native small-size review proves the brand mark clearer.
- [ ] Test a clean install and upgrade path outside the development account.
- [x] Archive and validate release candidate `1.0 (1)` in Xcode Organizer. The signed archive contains universal `arm64 x86_64` app and dSYM slices, preserves the sandbox, outbound-networking, and WeatherKit entitlements, contains no test or preview artifacts, and passed Apple's validation with no errors or warnings. No review submission or release occurred.
- [x] Complete a focused TestFlight or external beta pass with recorded findings and fixes. Signed build `1.0 (4)` passed Lance's personal-Mac TestFlight review, including the final Living Clock rail behavior below.
- [x] Carry the accepted post-TestFlight Living Clock revision through its final Build 4 distribution gates:
  - [x] Implement the approved interaction split: Dock/Finder launch and Dock reopen show the main Places/Globe window, while the menu-bar item continues to show the compact panel.
  - [x] Replace the oversized Living Clock presentation with a top-centred, resizable `1440 × 330` strip. Keep Home pinned, show up to six vertically centred place cards, page additional places without reordering them, retain the 60-second scene rotation, and keep every card directly selectable whether Forecast is open or closed. Use one crisp bright blue-violet full-card outline for the featured place across every scene, and keep the title, cards, chevrons, Forecast, and Return to Now legible over bright, grey, twilight, and dark imagery with compact scene-aware chrome rather than a full-scene veil.
  - [x] Give every Living Clock card a dominant local time, actual local calendar date plus Today/Tomorrow relationship, current weather, human solar phase, and the next sunrise or sunset.
  - [x] Add a Forecast tray that toggles below Living Clock, follows its selected card, and pauses automatic rotation while open. Pre-size one shared weather-scene canvas for the strip and tray so opening reveals more of the same image without moving or recropping it; place changes leave the tray stationary and crossfade only its contents. Size the normal tray for the complete current-detail, hourly, and seven-day presentation without a vertical scrollbar, while retaining scrolling when a short display or accessibility sizing genuinely requires it. Give Coming Days aligned Precip., Low, and High column labels, and use Living Clock's person-first `NAME (CITY)` identity with the full local date on its own line. Time travel selects the applicable hourly and daily outlook; outside WeatherKit's range, report the forecast unavailable while retaining a modern phase-appropriate scene. Existing weather readouts retain a focused weather window; both presentations reuse the existing coordinator. Keep severe-weather alerts out of this late V1 revision.
  - [x] Increment the candidate source to `1.0 (2)`, remove the obsolete procedural celestial renderer and assets, and pass the focused Build 2 tests, complete 200-test Debug suite, clean warnings-as-errors universal Release build, and native visual review. See [`docs/m11-build-2-review.md`](docs/m11-build-2-review.md).
  - [x] Obtain Lance's hands-on visual and interaction acceptance of the installed Build 2 review app; final accessibility verification remains part of the signed TestFlight pass.
  - [x] Create the signed `1.0 (2)` archive, validate it, upload it, install it through TestFlight on Lance's personal Mac, and complete Lance's hands-on Build 2 visual and interaction pass.
  - [x] Replace both obsolete Living Clock screenshot assets using the same fictional World: one signed Build 2 daylight capture with the Forecast tray open, and one signed Build 2 nighttime capture with the tray closed. Both final PNGs are `2880 x 1800`, RGB, and contain no cursor, tooltip, focus ring, or alpha channel.
  - [x] Correct the post-TestFlight Living Clock interaction and increment the release source to `1.0 (3)`: the 60-second sequence runs from Home through every saved place without being suppressed by pointer presence or keyboard focus, and cards remain direct manual destinations with Forecast open or closed. Focused verification passes 29 tests, the complete suite passes 201 tests, and the warnings-as-errors universal Release build succeeds.
  - [x] Refine overflow navigation for build `1.0 (4)`: each chevron selects the adjacent saved place and scrolls the fixed-order rail only enough to reveal it. Home remains first in World order but is not artificially pinned on screen while navigating. The complete 203-test suite and clean warnings-as-errors universal Release build pass on Hooli; the signed build was uploaded, installed through TestFlight, and accepted by Lance on his personal Mac.
  - [ ] Attach build `1.0 (4)` and replace the two obsolete Living Clock screenshots in the App Store version record; retain the prepared accessibility-feature drafts for publication after release.
- [ ] Submit only after the version 1.0 quality bar and every must-have user story are verified.

**Acceptance gate:** A clean, signed archive passes validation, the App Store presentation matches the product, and no known issue undermines the core promise: “See the world’s time, light, and weather as one living moment.”

## Product decision gates

These open decisions should be resolved only when their milestone gives us real evidence:

- [x] **Before M2 polish:** Retain macOS 15 compatibility; the M2 APIs compile cleanly with the macOS 15 deployment target.
- [x] **Before M3 completion:** Use the menu-bar panel as the default surface. The earlier timezone-derived home suggestion was superseded during M11: first launch now leads with an explicit **Choose My City** action and does not request location permission.
- [x] **Before M7 completion:** Default to the quiet globe icon; retain local time and one named remote saved-place time as explicit Settings choices.
- [x] **During M7.1:** Choose the interactive globe background and home-marker treatment from native coded comparisons while leaving the accepted atmosphere unchanged. Lance selected deep ink blue-charcoal and accepted the restrained home halo on 2026-09-02.
- [x] **Before M8 completion:** Use one adaptive day–twilight–night visual system for 1.0 rather than a theme picker.
- [x] **Before M9 completion:** Use provisional `.meridianworld` snapshots for M9. Every import is an independent duplicate; collisions receive names such as `Toyo (2)`. Final public UTI and extension presentation remain an M11 release decision.
- [x] **Before M10 completion:** Multilingual or local greetings do not earn version 1.0 scope. Reconsider them after launch only if there is evidence that they materially improve the product.
- [x] **Before M10 completion:** Sharing the selected instant separately from a World does not earn version 1.0 scope. A whole-World share remains the unit of distribution.
- [x] **Before M10.6:** Replace the World Card plus file customer flow with one read-only shared World link. The page presents Places and Globe, keeps one synchronized selected instant, and promotes the Mac App Store app. M11 subsequently removed the unused file download in favour of direct link-to-app import.
- [x] **During M10.6:** Keep the shared World definition immutable while allowing its weather to stay live. Use WeatherKit REST behind one narrow cached service; never expose Apple credentials in the browser, and preserve the complete no-weather experience.
- [x] **Before M10.7:** Keep regular product surfaces visually stable; give Living Clock one featured place, a 60-second calm rotation, a 30-state weather-by-solar catalogue, static scene masters, and an evidence-gated three-state local-video proof.
- [x] **During M10.5:** Use **Meridian** as the product name and a cyan-blue filled globe as the native menu-bar signature. Final application and `.meridianworld` document icon production remains an M11 packaging task.
- [x] **During M11:** Supersede the provisional Meridian name with **Mondo Clock** as the complete product name and **Mondo** as the short application name. Use `mondoclock.com` for public presentation and `mondoclock://share/CODE` for native handoff while retaining the stable technical identifiers defined in the M11 identity contract.

## Explicit non-goals for version 1.0

Do not add calendar access, events, meetings, availability scoring, runtime AI features, accounts, live collaboration, shared editing, synchronization, presence, team administration, analytics, advertising, subscriptions, mobile apps, a general-purpose editable web app, a hosted World builder, direct Slack integration, globe-wide weather layers, live satellite or radar imagery, or a Mac screensaver plug-in. The approved web exception is the read-only shared World viewer, its narrow opaque-ID immutable-snapshot transport, and the bounded cached WeatherKit REST service approved for live place-level weather. The approved generated-media exception is the locally bundled M10.7 Living Clock scene catalogue and any accepted local loops; Mondo never generates or downloads those scenes at runtime. Version 1.0 Worlds remain explicit, immutable snapshots owned locally by each recipient after import.

## Prompt for the next Codex task

> Read `AGENTS.md`, `README.md`, `CHECKLIST.md`, `docs/product-brief.md`, `docs/m11-app-store-package.md`, `docs/m11-distribution-readiness.md`, `docs/m11-release-code-audit.md`, `docs/decision-log.md`, and `docs/development-runbook.md` before changing anything. M1 through M10.7 are accepted and complete. M11 onboarding, direct-link sharing, Mondo identity, release code audit, Shared World weather hardening, private distribution signing, Organizer validation, signed runtime regression, Living Clock release packaging, and final App Store screenshots are complete. The remaining sequence is App Store Connect metadata and live acquisition destination, clean-install beta, recorded beta fixes if any, and submission only after Lance's separate authorization. Preserve the accepted native visual system, immutable Shared World service boundary, canonical selected instant, World order, WeatherCoordinator, and accepted scene/icon source hashes. Do not commit, push, publish, deploy, upload a build, or submit without explicit authorization.
