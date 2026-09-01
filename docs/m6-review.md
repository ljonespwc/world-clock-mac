# M6 Place-Level Weather Review

## Status

M6 is accepted and complete. Signed native validation on Hooli proved real WeatherKit current and hourly service responses, shared-instant forecast selection, Return to Now, and genuine Apple Weather attribution. The final repository-safe verification passed 74 tests and a clean unsigned Release build after private signing values were removed from the project file.

## Product result

- Saved-place rows and the focused saved or searched place show point temperature and condition without changing the clock hierarchy.
- Live mode selects current conditions. Exploring mode selects one hourly interval from the same canonical `ApplicationState.selectedDate` used by time, date, daylight, and globe lighting.
- Current, hourly forecast, stale current, stale forecast, loading, and unavailable states are distinct in copy and accessibility output.
- Cached weather remains visible after a failed refresh, with its age and the calm assurance that times remain accurate. Missing cache plus failure becomes unavailable.
- A quiet Apple Weather attribution link uses WeatherKit's service name, combined mark URL, and legal URL. The signed live review displayed the genuine combined mark and opened Apple's WeatherKit data-sources page. Deterministic review builds use text in place of the remote mark image while exercising the same native presentation.
- Weather is present only in clock rows and selected-place details. No weather data or condition state enters the Metal renderer, globe textures, globe markers, lighting, or `GlobeViewModel`.

## Ownership and data boundaries

- `ApplicationState` remains the sole mutable product-state owner and sole owner of the selected instant and live clock.
- One root-injected `WeatherCoordinator` owns active consumers, per-location requests, request deduplication, freshness, failures, in-flight task cancellation, and cache publication.
- `LiveWeatherProvider` is the small WeatherKit seam. It requests only current conditions and hourly forecasts and reads WeatherKit attribution.
- `WeatherCachePersistence` stores a separate version-1 JSON cache under Application Support at `Meridian/weather-cache-v1.json`. Weather remains outside `World`, portable World persistence, search models, and globe models.
- `WeatherSelection`, `WeatherTemperatureFormatter`, and focused SwiftUI weather views contain deterministic selection, formatting, accessibility, attribution, and presentation behavior.
- `WeatherReviewFixtures.swift` is compiled only when the Xcode `DEBUG` condition is active. Release contains no fixture launch argument, fixture provider, review URLs, or request logging.

## Exact selection and freshness rules

- Live mode always presents the cached current reading. It is current when `currentExpiresAt > now`; otherwise it remains visible as stale current weather.
- Exploring mode never substitutes current conditions. It selects the last returned hourly reading whose date is less than or equal to the selected instant, and only while the selected instant is strictly earlier than that reading's date plus one hour. The first interval is start-inclusive and the last interval is end-exclusive.
- A selected instant before the first returned hour, in a gap, or at/after the last returned hour's end is unavailable. No extrapolation occurs.
- WeatherKit `metadata.expirationDate` controls current and hourly freshness independently. If a provider expiration is not later than the fetch time, a centralized 25-minute fallback lifetime is used.
- A fresh cache suppresses a request. An expired cache remains visible as stale while one per-location request is attempted. A failed refresh preserves the last successful payload; a failed request without cache becomes unavailable.
- Compact, expanded, and selected-place consumers share the same coordinator and in-flight request table. Activating both surfaces does not duplicate location requests.
- Selected-date movement selects locally from the existing hourly payload. It does not refresh per minute or create another clock.
- Requests exist only for locations registered by active weather-presenting surfaces. Closing all weather surfaces cancels obsolete work and leaves no polling task.

## Deterministic evidence

The Debug-only review provider used a fixed `2026-09-01T17:18:00Z` reference instant and controlled current/hourly payloads. It provided current, forecastable, stale-offline, missing-cache failure, unforecastable, retry, metric, imperial, saved-place, and unsaved-search-place states. Its request log proved one request for each of five saved locations, one additional request for unsaved Paris, no compact/expanded duplication, and no request increase during idle or Return to Now.

The native Screen Sharing review found:

- The expanded hierarchy remains led by place and time; weather sits between time context and daylight.
- Condition washes are subtle, static, legible, and absent for stale/unavailable weather.
- The 460-point compact panel remains readable in roughly three seconds and fits quiet icon/temperature details without becoming a forecast dashboard.
- Forecast copy is explicit at the shared instant, while Return to Now restores the current presentation.
- Stale and unavailable states retain the warm paper surface and never interrupt clocks, dates, daylight lanes, search, selection, or globe use.
- The selected-place rail shows the same point weather for saved Vancouver and unsaved Paris without adding a globe weather layer.
- Compared with the generated studies, production keeps the accepted denser daylight lanes and uses inexpensive tonal washes rather than the studies' photographic forecast atmosphere or separate Current/Forecast toggle.

## Signed live-service evidence

