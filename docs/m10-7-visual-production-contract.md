# M10.7 Living Clock visual-production contract

**Status:** M10.7 is accepted and complete at the static V1 boundary. **C — Deep Vapour** supplies all 30 accepted 1672×941 scenes, including the protected clear-day, rainy-twilight, and cloudy-night anchors. M11 will reconsider resolution only from final-target visual evidence; Gate C video motion is deferred beyond V1. M10.6 remains paused.

**Accepted native baseline:** M10.5 commit `7ba3b1dbd30ece0289dc0b851cd466aae50ce4df` and the accepted Living Clock foreground recorded in `docs/m10-5-design-refinement.md`.

## Purpose

This contract began as a narrow visual head start on M10.7 without mixing experimental imagery into the native product, M10.6, or the repository. It now records the accepted 30-scene source catalogue, its native integration boundary, and the final static V1 decision.

The projectless visual task remains research and source-asset production rather than native milestone authority. `docs/product-brief.md`, `CHECKLIST.md`, and `docs/m10-7-review.md` are authoritative for the current native state.

## Historical quarantine boundary

The GPT-6 Astra visual task ran as a **projectless local task** with its own output directory. It could read the Meridian repository at `/Users/lancejones/projects/world-clock-mac`, but the repository and Hooli remained read-only to that task. The primary Meridian task later copied only the accepted, manifest-verified catalogue into production resources after Lance separately authorized native integration.

The task must not:

- edit, create, move, or delete anything in the Meridian repository;
- place experimental imagery in `WorldClock/Resources`, `.build`, `docs/design`, or the M10.6 web worktree;
- modify Swift, tests, Xcode, native fixtures, authority documents, or accepted screenshots;
- change the accepted Living Clock foreground, information hierarchy, controls, time travel, accessibility, Sun, or Moon assets;
- generate more than one review group of nine without the primary task approving the preceding group's quality and family coherence;
- generate video, animation loops, or motion tests before the still-image gate closes;
- commit, push, deploy, publish, select a domain, mark M10.7 accepted, or begin M11.

All prompts, generations, comparisons, manifests, and notes remain inside the task's projectless workspace. The final handoff must report its absolute path.

## Fixed product direction

Living Clock is Meridian's atmospheric surface. The operational Places, compact, and Globe screens keep their accepted stable backgrounds.

The scene family must feel:

- cinematic, polished, semi-photorealistic, contemporary, and quietly expensive;
- beautiful enough to live on a large display without becoming decorative noise;
- atmospheric rather than a literal weather icon enlarged to fill a window;
- continuous with Meridian's deep ink palette, Rajdhani clocks, restrained semantic colour, cinematic Moon, and luminous Sun;
- composed to support native text, weather, smaller-place readings, navigation, and time travel rather than competing with them.

Background plates contain no words, interface chrome, logos, city labels, clocks, dates, weather symbols, or generated typography. They are full-bleed and opaque. Alpha is reserved for separately justified overlay layers. Do not bake in a second Sun or Moon that would conflict with Meridian's accepted celestial overlays.

## Gate A — three-family still proof

Create **three genuinely distinct but plausible visual families**. Each family must be demonstrated through the same three representative Living Clock states:

1. **Clear day** — open, luminous, calm, and legible without generic stock-sky cheerfulness.
2. **Rainy twilight** — cinematic wet atmosphere with controlled contrast and no illegible murk.
3. **Cloudy night** — dimensional darkness, quiet cloud structure, and restrained local light without a baked-in Moon.

This produces nine original background plates. Do not turn a single plate into three colour-filter variants and call them separate families. Within each family, camera language, realism, atmospheric depth, grain, contrast, and colour science must clearly belong together across all three states.

Use the Creative Production workflow and image generation tools faithfully. Preserve every source prompt and generation result. Do not use unlicensed Google images or imitate a living artist, photographer, film, or protected commercial campaign.

For each plate, provide:

- the untouched source generation;
- a restrained production candidate only when a documented transformation is necessary;
- focal-point coordinates and safe-zone notes;
- representative panorama, landscape, and compact crops;
- a non-destructive overlay preview showing the accepted Living Clock foreground's approximate occupied regions, without regenerating the UI;
- dimensions, colour profile, format, file size, SHA-256 checksum, prompt, generation date, model/tool, transformations, and provenance.

