# Landing page checkpoint — September 6, 2026

Local review URL: http://127.0.0.1:4180/

The page is now a benefit-led front door around the read-only product viewer. It
opens with one centered promise, a concise explanation, and the Mac acquisition
action. The interactive Places/Globe surface remains the primary product proof.
Below it, four quiet chapters explain the human benefits without repeating app
screenshots: understanding each person's local moment, moving everyone through
time together, keeping faraway places present through Living Clock, and arranging
family, friends, and teams into separate Worlds.

The first, second, and fourth chapters use Lance's selected transparent visual
directions: Local Moments A, Shared Time C, and Worlds A. Living Clock uses one
purpose-built four-phase cinematic sky panorama. Four semantic HTML/CSS readings
sit over that panorama and reuse Meridian's local weather glyphs; no text or UI
is baked into the image. Exact asset provenance is in [ASSETS.md](ASSETS.md) and
the visual decisions are in [design-qa.md](design-qa.md).

All section headings, the opening subtitle, and the compact closing line are
centered. Chapter prose uses explicit centered width constraints with left-aligned
text and normal browser wrapping; the previous balanced wrapping that produced
short, visually offset lines was removed. The top and bottom acquisition actions
and notes share the same styling and spacing. The layout never exceeds two columns
and reflows without horizontal overflow at 390, 820, and 1280 pixels.

## Homepage and custom Worlds

- `/` opens the explicit public example **Friends across the world**, with five
  fictional names, current time, and the Globe initially selected. The five
  locations are Vancouver, New York, London, Tokyo and Sydney, retaining the
  approved local WeatherKit coordinate set.
- `/?world=BASE64URL` loads a custom World. Its parameter value is the existing
  unpadded base64url native-v1 snapshot payload (the value after `#world=`).
- Existing `/#world=BASE64URL` links remain supported.
- Duplicate parameters, simultaneous query/fragment Worlds, malformed payloads,
  and oversized documents fail explicitly. They never fall back to the example.
- An explicit `?fixture=...` remains confined to development/review builds;
  production does not expose those fixtures. The homepage example is a separate
  source file and always uses the real clock.
- Both paths preserve exact download bytes. The surrounding marketing page is
  shared, while the viewer's World comes from the selected URL.

This is local URL handling, not the approved immutable Meridian share-link service
or a completed native share-link integration. A query payload reaches the host in
the URL; the existing fragment form remains client-side. No transport service,
deployment, account, World editing, or storage was added. The Mac destination
remains centrally configured and its unset state remains honest.

## Verification

- 51 unit tests passed.
- 102 browser checks passed across Chrome, Firefox and WebKit. They cover
  the public example/live clock/exact download, custom query snapshot/exact
  download, invalid and ambiguous query handling, responsive content/image
  loading, centered prose measures and natural wrapping, axe accessibility,
  globe focus animation, and the closing acquisition action.
- TypeScript/production build, formatting and `git diff --check` passed.
- Actual in-app review covered the live root homepage and final top/lower text
  alignment. The real WeatherKit review runner was rebuilt after automated
  testing and left running on port 4180.

Machine-readable browser results are in `evidence/browser-results.json`; the
current production inventory is `evidence/bundle.json`. The live in-app review
is recorded in [design-qa.md](design-qa.md). Full-suite screenshots remain
historical evidence rather than being enlarged to capture the surrounding
landing page.

All changes remain under `web/shared-world-viewer/`. No deployment, native
modification, M10.6 acceptance, or work on M11 occurred in this checkpoint.
