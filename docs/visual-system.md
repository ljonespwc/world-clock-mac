# Meridian Visual System

**Status:** Active M10.5 design contract

**Accepted anchors:** Expanded Places, Compact Panel, and Globe, approved by Lance on 2026-09-03

This document prevents accepted visual decisions from being rediscovered or approximated as Meridian is refined surface by surface. It records the reusable system demonstrated by the accepted anchor surfaces while keeping each screen's geometry local to its implementation.

## Authority

Use these sources in this order:

1. The accepted native anchors: [`design/expanded-places-anchor-native.png`](design/expanded-places-anchor-native.png), [`design/compact-panel-anchor-native.jpeg`](design/compact-panel-anchor-native.jpeg), and [`design/globe-anchor-native.jpeg`](design/globe-anchor-native.jpeg).
2. The exact tokens and component owners named in this document.
3. The high-resolution directional reference: [`design/expanded-places-direction-reference.png`](design/expanded-places-direction-reference.png).
4. The original Solar Almanac studies in [`visuals/`](visuals/).

The native anchor is the product result. The directional reference explains its inspiration but is not a pixel specification. A later surface may adapt composition for its purpose and geometry, but it must not silently reinterpret the shared palette, clock typography, semantic colours, icon family, or interaction language.

## Character

Meridian is a precise, cinematic time instrument: deep, restrained, modern, and quietly alive. Information density should feel composed rather than dashboard-like. Decorative material must support time, light, weather, geography, or human presence.

- Use near-black blue-charcoal as the common visual ground.
- Use colour sparingly and semantically.
- Prefer fine structure and generous breathing room over cards and containers.
- Keep typography sans serif except where an already accepted surface deliberately carries a different expressive role.
- Preserve native Mac behavior and accessibility rather than simulating a custom platform.

## Shared colour roles

Production values live in `MeridianVisualStyle.swift`. Hex values below describe the opaque sRGB colour; text and structural roles also specify their production opacity.

| Role | Value | Use |
| --- | --- | --- |
| Surface | `#050709` | Primary window and toolbar ground. |
| Primary | white at 94% | Times, place identity, primary labels. |
| Secondary | white at 64% | Supporting date, condition, solar, and navigation copy. |
| Tertiary | white at 42% | Quiet punctuation and lowest-priority metadata. |
| Separator | white at 11% | Place-row boundaries only; avoid ornamental section rules. |
| Accent | `#7AD6DB` | View identity, home, selection, and signature controls. |
| Live | `#94CC61` | Today, Now, and genuinely live state. |
| Forecast | `#B0BDF2` | Tomorrow, explored moments, and forecast state. |
| Solar | `#FFB838` | Sun, daylight, and sunrise meaning. |
| Lunar | `#A1C4E8` | Moon and nighttime celestial meaning. |
| Daylight lane | `#D1C7A3` | Quiet day span inside time graphics. |
| Night lane | `#334A61` | Night span and its subtle hourly texture. |
| Selection | accent at 10% | Selected-row wash; increase to 20% under Increased Contrast. |

Do not use solar yellow as a generic accent. Do not use cyan for weather simply because it is available. Weather symbols keep Apple's semantic multicolour layers.

Small day/night status glyphs in Living Clock use the active scene's neutral supporting colour. They communicate phase by shape without competing with nearby weather symbols. Cyan remains the selection/control role; solar amber and lunar blue are reserved for actual sunrise, sunset, daylight-lane, and other celestial data.

## Typography

### Clock

- Typeface: bundled `Rajdhani Light`, registered as `Rajdhani-Light`.
- License: SIL Open Font License; retain `WorldClock/Resources/Rajdhani-OFL.txt`.
- Numerals: monospaced digits.
- AM/PM: system sans, light weight, uppercase, aligned to the final baseline.
- AM/PM gap: exactly 2 points for the Meridian clock treatment.
- Hero: 104-point numerals and 36-point period at standard text size; 114 and 40 at accessibility sizes.
- Expanded rows: 42-point numerals and 16-point period.
- Never substitute a rounded or oval system clock face for Rajdhani on a surface adopting this system.

