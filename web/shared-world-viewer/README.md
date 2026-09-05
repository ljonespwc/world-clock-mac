# Meridian Shared World viewer

Local M10.6 candidate with the authorized live-weather follow-up, awaiting Lance’s acceptance. Started from `c3d33da12ad7de563aee61e90f33ea138e8ad7cd`. This directory is self-contained; no native source is required to install, test, build, or run it.

## Run and review

Use Node 22.12+ and npm. From this directory:

```sh
npm ci && npm run dev
```

Open <http://127.0.0.1:4176/?fixture=five>. The review banner identifies fictional data and a fixed September 4, 2026 clock. Other fixtures: `dense`, `long`, `24h`, `boundaries`, `weather`, `stale`, `no-weather`, `malformed`, `version`, `format`, `oversized`, `duplicate-id`, `duplicate-order`, `home`, `timezone`, `coordinates`.

An ordinary URL without a World shows “World unavailable.” There is no implicit demo in production, file picker or World switcher. Review query parameters work only in development or an explicit Vite `review` build.

To review a document locally without uploading it, generate a fragment link:

```sh
npm run link -- fixtures/five.meridianworld
```

Copy the printed URL into a browser. The decoder preserves input bytes, including whitespace, and Download World returns exactly those bytes. The app does not fetch the World from a server.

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

Then use a generated fragment URL; `?fixture=five` intentionally does not work in production. `dist/` is intended for a future static host at its own URL root. Nothing has been deployed.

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

`src/document.ts` validates native version 1: 256 KiB, 1–64 entries, bounded names, complete order, UUIDs, Home, finite coordinates, IANA zones and supported preferences. UUID equality is case-insensitive. Display order uses `order`; the source array and download bytes remain untouched. A saved `ambient` preference opens Places here and remains unchanged in the download.

Web validation is stricter about unknown keys, duplicate JSON keys, nesting, UTF-8 and unsafe control/bidi characters. Names use grapheme-cluster counts, matching Swift’s string-count intent. It uses browser IANA support rather than an exported Foundation allowlist; exact alias parity requires primary-owner review (see HANDOFF).

The prototype fragment is `#world=` plus unpadded base64url of the exact UTF-8 document. This is not an approved native web-share envelope and introduces no native schema field. No compression decoder or remotely loaded snapshot path exists.

`SelectedInstant` is the sole clock owner. View, selection, camera and gesture coordinates are transient presentation state. The snapshot is deeply frozen. There is no localStorage, sessionStorage, cookie, World persistence, analytics or account. The only server capability is the separately configurable weather endpoint described below. A minute-boundary timer advances live time; exploration freezes it and hidden pages stop updates. Back/forward-cache restoration resumes the same state.

Temporal supplies civil-day/DST resolution: gaps move forward preserving smaller components, repeated hours use the earlier occurrence. Browser Intl supplies zone rules and locale clock formatting. Solar calculations port native J2000/10-minute-search/bisection semantics and use a bounded daily cache. Sunrise/sunset approximate an unobstructed horizon. Time exploration is bounded to 1900–2100.

## Weather and acquisition

Weather is ephemeral presentation data, never part of native version 1 or the exact download. The browser endpoint client and server-side WeatherKit REST implementation are complete locally, with current/hourly selection, loading, stale, out-of-range and unavailable states. The default build keeps weather disabled. Captured first-pass fixtures remain review-only.

Run `npm run weather:canary` after private provisioning, then `npm run weather:live` and open <http://127.0.0.1:4180/?fixture=five> for actual WeatherKit data and the real clock. `weather:review` now aliases this real-provider runner; it refuses to start without signing configuration. The signed canary and all five real current/hourly responses are now verified; see `evidence/weatherkit-canary.json` and `evidence/apple-live-five-places.json`. For explicitly synthetic testing only, use `npm run weather:fixtures`. See [WEATHER.md](WEATHER.md) for the exact private environment-variable names, ignored local file, alternate states, server adapter interfaces, cache/abuse requirements, key rotation and rollback. Production controls remain unverified.

The production handler fails closed without transport-bound authorization and rate controls. A raw fragment alone cannot prove that a weather request belongs to an authorized World. No public endpoint is runnable merely by supplying credentials. The primary owner must approve the transport proof and production controls first.

`src/config.ts` centralizes acquisition. Set `VITE_MERIDIAN_MAC_URL` to an approved HTTPS destination at build time. Without it, Get Meridian for Mac opens an honest informational dialog, never a fictional App Store listing. The current candidate has no configured destination.

## Evidence

- [HANDOFF.md](HANDOFF.md): verification, limits, native-owner proposals and full file manifest.
- [TRANSPORT.md](TRANSPORT.md): measurements, recommendation and public-endpoint gates.
- [ASSETS.md](ASSETS.md): checksums, transformations and provenance.
- `evidence/`: responsive, Globe, dense, long-label, accessibility, weather and invalid-state captures; actual Safari/Firefox captures; browser results; install/unit/build logs; dependency/audit/bundle inventories; CPU/network proxy. Weather screenshots and browser results exercise the mock HTTP service, not live Apple data.

With the dev server on 4176, `npm run evidence` regenerates scripted captures. With a production preview on 4178, `npx tsx scripts/profile.ts` measures settled resources. `npm run inventory` refreshes installed-package and bundle inventories. Captures are review evidence, not accepted anchors.

No commit, push, deployment, native integration or milestone acceptance is implied by local results.
