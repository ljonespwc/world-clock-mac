# Mondo differentiator exploration

Discussion note: September 8, 2026. Exploratory product direction only; this document does not change the product brief, reopen version 1.0 scope, or authorize implementation, service spend, deployment, commit, or push.

## North Star

Mondo should provide useful or emotionally meaningful reasons to return without requiring posting habits, remembered check-ins, frequent notifications, or a conventional social network. The person and place together matter more than generic location facts. Additional participants should ideally add value for existing users.

Lance is interested in three related directions:

1. **Living Lines:** occasional relationship-aware writing in Living Clock.
2. **Deeper place weather:** richer WeatherKit facts that make a Place feel more alive without turning Mondo into a forecast dashboard.
3. **National holiday context:** occasional culturally and practically meaningful context for supported Places.

These can reinforce one another. Weather and holidays are candidate inputs; Living Lines is the restrained interpretation layer that decides whether anything is worth saying.

## Current assessment

| Direction | Product promise | Engineering difficulty | Likely incremental service cost | Current recommendation |
| --- | --- | --- | --- | --- |
| Living Lines | The same World speaks differently from each member's Home | Moderate | None with a deterministic engine | Strong post-1.0 differentiator |
| Richer current/hourly WeatherKit | More truthful, timely Place context from data Mondo already receives | Low in native; low-to-moderate for web parity | No expected field-level charge; existing WeatherKit quota still applies | Best first data expansion |
| Daily/change/historical WeatherKit | Notable context such as unusually warm or much wetter tomorrow | Moderate | Usually no separate product fee; verify call accounting during implementation | Add selectively after current/hourly proof |
| National holidays through Nager.Holidays | A supported Place can occasionally say that today is a national holiday | Moderate overall despite a simple API | Budget at least US$10/month for commercial sponsorship, subject to written confirmation | Useful accent, not a universal promise |

## 1. Living Lines

### The idea

Living Clock occasionally writes one short, beautiful observation about the viewer's relationship to the rest of the active World. It is not a quote feed, affirmation generator, activity status, or chat surface.

The same imported World becomes meaningfully personal after the recipient identifies their Place as Home. A Vancouver member and a London member see the same people and places, but Mondo interprets their relationship from different anchors.

Core product promise:

> **The same World, seen from where you are.**

The strongest sharing consequence is that a recipient has not merely copied a timezone board: the World changes when they enter it.

### Example lines

- *Good morning, Lance.* London has two hours of daylight left.
- *Tuesday has reached Aiko.* You are still in Monday.
- *For the next eighteen minutes,* everyone is living on the same date.
- *You and Mum share daylight* until 10:52 this morning.
- *Dawn reaches Noah soon.* Sunrise in twenty-four minutes.
- *The sun is up* in four of your six places.
- *Rain here. Clear skies there.* Vancouver and Cape Town.
- *A holiday in Tokyo today.*

Mondo may describe time, daylight, dates, weather, and holidays. It must not infer personal behaviour. “Dawn reaches Maya in twenty minutes” is truthful; “Maya is waking up” is not. The same rule excludes unsupported claims that someone is asleep, working, free, busy, travelling, or available.

### World Dedication

A shared World could optionally carry one short human-written dedication inside its immutable snapshot:

- *For the five of us, wherever we wake up.*
- *So Grandma always knows where everyone is.*
- *The Toyo crew, around the clock.*
- *Until we are all in one place again.*

The dedication would appear after import and only occasionally afterward. It creates sender-to-recipient meaning without accounts, live messaging, presence, synchronization, moderation, or an ongoing sender-recipient relationship. It would require an explicit bounded snapshot-field decision and provenance wording before implementation.

### Runtime system

A deterministic observation engine is the recommended first implementation:

