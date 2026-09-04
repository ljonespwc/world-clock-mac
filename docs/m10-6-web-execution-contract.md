# M10.6 web execution contract

**Status:** Active implementation boundary for the local Shared World web viewer.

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

The Shared World viewer is Meridian's read-only distribution and acquisition companion. It presents one immutable World snapshot through exactly two views: **Places** and **Globe**.

A recipient may:

- understand the World name, people, cities, local times, dates, relative days, offsets, daylight, and any honest time-stamped weather snapshot;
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

Astra may prototype a bounded versioned web-share envelope within its owned directory. Any field beyond the accepted `.meridianworld` semantics—such as a captured-at timestamp or optional weather snapshot—is provisional until the primary task approves it and mirrors it natively. Astra must not redefine the Swift document format.

## Local website deliverable

The local candidate must be a self-contained, reproducible web application with:

- a documented one-command install, development, test, and production build path;
- a responsive Places view faithful to Meridian's accepted hierarchy rather than a generic dashboard;
- an interactive graphic globe with accurate saved-place positions, selection, rotation, zoom, and day/night lighting for the same selected instant;
- synchronized time travel across both views, including stable live-versus-exploring state and Return to Now;
- correct IANA timezone, daylight-saving, date-boundary, relative-day, offset, and solar calculations in the browser;
- a prominent but centrally configurable **Get Meridian for Mac** destination that does not falsely claim a live App Store listing during local development;
- an exact `.meridianworld` download derived from the displayed validated snapshot;
- graceful optional-weather and no-weather states without WeatherKit credentials, live-weather claims, or invented data;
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
6. optional captured weather, stale captured weather, and no weather;
7. malformed JSON, unsupported format/version, oversize input, duplicate IDs/orders, invalid Home, invalid timezone, and invalid coordinates.

Fixtures and review modes must never masquerade as production data or enter the native Release product.

## Transport investigation

Local website implementation does not authorize deployment. Astra must separately compare the smallest credible version 1.0 transports:

- client-readable link payload;
- immutable hosted snapshot addressed by a short opaque identifier;
- any simpler evidence-backed alternative that preserves the product boundary.

Compare realistic and maximum payload size, ordinary browser URL handling, social link-preview behavior, privacy exposure, expiry/revocation expectations, abuse surface, operating cost, caching, rollback, and solo-developer maintainability. Do not create a cloud service, account, domain, database, deployment, or public URL. Clearly separate local evidence from checks that require a future public endpoint.

## Verification and evidence

Before handoff, Astra must provide:

- clean install, development, test, and production-build commands;
- focused unit tests for decoding, validation, timezone/date/offset/solar behavior, selected-instant synchronization, and downloads;
- browser-level tests for Places, Globe, selection, time travel, Return to Now, responsive navigation, keyboard use, and invalid input;
- current Safari, Chrome, Firefox, and Edge evidence when those browsers are actually available, with unavailable coverage stated honestly;
- screenshots at representative desktop, laptop, narrow, dense, long-label, no-weather, and accessibility states;
- dependency and licence inventory, bundle-size results, production-console cleanliness, and settled CPU/network observations;
- a transport recommendation with unresolved public-endpoint tests called out;
- a complete list of changed files and explicit confirmation that no file outside `web/shared-world-viewer/**` changed.

## Acceptance and handoff gate

Astra stops with a complete local candidate. It does not commit, push, deploy, publish, choose or purchase a domain, change the native application, mark M10.6 accepted, or begin M10.7 or M11.

The primary task reviews the local candidate and may send bounded corrections. Only Lance can accept the visual and product result and authorize integration, commit, push, hosting, or later milestones.
