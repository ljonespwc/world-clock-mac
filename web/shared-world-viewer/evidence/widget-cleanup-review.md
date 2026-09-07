# Shared World widget cleanup — review evidence

Date: September 7, 2026. Branch: `codex/shared-widget-cleanup`. Baseline: `0bdd346` (`origin/main`). This review records post-acceptance M10.6 web polish; native source and the accepted share protocol are unchanged.

## Result

- Removed the widget review banner, provider attribution, data-source links, observed timestamps, weather context/tooltips, explanatory footer and credits. No attribution was moved elsewhere.
- Weather shows its existing glyph, temperature and human-readable condition; missing, failed or out-of-range readings show “Weather unavailable”, and pending requests show “Loading weather…”. Fetching, caching and forecast selection are unchanged.
- Removed the fallback acquisition action inside the widget. Valid short-code pages retain their direct `meridian://share/<code>` Open in Meridian link. There is no Download World action.
- World names remain in their original position and always display in quotation marks. Removed the subtitle and tightened title spacing.
- Return to Now is absent from display and accessibility navigation at live Now; it appears during exploration.
- Removed day-step buttons. Desktop pointer views use the scrubber; narrow or touch views retain only the two hour buttons. Desktop pointer Globe views hide zoom buttons; narrow or touch views retain them.
- Changed “Focus selected” to “Center selected”, the visible hint to “Drag to rotate · Scroll to zoom”, and coordinates to compass notation. Keyboard instructions remain on the canvas accessibility label.
- Preserved the Places hero, typography, rows, cyan selection, weather glyphs, daylight lanes, shared instant, globe focus animation, facing-side labels and translucent name pills.
- Client-side widget failures use concise messages rather than raw parser or network errors. The separate server-rendered HTTP failure documents remain at baseline; server implementation is outside this widget-only change.

## Validation

- Focused presentation unit tests: 3 passed.
- Focused Chrome browser checks: 18 passed.
- Full `npm test`: 63 passed.
- Full `npm run test:browser`: 138 passed across Chrome, Firefox and WebKit; no failures, skips or flaky tests. The final run is saved in `widget-cleanup-browser-results.json`.
- `npm run format:check`, `npm run build`, and `git diff --check`: passed.
- Scope check: `index.html`, `src/landing.css`, public images/assets, server files, native source and all files outside `web/shared-world-viewer` are unchanged. `tests/landing.browser.ts` changes only widget assertions and its time-travel input; landing content checks remain intact.
- Fresh screenshots inspected: wide Places, wide Globe (including the full time-travel control), narrow Places. Screenshots use deterministic test weather and time, not a live-provider claim.
- Actual preview rebuilt with `npm run weather:live`: http://127.0.0.1:4180/?fixture=five . Reloaded and visually inspected in the in-app browser. Live weather readings rendered; widget diagnostics and metadata were absent. Left open in Places at Now.
- Agent-browser check of that preview: content and controls rendered, no page errors or framework error overlay.

## Screenshots

- [Wide Places](widget-cleanup-wide-places.png)
- [Wide Globe](widget-cleanup-wide-globe.png)
- [Narrow Places](widget-cleanup-narrow-places.png)

## Exact changed files

`git status --short` from `web/shared-world-viewer`:

```text
 M src/globe.ts
 M src/main.ts
 M src/style.css
 M tests/enamel.browser.ts
 M tests/landing.browser.ts
 M tests/live-access.browser.ts
 M tests/transport.browser.ts
 M tests/viewer.browser.ts
 M tests/weather-glyph.browser.ts
 M tests/weather.browser.ts
?? evidence/widget-cleanup-browser-results.json
?? evidence/widget-cleanup-narrow-places.png
?? evidence/widget-cleanup-review.md
?? evidence/widget-cleanup-wide-globe.png
?? evidence/widget-cleanup-wide-places.png
?? src/widget-presentation.ts
?? tests/widget-actions.ts
?? tests/widget-cleanup.browser.ts
?? tests/widget-presentation.test.ts
```

## Follow-up visual refinements

Applied the quotation-mark correction without moving the World title. Weather uses a 36px icon centered beside two lines: 17px temperature above a 14px description. Removed the divider above Shared Time Travel. Rebuilt and visually checked port 4180 in-app and inspected the updated narrow screenshot. Landing source and assets remain unchanged. Build and formatting passed. The focused cross-browser run passed 63 checks; six glyph checks initially expected the former sizes, then all six passed after updating those assertions to 36px. The earlier 138-check JSON records the preceding cleanup checkpoint. Screenshots show the current refinements.

## Globe layout follow-up

Latest refinement: removed the globe toolbar, Center selected button, visible interaction hint, and separate place-picker strip at all widths. Globe labels remain selectable with the existing smooth focus animation; Places selection is also preserved. The zone abbreviation now sits beside the clock period using its existing font. The complete right rail is vertically centered against the globe. The widget height now follows its contents, reducing the gap above time travel in both views; dense Places lists retain a bounded scrolling area. Build, formatting and 87 focused checks across Chrome, Firefox and WebKit passed. Results are in widget-globe-browser-results.json. Refreshed port 4180, visually inspected it in the in-app browser, and left Globe open for review. Landing source and assets remain unchanged.

## Landing integration checkpoint

The final combined checkpoint also refines the surrounding landing page: four benefit chapters use the approved editorial artwork, Multiple Worlds precedes Living Clock, centered headings sit over readable centered text measures, the acquisition actions share one treatment, and spacing is modestly more open. The public homepage opens its example World in Places; real shared Worlds continue to respect their saved view. The final clean pass completed 63 unit tests and 144 browser checks across Chrome, Firefox and WebKit, plus formatting and the production build.