The signed Debug app was built and launched on Hooli without `-MeridianWeatherReview` or `-MeridianReviewUnits`, so every value in this section came through `LiveWeatherProvider`, not fixtures or cached review data.

- The explicit App ID `com.lancejones.WorldClock` had WeatherKit enabled under both **App Capabilities** and **App Services**. Xcode then generated a fresh managed development profile containing `com.apple.developer.weatherkit = true`; the signed app carried the same entitlement and passed signature validation.
- Five distinct saved locations returned real current conditions plus 25 hourly intervals each. The live current review showed Vancouver 22°C Cloudy, New York 27°C Rain, London 18°C Cloudy, Tokyo 24°C Mostly Clear, and Sydney 18°C Cloudy. These values were plausible and visibly location-specific.
- Moving the shared selected instant roughly six hours forward selected locally from the returned hourly payload. All rows changed coherently to forecast weather: Vancouver 18°C Cloudy, New York 22°C Cloudy, London 18°C Cloudy, Tokyo 31°C with a mostly-clear condition, and Sydney 26°C with a clear condition.
- Return to Now restored the current-weather presentation for all saved places and did not create another clock or selected instant.
- WeatherKit attribution returned genuine Apple-hosted combined-mark and legal URLs. The mark rendered in Meridian, and activating the legal link opened Apple's WeatherKit data-sources page.
- No WeatherKit entitlement, authorization, provisioning, signing, or daemon error remained during the successful run.

The App ID service activation is a durable operational prerequisite: WeatherKit must be enabled in both Developer portal sections. Enabling only the capability is insufficient. Changing App Services can invalidate an existing profile, so Xcode must refresh or regenerate its managed profile before the next signed build. Developer team, certificate, and provisioning details remain private to Hooli and are not repository state.

## Verification evidence

- Focused weather tests: 20 passed, 0 failed.
- Complete unsigned Debug suite after the final repository-safe project change: 74 passed, 0 failed.
- Clean reduced-priority unsigned universal Release build after the final repository-safe project change: passed with Swift warnings treated as errors.
- Only build warning: Xcode's informational App Intents metadata extraction skip because the app has no App Intents dependency.
- `git diff --check`: passed.
- Entitlements plist validation: passed; it contains only `com.apple.developer.weatherkit = true`.
- Build settings resolve the app to `com.lancejones.WorldClock` and tests to `com.lancejones.WorldClockTests`.
- Release binary inspection found no deterministic-review markers.
- Globe renderer search found no weather references in `GlobeViewModel.swift`, `GlobeMath.swift`, `MetalGlobeView.swift`, or `GlobeShaders.metal`.
- Deterministic native idle samples reported 0.0% CPU after refresh. Expanded current weather used approximately 184 MB RSS, the open compact-plus-expanded state approximately 184 MB RSS, and the all-weather-surfaces-closed state settled near 133 MB RSS. Fixture request count remained 5 before and after 10-12 second idle windows, and the process had no open Internet sockets.
- The signed live app settled at approximately 0.2% CPU and 80 MB RSS after refresh. It had zero open Internet sockets at the sample point, and the weather-cache modification time did not change during a 12-second idle window. Opening compact and expanded surfaces reused the same cache; forecast scrubbing selected from the hourly payload without polling or a request per selected-date change.
- Metal remains on-demand at rest (`enableSetNeedsDisplay = true`, `isPaused = true`); weather adds no timer, polling loop, animation loop, or repeating task.

## Review captures

- `.build/review/m6/01-expanded-current.png`
- `.build/review/m6/02-compact-current.png`
- `.build/review/m6/03-expanded-forecast.png`
- `.build/review/m6/04-unforecastable-instant.png`
- `.build/review/m6/05-stale-offline.png`
- `.build/review/m6/06-selected-place-weather.png`
- `.build/review/m6/07-reference-comparison.png`
- `.build/review/m6/08-unavailable.png`
- `.build/review/m6/09-imperial-units.png`
- `.build/review/m6-signed/05-live-current-success.png`
- `.build/review/m6-signed/06-live-forecast-success.png`
- `.build/review/m6-signed/07-live-return-current.png`
- `.build/review/m6-signed/08-live-attribution-legal.png`
- `.build/review/m6-signed/09-live-success-evidence.txt`

## Acceptance and repository boundary

Lance accepted M6 after the signed service proof. The durable source configuration preserves the explicit `com.lancejones.WorldClock` application identifier, distinct `com.lancejones.WorldClockTests` test identifier, and the single WeatherKit entitlement. It does not preserve a developer team, automatic-signing selection, certificate identity, or provisioning profile value.

The certificate, managed profile, Apple-account selection, and developer-team configuration remain in Hooli's private keychain/account state and are intentionally not synchronized. General signing, sandbox, distribution, archive, and App Store work remain M11. M7 is the single next milestone and has not begun.
