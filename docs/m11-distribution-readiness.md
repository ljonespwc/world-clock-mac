# M11 distribution readiness

Date: September 8, 2026

Status: Private App Store signing, Xcode Organizer validation, focused signed-runtime regression, final signed-build screenshots, core App Store Connect entry, and the internal TestFlight build `1.0 (2)` pass are complete. An accepted post-TestFlight Living Clock interaction correction is prepared as source build `1.0 (3)`. Its signed archive, TestFlight verification, App Store build replacement, final account checks, acquisition verification, and submission remain open.

## Release source

- Product version: `1.0`
- Build number: `3`
- Installed application name: **Mondo**
- Bundle identifier: `com.lancejones.WorldClock`
- Minimum system: macOS 15.0
- Release architectures: `arm64 x86_64`
- Hardened runtime: enabled
- App Sandbox: enabled
- Entitlements: outbound client networking and WeatherKit only
- Export compliance: standard Apple networking and HTTPS only; `ITSAppUsesNonExemptEncryption` is `false`

The application bundles `PrivacyInfo.xcprivacy`. It records no tracking domains or tracking and declares only the data that can be retained when the user explicitly creates a Shared World link: optional names, city-level locations, and other Shared World content, all for app functionality.

## Hooli preflight

The September 8 Hooli preflight passed:

- 192 complete Debug tests with warnings treated as errors
- clean universal Release build with warnings treated as errors
- `arm64 x86_64` executable
- generated version `1.0 (1)`
- generated minimum system `15.0`
- generated non-exempt-encryption value `false`
- bundled and valid privacy manifest with three declared data categories and no tracking
- successful unsigned archive with the Release app and dSYM in their expected locations
- no test bundle, debug dylib, review artifact, or embedded provisioning profile in the archive

The only Release diagnostic was Xcode's expected App Intents metadata skip because the application has no App Intents dependency.

## Private signing state

Hooli now has valid Apple Development and Apple Distribution identities in `clockdev`'s private login keychain. Xcode created both a development profile and a Mac App Store profile for `com.lancejones.WorldClock`; the Store profile includes WeatherKit and is not device-bound. No private identifier, certificate, profile, team selection, or Apple Account value is stored in this repository.

The public privacy and support pages are deployed at `mondoclock.com` and return their intended Mondo content. Production verification also confirms that the ordinary homepage example omits its synthetic World name in both Places and Globe, while a real shared-World URL retains the sender's World name.

## Signed archive and Organizer validation

The September 8 signed pass completed the private distribution prerequisites and produced `Mondo 1.0 (1)` in Xcode Organizer:

- Apple Distribution identity created in the intended developer account;
- Xcode-managed Mac App Store profile created for the stable bundle identifier with WeatherKit enabled;
- universal `arm64 x86_64` application and dSYM slices;
- strict local signature verification passed;
- sandbox, outbound client networking, and WeatherKit entitlements present;
- no test bundle, preview artifact, or review fixture in the archived application; and
- Apple App Store validation completed with no errors or warnings.

Xcode's validation process necessarily transmitted a temporary validation asset to App Store Connect. A separate distribution attempt was cancelled after transport while Apple analysis was pending; it did not submit the application for review or release it. An App Store Connect record now exists and must be completed deliberately during the remaining metadata step. Its customer-facing name must be set to the accepted **Mondo Clock** App Store name before submission.

The repository project remains manual and unsigned with no developer team, automatic-signing selection, certificate identity, or provisioning-profile value. Xcode's temporary Hooli project rewrite was removed after validation, and the Hooli source checkout returned clean at the archive source revision.

## Focused signed-runtime regression

The exact validated archive application was installed separately on Hooli as `/Users/clockdev/Applications/Mondo Signed RC 1.0 (1).app`, preserving the existing review application. The focused September 8 runtime pass confirmed:

- the existing `Toyo Team` World and all of its saved places loaded without migration or data loss;
- live current WeatherKit readings appeared across the compact panel;
- Find Place returned multiple live results for `Oslo` without adding a place;
- Share World created an immutable link, Preview in Browser opened the correct `mondoclock.com` recipient page, and the shared page retained the World identity, Places default, current-time presentation, and available weather;
- Globe rendering, labels, current detail, shared time travel, lighting change, out-of-range weather handling, and Return to Now behaved correctly;
- a graceful quit and relaunch preserved the active World and selected Globe view;
- Living Clock switched cleanly between a bright cloudy scene and Hanan's night scene with legible hero and rail text; and
- a settled sample reported 0.2% CPU, about 217 MB RSS, and no established TCP connection.

No existing World or place was added, removed, renamed, or reordered. The only remote write was the deliberately created immutable Shared World snapshot. The pass did not exercise a clean recipient account, exhaustively inspect all 30 Living Clock scenes, prove the automatic 60-second rotation, use a live App Store acquisition destination, begin beta testing, or submit the application.

The six approved `2880 × 1800` RGB App Store screenshots are preserved under [`release/app-store-screenshots/`](release/app-store-screenshots/) and use one additive fictional World throughout.

The Living Clock release package also passes its final M11 check: all 30 installed signed-bundle scenes are byte-identical to the accepted Gate B catalogue; the focused 10-test mapping, loading, navigation, and rotation suite passes; and the approved daylight/night App Store captures show that the existing resolution remains strong on the final target display. No V1 upscale is justified.

## App Store Connect and internal TestFlight state

The September 8 App Store Connect pass saved the accepted product-page metadata, six screenshots, signed build `1.0 (1)`, US$19.99 price, manual-release choice, worldwide availability in all 175 countries and regions, conservative privacy disclosure, and sandbox usage explanations. The privacy disclosure is published. The **Mondo Internal** TestFlight group subsequently received build `1.0 (2)`, which Lance installed and tested successfully on his personal Mac.

The five verified Mac accessibility features are saved as a draft; Apple enables publication only after an app version is released. App Store Connect reads `App Uses Non-Exempt Encryption: No` from build `1.0 (1)`, so no export-compliance document is pending. The Free Apps Agreement and all three required tax records are active. The Paid Apps Agreement and Canadian bank account are processing, and Apple's EU Digital Services Act trader verification is in review. The remaining app-specific entry is bounded to reviewer contact details. No version has been added for review or submitted.

Still open: enter the reviewer contact details; confirm the processing agreement, bank account, and DSA review complete successfully; connect and verify the live App Store destination; run the clean-install and beta gates; and submit only after Lance's separate authorization.

## Build 2 TestFlight and Build 3 candidate

Signed `1.0 (2)` passed archive inspection, Apple upload, internal TestFlight installation, and Lance's personal-Mac visual and interaction review. Its signed runtime supplied the two revised Living Clock App Store screenshots: daylight with Forecast open and nighttime with Forecast closed.

Before submission, Lance reopened two interaction decisions. Living Clock now rotates from Home through every saved place every 60 seconds without pointer or keyboard focus suppressing the sequence, and every visible card remains directly selectable whether Forecast is open or closed. Forecast-open, hidden-window, and shared-time-exploration states retain their intentional pauses. The corrected source is `1.0 (3)` and passes 29 focused tests, all 201 tests, and a warnings-as-errors universal `x86_64 arm64` Release build.

Build 3 still requires a signed archive, validation/upload, processing, and a focused TestFlight pass before it can replace build `1.0 (1)` in the App Store version record. The screenshot composition did not change, so the signed Build 2 captures remain accurate for Build 3. No App Review submission has occurred.
