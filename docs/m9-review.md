# M9 Worlds and Sharing Review

## Status

M9 is accepted and complete after the implementation pass, focused acceptance corrections, Lance's ordinary-Slack preview/download/open/import test, and final Hooli closeout verification. Clean installation through the finished Mac App Store listing remains an M11 distribution check. M10 is next and has not begun.

The implementation keeps Meridian local and snapshot-based. It preserves one root `ApplicationState`, one canonical selected instant and live clock, the existing World persistence path, one `WeatherCoordinator`, and the accepted clock, globe, menu-bar, settings, and Ambient surfaces.

## Product result

- The expanded window and compact menu-bar panel expose the active World and a restrained World switcher. A separate native Worlds manager creates, renames, switches, reorders, and deletes Worlds.
- `My World` remains the fixed private personal World and cannot be deleted. New Worlds begin with an independent copy of the active World's home place, so the user always has a valid World, home reference, active World, and entry.
- World entries retain the existing optional person and place labels, city, IANA timezone, coordinates, order, and home identity. No email address, Slack identity, contact permission, directory, or employee record exists.
- Each World retains its own ordered entries and view preferences through the existing persistence path. World switching changes the active World and focus while preserving the canonical selected instant.
- The Share surface previews a deterministic card and invokes the native macOS sharing picker with one image and one document. It never sends on its own.
- Opening a `.meridianworld` file routes to a separate import window that lists the exact World name, every ordered entry, labels, city, timezone, coordinates, home identity, and view preferences before persistence.
- The preview explains that import creates an independent local copy, while the confirmation button uses the direct action label **Import World**. Repeated imports never overwrite or merge and receive collision-safe names such as `Toyo (2)`.

## Portable document format

The provisional extension is `.meridianworld`; the exported type identifier is `com.lancejones.meridian.world`, conforming to JSON and data. The version-1 Codable envelope contains only:

- `format`: `com.lancejones.meridian.world`
- `version`: `1`
- `world`: World ID, name, entries, home-entry ID, and applicable World view preferences

It excludes weather caches, usage history, device location, credentials, account identifiers, filesystem paths, window state, native-interaction settings, and private application state.

Import validation occurs before persistence:

| Boundary | Limit or rule |
| --- | --- |
| File size | At most 256 KiB, checked before reading in the UI and again by the codec |
| Entries | 1 through 64 |
| World name | Non-empty after trimming; at most 80 characters |
| City and labels | Non-empty city; optional labels must be nonblank when present; each at most 100 characters |
| Timezone | At most 128 characters and present in Foundation's known IANA identifiers |
| Identifiers | Canonical UUID-backed World, entry, and home identifiers; no duplicate entry IDs |
| Coordinates | Finite latitude from -90 through 90 and longitude from -180 through 180 |
| Order | Every integer from zero through entry-count minus one appears exactly once |
| Home | Must reference one included entry |
| Preferences | Every enum value must decode to a supported clock, units, offset, and view value |

Malformed JSON, an unknown format, an unsupported version, an oversized document, invalid strings, identifiers, coordinates, timezone, order, entry count, home reference, or preferences produce a human-readable error and do not mutate the saved Worlds.

## World Card

`WorldCardContent` derives a frozen presentation from the active World and canonical selected instant. It uses the same Foundation timezone calculations and `SolarAlmanac` daylight classification as Meridian rather than an export clock or stored display strings.

The card is an 800 by 500-point composition rendered at 2x as a 1,600 by 1,000 PNG. It carries the World name, full date, up to eight ordered people/places, cities, local times, relative-day labels, non-colour daylight language, restrained Meridian identity, and “Open or get Meridian for Mac.” More than eight entries retain an explicit remaining-place count.

Native and 800 by 500 and 400 by 250 representative Slack-preview captures preserve the warm ivory field, ink hierarchy, solar amber home/daylight signal, dusk-plum accent, fine rules, and invitation. The 800-wide preview is the intended ordinary preview evidence; the 400-wide derivative is a conservative thumbnail check, not a claim about Slack's current rendering algorithm.

### Acceptance-correction evidence

Two review-only `.meridianworld` documents were created under the ignored `.build/review/m9/acceptance-corrections/` directory. They are not production defaults or committed fixtures:

- `Five Places Across the Day`: Lance/Vancouver, Maya/Honolulu, Mum/London, Kenji/Tokyo, and Ava/Sydney.
- `Nine Places Around the Clock`: nine ordered people/places spanning Vancouver, Honolulu, New York, São Paulo, London, Nairobi, Delhi, Tokyo, and Sydney.

The representative five-place card was inspected at its native 1,600 by 1,000 pixels, at the ordinary 800 by 500 preview size, at the conservative 400 by 250 thumbnail size, and inside Meridian's native Share surface. In each form it immediately retains the World name, five named people and places, local times, Today/Tomorrow relationships, daylight or night language, and the Meridian invitation.

