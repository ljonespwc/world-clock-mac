# M10.6 Shared World review

**Status:** Accepted and complete on September 6, 2026 after Lance's hands-on native, browser, Slack, and Messages review plus the final automated and production verification pass. M11 has not begun.

**Post-acceptance M11 revision:** the exact-download recipient handoff recorded below was valid M10.6 evidence, but it is no longer the version 1 customer journey. The active M11 slice removes the public file route and lets the same shared link open or paste directly into Meridian before the existing validation, preview, and recipient-personalization steps.

## What is ready

- Native Share World shows the World name and included people/places before any upload.
- Create Link sends the exact validated `.meridianworld` v1 bytes to `https://world-clock-shared-viewer.vercel.app` and accepts only a valid same-origin 32-character opaque link response.
- Preview in Browser opens the real read-only shared World. Copy Link copies that URL, and the URL field has a clearly bounded overlapping-pages copy affordance that briefly changes to a checkmark after copying. Share Link opens the standard macOS picker with the URL as its only item.
- The shared page presents Places and Globe, one synchronized selected instant, live snapshot-authorized Apple Weather, World-specific link metadata, and an exact independent `.meridianworld` download.
- Links expire after 30 days and never follow later local edits. Sharing again creates a new snapshot.
- The hosted service is deliberately small: one Vercel project, one Supabase project, two private tables, no accounts, and no editable or synchronized state.

## Verification completed

- Web unit/integration tests: 60 passed, including Slackbot's real `Range` request behavior.
- Web browser tests: 126 passed across installed Chrome plus Firefox and WebKit engines.
- The final cross-browser pass exposed and corrected one review-transport mismatch: versioned Earth texture URLs were valid in production but rejected by the local snapshot server, and two deliberate texture-failure tests matched only the unversioned filenames. The transport now serves versioned static assets and the failure tests intercept the real request shape; the complete 126-test browser matrix then passed.
- Web formatting and production build: passed.
- Native focused sharing and visual tests: 29 passed. The complete native suite passed 176 tests with no failures. The clean universal Release passed for `x86_64 arm64` with Swift warnings treated as errors; the only Release diagnostic was the expected App Intents metadata skip.
- A real Hooli `clockdev` World created a production link and Preview in Browser opened its personalized Shared World page successfully.
- Production asset packaging was corrected after the initial deployment excluded `public/assets`: Earth textures, Weather attribution, the shared-note font and arrow, and all benefit artwork now return 200. Stable public asset names use a cache-busting revision and short revalidation policy so the initial cached 404 responses cannot survive the repair.
- The repaired production Shared World was inspected in the in-app browser in both Places and Globe. The custom Earth, live five-place weather, handwritten shared-world note, arrow, benefit artwork, and Apple Weather mark all render together.
- Slack unfurl transport was repaired at the root: Slackbot Link Expanding sends a byte-range request, while the hardened server previously rejected every `Range` header. Shared HTML pages now permit that request only for recognized preview crawlers; API and download range requests remain rejected. A production Slackbot user-agent plus `Range: bytes=0-65535` probe returned `200` with the World-specific Open Graph title and description and no client scripts.
- Slack and Messages now receive an intentional 1200 x 630 Meridian Earth preview instead of heuristically selecting artwork from the landing page. The World-specific title reads as an invitation, and the description names the first four cities plus any remaining count while summarizing local time, weather, and daylight.
- A final fresh production smoke created a new snapshot (`201`), resolved its page (`200`), rendered five places and current weather without console errors, loaded Globe, advanced the shared instant by exactly one hour, returned to live time, and downloaded all 1,889 source bytes with the identical SHA-256 digest. The crawler response and preview PNG both returned `200`; malformed codes and range requests against the private snapshot API remained rejected.
- The exact verified universal Release is installed and running at `/Users/clockdev/Applications/Meridian Review.app`; its executable matches the build product byte-for-byte.
- Spotlight on the `clockdev` desktop returns only `/Users/clockdev/Applications/Meridian Review.app` outside Trash for Meridian/World Clock review bundles.

## Acceptance completed

Lance reviewed the native link flow, read-only browser experience, live weather, Places and Globe interaction, copy feedback, and Slack and Messages unfurls. Automated coverage verified immutable old links, exact downloads and independent import compatibility, dense and malformed documents, unavailable weather, and responsive/accessibility states. The final production smoke repeated creation, retrieval, interactive Globe/time travel, exact download, crawler metadata, and preview-image delivery against the deployed service.

## Deferred to M11

- Final product name, custom domain, and Mac App Store destination.
- Final signed clean-install acquisition loop and release packaging in M11.

## Post-acceptance web polish — September 7, 2026

The landing page and embedded viewer received one bounded visual and copy pass after M10.6 acceptance. The viewer removes review/provider noise, keeps concise weather states, simplifies Globe controls while preserving keyboard guidance, vertically balances the Globe detail rail, and retains the canonical selected instant across Places and Globe. The landing page presents four benefit-led editorial chapters and now opens the public example in Places; actual shared Worlds still respect their saved view. No native source, snapshot format, storage contract, short-code route, or M11 release decision changed. Final verification passed 63 unit tests, 144 browser checks across Chrome, Firefox and WebKit, formatting, and the production build.
