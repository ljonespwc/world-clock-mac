# Weather glyph repair verification

September 5, 2026. All changes confined to `web/shared-world-viewer/**`.

- Reproduced before repair: live 4180 rendered zero weather SVGs, with text-only row markup. Served assets were `index-fni2nyc2.js` and `index-D-VpSQ0z.css`; neither built asset contained the new glyph code/styles. `weather-glyph-before.png` records the old screen.
- Root cause: the live runner serves a static `.browser-cache/live-dist` built at startup and had not been restarted after source wiring. The glyph source also lacked its required semantic SVG styles. This was an incomplete implementation and verification, not a WeatherKit response problem.
- Correction: complete local glyph styles and small snowflake clipping correction; rebuild and restart the existing live runner. No daylight-lane renderer or weather-service behavior changed.
- `npm test`: 50 passed, zero failed, including four focused glyph tests and existing weather/signing/cache tests.
- `npm run build`: TypeScript and Vite production build passed. Build total 696,161 bytes; exact hashes in `bundle.json`.
- `npx playwright test tests/weather-glyph.browser.ts --project=chrome`: two passed.
- `npm run test:browser`: 66 passed in 52.8 seconds, 22 each on installed Chrome and Playwright Firefox/WebKit. Actual output in `glyph-browser-tests.txt` and structured report in `browser-results.json`.
- Tests cover painted DOM geometry for all 34 mapped codes and one neutral unknown, both phases, current/hourly selection, Globe, narrow layout, increased/forced contrast, reduced motion, and one unchanged daylight marker per lane. Existing accessibility, error, out-of-range, exact-download and no-scrub-request checks passed.
- After adding the reproducible real-preview verifier: `npx tsc --noEmit` and `npm run format:check` passed. See `glyph-format.txt`.
- Restarted `npm run weather:live` on 4180. agent-browser confirmed meaningful content, working controls and no page errors.
- `npx tsx scripts/verify-live-glyphs.ts`: passed at 07:34 UTC against real Apple data, with no mocks or clock override. Five visible painted row SVGs, correct per-place solar phase, visible Globe current/forecast glyph, Return to Now, one browser weather request and zero page errors. Served assets are `index-BQvDBYej.js` and `index-B8Cv_BDN.css`; see `apple-live-glyphs.json`.
- Visually inspected live Places, Globe and narrow Places screenshots, plus the deterministic clear/cloud/rain/night/fallback catalogue. Live source and deterministic taxonomy evidence are labelled separately.

The corrected live preview remains at http://127.0.0.1:4180/?fixture=five. Reload an already-open tab to load the rebuilt assets. No credentials, provider bodies, tokens or developer identifiers are included in this record.
