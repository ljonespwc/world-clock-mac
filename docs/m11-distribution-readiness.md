# M11 distribution readiness

Date: September 8, 2026

Status: Private App Store signing and Xcode Organizer validation pass. Signed runtime regression, beta, and submission remain open.

## Release source

- Product version: `1.0`
- Build number: `1`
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

Still open: install and exercise the final signed candidate against live WeatherKit, Shared World links, persistence, and the accepted Living Clock catalogue; complete App Store metadata and screenshots; run the clean-install and beta gates; and submit only after Lance's separate authorization.
