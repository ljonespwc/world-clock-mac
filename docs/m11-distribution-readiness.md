# M11 distribution readiness

Date: September 8, 2026

Status: Source packaging and unsigned archive preflight pass. Private App Store signing remains open.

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

Hooli currently has one valid Apple Development identity and no Apple Distribution identity. Its one installed provisioning profile is a device-bound non-debug profile that does not match `com.lancejones.WorldClock`. No private identifier, certificate, profile, or Apple Account value is stored in this repository.

The public privacy and support pages are deployed at `mondoclock.com` and return their intended Mondo content. Production verification also confirms that the ordinary homepage example omits its synthetic World name in both Places and Globe, while a real shared-World URL retains the sender's World name.

The remaining distribution step is interactive and account-scoped:

1. Create or install one Apple Distribution certificate in the intended developer account.
2. Create or refresh the Mac App Store provisioning profile for `com.lancejones.WorldClock` with WeatherKit enabled.
3. Select the intended team and profile for the Release archive on Hooli without committing private signing values.
4. Archive, inspect the signed entitlements and embedded profile, validate in Xcode Organizer, and only upload after Lance separately authorizes it.

This preflight did not alter the Apple developer account, create an archive, upload a build, enter App Store Connect metadata, start a beta, or submit Mondo.