1. Produce truthful candidate facts from Home, featured Place, local time and date, relative day, offset, solar transitions, daylight overlap, current or forecast weather, supported holidays, and whole-World patterns.
2. Rank candidates by salience. Date crossings, near sunrise or sunset, short daylight overlap, notable weather, and holidays should outrank generic greetings.
3. Rotate among Home, Home-plus-one-person, featured Place, and whole-World observations.
4. Persist bounded recent-history keys so the same person, fact, category, or sentence structure does not recur too quickly.
5. Make the choice stable for a defined interval so reopening Mondo does not reshuffle the line.
6. Say nothing when no candidate deserves the space.

The opening salutation or poetic lead can use a licensed handwriting-style face and a restrained write-on animation. Longer factual copy should use Mondo's legible system typography. A line should appear briefly after launch or a meaningful featured-place transition, then dissolve and return the clock to its accepted quiet composition. Reduce Motion should remove the write-on effect.

### AI position

Do not make a cloud model part of the first runtime design. Names and cities can be personal data; cloud generation weakens Mondo's offline and privacy story and can produce an inappropriately intimate or factually unsupported sentence on a signature surface.

AI can still help during development: generate and critique candidate language, then ship only reviewed templates and deterministic grammar. An optional on-device language variation experiment could be considered later, but it should not determine whether Living Lines works or create different core quality on different Macs.

### Rough effort

- **Concept prototype:** roughly 2–3 focused engineering/design days for a small rule set, no persistence, and one accepted placement.
- **Shippable deterministic feature:** roughly 5–8 focused days for the observation model, cooldown/history, responsive placement, accessibility, Reduce Motion, deterministic fixtures, and native QA.
- **World Dedication:** additional schema, sharing disclosure, import-preview, and compatibility work; estimate separately after the field and provenance contract are chosen.

These are planning estimates, not implementation commitments.

## 2. Deeper WeatherKit context

### What Mondo already has

The native provider already requests WeatherKit's complete `CurrentWeather` and hourly `HourWeather` datasets for each active Place. Mondo currently keeps only time, temperature, condition text/code, accessibility description, and symbol name in `WeatherReading`; the richer values are discarded during normalization. See [`WeatherProvider.swift`](../WorldClock/WeatherProvider.swift) and [`WeatherModels.swift`](../WorldClock/WeatherModels.swift).

The Shared World service likewise requests `currentWeather` and `forecastHourly` but deliberately retains only a narrow normalized contract. See [`server/weatherkit.ts`](../web/shared-world-viewer/server/weatherkit.ts) and [`WEATHER.md`](../web/shared-world-viewer/WEATHER.md).

### Low-difficulty expansion: fields already present

Apple's current and hourly objects already include useful facts such as:

- apparent or “feels like” temperature;
- humidity and dew point;
- wind speed, direction, and gust;
- precipitation chance, type, intensity, and hourly amount;
- cloud cover, including cover by altitude;
- visibility;
- pressure and pressure trend;
- UV index.

For native Mondo, using a restrained subset is a small provider/model change rather than a new integration. The work is to add optional normalized fields, preserve backward-compatible cached decoding, update fixtures/tests, format units correctly, and decide which facts are salient enough for Living Lines or Place context.

Recommended first subset:

1. Apparent temperature when materially different from actual temperature.
2. Precipitation chance/type and approaching precipitation.
3. Wind or gust only when unusually strong.
4. Visibility only when meaningfully reduced.
5. Humidity or UV only when unusually useful; do not make every Place row denser.

Estimated difficulty: **low**, roughly 1–2 focused days for a native-only, carefully bounded first subset including tests and Hooli QA. Web parity would add contract, normalizer, cache, browser-fixture, and three-engine verification work; estimate another 2–4 focused days depending on presentation scope.

### Moderate expansion: additional WeatherKit datasets

WeatherKit can combine several typed queries in one `WeatherService` request. Useful additional native datasets include:

- **Daily forecast:** high/low temperature, precipitation, snowfall, visibility, wind, sunrise/sunset, twilight, and moon information.
- **Weather changes:** qualitative signals that tomorrow is significantly hotter, colder, wetter, or drier than before.
- **Historical comparisons:** current conditions compared with historical averages, ordered by significance.

