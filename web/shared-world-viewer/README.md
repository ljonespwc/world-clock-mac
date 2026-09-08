# Mondo Shared World viewer

M10.6 Shared World viewer and minimal production transport, accepted September 6, 2026. The browser project is self-contained; native Mondo and the viewer use the same bounded version 1 snapshot bytes. The active M11 identity revision keeps the public file download removed and hands the shared code directly to Mondo.

## Share-link transport review

The accepted public origin is <https://mondoclock.com>. It is attached to the existing Vercel project with verified GoDaddy DNS and TLS, and the reviewed Mondo identity revision was deployed there on September 7, 2026. The temporary Vercel alias remains operational as infrastructure but is no longer emitted to customers. Production uses a minimal private Supabase store and distributed rate buckets; local review remains available with `npm run transport:review`. See [TRANSPORT-HANDOFF.md](TRANSPORT-HANDOFF.md) for verification and native integration, and [TRANSPORT.md](TRANSPORT.md) for protocol, retention, deletion, controls and rollback.

## Run and review

Use Node 22.12+ and npm. From this directory:

```sh
npm ci && npm run dev
```

Open <http://127.0.0.1:4176/?fixture=five>. The review banner identifies fictional data and a fixed September 4, 2026 clock. Other fixtures: `dense`, `long`, `24h`, `boundaries`, `weather`, `stale`, `no-weather`, `malformed`, `version`, `format`, `oversized`, `duplicate-id`, `duplicate-order`, `home`, `timezone`, `coordinates`.

The root URL shows the existing example landing World. A missing or invalid `/s/<code>` link shows an honest error; it never substitutes the example. There is no file picker or World switcher. Review query parameters work only in development or an explicit Vite `review` build.

For internal fixture review without uploading, generate a fragment link:

```sh
npm run link -- fixtures/five.meridianworld
```

Copy the printed URL into a browser. This is a test-only seam; it is not part of the recipient journey. Short-code links fetch the exact World from the snapshot service. Production shared pages remain read-only with no file download or competing app-open CTA; a recipient can paste the same HTTPS link into Mondo.

## Verify and build

```sh
npm test
npm run build
PLAYWRIGHT_BROWSERS_PATH=.browser-cache/playwright npx playwright install firefox webkit
npm run test:browser
```

The browser suite uses locally installed Chrome plus downloaded Firefox and WebKit test engines. Install Google Chrome if unavailable. Edge is included automatically only when its Mac application is installed. The suite starts its own production preview on loopback port 4177.

After browser installation, `npm run verify` runs unit tests, TypeScript checking, production build, and browser tests. `npm run format:check` checks source formatting.

To run production, stop the dev server first:

```sh
npm run build && npm run preview
```

Then use a generated fragment URL locally; `?fixture=five` intentionally does not work in production. Vercel serves `dist/` and the same-origin snapshot/weather functions. A recipient can paste a production `/s/<code>` HTTPS link into the installed app; the read-only browser widget does not add another native-app CTA.

## Review controls

- Places and Globe retain the selected place and instant.
- Select an identity, globe dot/label, or saved-place button below Earth.
- Drag a daylight lane to choose that place’s local wall time. Focus its slider and use Left/Right for 15-minute changes, Shift+Left/Right for one hour.
- The shared ruler and hour/day buttons move every place together. The ruler expands beyond three days when needed. Return to Now restores the one live clock.
- Drag Earth to rotate. Focus Earth for arrow keys and plus/minus. Wheel zoom operates only while Earth has focus, preserving ordinary page scrolling. Explicit zoom buttons work on touch devices.
- Tab reaches controls and scrollable Globe details. No browser or VoiceOver shortcut is intercepted.
- Wide screens keep the hero and ruler available while the ledger scrolls. Narrow screens use document reflow.

The hero, Rajdhani numerals, 2px period gap, palette, row dividers and quiet controls follow the accepted native references. The orthographic WebGL sphere adapts native perspective rendering; it is not a Metal port. Its almanac and lighting share one Earth-fixed solar vector, with static NASA day/night imagery. Overlapping markers favor the selected place; all identities remain selectable in the saved-place strip.

## Data and authority

