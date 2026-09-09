# M11 App Store package

Date: September 8, 2026

Status: The product-page metadata, price, privacy disclosure, manual-release choice, sandbox explanations, and internal TestFlight setup are entered in App Store Connect. Signed build `1.0 (2)` passed TestFlight on Lance's personal Mac. Source build `1.0 (3)` contains the final interaction correction, and two revised Living Clock screenshot assets are ready. The Build 3 upload, App Store build and screenshot replacement, final account checks, accessibility pass, reviewer information, acquisition verification, and submission remain open.

## Product record

| Field                      | Recommended value                                                                  |
| -------------------------- | ---------------------------------------------------------------------------------- |
| App name                   | Mondo Clock                                                                        |
| Subtitle                   | Time zones, daylight & weather                                                     |
| Installed application name | Mondo                                                                              |
| Bundle identifier          | `com.lancejones.WorldClock`                                                        |
| Version / build            | `1.0 (3)`                                                                          |
| Primary language           | English (Canada)                                                                   |
| Primary category           | Utilities                                                                          |
| Secondary category         | None                                                                               |
| Age rating                 | 4+; no objectionable-content categories                                            |
| Business model             | Paid upfront; no subscription or in-app purchase                                   |
| Price                      | US$19.99 with App Store equivalents                                                  |
| Marketing URL              | `https://mondoclock.com/`                                                          |
| Support URL                | `https://mondoclock.com/support/`                                                  |
| Privacy policy URL         | `https://mondoclock.com/privacy/`                                                  |
| Privacy choices URL        | Leave blank; choices and removal contact are covered by the privacy policy         |
| Custom licence agreement   | None; use Apple’s standard EULA                                                    |
| Copyright                  | `2026 Lance Jones` unless the Apple developer account uses a different legal owner |

The name and subtitle each fit Apple’s current 30-character limit. **Time zones, daylight & weather** is exactly 30 characters.

## Promotional text

See your people’s time, daylight, and weather in one beautiful view. Create personal Worlds, travel through a shared moment, and let their skies fill your Mac.

## Description

Mondo is a living world clock for the people and places you care about.

Bring everyone’s local time, daylight, and weather into one beautiful native Mac app. Create a World for family, friends, or a team. Add the names you actually use. Then see where everyone is in their day—not merely what time it is.

PLACES AT A GLANCE

See local times, dates, time differences, current conditions, forecasts, and daylight together. Mondo stays useful when weather or the internet is unavailable.

ONE LIVING MOMENT

Move time forward or backward once and every place moves with you. Find a moment that works across the whole World, with the Globe and Places views kept perfectly in sync.

A GLOBE YOU CAN FEEL

Turn an interactive globe, follow the day-night boundary, and see each person’s place in the world. Sunrise, sunset, and the next solar transition remain grounded in local time.

LIVING CLOCK

Let each person’s sky, light, and weather fill a calm cinematic display. Leave it open in a window, use it full screen, or place it on another display.

SHARE A WORLD

Create one private link that lets someone explore your World in a browser. They can open their own independent copy in Mondo, choose which place is theirs, and keep their copy entirely separate from yours.

BUILT FOR THE MAC

Open Mondo from the menu bar or with a keyboard shortcut. Navigate it with a keyboard and VoiceOver. Your Worlds are saved locally, there is no account, and Mondo includes no advertising, analytics, or behavioural tracking.

Requires macOS 15 or later. Current conditions and forecasts are provided by Apple Weather.

## Keywords

Recommended comma-separated field, 91 ASCII bytes:

`timezone,menu bar,daylight,sunrise,sunset,weather,globe,international,city time,time travel`

Do not repeat **Mondo**, **Clock**, or **Mac** in the keyword field because the app name and platform already supply them.

## App privacy answers

Answer **Yes, data is collected** because creating a shared link stores an explicitly selected immutable World snapshot for 30 days. Local-only use does not upload the World library.

Declare the following data types conservatively:

