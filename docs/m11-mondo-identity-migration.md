# M11 Mondo identity migration

**Status:** Naming contract accepted by Lance on September 7, 2026. Source migration and automated verification are complete; Lance's installed native and browser identity review remains open. `mondoclock.com` is attached to the existing Vercel project with verified DNS and TLS, and the reviewed identity source is committed, pushed, and deployed there. Identity acceptance, the installed-app production-link recipient pass, App Store submission, and later M11 release work remain separate gates.

## Canonical product language

The complete product name is **Mondo Clock**. It is always written as two title-cased words—never `MondoClock` or `mondoClock`. Use the shorter **Mondo** wherever the interface is clearly referring to the installed application.

| Surface | Required presentation |
| --- | --- |
| Landing-page logo or wordmark | **Mondo** |
| Website page title | **Mondo — A world clock for Mac** |
| App Store name | **Mondo Clock** |
| App Store subtitle | **Time zones, daylight & weather** |
| Applications folder, Dock, application menu | **Mondo** |
| About window and menu command | **About Mondo** |
| Landing-page acquisition CTA | **Get Mondo for Mac** |
| Shared-World app handoff | Paste the shared HTTPS link into **Mondo** |
| First-run greeting | **Welcome to Mondo** |
| Quit action | **Quit Mondo** |
| Standard-window action | **Open Mondo** |
| Public domain | `mondoclock.com` |
| Shared-World URL | `https://mondoclock.com/s/CODE` |
| Native shared-link scheme | `mondoclock://share/CODE` |

Do not add a dash to the product name. An em dash remains appropriate when it separates the product from descriptive website copy, as in the website page title above.

## Migration boundary

This is a product-identity migration, not a broad architecture rename.

Change every current customer-visible or externally emitted reference, including:

- native window, menu, onboarding, Settings/About, error, accessibility, notification, tooltip, and sharing text;
- Finder/Dock/application display and product naming needed for the installed application to appear as **Mondo**;
- website wordmark, titles, acquisition text, Open Graph metadata, crawler previews, email/Slack/Messages unfurls, alt text where it names the product, and server-generated copy;
- web and server product-name defaults and deployment configuration examples;
- the native URL scheme, generated handoff links, accepted-link parsing, tests, and documentation from `meridian://share/CODE` to `mondoclock://share/CODE`;
- the production share origin from the temporary Vercel address to `https://mondoclock.com`, while preserving `/s/CODE` as the route;
- current source-of-truth documentation, current handoffs, and current release instructions.

Do not mechanically replace historical evidence. Past milestone records, screenshots, logs, and accepted review artifacts may retain **Meridian** when that was the product name at the time.

## Stable technical identifiers

Keep the following stable unless a concrete build or distribution requirement proves otherwise:

- repository and directory name `world-clock-mac`;
- Xcode project, target, and Swift module name `WorldClock`;
- bundle identifier `com.lancejones.WorldClock`, preserving the existing WeatherKit App ID and signing relationship;
- version 1 internal snapshot schema identifier `com.lancejones.meridian.world` and its strict codec compatibility;
- database schema, stored snapshot bytes, opaque codes, and existing service tables;
- internal Swift type names such as `MeridianVisualStyle` when they are not exposed to users.

There is no customer-facing World document, extension, file association, file picker, or download to rename. The old `.meridianworld` fixtures and schema remain private implementation artifacts.

The native application may use **Mondo** as its built product and display name while keeping the `WorldClock` target and module stable. If changing `PRODUCT_NAME` would change the Swift module, set the module name explicitly rather than renaming imports and tests unnecessarily.

## Service and deployment sequencing

The custom-domain cutover follows this sequence:

1. Make the app and web implementation configurable for the accepted name, domain, and `mondoclock` scheme.
2. Prove native parsing, generated links, browser handoff, metadata, and tests locally using the final values.
3. Stop for Lance's native and browser review.
4. After explicit authorization, attach `mondoclock.com` to the existing Vercel project and verify DNS/TLS. Completed September 7, 2026, without changing unrelated GoDaddy records.
5. Commit and push the reviewed identity source, deploy that exact revision with the existing production environment, and verify the custom-domain viewer and service paths. Completed September 7, 2026.
6. Create a fresh World link and test app creation, browser presentation, paste-to-import, Slack, Messages, metadata, live weather, and immutable retrieval against the final domain.

