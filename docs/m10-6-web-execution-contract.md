# M10.6 web execution contract

**Status:** Integrated and deployed to the temporary production origin on September 6, 2026. The native Create Link / Preview / Copy / Share flow and the minimal Vercel/Supabase transport are implemented and under Lance's hands-on review. M10.6 acceptance and M11 remain separately gated.

**M11 recipient-flow revision:** M10.6 was subsequently accepted. The public snapshot download described in this historical execution contract is superseded by direct shared-link import: the web page opens the installed app with its opaque code, and Meridian also accepts the complete HTTPS link. Current product behavior is authoritative in `docs/product-brief.md`, `CHECKLIST.md`, and `docs/m11-onboarding-review.md`.

**Accepted native baseline:** `7ba3b1dbd30ece0289dc0b851cd466aae50ce4df` — Complete M10.5 visual identity refinement.

## Why this document exists

M10.6 crosses Meridian's native Mac application and a new browser presentation. This contract gives the web implementation room to move quickly without creating competing owners for the product, snapshot format, native application, or milestone gate.

This is an execution and ownership contract, not a second product brief. If it conflicts with `docs/product-brief.md` or `CHECKLIST.md`, those sources remain authoritative and the conflict must be raised before implementation continues.

## Authority order

1. `docs/product-brief.md` — product scope and user promise.
2. `CHECKLIST.md` — milestone scope, acceptance gate, and current status.
3. This document — M10.6 division of labour, file boundaries, and handoff requirements.
4. `docs/visual-system.md` and the accepted native anchors under `docs/design/` — visual and interaction character.
5. `WorldClock/WorldDocument.swift`, `WorldClock/WorldModels.swift`, and their tests — current portable-World validation and semantic reference.
6. `docs/decision-log.md` and `docs/development-runbook.md` — durable decisions and operating procedure.

Do not treat the older `site/landing/` marketing page or the original studies under `docs/visuals/` as a current interface specification.

## Product boundary

The Shared World viewer is Meridian's read-only distribution and acquisition companion. It presents one immutable World snapshot through exactly two views: **Places** and **Globe**. The World definition remains frozen, while current time, daylight, globe lighting, and place-level weather may continue to update.

A recipient may:

- understand the World name, people, cities, local times, dates, relative days, offsets, daylight, and clearly sourced current or forecast weather;
- select a place;
- move one synchronized selected instant through time and return to Now;
- rotate and zoom the globe and select its saved markers;
- download the exact matching `.meridianworld` snapshot;
- follow a prominent route to get Meridian for Mac.

A recipient may not find, add, rename, reorder, remove, save, or switch Worlds; change settings; open Living Clock; create an account; collaborate; synchronize state; or establish an ongoing relationship with the sender.

## Division of labour

### GPT-6 Astra web task

Astra owns the complete local web candidate inside:

- `web/shared-world-viewer/**`

That ownership includes its local package manifest and lockfile, source, styles, static assets, fixtures, tests, browser automation, nested `.gitignore`, build instructions, and a concise implementation/review record inside the same directory.

Astra may read the entire repository and may copy an accepted font or visual asset into its owned directory when required. Every copied or transformed asset must retain its licence or provenance, record its source and checksum, and be optimized for web delivery. The web implementation must not depend on an uncommitted file outside its directory.

Astra must not edit:

- `WorldClock/**`, `WorldClockTests/**`, or `WorldClock.xcodeproj/**`;
- `CHECKLIST.md`, `README.md`, `docs/product-brief.md`, `docs/decision-log.md`, `docs/development-runbook.md`, `docs/m10-5-design-refinement.md`, or this contract;
- `site/landing/**`, documentation-site files, or publishing scripts;
- Hooli signing, provisioning, WeatherKit, application preferences, or persisted native state.

When Astra identifies a required native or authority change, it records a concrete proposal in its handoff instead of making the change.

### Primary Meridian task

The primary task owns:

- all Swift, SwiftUI, Metal, Xcode, native tests, native sharing, privacy-preview, link-creation, and import/download integration;
- the canonical `.meridianworld` format and any approved web-share envelope contract;
- milestone authority documents, product decisions, final scope arbitration, and acceptance;
- reviewing Astra's dependencies, code, visual output, accessibility, performance, and transport evidence;
- integrating the accepted web work, completing the Mac-to-browser acquisition loop, committing, pushing, hosting, and release decisions.

No native implementation begins merely because the local web candidate exists.

## Shared data seam

