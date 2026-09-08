# M11 Release Code Audit

Date: September 7, 2026

## Scope

This is the focused source and packaging audit required before Mondo's signed archive work. It covers the current native app and Shared World viewer without reopening accepted product design. Apple Weather attribution remains confined to the existing Settings/About surface.

Reviewed boundaries:

- one canonical `ApplicationState`, selected instant, active World, and `homeEntryID`;
- local persistence, first launch, place and World mutation, import, and immutable link sharing;
- WeatherKit and place-search networking;
- App Sandbox, hardened runtime, URL handoff, release metadata, and bundled resources;
- Shared World validation, server-only WeatherKit signing, secret exclusion, and production web build;
- release-only leftovers, public document registration, unsafe casts, forced failures, and stale recipient copy.

## Material findings and corrections

### 1. App Sandbox entitlement was missing

The Xcode target already enabled hardened runtime and used a dedicated entitlement file, but that file contained only WeatherKit. The release entitlement set now explicitly enables:

- `com.apple.security.app-sandbox`;
- `com.apple.security.network.client` for WeatherKit, MapKit search, and the Mondo Shared World service;
- `com.apple.developer.weatherkit`.

No inbound-network, user-selected-file, Downloads, Apple Events, contacts, calendar, camera, microphone, or device-location entitlement was added. A regression test parses the checked-in property list and locks that narrow boundary.

A signed sandbox build correctly stops at the expected private distribution input: Xcode requires a provisioning profile. Team, certificate, and profile configuration remain outside the repository and must be completed in the intended Apple developer account before sandbox runtime and archive validation can close.

### 2. Local mutation and sharing limits could diverge

The private snapshot codec correctly rejects more than 64 entries and over-limit names, cities, labels, timezones, identifiers, or malformed World structure. Local Add Place and Rename Place previously relied on the broader persistence model, so an over-limit local mutation could succeed and fail only when the person later selected Share.

First-run Home confirmation, New World creation, Add Place, and Rename Place now validate the affected World against the same private snapshot contract before persistence. The UI keeps an over-limit rename or optional label open instead of dismissing as though it succeeded. Regression coverage proves rejection of a 101-character label, a 101-character first Home city, and a 65th place while preserving a valid 64-place World.

### 3. One recipient disclosure still described the removed file flow

Share World still said a link recipient could “download an independent copy.” The public download and document association were already removed. The disclosure now accurately says the recipient can open an independent copy in Mondo.

## Confirmed boundaries

- Edit Places changes the canonical `homeEntryID`, persists it per World, focuses the new Home, and retains exactly one valid Home when a place is removed or restored.
- Expanded Places, compact Places, Globe details and markers, Living Clock selection, relative offsets, and weather presentation all derive from the active World's canonical Home rather than a second reference setting.
- Current native source contains no public document registration or file picker. The release Info property list contains the `mondoclock` URL scheme and no `CFBundleDocumentTypes`.
- The release binary contains no review-fixture launcher strings. Debug fixtures remain compile-time debug-only.
- The web production dependency audit reports zero known vulnerabilities. The browser bundle contains no WeatherKit private key material; provider signing remains server-only.
- Native code contains no analytics, account system, advertising SDK, location permission, or broad filesystem entitlement.

## Verification

- Baseline native suite before corrections: 186 passed.
- Focused audit suite after corrections: 41 passed.
- Complete native suite after the functional corrections: 189 passed.
- Accepted Living Clock overflow follow-up in the same checkpoint: 25 focused tests and 190 complete tests passed after adding stable six-position paging and accessible previous/next chevrons for larger Worlds.
- Xcode static analysis, Release configuration, warnings as errors: passed; the sole diagnostic was the expected App Intents metadata-extraction skip because the app does not link App Intents.
- Clean unsigned universal Release: passed; `x86_64 arm64`.
- Release bundle: `Mondo`, bundle identifier `com.lancejones.WorldClock`, `mondoclock` URL scheme, no public document types, no review-fixture strings.
- Web formatting, 63 tests, production TypeScript/Vite build, 147 browser checks across Chrome, Firefox, and WebKit, and production dependency audit: passed; zero vulnerabilities. The browser matrix includes a Shared World saved in Globe mode and proves that the recipient still opens in Places.
- `git diff --check`: passed in both checkouts.

Evidence logs are review-only under Hooli's ignored `.build/review/m11-release-audit/` directory.

## Remaining release gates

This audit does not complete M11. Still open:

- configure the private Apple team/profile and prove the signed sandboxed app's WeatherKit, place search, Shared World link, and local persistence behavior;
- add and review the minimal privacy, support, and legal release surfaces and App Store privacy answers;
- repeat the installed-app recipient path from a fresh final-domain production link;
- inspect the 30 Living Clock scenes on final target displays;
- prepare App Store metadata/screenshots and live acquisition destinations;
- clean-install and upgrade testing, archive validation, external beta, and submission readiness.

The audit itself stopped before commit, push, or deployment. Lance subsequently accepted the bounded audit corrections and Living Clock overflow follow-up for a source-control checkpoint. No Apple-account change, archive upload, submission, or completion of M11 followed from that checkpoint.