The nine-place source exercises the supported maximum of eight visible entries plus `+1 more`. Fresh renders from the final installed Release preserve all eight rows, seven row separators, title, date, remaining-place count, and footer without clipping or overlap. Names and times remain legible at 800 by 500; the 400 by 250 derivative retains the intended reading order and hidden count. The existing 43-point row treatment and eight-entry cap therefore required no visual-density change. Focused coverage now asserts the eight-entry maximum, ordered prefix, one hidden entry, and native rendered pixel size.

## Architecture and ownership

| File | Responsibility |
| --- | --- |
| `ApplicationState.swift` | Canonical World lifecycle, switching, deletion protection, import activation, focus, and persistence |
| `WorldModels.swift` | Fixed personal-World validity invariant |
| `WorldManagementView.swift` | Native create, rename, switch, reorder, and delete UI |
| `WorldDocument.swift` | Type declaration, envelope, strict validation, independent-copy materialization, collision naming, preview model, and open routing |
| `WorldImportView.swift` | Size-aware file loading, exact preview, explanatory copy, confirmation, and errors |
| `WorldCard.swift` | Deterministic card content, SwiftUI composition, PNG rendering, and temporary share artifacts |
| `WorldShareView.swift` | Card preview and native share-picker presentation |
| `NativePresentationCoordinator.swift` | Reusable manager/share/import presentation and native open-panel/document routing |
| `WorldSurfaceView.swift` | Expanded World switcher and share/manage routes |
| `CompactClockSurface.swift` | Compact World switcher and share route |
| `WorldClockApp.swift` | File and World commands plus application document-open handoff |
| `Info.plist` | Exported document type and filename extension registration |
| `WorldsSharingTests.swift` | Focused lifecycle, trust-boundary, card, import, persistence, and canonical-state coverage |

No dependency, database, generic document framework, alternate state store, separate clock, Slack integration, network owner, renderer, or polling task was introduced.

## Complete changed-file inventory

- `README.md` — current M9 handoff.
- `CHECKLIST.md` — verified M9 implementation, Slack acceptance, closeout status, and M10 handoff.
- `WorldClock.xcodeproj/project.pbxproj` — new source/test membership and explicit Info plist setting.
- `WorldClock/ApplicationState.swift` — canonical World lifecycle and import behavior.
- `WorldClock/CompactClockSurface.swift` — compact World switcher and Share route.
- `WorldClock/Info.plist` — document and exported-type registration.
- `WorldClock/NativePresentationCoordinator.swift` — native manager, share, import, open-panel, and document-open coordination.
- `WorldClock/WorldCard.swift` — deterministic card model, view, renderer, and share artifacts.
- `WorldClock/WorldClockApp.swift` — World/File commands and application-open routing.
- `WorldClock/WorldDocument.swift` — versioned format, validation, preview model, naming, and independent-copy materialization.
- `WorldClock/WorldImportView.swift` — exact untrusted-file preview and confirmed import.
- `WorldClock/WorldManagementView.swift` — multiple-World management UI.
- `WorldClock/WorldModels.swift` — permanent personal-World invariant.
- `WorldClock/WorldShareView.swift` — native card/document share surface.
- `WorldClock/WorldSurfaceView.swift` — expanded World switcher and routes.
- `WorldClockTests/WorldsSharingTests.swift` — focused deterministic M9 coverage.
- `docs/decision-log.md` — durable M9 format, duplicate, card, and boundary decisions.
- `docs/development-runbook.md` — unaccepted M9 handoff.
- `docs/m9-review.md` — this verification record.

## Native review

The exact installed unsigned universal Release build was inspected through a connected Screen Sharing session kept in an ordinary window. The following were observed:

- Creating `toyo` produced a valid one-home World and activated it.
- Renaming and the protected `My World` row were visible in the native Worlds manager; automated coverage separately proves ordering and deletion invariants.
- The expanded switcher listed `My World`, `toyo`, and the imported `toyo (2)` from the same active state.
- The compact panel displayed the active imported World and its Share control without changing its accepted clock/weather structure.
- The compact correction capture names `Nine Places Around the Clock`, opens a switcher containing all Worlds, switches visibly to `Five Places Across the Day`, and opens that same World's native Share preview from the compact Share action.
- In the native Worlds manager, mouse selection and Up/Down changed the selected row while leaving the active World unchanged. Space then activated the selected World without closing the manager. Up followed by Return activated the newly selected World and also left the manager open. Escape still closed the manager normally.
- The Share surface rendered the live selected-instant card, and its native picker reported exactly “1 image and 1 document.” The picker was dismissed without choosing a destination or sending externally.
- The generated artifacts were a JSON `.meridianworld` document and a 1,600 by 1,000 PNG.
- Opening that document with the installed app produced the exact human-readable preview. Confirming import produced `toyo (2)` and immediately activated the independent copy.

Screen Sharing interaction is evidence of the native UI and document lifecycle, not proof of Slack transport, physical keyboard use, VoiceOver, App Store installation, or a second user's clean environment.