| Data type          | Why                                                                                                               | Purpose           | Linked to identity                                | Tracking |
| ------------------ | ----------------------------------------------------------------------------------------------------------------- | ----------------- | ------------------------------------------------- | -------- |
| Name               | A shared World may include optional person labels                                                                 | App functionality | Yes when the user includes an identifying name    | No       |
| Coarse Location    | Shared entries contain manually selected city-level locations and coordinates, not device location                | App functionality | Yes when shared beside an identifying label       | No       |
| Other User Content | World names, place labels, ordering, Home selection, time zones, and display preferences form the shared snapshot | App functionality | Yes when the snapshot contains identifying labels | No       |

Do not declare contacts, precise device location, search history, identifiers, purchases, product interaction, diagnostics, advertising data, or tracking based on the current release implementation. Mondo does not request device location, upload an address book, operate an account system, or include an analytics or advertising SDK. Apple processes Apple-framework data under Apple’s own practices; Mondo does not retain a server-side place-search history.

The public privacy policy explains local storage, Apple Weather and place search, explicit Shared World uploads, 30-day snapshot retention, bounded weather caching, infrastructure providers, user choices, and the support contact.

## Content rights and legal selections

- Use Apple’s standard EULA. A custom agreement is unnecessary for version 1.0.
- Select that the app contains or accesses third-party content and that the developer has the necessary rights. The app presents Apple Weather under WeatherKit terms and includes documented, licensed or owned fonts, globe materials, icons, and generated Living Clock imagery.
- The release is not designed or marketed for emergency, safety-critical, or life-saving weather use.
- Export compliance: the app uses standard Apple networking and HTTPS, with no custom encryption feature. Confirm the exemption selection against the final signed archive in App Store Connect.
- Digital Services Act trader status and any regional legal-address requirements must match the Apple developer account owner; do not infer them from the product name.

## Review notes draft

Mondo is a menu-bar world clock. It requires no account or sign-in.

On first launch, choose a Home city. Add other places through Find Place. Use Places or Globe to review time, daylight, and weather. Drag the shared time-travel ruler to move every place through one synchronized moment. Open Living Clock from the toolbar for the full-window atmospheric presentation.

To test sharing, choose Share World, create a link, and open Preview in Browser. The link contains an immutable snapshot and expires after 30 days. A recipient installs Mondo from the Mac App Store, then pastes the complete HTTPS link through File → Open Shared World…. The recipient receives an independent copy; no shared editing or account relationship is created.

Weather and place search require network access. All clock, daylight, saved-World, and time-travel behavior remains usable when fresh weather is unavailable.

Before submission, append one fresh fictional Shared World URL for the reviewer. Do not use a personal World or a link containing real people’s names.

## Final screenshot set

The approved signed Release build was captured at `2880 × 1800` using the additive fictional **Friends Around the World** World. No personal World appears, and no existing World or place was removed or modified. Every final file is an 8-bit RGB PNG with no alpha channel.

Recommended six-image story:

1. **Places:** five people and places with time, daylight, weather, and relative offsets visible.
2. **Globe:** the same World on the interactive globe with its place detail rail.
3. **Shared Time Travel:** Places or Globe moved to a useful future moment, with the synchronized ruler visible.
4. **Living Clock — daylight forecast:** the Build 2 strip over a bright atmospheric scene with the Forecast tray open, showing the selected place's current details, next 12 hours, and Coming Days outlook.
5. **Living Clock — night:** the same fictional World in a contrasting nighttime scene with the Forecast tray closed, showing the complete six-place strip and preserving the cinematic background as the focus.
6. **Share a World:** Mondo's concise link-sharing panel with a fictional World and no personal URL left readable.

Keep window chrome intentional, avoid cursor/tooltips/focus rings, and confirm every exported PNG is exactly the selected size with no alpha channel before upload.

Durable files:

- [`01-places-2880x1800.png`](release/app-store-screenshots/01-places-2880x1800.png)
- [`02-globe-2880x1800.png`](release/app-store-screenshots/02-globe-2880x1800.png)
- [`03-shared-time-travel-2880x1800.png`](release/app-store-screenshots/03-shared-time-travel-2880x1800.png)
- [`04-living-clock-daylight-2880x1800.png`](release/app-store-screenshots/04-living-clock-daylight-2880x1800.png) — signed Build 2 daylight Forecast capture.
- [`05-living-clock-night-2880x1800.png`](release/app-store-screenshots/05-living-clock-night-2880x1800.png) — signed Build 2 nighttime strip capture.
- [`06-share-world-2880x1800.png`](release/app-store-screenshots/06-share-world-2880x1800.png)
- [`contact-sheet.png`](release/app-store-screenshots/contact-sheet.png)