`src/document.ts` validates native version 1: 256 KiB, 1–64 entries, bounded names, complete order, UUIDs, Home, finite coordinates, IANA zones and supported preferences. UUID equality is case-insensitive. Display order uses `order`; the immutable source snapshot remains untouched. A saved `ambient` preference opens Places here and remains unchanged in the snapshot.

Web validation is stricter about unknown keys, duplicate JSON keys, nesting, UTF-8 and unsafe control/bidi characters. Names use grapheme-cluster counts, matching Swift’s string-count intent. It uses browser IANA support rather than an exported Foundation allowlist; exact alias parity requires primary-owner review (see HANDOFF).

The prototype fragment is `#world=` plus unpadded base64url of the exact UTF-8 document. This is not an approved native web-share envelope and introduces no native schema field. No compression decoder is included. The approved `/s/<code>` path retrieves exact server-stored bytes through the new transport.

`SelectedInstant` is the sole clock owner. View, selection, camera and gesture coordinates are transient presentation state. The snapshot is deeply frozen. There is no localStorage, sessionStorage, cookie, World persistence, analytics or account. The bounded snapshot service and its optional WeatherKit operation are described in TRANSPORT.md. A minute-boundary timer advances live time; exploration freezes it and hidden pages stop updates. Back/forward-cache restoration resumes the same state.

Temporal supplies civil-day/DST resolution: gaps move forward preserving smaller components, repeated hours use the earlier occurrence. Browser Intl supplies zone rules and locale clock formatting. Solar calculations port native J2000/10-minute-search/bisection semantics and use a bounded daily cache. Sunrise/sunset approximate an unobstructed horizon. Time exploration is bounded to 1900–2100.

## Weather and acquisition

Weather is ephemeral presentation data, never part of the native version 1 snapshot. The browser endpoint client and server-side WeatherKit REST implementation are complete locally, with current/hourly selection, loading, stale, out-of-range and unavailable states. The default build keeps weather disabled. Captured first-pass fixtures remain review-only.

Run `npm run weather:canary` after private provisioning, then `npm run weather:live` and open <http://127.0.0.1:4180/?fixture=five> for actual WeatherKit data and the real clock. `weather:review` now aliases this real-provider runner; it refuses to start without signing configuration. The signed canary and all five real current/hourly responses are now verified; see `evidence/weatherkit-canary.json` and `evidence/apple-live-five-places.json`. For explicitly synthetic testing only, use `npm run weather:fixtures`. See [WEATHER.md](WEATHER.md) for the exact private environment-variable names, ignored local file, alternate states, server adapter interfaces, cache/abuse requirements, key rotation and rollback. Production controls remain unverified.

The production handler fails closed without transport-bound authorization and rate controls. A raw fragment alone cannot prove that a weather request belongs to an authorized World. No public endpoint is runnable merely by supplying credentials. The short-code handler now supplies stored-snapshot authorization; public enablement still needs approved production storage and controls.

`src/config.ts` centralizes acquisition and configurable `VITE_PRODUCT_NAME` branding; the build also updates static landing copy. Set `VITE_MAC_URL` to an approved HTTPS destination at build time. Without it, **Get Mondo for Mac** opens an honest informational dialog, never a fictional App Store listing. The current candidate has no configured destination.

## Evidence

- [HANDOFF.md](HANDOFF.md): verification, limits, native-owner proposals and full file manifest.
- [TRANSPORT.md](TRANSPORT.md): measurements, recommendation and public-endpoint gates.
- [ASSETS.md](ASSETS.md): checksums, transformations and provenance.
- `evidence/`: responsive, Globe, dense, long-label, accessibility, weather and invalid-state captures; actual Safari/Firefox captures; browser results; install/unit/build logs; dependency/audit/bundle inventories; CPU/network proxy. Weather screenshots and browser results exercise the mock HTTP service, not live Apple data.

With the dev server on 4176, `npm run evidence` regenerates scripted captures. With a production preview on 4178, `npx tsx scripts/profile.ts` measures settled resources. `npm run inventory` refreshes installed-package and bundle inventories. Captures are review evidence, not accepted anchors.

M10.6 is accepted. The M11 direct-link recipient revision passes automated and native review, and the Mondo identity revision is live at the final domain. Identity acceptance and one final installed-app production-link recipient pass remain open.