The existing `.meridianworld` version 1 document is the semantic foundation. Its current native limits include a 256 KiB file limit, 1–64 entries, bounded strings, unique UUIDs, complete ordering, one valid Home reference, IANA timezone identifiers, finite coordinates, and supported view preferences.

The web task must:

- implement a strict browser-side decoder and validator that mirrors the accepted native constraints relevant to the viewer;
- reject malformed, unsupported, oversized, duplicated, incomplete, or unsafe input before rendering it;
- derive the viewer and downloadable document from one validated in-memory snapshot;
- preserve ordered entries and the Home reference exactly;
- never silently repair data in a way that makes the displayed World disagree with the downloaded document;
- keep one selected instant as the only mutable product state in the viewer.

Astra may prototype a bounded versioned web-share envelope within its owned directory. Any field beyond the accepted `.meridianworld` semantics is provisional until the primary task approves it and mirrors the required contract natively. Captured-weather fields from the first local pass are transitional fixtures, not part of the production share envelope. Astra must not redefine the Swift document format.

Weather is not part of the World definition or the downloadable `.meridianworld` document. The approved production direction is live Apple Weather data obtained through WeatherKit REST behind a narrowly scoped Meridian service. Weather responses remain ephemeral presentation data keyed only by the validated places already present in the shared World.

## Live web weather boundary

M10.6 may add one small server-side weather capability. This is a deliberate exception to the no-general-backend rule, not permission to create a broader application service.

The production implementation must:

- use Apple WeatherKit REST so the web viewer and native Mac app share one provider and condition vocabulary;
- keep the WeatherKit private key, signing key, developer identifiers, and generated tokens entirely outside browser code, public repositories, fixtures, logs, and shared payloads;
- expose only a bounded weather operation for places in one validated shared World, never an unrestricted WeatherKit proxy;
- accept no World name, personal label, account identity, device location, or other data that WeatherKit does not require;
- enforce the native maximum of 64 entries, deduplicate identical coordinates, validate finite coordinate ranges, bound request and response sizes, and add rate or abuse controls before public deployment;
- request only the current and hourly fields Meridian actually presents, normalize them into a small versioned response, and preserve provider timestamps and expiration metadata;
- cache conservatively—provisionally 20–30 minutes—by the minimum provider-relevant inputs so ordinary reloads do not repeat upstream calls;
- make current, forecast, stale, out-of-range, loading, and unavailable states honest. Time, daylight, downloads, and Globe interaction must remain complete when weather fails;
- display the required Apple Weather trademark and legal data-sources link once in a restrained but clearly visible viewer-level location rather than repeating attribution in every row;
- disclose before link creation that opening the shared page may send the already-shared place coordinates to Apple Weather through Meridian's weather service;
- document provider quota, cost, caching, privacy, observability, failure, abuse, key rotation, and rollback behavior before deployment.

The browser may select the appropriate current or hourly entry for its one selected instant from a recent normalized response. It must not invent historical weather, extend a forecast beyond its provider window, silently retain weather as World data, or imply that unavailable or expired data is live.

The service may be implemented as a small serverless or edge function if deployment evidence supports that choice. It must remain stateless apart from bounded response caching: no account system, editable World store, recipient profile, analytics pipeline, general API, or continuing sender-recipient relationship.

### Sequencing for the already-running Astra task

Do not interrupt or retroactively expand the first isolated Astra build. That task should finish its current local candidate with captured-weather fixtures, no-weather behavior, and a clean provider seam. After the primary task reviews the handoff, a bounded follow-up may replace the fixture provider with the approved WeatherKit REST service and live browser client while preserving the accepted local UI and validation work.

## Local website deliverable

The local candidate must be a self-contained, reproducible web application with:

- a documented one-command install, development, test, and production build path;
- a responsive Places view faithful to Meridian's accepted hierarchy rather than a generic dashboard;
- an interactive graphic globe with accurate saved-place positions, selection, rotation, zoom, and day/night lighting for the same selected instant;
- synchronized time travel across both views, including stable live-versus-exploring state and Return to Now;
- correct IANA timezone, daylight-saving, date-boundary, relative-day, offset, and solar calculations in the browser;
- a prominent but centrally configurable **Get Meridian for Mac** destination that does not falsely claim a live App Store listing during local development;
- an exact `.meridianworld` download derived from the displayed validated snapshot;
- a focused weather-provider seam with deterministic fixture coverage, plus graceful loading, stale, out-of-range, and unavailable states without browser credentials or invented data;
- keyboard operation, visible focus, useful accessible names and state, reduced-motion handling, contrast, and responsive reflow;
- honest invalid, unsupported, oversized, loading, and unavailable states;
- no writable World store, cookies, accounts, analytics, ads, trackers, or service-specific sharing SDK.