The additional code call is straightforward. The product work is harder: new cache/freshness semantics, optional regional availability, copy selection, visual restraint, fixture coverage, and ensuring Mondo never implies precision the provider did not supply.

Estimated difficulty: **moderate**, roughly 3–5 focused days for one native dataset used in Living Lines, after the exact sentence families are selected. Adding all of them at once would create needless data and testing surface.

### Exclusions for the first pass

- Do not add a forecast dashboard, precipitation charts, radar, satellite imagery, or globe-wide weather.
- Do not begin with severe alerts. Alerts require exact agency attribution, unmodified alert text, and links to Apple's alert details; they also introduce safety expectations that do not belong in an ambient poetic line.
- Do not display every available field merely because WeatherKit supplies it. Richness should increase salience, not density.

### Cost

Apple currently includes **500,000 WeatherKit API calls per month** with Apple Developer Program membership. Current published overage tiers begin at **US$49.99/month for one million calls**, then US$99.99 for two million and US$249.99 for five million.

Apple prices calls, not individual weather fields. WeatherKit supports combining multiple queries in one native request, and the REST endpoint accepts multiple datasets in one request. Therefore:

- retaining more fields from the already-requested current/hourly response should not create an additional WeatherKit call;
- adding another dataset to the same combined request is not published as a separate field-level fee, but actual account usage should be measured during implementation rather than assumed;
- separate requests, more frequent refreshes, or more uncached web coordinates can consume more quota.

Mondo's accepted Shared World service already reuses place weather for 60 minutes and has its own conservative ceiling of 5,000 actual provider coordinate calls per UTC day. Even if that ceiling were reached every day of a 31-day month, the web path would account for at most 155,000 calls before native-app usage—about 31% of Apple's included 500,000. Adding normalized fields would increase payload/cache size slightly but would not inherently increase the number of coordinate requests. The likely incremental operating cost for a careful field-only expansion is therefore **US$0**, while the combined native-and-web WeatherKit quota remains the real boundary.

Attribution does not materially change: Mondo must continue displaying the Apple Weather mark and legal data-sources link. If alerts are ever added, their stricter requirements apply.

### Recommendation

Start with a native-only Living Lines proof using richer fields already present in `CurrentWeather` and `HourWeather`. Do not request daily, change, or historical datasets until the line catalogue demonstrates which one adds enough product value. Add web parity only if a concrete Shared World presentation needs it.

## 3. National holiday context

### Candidate provider