The two Living Clock assets were recaptured from the signed `1.0 (2)` app after its successful TestFlight upload and Lance's personal-Mac hands-on pass. Both are exactly `2880 x 1800`, RGB, and free of alpha, cursors, tooltips, focus rings, and scrollbars. The contact sheet reflects the complete revised six-image set.

## App Store Connect entry sequence

Prepare these account-scoped fields before associating the build:

- stable internal SKU, recommended `mondo-clock-mac-1`
- English (Canada) as the primary language
- Utilities as the primary category
- availability territories and the final paid price point
- legal copyright owner exactly as shown in the developer account
- age-rating questionnaire
- Digital Services Act trader status and required legal details
- app-review contact name, email, and phone number
- manual release after review

No demo account is required. Add the final signed build, screenshots, and a fresh fictional reviewer link only after the account record and metadata have been checked together.

## Current App Store Connect state

As of September 8, 2026:

- App Store name, subtitle, primary category, English (Canada) localization, age rating, third-party content answer, Apple standard licence, and manual release are saved.
- The original six approved screenshots are uploaded in the intended order and signed build `1.0 (1)` is attached. The two revised Living Clock assets are prepared locally and still need to replace positions 4 and 5 in App Store Connect.
- Promotional text, description, keywords, support URL, marketing URL, copyright, and review notes are saved.
- US$19.99 is the saved United States price, with Apple's territory equivalents.
- The privacy policy URL and the conservative Name, Coarse Location, and Other User Content disclosures are published. Each is limited to app functionality, linked when included in a shared snapshot, and not used for tracking.
- `com.apple.security.network.client` and `com.apple.developer.weatherkit` are listed with narrow usage explanations matching the signed archive.
- App Store Connect reads `App Uses Non-Exempt Encryption: No` directly from the uploaded builds; no export-compliance document is pending.
- Internal TestFlight group **Mondo Internal** contains build `1.0 (2)`, which Lance installed and tested successfully on his personal Mac.
- VoiceOver, Dark Interface, Differentiate Without Color Alone, Sufficient Contrast, and Reduced Motion are saved as the Mac accessibility draft. Apple enables publication only after an app version is released, so the draft cannot yet be published.
- Worldwide availability is saved for all 175 countries and regions, with each territory marked **Available on App Release**.
- The Free Apps Agreement is active. The Paid Apps Agreement and Canadian bank account are processing. The Canadian GST/HST Form 506, U.S. Certificate of Foreign Status of Beneficial Owner, and U.S. Form W-8BEN are active. Apple's EU Digital Services Act trader verification is in review.
- No version was added for review or submitted.

## Still required before submission

- Create, validate, and upload the signed `1.0 (3)` archive, then install that exact build through TestFlight.
- Verify the restored 60-second Home-first sequence, closed-Forecast card selection, Forecast-open pause and selection, overflow chevrons, and the focused keyboard, VoiceOver, Reduce Motion, and larger-text cases on the signed build.
- Attach build `1.0 (3)` to the App Store version and replace screenshot positions 4 and 5 with the prepared Living Clock assets.
- Retain the five saved accessibility-feature drafts for publication after Apple enables the action for the released app version; this is a post-release task, not a submission blocker.
- Enter the App Review contact name, phone number, and email after Lance confirms the exact private contact details for transmission.
- Create one fresh fictional reviewer link shortly before submission.
- Confirm that the Digital Services Act review completes successfully.
- Confirm that the processing Canadian bank account and Paid Apps Agreement become active.
- Complete the internal TestFlight and clean-install findings record.
- Do not click **Add for Review** or submit until Lance separately authorizes it.

The source packaging preflight and current private-signing gap are recorded in [`m11-distribution-readiness.md`](m11-distribution-readiness.md).
