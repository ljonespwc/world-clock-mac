# M10.6 transport investigation

Local measurements, September 4, 2026. No cloud service, account, domain, public endpoint, database, upload, share message, or deployment was created.

## Recommendation to the primary owner

Keep the implemented raw fragment as the local reference seam. For release, prefer a static client-readable fragment **only if a generic Meridian link preview and no revocation are acceptable**, and only after ordinary Slack/Messages/email copy-paste tests establish a supported link-size ceiling. Consider a bounded compressed variant after that decision; compression alone does not solve maximum payloads.

If a specific World must appear in the link preview, or all valid 64-place Worlds must be shareable through ordinary short links, a narrowly scoped immutable snapshot host is the stronger candidate. It needs explicit authorization and operating policy before implementation. This is a conditional recommendation, not a transport decision on behalf of the primary owner.

## Local payload evidence

`evidence/transport-sizes.json` records exact byte and URL counts. URL counts use the loopback origin; a future origin changes their constant overhead.

| Fixture | Document bytes | Raw fragment URL characters | gzip bytes | Estimated compressed URL characters |
|---|---:|---:|---:|---:|
| Five places, native-like pretty JSON | 1,889 | 2,548 | 551 | 762 |
| Five places, compact JSON | 1,266 | 1,717 | 500 | 694 |
| 64 people, representative repeated cities | 19,535 | 26,076 | 1,147 | 1,557 |
| 64 entries, maximum high-entropy Unicode labels | 70,568 | 94,120 | 44,249 | 59,026 |
| Same valid World padded to the exact 256 KiB cap | 262,144 | 349,555 | 44,646 | 59,555 |

The Unicode fixture uses a seeded PRNG to avoid misleadingly favorable compression of repeated characters. It is a valid stress fixture, not representative human prose. Whitespace padding proves the parser’s byte cap, not a likely native export size. A combining-character-heavy valid document could approach the cap differently; the cap remains authoritative.

Chrome 152 preserved and rendered all five URLs locally. The production browser suite additionally loaded the exact 256 KiB fragment and all 64 entries in Chrome, Firefox test engine 153 and WebKit test engine 26.5. Tests verify bytes again on download. These are browser-navigation measurements; they do **not** establish chat-client, link-scanner, proxy, address-bar paste, or public-unfurl compatibility. Actual Safari/Firefox GUI review covered the ordinary five-place fixture, not maximum URL paste.

Compressed sizes are Node gzip measurements only. No gzip payload is accepted by the viewer, and no decompression path is shipped. Any later decoder must enforce the 256 KiB **expanded** cap while streaming, bound encoded input and nesting, reject trailing/multiple gzip members, and test compression bombs and native byte equality. Do not silently fall back to a different document.

## Transport comparison

| Dimension | Client-readable fragment | Immutable hosted snapshot / opaque ID | Static page per snapshot |
|---|---|---|---|
| Link size | Grows with exact document; bounds above | Small, independent of World size | Small path, full snapshot in published artifact |
| Preview | Generic static metadata | World-specific metadata can be emitted | World-specific static metadata |
| Privacy | World stays off the viewer-origin HTTP request, but remains visible to anyone holding the link, messaging platform, clipboard/history, extensions and same-origin script | World is disclosed to the host and to anyone holding the bearer URL | Same disclosure as hosted storage, plus publishing/archive exposure |
| Revocation | Cannot revoke copies; no honest expiry promise | Host can deny future reads; downloaded copies and cached previews remain | Remove artifact, but caches and copies remain |
| Abuse | No write endpoint; oversized browser inputs still need bounds | Upload/storage abuse, malicious names, scanning and enumeration require controls | Publishing endpoint still needs authorization and abuse controls |
| Snapshot transport cost | Static hosting/bandwidth only; no per-share storage | Storage, egress, upload/read validation, rate limiting, retention and incident work; not priced without a provider | Storage plus artifact creation/deletion workflow; per-share publishing is effectively a small backend |
| Caching | Shared app/assets cache across Worlds; payload stays in URL | Immutable payload can cache, but retention/revocation policy must account for cache lifetime | Static CDN cache and removal/invalidation management |
| Rollback | Roll back viewer assets; preserve v1 decoder compatibility | Roll back viewer and service independently; keep stored-envelope decoding compatible | Roll back template without corrupting existing snapshot artifacts |
| Solo maintenance | Smallest if generic preview and size limits are accepted | More work, but predictable universal links and previews | No meaningful simplification over a narrow snapshot store |