### Supporting hierarchy

- Hero context: 13-point medium system sans, uppercase, 1.8-point tracking.
- Hero place: 27-point medium system sans, uppercase, 2-point tracking.
- Hero date: 17-point regular system sans.
- Row place: 25-point medium system sans, uppercase, 0.45-point tracking.
- Relative day: 14-point medium system sans, uppercase.
- Timezone and offset: 12-point medium system sans, uppercase where applicable, 0.8-point tracking, monospaced offset digits.
- Weather temperature: 26-point medium system sans with monospaced digits.
- Weather condition: system callout in the secondary role.

Use familiar date-aware timezone abbreviations such as BST, JST, NZDT, and AEST. Never manufacture `GMT+9`-style labels when Foundation supplies the proper abbreviation.

## Iconography

- Use SF Symbols for interface, weather, solar, lunar, place, and navigation icons.
- Expanded weather uses the filled symbol variant, native multicolour rendering, regular weight, and a 32-point symbol size. Wind remains intentionally linear when its native symbol is line-based.
- Sunrise and sunset use 23-point regular symbols with solar and lunar semantic colours.
- The expanded home row uses a simple cyan outline house in a non-displacing leading gutter. Solar yellow remains reserved for solar information.
- Use one icon plus a direct text label for toolbar actions. Do not leave important actions as unexplained glyphs.
- Do not draw custom approximations of standard interface symbols.

## Structure and spacing

Shared rhythm should use restrained multiples of 2, 4, 6, 8, 12, 16, and 24 points. Exact Expanded Places geometry remains in `ExpandedPlacesStyle.swift`:

- Ideal window: 1,120 by 920 points; supported minimum: 900 by 600.
- Hero: fixed 256-point standard height and 360-point accessibility height.
- Main horizontal inset: 42 points.
- Hero trailing inset: 24 points; vertical inset: 28 points.
- Expanded row vertical inset: 13 points.
- Standard columns: place 220, time 145, context 120, weather 160 points; time graphic absorbs the remainder.
- Shared ruler: minimum 90-point height with 6-point vertical outer padding.
- Only the place rows scroll. The hero and Shared Time Travel remain anchored.

Place rows have a separator above the first row, between rows, and below the final row. There is no additional section divider above Shared Time Travel; the ruler's own line and point marks provide its structure.

## Composition

- The hero, toolbar, rows, ruler, and footer share one continuous surface.
- The selected row may use the accepted wash; unselected rows do not receive alternating or weather-driven backgrounds.
- The hero Earth is a static transparent raster, clipped at the lower-right so roughly its upper third to half is visible. It uses screen blending at 34% opacity and never intercepts input or accessibility.
- The home identity leads on the left. Sunrise and sunset sit low on the right over the subdued Earth.
- A personal label may lead a row while the real city appears below. The hero reverses that hierarchy and may present the personal label parenthetically, for example `VANCOUVER (LANCE)`.

## Compact-panel accepted contract

- Width is 460 points. The home summary and four labelled footer destinations remain fixed; only the remote-place ledger scrolls at standard text sizes.
- Standard remote rows are exactly 128 points so identity, time, relative-day/timezone context, weather, and the complete daylight lane cannot accumulate hidden natural-height growth.
- The panel prefers five complete remote rows when its measured fitting height fits the active screen and falls back to four on shorter screens. Fewer remotes produce no reserved blank row; overflow scrolls.
- The full date appears only in the home summary. Remote rows show `TODAY`, `TOMORROW`, or the corresponding relative day over a date-aware timezone abbreviation and relative offset. The exact local date remains in VoiceOver.
- Weather is right-aligned between the row's identity/time band and daylight lane. Filled multicolour SF Symbols are used where the source symbol supports them; naturally linear symbols such as wind remain linear.
- The active-World menu uses the shared 34-point rounded navigation container, quiet resting fill, one-point hairline, one disclosure chevron, and no leading stack icon. Settled programmatic focus belongs to the canonical place row; deliberate keyboard focus remains visible and usable.
- Relative to home is the everyday default. UTC remains a per-World preference in Settings and applies consistently to compact and expanded rows; there is no compact offset selector.
- Routine stale cached weather remains readable in the rows without inserting a transient footer. Only active refresh or actionable failure creates the status/retry footer. Apple Weather attribution is intentionally absent here and remains a Settings/About and M11 compliance obligation.