## Verification

Performed on Hooli as `clockdev` against the final source:

- Focused M9 suite: 12 passed, 0 failed.
- Complete Debug suite: 120 passed, 0 failed.
- Clean reduced-priority unsigned universal Release build with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`: passed.
- Release executable architectures: `x86_64 arm64`.
- Installed review product: `/Users/clockdev/Applications/Meridian Review.app`.
- Installed document registration: `.meridianworld` -> `com.lancejones.meridian.world`.
- `git diff --check`, Xcode project plist validation, source synchronization, and generated-artifact exclusion: passed.
- Settled hidden-window sampling of the final reinstalled build: five consecutive 0.0% CPU samples, 26 MB in `top`, three settled threads, and zero process Internet sockets.
- Source review found no `URLSession`, Slack dependency, new timer, display link, `TimelineView`, renderer, or background task in the M9 owners.

The only build diagnostic is Xcode's expected App Intents metadata-extraction skip; Meridian has no App Intents dependency and emitted no Swift compiler warning.

## Review artifacts

- `.build/m9-implementation-outline.md`
- `.build/review/m9/focused-tests.log`
- `.build/review/m9/full-tests.log`
- `.build/review/m9/release-build.log`
- `.build/review/m9/world-management-windowed.png`
- `.build/review/m9/share-preview-windowed.png`
- `.build/review/m9/native-share-picker-windowed.png`
- `.build/review/m9/import-preview-windowed.png`
- `.build/review/m9/imported-copy-windowed.png`
- `.build/review/m9/compact-world-share-windowed.png`
- `.build/review/m9/toyo.meridianworld`
- `.build/review/m9/toyo-world-card.png`
- `.build/review/m9/toyo-world-card-slack-800x500.png`
- `.build/review/m9/toyo-world-card-slack-400x250.png`

Acceptance-correction screenshots and generated card images:

- `.build/review/m9/acceptance-corrections/focused-tests.log`
- `.build/review/m9/acceptance-corrections/full-tests.log`
- `.build/review/m9/acceptance-corrections/release-build.log`
- `.build/review/m9/acceptance-corrections/01-representative-native-share-preview-windowed.png`
- `.build/review/m9/acceptance-corrections/02-representative-world-card-1600x1000.png`
- `.build/review/m9/acceptance-corrections/03-representative-slack-preview-800x500.png`
- `.build/review/m9/acceptance-corrections/04-representative-thumbnail-400x250.png`
- `.build/review/m9/acceptance-corrections/05-maximum-density-before-1600x1000.png`
- `.build/review/m9/acceptance-corrections/05a-maximum-density-before-800x500.png`
- `.build/review/m9/acceptance-corrections/05b-maximum-density-before-400x250.png`
- `.build/review/m9/acceptance-corrections/06-compact-active-world-share-windowed.png`
- `.build/review/m9/acceptance-corrections/07-compact-world-switcher-open-windowed.png`
- `.build/review/m9/acceptance-corrections/08-compact-world-switched-windowed.png`
- `.build/review/m9/acceptance-corrections/09-compact-share-action-functional-windowed.png`
- `.build/review/m9/acceptance-corrections/10-worlds-manager-arrow-selection-windowed.png`
- `.build/review/m9/acceptance-corrections/11-worlds-manager-space-activation-windowed.png`
- `.build/review/m9/acceptance-corrections/12-worlds-manager-return-activation-windowed.png`
- `.build/review/m9/acceptance-corrections/13-worlds-manager-escape-close-windowed.png`
- `.build/review/m9/acceptance-corrections/14-maximum-density-native-share-preview-windowed.png`
- `.build/review/m9/acceptance-corrections/15-maximum-density-world-card-1600x1000.png`
- `.build/review/m9/acceptance-corrections/16-maximum-density-slack-preview-800x500.png`
- `.build/review/m9/acceptance-corrections/17-maximum-density-thumbnail-400x250.png`

## Acceptance and closeout

Lance completed the ordinary-Slack acquisition test on 2026-09-02. The World Card preview rendered as intended, both the PNG and `.meridianworld` attachment arrived, and double-clicking the downloaded document opened Meridian's exact import preview. Confirming the import created an independent numbered duplicate without overwriting the existing same-named World. Lance accepted M9 after this pass. A recipient who does not yet have Meridian installed will require the finished Mac App Store listing; clean external installation remains an explicit M11 distribution check rather than additional M9 infrastructure.

The final copy correction changes **Import Independent Copy** to **Import World** while retaining the independent-copy explanation in the preview. Final Hooli verification after that change passed 12 focused tests, 120 complete tests, `git diff --check`, and a clean unsigned universal `x86_64 arm64` Release build with warnings treated as errors. The only diagnostic remained Xcode's expected App Intents metadata skip. Personal-Mac and Hooli source files were byte-identical before closeout.

Final closeout logs are stored under `.build/review/m9/closeout/`. M10 was documented as next but was not begun.