Fragments are processed client-side and are not sent in HTTP requests. This improves origin-side privacy, not confidentiality or encryption. [MDN URI fragment](https://developer.mozilla.org/en-US/docs/Web/URI/Reference/Fragment).

Slack’s ordinary expanding robot fetches page content to extract metadata. Because the fragment is absent from that request, the static server cannot know which World to preview. That is an architectural inference from those two behaviors, not a tested Slack result. No Slack SDK or API integration is proposed. [Slack robots](https://api.slack.com/robots).

The candidate applies `no-referrer` to outbound navigation and has no third-party runtime resource. This does not hide the full link from the application in which the sender posts it.

A separate attachment plus generic viewer would preserve simple file delivery but would restore the cumbersome flow M10.6 is intended to replace. It is not recommended as the release acquisition loop. A data URL is also a poor release candidate: it lacks an ordinary HTTPS origin and still has the payload-length problem.

## Required public-endpoint checks after authorization

1. Verify ordinary paste, delivery, click and unfurl in Slack, Messages and email, with native pretty JSON, compact JSON, dense Unicode, maximum supported links and scan/redirect behavior. Measure the actual accepted ceiling; do not infer it from Playwright.
2. Test current Safari, Chrome, Firefox and Edge address-bar paste and navigation through those delivery clients. Edge was not installed locally.
3. Approve the privacy preview, recipient expectations, generic versus World-specific metadata, and whether revocation/expiry is promised.
4. If hosting is selected, specify narrow create/read/delete behavior, opaque non-enumerable IDs, payload validation, rate/size limits, retention, logging minimization, cache expiry, abuse response, deletion limitations and rollback. Choose a provider and price only then.
5. Match native export → web display → exact download → native import with real native bytes and a signed review app; verify independent collision-safe import.
6. Configure and exercise the real Mac App Store destination once available. Test missing/removed/expired snapshot responses if a host exists.

Nothing in the local evidence proves public preview behavior, native share integration, production retention, or operating cost.


## Live-weather follow-up: authorization and privacy

The approved weather service is separate from snapshot delivery. All transport options now incur provider calls/cache/abuse operations when weather is enabled; the earlier cost comparison describes **snapshot transport only**. No weather fields are added to the document or link.

Client-side validation and a request of up to 64 coordinates establish shape and bounds, not provenance. Anyone can construct such a request. An Origin allowlist or CORS is insufficient to stop direct clients. The implemented production handler therefore fails closed unless the deployment supplies transport-bound `authorize` and weighted `allow` hooks. The local mock authorizes only fixture coordinates and is not a public-service design.

| Consequence | Client-readable snapshot | Hosted immutable snapshot |
| --- | --- | --- |
| Coordinate authorization | Requires a separately approved verifiable, short-lived capability bound to the exact permitted coordinates; a plain unsigned fragment cannot provide it. An unrestricted token issuer would merely move the open-proxy problem. | A service can validate an existing opaque snapshot reference, derive permitted coordinates from the stored document, and enforce retention/authorization before weather access. A bearer ID remains shareable and needs limits. |
| Cache reuse | Weather cache can still key by exact coordinates across authorized requests, without names or labels. | The same coordinate cache works across snapshots; do not key it by World name or recipient. |
| Coordinate privacy | Weather enablement intentionally sends shared coordinates to Meridian and Apple, even though the fragment itself stays off the initial page request. | The snapshot host already has the World; the weather operation still needs only coordinates, not names/labels. |
| Revocation | A capability can expire, but existing fragment copies remain and a permissive renewal issuer would defeat revocation. | Expired/deleted snapshots can deny future weather authorization; downloaded Worlds and already received weather cannot be recalled. |
| Link preview | Still generic; the weather endpoint cannot reveal the fragment to a preview robot. Do not fetch weather for unfurls. | Snapshot metadata can generate a preview without weather calls; keep provider work out of crawler fetches. |

No capability format, signing infrastructure, issuer or hosted World store has been added. These are concrete requirements for the primary transport decision, not implemented promises. A hosted snapshot may simplify provenance, but live weather does not by itself authorize that host. See [WEATHER.md](WEATHER.md) for the current request boundary, privacy disclosure, quota/deadline/cache requirements and exact deployment gates.