## Time and weather graphics

- Every place lane and the shared ruler consume the same canonical selected instant.
- Expanded and compact lanes use one sun-or-moon marker directly on the 24-hour track. Restrained hourly ticks texture the night and day spans; the coloured span itself communicates sunrise and sunset boundaries without repeating endpoint icons or adding a separate position needle. Exact solar times remain available in the surrounding presentation, hover summary, and accessibility value.
- Shared Time Travel stays spatially stable between live and exploring states. Return to Now overlays the centre above Now and does not shift the ruler.
- Use direct distance language: `3 hours ago` or `3 hours from now`.
- Weather condition, temperature, and stale or forecast state remain explicit; weather must never imply invented precision.
- Apple Weather attribution is intentionally absent from Expanded Places and the compact panel. One clear product-level trademark and legal-link home belongs in Settings/About; its final placement and compliance check remain required before M11 release acceptance.

## Globe accepted contract

- The native title bar, shared toolbar, Metal canvas, and 330-point scroll-safe detail rail form one seamless `#050709` surface without structural dividers. The localized blue atmospheric halo remains part of Earth, not a full-canvas gradient.
- Earth textures, day/night lighting, grid, rim light, marker geometry, home halo, label placement, rotation, zoom, selection, and render-on-demand behaviour retain their accepted M7.1 contracts.
- Saved identities lead with geographic truth and retain custom meaning parenthetically, such as `VANCOUVER (LANCE)`. Unsaved search-result names remain intact.
- The identity block contains the local clock with one quiet timezone abbreviation, full date, relative day and relationship to home, and latitude/longitude. Weather and Daylight are the only titled detail groups; full timezone names, IANA identifiers, duplicate place metadata, and a redundant live `Current weather` label are absent.
- The complete detail hierarchy is vertically centred beside Earth when it fits. In constrained-height windows it returns to its safe inset and scrolls as one rail, so centring never clips information or removes access to the last solar row.
- Daylight uses `In daylight` or `In darkness`, followed by one subordinate relative transition such as `Sunset in 3 hr 16 min` or `Sunrise in 5 hr 41 min`. Exact sunrise and sunset times remain visible beneath it. Polar and unavailable conditions use honest non-countdown language.
- Find Place and Edit Places belong to the shared toolbar and are not duplicated at the bottom of the detail rail. Apple Weather attribution remains absent from this operational surface under the same product-level Settings/About obligation.

## Living Clock foreground candidate contract

- Living Clock is the more human presentation. When the featured home has a saved label, that identity leads and the city joins the date beneath it, such as `LANCE` over `VANCOUVER · THURSDAY, SEPTEMBER 3`. Without a saved label, the city leads and the date stands alone. It never adds `Now in`.
- Each opening fills the selected display's usable windowed area with a restrained outer margin. Native full screen remains optional rather than automatic, and deliberately resizing an open window remains supported.
- Panorama presents one dominant home reading plus as many as five complete remote readings. The minimum-height ultrawide strip uses the same five-remote cap; landscape and ordinary compact forms keep their smaller responsive limits.
- Home and remote weather use the existing `WeatherCoordinator`, canonical selected instant, and honest current, forecast, stale, loading, and unavailable semantics. The later M10.7 scene catalogue and featured-place rotation remain separate work.
- Supporting-place day/night glyphs remain adaptive neutral, WeatherKit symbols retain their natural multicolour rendering, and the scene accent is reserved for the active-place underline. This prevents the same Sun or Moon from changing semantic colour as the featured scene changes.