The visual result should feel like the same product as the accepted native anchors: one deep `#050709` field, Rajdhani clock numerals with tight period treatment, system-sans hierarchy, restrained semantic cyan/green/forecast/solar/lunar colour, row dividers only where they carry structure, quiet controls, and a cinematic rather than dashboard-like Globe. Adapt for the browser; do not trace SwiftUI geometry blindly or attempt to run the Metal renderer on the web.

## Required fixture set

Keep deterministic, review-only fixtures inside the web directory for at least:

1. a representative five-place World with person labels;
2. a dense 64-entry maximum World;
3. long but valid World, city, and personal labels;
4. both 12- and 24-hour preferences and relative-to-Home versus UTC offsets;
5. DST transitions, International Date Line boundaries, polar daylight, and ordinary day/night states;
6. current, forecast, stale, out-of-range, unavailable, and no-weather provider responses;
7. malformed JSON, unsupported format/version, oversize input, duplicate IDs/orders, invalid Home, invalid timezone, and invalid coordinates.

Fixtures and review modes must never masquerade as production data or enter the native Release product.

## Approved transport and later integration sequence

The release direction is one short ordinary HTTPS link containing a high-entropy, non-enumerable snapshot identifier. The complete World is not embedded in the public URL. A narrowly scoped Meridian service stores the one validated immutable snapshot addressed by that identifier. This decision supersedes the earlier preference for a client-readable fragment, whose realistic and maximum lengths, generic unfurl, and inability to authorize live weather cleanly make it the wrong release transport.

The service is not a general Meridian backend. Its bounded responsibilities are to:

- accept one versioned World snapshot from the native app after the app presents the exact privacy preview;
- validate the same file-size, entry-count, identifier, string, timezone, coordinate, ordering, Home, and preference constraints used by native and web decoders before storing anything;
- create and resolve an opaque bearer identifier without accounts, profiles, editing, synchronization, presence, analytics, or enumeration;
- return the exact frozen snapshot used by the viewer and `.meridianworld` download;
- expose safe World-specific link-preview metadata without invoking WeatherKit for crawlers;
- authorize live-weather access by resolving the snapshot server-side and deriving its permitted coordinates, never by trusting arbitrary browser-supplied coordinates.

An existing link never follows later edits on the sender's Mac. Sharing a revised World creates a new immutable snapshot and a new link. Anyone holding a valid link can view its shared contents, so the native privacy preview must remain explicit and the public implementation must define retention, expiry, revocation, deletion limitations, abuse controls, minimal logs, cost ceilings, cache behavior, failure states, and rollback before deployment.

Lance authorized the temporary Vercel origin and minimal Supabase project on September 6, 2026. That authorization covers only this immutable-snapshot and snapshot-authorized-weather service; domain purchase, product naming, M10.6 acceptance, App Store release, and M11 remain separate gates.

## Verification and evidence

Before handoff, Astra must provide:

- clean install, development, test, and production-build commands;
- focused unit tests for decoding, validation, timezone/date/offset/solar behavior, selected-instant synchronization, and downloads;
- browser-level tests for Places, Globe, selection, time travel, Return to Now, responsive navigation, keyboard use, and invalid input;
- current Safari, Chrome, Firefox, and Edge evidence when those browsers are actually available, with unavailable coverage stated honestly;
- screenshots at representative desktop, laptop, narrow, dense, long-label, no-weather, and accessibility states;
- dependency and licence inventory, bundle-size results, production-console cleanliness, and settled CPU/network observations;
- deterministic weather-provider tests and evidence that provider failure cannot compromise the clock, Globe, download, or selected-instant behavior;
- a transport recommendation with unresolved public-endpoint tests called out;
- a complete list of changed files and explicit confirmation that no file outside `web/shared-world-viewer/**` changed.

## Acceptance and handoff gate

Astra's isolated first pass stopped with a complete local candidate. The primary task subsequently reviewed and integrated it, created the authorized minimal providers, deployed the temporary production origin, and wired the native application. No domain was purchased, M10.6 was not accepted, and M11 did not begin.

The primary task reviews the local candidate and may send bounded corrections. Only Lance can accept the visual and product result and authorize integration, commit, push, hosting, or later milestones.