No redirect or backward-compatibility layer is required for pre-release customer links. The temporary Vercel alias may continue to resolve as infrastructure, but it must not appear in newly generated customer-facing links, metadata, or product copy after the final-domain deployment.

## Implementation verification

Before Lance reviews the migration:

- inventory all current `Meridian`, `meridian://`, temporary production-origin, and product-display-name occurrences;
- classify remaining matches as historical evidence, stable internal identifier, or defect;
- verify no customer-visible **Meridian** remains in native UI, accessibility text, website copy, metadata, crawler responses, share messages, or errors;
- run focused native identity, onboarding, URL-scheme, sharing, Settings/About, menu, and accessibility tests on Hooli;
- run the complete native suite and a clean universal warnings-as-errors Release build on Hooli;
- run web formatting, unit tests, production build, and the complete Chrome/Firefox/WebKit browser matrix;
- inspect the installed application name, Dock/menu identity, first launch, About, Settings, compact panel, standard window, Living Clock, shared page, and link handoff;
- confirm the bundle identifier, WeatherKit entitlement, internal snapshot format, stored service data, and canonical application state did not drift.

The migration is not accepted merely because tests pass or deployment succeeds. Lance must review the native and browser identity before the identity slice is marked accepted.

## Implementation checkpoint — September 7, 2026

- One native `ProductIdentity` owner supplies **Mondo**, **Mondo Clock**, the accepted App Store subtitle, `https://mondoclock.com`, and `mondoclock`. The app product, executable, Finder/Dock display metadata, windows, menu commands, onboarding, Settings/About, sharing, errors, tooltips, and accessibility text use that identity.
- The built product is `Mondo.app`, while the Xcode target and Swift module remain `WorldClock`, the bundle identifier remains `com.lancejones.WorldClock`, the WeatherKit entitlement is unchanged, and the private snapshot format remains `com.lancejones.meridian.world`.
- Web and service presentation defaults now use **Mondo**. The landing title is **Mondo — A world clock for Mac**, acquisition uses **Get Mondo for Mac**, recipients paste the shared HTTPS link into Mondo, current branded assets use `mondo-` filenames, and configuration examples use the final origin and neutral environment-variable names.
- Web formatting and formatting checks passed. All **63** web unit/integration tests passed, the production TypeScript/Vite build passed, and all **144** browser checks passed serially across Chrome, Firefox, and WebKit. An earlier two-worker run exposed one intermittent Firefox contrast-media timing assertion; its unchanged case then passed three serial repetitions before the complete clean run.
- On Hooli as `clockdev`, **53** focused identity/onboarding/share/settings/menu tests and all **186** native tests passed with Swift warnings treated as errors. The clean unsigned universal Release build passed for **x86_64 arm64** with no unexpected warnings; the sole Release diagnostic was the expected App Intents metadata-extraction skip.
- The exact verified Release executable, SHA-256 `ec883c5fda48a7f9934d342d813e5cf13145dbbecfcce0e572794a81b6c12f22`, is installed and running from `/Users/clockdev/Applications/Mondo Review.app`. The replaced `/Users/clockdev/Applications/Meridian.app` is recoverable from Trash. This review build is unsigned, so signed WeatherKit behavior is not claimed.
- Remaining `Meridian` matches are classified as historical milestone evidence, stable internal implementation names, private review-fixture flags/log labels, persisted cache/window/notification keys, or the required private snapshot schema and fixtures. No current rendered native/web product text, metadata, generated share URL, customer-facing error, or accessibility label intentionally retains the provisional name.

This checkpoint does not accept the migration, submit to Apple, or begin another M11 slice. Lance separately authorized the custom-domain attachment and verified it personally, then authorized committing, pushing, and deploying this reviewed identity source on September 7, 2026. Production verification confirmed the Mondo homepage and CTAs, a fresh final-domain World link, World-specific metadata and renamed preview art, exact immutable retrieval, live weather, the absent public download route, `mondoclock://` handoff, and both apex and `www` HTTPS names.