## Navigation and controls

- Main navigation controls use the reusable owners in `MeridianNavigationStyle.swift`.
- Navigation height is 34 points with an 8-point continuous corner radius.
- Resting controls are quiet; hover and press increase white fill from 2.5% through 7.5% to 12%.
- The Places/Globe selector uses a visible selected state, icon, uppercase label, and existing keyboard shortcuts.
- Signature controls may use a restrained cyan fill and hairline. Avoid pill-heavy treatment or decorative borders around every action.
- Focus, selection, and keyboard behavior remain semantically complete even when the default blue SwiftUI focus ring is suppressed on custom rows and rulers.

## Responsive and accessibility contract

- Resize by reflowing or revealing more content, not by stretching the hero.
- Longer Worlds scroll only within the rows region. A taller window reveals more entries while the ruler stays available.
- Accessibility sizes use the dedicated hero height and vertical row composition rather than shrinking text to preserve the standard grid.
- Increased Contrast strengthens selection opacity and the leading selected-row bar; state never depends on colour alone.
- Reduce Motion must retain the complete information hierarchy and stable controls.
- VoiceOver names, selected state, keyboard actions, and Return to Now remain part of every styled implementation.

## Code ownership boundary

- `MeridianVisualStyle.swift`: reusable colour, clock-font, and clock-spacing decisions.
- `ExpandedPlacesStyle.swift`: only Expanded Places geometry and hero artwork placement.
- `MeridianNavigationStyle.swift`: reusable toolbar controls and their interaction states.
- `ClockTimeText`: locale-safe time decomposition and explicit clock/period typography.
- `WeatherReadout`: weather symbol and reading composition.
- `TimeTravelControls.swift`: daylight lanes, markers, and shared ruler.
- `ExpandedClockSurface.swift`: screen assembly, fixed regions, and rows-only scrolling.
- `CompactClockSurface.swift`: compact-only geometry, adaptive visible-row count, ledger scrolling, World selection, focus restoration, and footer destinations.
- `IntegratedGlobeView.swift`: Globe composition, focused-place hierarchy, Weather and Daylight grouping, and toolbar-action deduplication.
- `SolarTransitionCopy`: relative sunrise/sunset language derived from the canonical selected instant and existing solar snapshot, with no independent timer.
- `MetalGlobeView.swift` and `GlobeShaders.metal`: accepted Earth renderer, exact shared canvas surface, and localized atmosphere.

Do not add a theme protocol, user-selectable palette, environment-wide style object, or speculative component library. Promote a value into shared ownership only after an accepted second surface proves it is genuinely repeated.

## Propagation sequence

1. Preserve Expanded Places as the first visual regression anchor. Accepted.
2. Apply the shared system to the compact panel and validate constrained geometry, stale weather, time travel, footer actions, and keyboard access. Accepted.
3. Reconcile the Globe chrome and detail panel without changing its accepted atmosphere, background, marker geometry, or home halo. Accepted.
4. Finish Living Clock's foreground typography, information hierarchy, controls, responsive geometry, and home/remote weather presentation over its existing day, twilight, night, Sun, and Moon foundation. Accepted. M10.7—not this visual-system rollout—owns the final 30-state environmental catalogue, featured-place rotation, and optional video loops.
5. Refine Find Place, Edit Places, Worlds, sharing, import, Settings, and native transient surfaces.
6. Revisit shared ownership only after repeated native evidence; update this contract only after Lance accepts a deliberate change.

## Regression gate

For every shared-token change:

1. Capture the affected surface at matched state and geometry.
2. Compare it with the accepted native anchor or that surface's later accepted anchor.
3. Verify ordinary, dense or constrained, interaction, and relevant accessibility states.
4. Run focused tests, the complete Hooli suite, a clean universal warnings-as-errors Release build, `git diff --check`, and checkout parity.
5. Do not silently update the reference image to make a regression appear accepted.