[Nager.Holidays](https://nagerholidays.com/api/) currently exposes a simple version 4 JSON endpoint by country and year. Its public page advertises more than 200 countries, browser-ready CORS, and no rate limits. A response includes the date, English holiday name, country code, whether it is national, subdivision codes, and holiday types.

Fetching and decoding the JSON is easy. Correctly identifying the Place's country and honestly handling provider coverage are the meaningful implementation work.

### Current model gap

Mondo's persisted `WorldEntry` contains city, timezone, coordinates, order, and optional person/place labels, but no ISO country or subdivision code. Place search receives a localized country name for display context and then discards it. See [`WorldModels.swift`](../WorldClock/WorldModels.swift) and [`PlaceSearch.swift`](../WorldClock/PlaceSearch.swift).

For country-level national holidays, the clean model is an optional ISO 3166-1 alpha-2 `countryCode` captured from MapKit when a Place is selected. Existing entries would need a deliberate backfill path, likely a one-time reverse geocode from their already-saved coordinates. If holiday identity needs to survive Shared World import, the bounded snapshot contract and native/web validators must also gain an optional country field with backward compatibility for existing links.

The first version should show **national holidays only**. Subdivision holidays require reliable ISO 3166-2 mapping; MapKit's administrative-area display string is not an adequate universal subdivision identifier.

### Coverage and accuracy limitations

The provider's headline “200+ countries” should not become a Mondo promise. Its current coverage page reports complete coverage in Europe and the Americas but only **38% coverage in Asia**, with India and many other countries listed as missing. The project also documents that city-level holidays are unsupported and that some Islamic holidays based on local lunar sightings are omitted because they cannot be reliably calculated in advance.

Mondo must therefore treat holidays as optional context:

- show a holiday only when the provider has an applicable supported national record;
- absence of a record must not be presented as “not a holiday” in unsupported or uncertain regions;
- avoid “everyone is off work” language—public, bank, school, authority, optional, and observance types are different;
- preserve tentative/rough-date qualifications if those records are ever used.

### Cost and terms

Nager's hosted API page says there are no rate limits, but its terms state that commercial use requires **active sponsorship**. The currently visible GitHub Sponsor tiers begin commercial licensing at **US$10/month**. The tier text explicitly describes commercial use of the embeddable .NET library, while the hosted API terms refer generally to sponsorship; before shipping a paid Mac app against the hosted service, obtain written confirmation that the selected tier covers commercial API use and retain that evidence for App Review.

Budget assumption: **at least US$10/month**, pending provider confirmation. Holiday traffic itself would be tiny: fetch once per country/year, share results across Places, and cache them for months. Infrastructure and bandwidth cost should be negligible.

An alternative is a licensed, versioned dataset bundled with Mondo, which removes runtime availability and privacy dependencies but creates a release/update process and still requires clear commercial data rights. Do not assume that an open-source code license automatically grants unrestricted rights to a hosted API or every underlying holiday record.

### Rough effort

- API request, decoding, and country/year cache: **low**, less than a focused day.
- Correct country capture, existing-Place backfill, persistence, snapshot compatibility, graceful missing coverage, tests, and Living Lines integration: **moderate**, roughly 3–5 focused days.
- Subdivision support or provider reconciliation across multiple datasets: **higher** and not recommended for the first version.

### Recommendation

Treat holidays as a second-stage optional input to Living Lines, not a launch-critical system and not a promise of universal coverage. First confirm commercial API rights and test coverage against the actual country mix in representative Family, Friends, and Team Worlds. If important markets are missing, compare a stronger commercial dataset before changing Mondo's data model.

## Recommended sequence

1. Define and review twelve canonical Living Lines across Family, Friends, and Team Worlds using only data Mondo has today.
2. Prototype the small richer-current/hourly WeatherKit subset that those lines actually need.
3. Confirm Nager commercial API rights and audit its supported countries against representative Worlds.
4. Only then decide whether country code belongs in `WorldEntry` and the shared snapshot contract.
5. Keep the release candidate unchanged unless Lance explicitly promotes one of these explorations into a post-1.0 milestone.

## Primary sources checked September 8, 2026

- [Apple WeatherKit overview, pricing, privacy, and attribution](https://developer.apple.com/weatherkit/)
- [Apple `CurrentWeather`](https://developer.apple.com/documentation/weatherkit/currentweather)
- [Apple `HourWeather`](https://developer.apple.com/documentation/weatherkit/hourweather)
- [Apple `WeatherQuery`](https://developer.apple.com/documentation/weatherkit/weatherquery)
- [Apple `HistoricalComparisons`](https://developer.apple.com/documentation/weatherkit/historicalcomparisons)
- [Apple WeatherKit REST endpoint](https://developer.apple.com/documentation/weatherkitrestapi/get-api-v1-weather-_language_-_latitude_-_longitude_)
- [Nager.Holidays API v4](https://nagerholidays.com/api/)
- [Nager.Holidays terms of service](https://nagerholidays.com/legal/termsofservice)
- [Nager.Holidays country coverage](https://nagerholidays.com/country/coverage)
- [Nager.Date repository and documented limitations](https://github.com/nager/Nager.Date)
- [Nager GitHub Sponsor tiers](https://github.com/sponsors/nager)