Present the three families clearly for Lance's selection and include Astra's candid recommendation. Stop at Gate A. Do not generate the remaining catalogue or motion until the primary task records Lance's selection and sends a follow-up.

## Production and motion gates

### Gate B — complete static catalogue

Gate B is complete inside the projectless visual quarantine. The selected Deep Vapour clear-day, rainy-twilight, and cloudy-night anchors were preserved while the remaining 27 states were produced in reviewed solar-phase groups. The complete catalogue crosses ten weather families with day, twilight, and night:

| Visual family | WeatherKit conditions |
|---|---|
| Clear | `clear`, `mostlyClear` |
| Partial cloud | `partlyCloudy` |
| Overcast | `cloudy`, `mostlyCloudy` |
| Low visibility | `blowingDust`, `foggy`, `haze`, `smoky` |
| Wind | `breezy`, `windy` |
| Rain | `drizzle`, `heavyRain`, `rain`, `sunShowers` |
| Storm | `hail`, `hurricane`, `isolatedThunderstorms`, `scatteredThunderstorms`, `strongStorms`, `thunderstorms`, `tropicalStorm` |
| Snow | `blizzard`, `blowingSnow`, `flurries`, `heavySnow`, `snow`, `sunFlurries` |
| Ice or wintry conditions | `freezingDrizzle`, `freezingRain`, `frigid`, `sleet`, `wintryMix` |
| Extreme heat | `hot` |

This maps all 34 currently supported WeatherKit conditions explicitly. An unknown future condition or unavailable weather uses the neutral scene for the correct solar phase; it must never be mislabeled as a known condition. Verify family coherence, meaningful separation among adjacent states, crop safety, foreground contrast, truthful distinctions, stale/unavailable fallback suitability, and practical bundle size.

The phase groups contain:

- **Day:** partial cloud, overcast, low visibility, wind, rain, storm, snow, ice or wintry conditions, and extreme heat. Clear day is the protected anchor.
- **Twilight:** clear, partial cloud, overcast, low visibility, wind, storm, snow, ice or wintry conditions, and extreme heat. Rainy twilight is the protected anchor.
- **Night:** clear, partial cloud, low visibility, wind, rain, storm, snow, ice or wintry conditions, and extreme heat. Cloudy night is the protected overcast anchor.

The three anchors remain the approved visual references, and the complete 1672×941 catalogue is accepted for V1 after native crop, contrast, performance, and bundle verification. M11 will inspect the assets on final target displays and may faithfully prepare higher-resolution versions only when a visible improvement justifies the added bundle cost; it must not silently redesign them.

### Gate C — post-V1 motion option

Gate C is deliberately omitted from V1. The accepted static catalogue, 60-second featured-place rotation, direct selection, and restrained native dissolve provide the intended motion language without video size, looping, or energy cost. A three-state local-motion proof may be reconsidered after V1 only as a separate product decision; any future proof must remain seamless, restrained, compression-safe, and paired with still posters for Reduce Motion, loading, and failure.

Gate B's catalogue and bounded native static integration are accepted and complete.

## Review evidence

The Gate A handoff must include:

- a simple index or persistent Creative Production board containing all nine plates;
- individual source files rather than only contact sheets;
- matched crop previews for every plate;
- a manifest containing prompts, provenance, transformations, dimensions, checksums, and file sizes;
- a short comparison of the three families against cinematic beauty, legibility, crop resilience, weather truth, day-to-night coherence, and continuity with Meridian;
- confirmation that no repository, Hooli, M10.6, production resource, or external service state changed;
- the precise decision Lance needs to make next.

## Ownership and acceptance

The projectless visual task owns source creation and catalogue evidence. The primary Meridian task owns product interpretation, native compositing, scene mapping, code, performance, accessibility, final asset preparation, repository integration, and all milestone documents. Lance alone accepts the native result and authorizes later gates.

Lance explicitly paused M10.6 and authorized M10.7 static integration before M10.6 acceptance. Lance then accepted M10.7 at the static V1 boundary on September 4, 2026. M10.6 remains paused and is the next milestone to resume; M11 has not begun.
