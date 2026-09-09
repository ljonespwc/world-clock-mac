# Mondo Clock — Product Brief

**Status:** Working product definition

**Platform:** Native macOS application, distributed through the Mac App Store

**Product name:** Mondo Clock; the installed application is Mondo

**Document purpose:** Define the core user experience, user stories, feature priorities, scope boundaries, and a light implementation direction. This is intentionally not a full PRD.

## Product promise

**Your world, alive.**

Mondo is a living world clock for the people and places you care about—bringing their time, daylight, and weather into one beautiful view.

## Product idea

Build the most beautiful and pleasurable world clock for Mac: a native time instrument that makes the people and places someone cares about feel present.

The product should answer two ordinary questions exceptionally well:

1. What is their day like right now?
2. What will their day look like when it is a different time here?

It should be immediately useful from the menu bar, unusually satisfying to interact with, and beautiful enough to leave open as an ambient display. Time, daylight, weather, geography, and motion should feel like one coherent system rather than separate pieces of data.

## Product strategy and differentiation

Mondo should win in three layers, in this order:

1. **The living world experience.** Time, daylight, weather, geography, typography, and motion make the people and places someone cares about feel present. This is the product people first notice and return to use.
2. **Worlds.** A World is a named, personal collection of people and places—Family, Toyo, Clients, or a project team—seen through the same living clock. Worlds turn a generic timezone list into something that reflects the user’s actual life.
3. **Sharing as distribution.** A World can be shared as a link to a beautiful, read-only web presentation of that specific World. The recipient can explore its Places and Globe views before installing Mondo, then install the Mac app and open or paste that same link to import an independent copy without creating an account.

The intended acquisition loop is deliberately simple:

1. Create a World.
2. Share its link in Slack or anywhere else.
3. A teammate opens the World in a browser and explores its Places and Globe views.
4. A prominent App Store invitation leads the teammate to Mondo for Mac.
5. The teammate installs Mondo and imports the World as an independent local copy.

This is not a collaboration suite. Version 1.0 shares an immutable, thoughtfully designed snapshot through a living web presentation, not a live workspace. The page may keep current time, local dates, daylight, globe lighting, and place-level weather moving, but the World definition does not change. Each imported World becomes the recipient’s own local copy.

## Intended users

### Primary

- People with family, friends, collaborators, or clients in several parts of the world.
- Remote workers who regularly need to understand another person’s day without doing timezone arithmetic.
- Mac users who value native, focused, beautifully made utilities.

### Secondary

- Travellers checking home and destination conditions.
- Designers and desktop enthusiasts who want an ambient clock on a second display.
- People who enjoy clocks, maps, weather, and the passage of time as objects of contemplation.

## Product principles

1. **Time should be felt, not decoded.** Daylight, weather, colour, motion, and geography should do part of the explanatory work.
2. **One interaction should explain the whole world.** Scrubbing time in any place moves every place to the same instant.
3. **Beautiful at rest; rewarding in motion.** The product must be worth looking at before the user touches it and become more revealing when they do.
4. **Focused, not comprehensive.** It is a world clock, not a calendar, meeting assistant, weather app, or productivity suite.
5. **Native and immediate.** It should open instantly, work offline for core time functions, respect Mac conventions, and feel quiet in the menu bar.
6. **Delight must carry information.** Motion and visual effects should clarify state or reinforce the idea of a living world—not decorate empty space.
7. **Private by default.** No account, behavioural tracking, contact upload, or server-side user profile is required.
8. **Sharing should create understanding, not overhead.** A shared World should help someone grasp the shape of a family or team without introducing administration, presence, or another communication system.

## Primary product surfaces

### 1. Menu-bar clock

A persistent but restrained menu-bar presence. Clicking it opens the main clock panel. The menu-bar label may be an icon, the local time, or one selected remote time.

### 2. World panel

The primary quick-use interface. It shows the people and places in the active World as live rows, each with time, date relationship, daylight, weather, and timezone context. This is where users add, remove, reorder, and scrub places.

### 3. Globe view

An interactive geographic view of the same saved places and selected instant. The globe is not a separate mode with separate data; it is another expression of the same state.

### 4. Living Clock

A detachable, resizable, full-screen-capable display intended to remain visible. This is the spiritual connection to Bauhaus Clock: very little interface, exceptional typography and motion, and a composition that evolves with time, daylight, and weather. One place is featured at a time; its local solar phase and weather shape the entire environment while the other places remain visible as smaller time-and-weather readings.

The Living Clock advances calmly through the active World's places every 60 seconds, beginning with Home and continuing through every saved place in order. Every visible card remains a direct manual destination whether Forecast is open or closed; selecting it changes the environment immediately and restarts its full interval. Changing the featured place never changes the World's canonical selected instant or persisted order. Automatic advance pauses only while Living Clock is hidden, Forecast is open, or the shared instant is being explored.

At panorama sizes, the accepted rail keeps at most six evenly spaced place positions visible, including the featured place. Larger Worlds retain their saved order and use restrained previous/next chevrons to page through the remaining places; automatic rotation brings an offscreen featured place into view without rearranging the rail. Smaller Worlds keep the established composition without unnecessary navigation controls.

### 5. Worlds

A restrained switcher and editor for named collections of people and places. A World uses the same panel, globe, selected instant, and Living Clock as the personal clock; it is an organizing and sharing layer, not a separate application mode.

### 6. Shared World viewer

A public, read-only web presentation reached through a short shared World link. The link contains a high-entropy opaque identifier for one bounded, validated, immutable snapshot held by a narrowly scoped Mondo service; it does not carry the complete World in the URL. The page offers only the two core viewing modes: **Places** and **Globe**. A recipient can inspect places, select rows or markers, rotate and zoom the globe, and scrub the shared instant without installing Mondo. The viewer cannot find, add, rename, reorder, remove, save, switch Worlds, open Settings, or launch Living Clock. A prominent **Get Mondo for Mac** action is always available.

## Core user stories

### A. Understand the world now

**US-01 — Open instantly**

As a Mac user, I want to open the clock from the menu bar so I can understand my saved places without switching context.

**US-02 — Read several places at once**

As someone with people in several timezones, I want to see their local times together so I do not have to perform timezone arithmetic.

**US-03 — Understand the day relationship**

As a user, I want each place to say Today, Tomorrow, or Yesterday relative to me so date-boundary mistakes are obvious.

**US-04 — Understand light at a glance**

As a user, I want an accurate sunrise-to-sunset lane and a sun or moon marker for each place so I can tell whether it is morning, daytime, evening, or night without reading the clock closely.

**US-05 — Understand conditions without opening a weather app**

As a user, I want the current temperature and condition for each place so I know what the day feels like there.

**US-06 — Relate places to people**

As a user, I want to rename “Europe/London” to “Mum” or “London office” so the clock reflects why I care about that timezone.

### B. Explore another moment

**US-07 — Scrub one instant across the world**

As a user planning ahead, I want to drag the time marker in any city and have every city update in lockstep so I can understand the same future instant everywhere.

**US-08 — Keep the reference clear**

As I scrub, I want the header to tell me how far the selected instant is from now and what time it is at home so I never lose orientation.

**US-09 — See forecast atmosphere**

As I scrub through forecastable hours, I want weather and atmospheric colour to update to the hourly forecast so the future feels meaningfully different from now.

**US-10 — Return to now immediately**

As a user who has explored another time, I want one obvious action or keyboard shortcut to return the entire world to the live moment.

**US-11 — Avoid false certainty**

As a user, I want forecast information distinguished from current conditions, and unavailable weather to disappear gracefully, so the clock never presents invented precision.

### C. Build a personal world

**US-12 — Add a place quickly**

As a user, I want to search cities, regions, airports, and timezone abbreviations so I can add a place without knowing its timezone identifier.

**US-13 — Reorder by importance**

As a user, I want to drag places into my preferred order so the people and places I care about most remain at the top.

**US-14 — Remove without fuss**

As a user, I want to remove a saved place directly from its row, with a brief undo opportunity, so maintenance feels effortless.

**US-15 — Choose timezone language**

As a user, I want to switch offsets between “relative to me” and UTC and have that preference persist so the display matches how I think about time.

**US-16 — Preserve my setup**

As a returning user, I want my places, names, order, units, clock format, and view preference restored automatically.

### D. Explore geographically

**US-17 — See saved places on a globe**

As a user, I want to rotate an interactive globe with my saved places marked so their geographic relationships become intuitive.

**US-18 — Focus a place**

As a user, I want to select a city and have the globe rotate to it, showing its local time, weather, and daylight state.

**US-19 — Find any place**

As a keyboard user, I want to search for a city and jump the globe to it without first saving it.

**US-20 — See the living terminator**

As a user, I want the globe’s day/night boundary to match the selected instant so time travel changes the planet, not only the numbers.

### E. Live with it on the Mac

**US-21 — Use it without a mouse**

As a keyboard-oriented Mac user, I want shortcuts for opening, adding, searching, switching views, returning to now, and moving between places.

**US-22 — Leave it open**

As a user with a spare or external display, I want a full-screen Living Clock that moves calmly through my World's places and reflects each featured place's time, daylight, and weather.

**US-23 — Respect accessibility settings**

As a user who enables Reduce Motion, VoiceOver, larger text, or higher contrast, I want the clock to remain understandable and attractive.

**US-24 — Remain useful offline**

As a travelling or disconnected user, I want saved times, dates, daylight calculations, and globe interactions to continue working, with the last weather update clearly marked as stale.

### F. Create and share a World

**US-25 — Create a named World**

As someone whose life spans several groups, I want to create named Worlds such as Family, Toyo, or Clients so each group has a coherent view without becoming one enormous list.

**US-26 — Put people on the map**

As a team member, I want to add a person’s name and city to a World so I understand whose day I am looking at, not merely which timezone it is.

**US-27 — Move between Worlds**

As a user with personal and work contexts, I want to switch Worlds quickly while keeping each World’s people, places, order, and preferred view intact.

**US-28 — Share a World as a link**

As the person who created a World, I want Mondo to create one shareable link to a polished, read-only presentation of that World so I can send it through the standard Mac share sheet without managing separate image and document attachments.

**US-29 — Understand a World before installing**

As a teammate receiving a World in Slack or another service, I want to open its link in an ordinary browser, move between Places and Globe, and explore time so I understand the people, places, light, and value of Mondo before visiting the App Store.

**US-30 — Import without an account**

As a Mondo user, I want to open or paste the shared link in the Mac app and import that World as my own local copy so setup takes seconds and requires no file management, account, team administration, or continuing connection to the sender.

## Product vision: Solar Almanac

These screens show how Meridian can make the people and places in someone’s world feel alive through one coherent visual direction: warm ivory, ink-black typography, solar yellow, storm blue, dusk plum, fine rules, and atmospheric motion. The working name **Meridian** is used only for the design study. The interfaces are not final specifications; they are a shared visual target for product and engineering decisions.

<figure class="product-shot">
  <img src="visuals/01-world-now.png" alt="Meridian world clock showing five cities with local times, weather, date relationships, and daylight lanes." loading="lazy">
  <figcaption><strong>01 — The world now.</strong> Several places, their day relationship, local weather, and daylight state are understandable in one glance. <span>US-01–US-05</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/02-personal-places.png" alt="Meridian My Places editor with personal labels, reordering, local time, and UTC controls." loading="lazy">
  <figcaption><strong>02 — A personal world.</strong> Places can be named for the people and reasons that make them meaningful, then reordered to match the user’s life. <span>US-06, US-12–US-16</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/03-shared-time-travel.png" alt="Meridian future-time view with synchronized cities and a shared time scrubber." loading="lazy">
  <figcaption><strong>03 — One instant, everywhere.</strong> A single scrubber moves every city together while the reference place and route back to Now remain clear. <span>US-07, US-08, US-10</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/04-forecast-atmosphere.png" alt="Meridian forecast view showing rain, clouds, thunderstorms, sunshine, and clear night across five cities." loading="lazy">
  <figcaption><strong>04 — Weather belongs to the moment.</strong> Conditions and atmospheric colour change with the selected time, with forecast state explicitly distinguished from current weather. <span>US-09, US-11</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/05-living-globe.png" alt="Meridian interactive globe centered on the Pacific with saved cities and an accurate day-night boundary." loading="lazy">
  <figcaption><strong>05 — The living globe.</strong> Saved places sit on a geographic expression of the same instant, including the moving day–night terminator. <span>US-17, US-18, US-20</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/06-globe-search.png" alt="Meridian city search over the globe, with Honolulu selected and keyboard commands visible." loading="lazy">
  <figcaption><strong>06 — Jump anywhere.</strong> Search can rotate the globe to an unsaved city, reveal its local context, or add it without leaving the keyboard. <span>US-18, US-19, US-21</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/07-menu-bar-quick-view.png" alt="Meridian compact Mac menu-bar popover with four world clocks, weather, and daylight indicators." loading="lazy">
  <figcaption><strong>07 — Three-second utility.</strong> The essential world view is available from the menu bar without forcing a context switch. <span>US-01–US-05, US-21</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/08-ambient-day.png" alt="Meridian full-screen daytime ambient view with a large Vancouver clock, sun, weather, and four distant cities." loading="lazy">
  <figcaption><strong>08 — Ambient day.</strong> A full-screen composition makes time, weather, and distance useful from across the room. <span>US-22</span></figcaption>
</figure>

<figure class="product-shot product-shot-dark">
  <img src="visuals/09-ambient-night.png" alt="Meridian full-screen nighttime ambient view centered on Tokyo with the moon, city lights, weather, and distant cities." loading="lazy">
  <figcaption><strong>09 — Ambient night.</strong> The same information system becomes a hushed night instrument instead of merely switching to dark mode. <span>US-22</span></figcaption>
</figure>

<figure class="product-shot">
  <img src="visuals/10-accessible-offline.png" alt="Meridian large-text offline state showing live world times, stale weather status, accessibility features, and keyboard shortcuts." loading="lazy">
  <figcaption><strong>10 — Graceful under constraint.</strong> Larger text, keyboard access, VoiceOver, reduced motion, and stale weather are first-class product states. <span>US-21, US-23, US-24</span></figcaption>
</figure>

## Must-have feature set for version 1.0

### Clock and place list

- Native macOS menu-bar app with a data-rich window-style panel.
- Home location or reference timezone shown clearly at the top.
- Five to eight places presented beautifully by default; additional places supported through scrolling.
- City name or custom person/place label.
- Large local time with 12- or 24-hour preference.
- Local calendar date and Today/Tomorrow/Yesterday relationship.
- Offset relative to home, with persistent UTC toggle.
- Search, add, rename, reorder, remove, and undo remove.
- Current local weather condition and temperature.
- Accurate sunrise and sunset for the location and date.
- A 24-hour daylight lane with a sun or moon marker.
- Moon phase reflected when the marker is in nighttime.

### Worlds and sharing

- Create, rename, switch, and delete named Worlds. Keep the private Personal World first, followed by additional Worlds in stable local creation or import order.
- Begin with one private personal World containing only the user's confirmed Home. Lead with a clear **Choose My City** action and require an explicit place-search choice; do not guess from the Mac's timezone or request precise location. Then invite the user to add people and places, with a clear option to continue with Home alone.
- Add people and places by finding their city first, then optionally naming them in that World (for example a person, family role, or office). A single final Add action saves the optional display name, city, IANA timezone, and coordinates together; when the name is blank, the city remains the display name. Email addresses, Slack identities, and employee metadata are not required.
- Preserve each World’s entries, order, home/reference place, and preferred view locally.
- Encode a bounded, versioned internal snapshot containing the World definition but no weather cache, usage history, account identifier, or precise device location.
- Generate one shareable World link through the standard macOS share sheet. Slack is an important destination, not a version 1.0 integration.
- Open that link as a polished, read-only web presentation of the exact World snapshot, with Places and Globe views, synchronized time travel, and a prominent Mondo-for-Mac App Store invitation.
- Let the shared page open that same HTTPS link directly in Mondo through `mondoclock://share/CODE`. Do not expose a document download or make the recipient manage a file.
- Also let a recipient paste the complete shared link from first launch or **File → Open Shared World…**. Resolve, bound, decode, validate, and preview the hosted snapshot before import; explain that it becomes an independent local copy, and handle duplicate names without overwriting an existing World silently.
- Before import, require the recipient to identify their listed place or choose **I'm not listed** and find it. In the imported local copy, that place becomes Home, moves first, anchors initial Globe focus and the Home radar treatment, and makes offsets relative to the recipient.
- When import is a clean installation's first interaction, use the same confirmed place to initialize the protected one-place private `My World` and the personalized imported World. Do not ask the recipient the same home question twice.

### Shared World web presentation

- The page is Mondo's front door and sharing surface, not a browser replacement for the Mac app.
- It presents one immutable World snapshot through the two core views only: the full Places view and the interactive Globe view.
- The ordinary website demo and every Shared World open in Places, regardless of the sender's last-used native view. Globe remains one explicit selection away.
- Places supports row selection and synchronized shared time travel. Globe supports place selection, rotation, zoom, accurate markers, and day/night lighting for the same selected instant.
- Current time, local dates, offsets, relative-day labels, daylight, solar transitions, and globe lighting continue to calculate in the browser from the snapshot's IANA timezones, coordinates, and one selected instant.
- The viewer is read-only. It has no Find Place, Edit Places, World management, Settings, persistence, or Living Clock controls.
- The page always offers the deliberate **Get Mondo for Mac** acquisition actions. The interactive Shared World widget adds no competing app-open CTA; after installation, the recipient can paste the same HTTPS link into Mondo. There is no public World-file download.
- Weather is live, explicitly sourced place-level information obtained from Apple Weather through a narrowly scoped Mondo WeatherKit REST service. It is not stored in the World definition or hosted snapshot.
- The browser never contains a WeatherKit private key, signing key, or reusable provider credential. Responses retain provider timestamps and expiration metadata, refresh conservatively, and distinguish current, forecast, stale, out-of-range, loading, and unavailable states.
- One restrained viewer-level Apple Weather trademark and legal data-sources link satisfies attribution without repeating it in every row. Time, daylight, direct app opening, and Globe behaviour remain complete when weather is unavailable.
- Sharing remains explicit. Before creating the link, Mondo shows exactly which World name, display names, cities, and coordinates will leave the Mac and explains that opening the page may send those shared-place coordinates to Apple Weather through Mondo's weather service.

### Shared time travel

- Dragging any city’s marker changes the selected instant for all places.
- The home/reference line explains the selected instant and its distance from now.
- Current conditions transition to hourly forecast when forecast data exists.
- Clear “Now” action and keyboard shortcut.
- Daylight lanes, dates, globe lighting, greetings, and forecast state all respond to the selected instant.

### Globe

- Graphic, rotatable globe rather than a conventional map.
- High-resolution authored Earth surface with accurate geography and enough texture detail to remain crisp on a Retina display.
- Saved places plotted and labelled without overwhelming the surface.
- Automatic focus animation to the home location on first open.
- Select a saved place to rotate to it and reveal local details.
- Search and jump to an unsaved city.
- Accurate day/night terminator for the selected instant.
- Static nighttime-light texture revealed naturally on the dark side of the terminator.
- Weather may appear in the selected city’s detail, but weather is not visualized across the globe itself.
- Smooth transition between list and globe views.

### Version 1.0 globe decision

The globe communicates **geography, time, daylight, and human presence**. It is not a weather map.

- The planet’s orientation, saved-city positions, daylight boundary, and transition into nighttime must be accurate for the selected instant.
- The surface is Mondo's authored satin-enamel treatment: deep cobalt oceans, turquoise shallows, jade land, apricot deserts, pearl ice, and restrained terrain relief. Colour, terrain-normal, roughness, and night-emission maps are prepared, compressed assets bundled with the application so the globe remains available offline.
- Night emission is warm-tinted historical measured illumination rather than invented settlement data or a claim about current population. Runtime lighting, the moving terminator, material response, and the existing blue atmosphere remain separate from the baked maps.
- The read-only web viewer carries the same recognizable globe identity with optimized derivatives and renderer-appropriate shading. Exact native/web pixel matching is not required.
- The globe does not require or consume live satellite imagery, weather radar, cloud maps, precipitation tiles, or a licensed raster feed.
- WeatherKit continues to supply text and icon conditions for saved or selected cities, but those point forecasts do not alter the globe’s surface.
- Any clouds used for atmosphere would be a restrained artistic texture, not a claim about live conditions. Version 1.0 may omit them entirely if the globe is stronger without them.

### Ambient presentation

- Detachable and resizable main window.
- Full-screen ambient mode with minimal chrome.
- At least one exceptional day palette and one exceptional night palette.
- Typography and animation designed as core product materials, not interchangeable themes.
- Sensible OLED protection, such as subtle periodic positional drift in ambient mode.

### Native behaviour and quality

- Global keyboard shortcut to open or dismiss the clock.
- Useful keyboard controls throughout the panel.
- Local persistence with no account.
- Core clock behaviour works without a network connection.
- Respect Reduce Motion, VoiceOver, system appearance, temperature units, locale, and 12/24-hour preference.
- Low idle CPU use and no continuous network polling while the panel is closed.
- Mac App Store sandbox compliance and WeatherKit attribution.

## Jason Fried’s Omarchy clock: observed ideas and disposition

Jason Fried’s five-minute demonstration is a particularly useful reference because it establishes a coherent 1.0 rather than a long speculative feature list. The following items were observed directly in his August 31, 2026 demo.

| Observed idea | Our disposition | Why |
|---|---|---|
| Menu-bar globe icon tilted to Earth’s approximately 23-degree axial tilt | Consider | A lovely hidden rationale, but icon clarity matters more than literal borrowing. |
| Header states the user’s current place | Must have | Preserves orientation and makes all offsets legible. |
| Globe animates to the current location when opened | Must have | Connects the abstract globe to the user immediately. |
| Saved city rows | Must have | The fastest practical representation of several places. |
| Search and add by city, including keyboard shortcut | Must have | Core setup and daily maintenance. |
| Midnight-to-midnight day lane | Must have, improved | Use real sunrise and sunset rather than a generic fixed daytime span. |
| Yellow sun by day and white moon by night | Must have | Communicates daytime before the time is read. |
| Moon marker reflects the real lunar phase | Must have if visually quiet | Beautiful, informative, and relatively bounded. |
| Hover reveals a time-appropriate greeting in the local language | Consider for 1.0 | Delightful, but requires careful linguistic and regional accuracy. The architecture should allow it. |
| Scrubbing one row updates every city | Must have | This is the core interaction. |
| Greeting changes as the selected time changes | Consider | Worth including only if local greetings make 1.0. |
| Relative-to-home offset and UTC mode | Must have | Serves both ordinary users and UTC-oriented users. |
| Small weather readout beside each city | Must have, expanded | Weather should also affect the visual atmosphere and update to forecast during time travel. |
| Drag to reorder and direct delete | Must have | Expected list management. |
| Rotatable global view | Must have | Makes the product more than a polished timezone list. |
| Click a city on the globe to see its time | Must have | Makes the globe useful, not ornamental. |
| Keyboard search to jump the globe to a city | Must have | Efficient and delightful for exploration. |
| Globe transition physically pushes city rows away | Consider | A strong example of meaningful playfulness; create an original transition with similar craft rather than copying it. |
| Space toggles globe; A or plus adds a city | Must have in spirit | The exact keys can follow Mac conventions, but all primary actions need shortcuts. |
| Local/UTC preference persists across sessions and views | Must have | Prevents repeated configuration. |

## Additional competitive signals

These are useful ideas from existing products, not commitments.

### Strong considerations

- **Person-centred labels** such as “Mum” or “Tokyo office,” seen in Zone Bar and Overlap.
- **Global shortcut and adjustable text size,** as offered by Zone Bar.
- **Subtle haptic ticks while scrubbing** on supported trackpads, as used by World Clock Pro.
- **Copy or share the selected instant** as clean text: “Tuesday at 8:30 AM in Vancouver / Wednesday at 1:30 AM in Tokyo.”
- **A clear stale-weather state** rather than blanking or silently showing old information.
- **Local-only setup and no analytics,** a meaningful trust signal in newer Mac clock utilities.
- **Widgets** for one or several favourite places, but only after the core menu-bar and ambient experiences are excellent.

### Design-quality considerations inspired by Bauhaus Clock

- Custom or carefully modified numerals rather than relying on an untouched system font everywhere.
- Deliberately tuned day and night colour systems.
- Clock movement with physical character rather than generic easing.
- Fine grain, light, shadow, and glow used sparingly to create material presence.
- Pixel-shift protection for long-running ambient mode.
- A one-time purchase and an intentionally small product surface.

## Explicitly out of scope

- Calendar access or calendar display.
- Event creation.
- Meeting scheduling, availability windows, or overlap scoring.
- Video-call links or meeting notifications.
- AI assistant, natural-language planning, summaries, or recommendations.
- Live team workspaces, shared editing, continuous synchronization, roles, permissions, administration, presence, status monitoring, or employee availability.
- Slack OAuth, a Slack app, Slack-directory import, bot commands, or any other Slack API integration in version 1.0.
- A hosted World builder or general-purpose editable web application.
- User accounts, profiles, or a general application backend. M10.6 permits only the approved narrowly scoped opaque-ID immutable-snapshot host and bounded cached WeatherKit REST service for live place-level weather.
- Advertising or behavioural analytics.
- iPhone, iPad, or Apple Watch applications at launch.
- A conventional forecast dashboard with precipitation charts and ten-day forecasts.
- Live or forecast weather visualization on the globe, including satellite clouds, radar, precipitation, or meteorological raster tiles.
- An installable `.saver` screensaver module in the Mac App Store build.
- Subscriptions.

## Light architecture direction

This is a product constraint, not a complete technical design.

### Application shell

- Build natively in Swift and SwiftUI.
- Use SwiftUI `MenuBarExtra` with window style for the menu-bar panel.
- Use a standard SwiftUI window scene for the detachable and ambient experiences.
- Use a small AppKit bridge only where SwiftUI cannot deliver the required panel positioning, window focus, hover, or keyboard behaviour cleanly.
- Provisional deployment target: macOS 15 or later. Re-evaluate a macOS 26-only target only if it produces a materially better product.

### Time model

- Maintain one canonical selected `Date` shared by every surface.
- Use Foundation `TimeZone`, `Calendar`, and locale APIs for timezone and daylight-saving behaviour; do not hand-roll offsets.
- Store canonical IANA timezone identifiers with each saved place.
- Calculate local dates and relative-day labels from the shared selected instant.

### World model and shared snapshots

- Model a World as a stable ID, name, ordered entries, home/reference place, and view preferences. An entry contains a stable ID, display name, city, IANA timezone, and coordinates.
- Keep the active World and shared selected `Date` in one observable app state so the panel, globe, Living Clock, and export renderer never disagree.
- Persist Worlds in the same small local Codable store as the rest of the application. A person or place may appear independently in more than one World.
- Define one versioned, Codable internal snapshot envelope. Treat every hosted response as untrusted data: require the exact service origin and opaque-code shape, bound the response, validate the schema, and present a preview before writing locally.
- Derive the browser presentation, native import preview, and imported local copy from the same immutable validated snapshot so they cannot disagree. Do not register or expose a public World-file type in version 1.0.
- Keep recipient personalization local and explicit. It may reorder entries, change the imported copy's Home and relative-offset preference, or add the recipient's chosen place, but it never mutates the hosted snapshot or creates a continuing sender-recipient relationship.
- Use the standard macOS sharing system for the link. Do not introduce a service-specific Slack SDK.

### Shared World web viewer

- Implement the viewer as a focused web presentation rather than a port of the complete SwiftUI application. It owns no writable World store and exposes only Places and Globe.
- Consume a bounded, versioned, validated web-share envelope derived from the internal World snapshot schema. Resolve it from a short HTTPS link containing a high-entropy opaque identifier for one immutable hosted snapshot. The host must remain a narrow snapshot and weather-authorization service rather than a general application backend.
- Derive the browser presentation, World-specific link-preview metadata, and later imported local copy from the same frozen snapshot. The shared page hands the opaque code to Mondo directly and never offers a file download. Do not fetch live weather for link-preview crawlers.
- Never update an existing shared snapshot when its sender edits the local World. Sharing the revised World creates a new snapshot and link.
- Maintain one selected instant in the browser so Places, daylight lanes, local dates, and Globe lighting remain synchronized during time travel.
- Reproduce the accepted visual system and interaction intent with appropriate web technology; do not attempt to run SwiftUI or ship the Metal renderer to the browser.
- Keep shared Worlds immutable and read-only. The viewer provides no account, editing, synchronization, presence, administration, analytics, or continuing sender-recipient relationship.
- Fetch live place-level weather from Apple Weather through a separately deployed, narrowly scoped WeatherKit REST service. Never ship Apple credentials to the browser or store weather in the World definition.
- Keep the service state limited to expiring immutable World snapshots, bounded abuse counters, and weather response caching. Derive weather coordinates and presentation preferences only from the validated snapshot; enforce entry, request, response, rate, and abuse limits; and return only Mondo's current/hourly weather fields with provider timestamps and expiration metadata.
- Preserve complete time, daylight, Globe, and direct-app handoff behavior when weather is loading, stale, outside the available forecast, or unavailable. Do not invent historical weather or precision beyond the provider window.

### Rendering and motion

- Use SwiftUI `Canvas` and `TimelineView` for clock faces, daylight lanes, celestial markers, and scheduled redraws.
- Build the globe as a small custom Metal renderer hosted in SwiftUI through `NSViewRepresentable` and `MTKView`; do not attempt to construct the high-fidelity globe from ordinary SwiftUI shapes or MapKit.
- Render a sphere mesh with bundled, compressed daytime-surface and static nighttime-light textures. Begin with a 4K texture set and evaluate 8K assets on Retina displays only after measuring memory use, load time, and visible improvement.
- Calculate the day/night terminator in the globe shader from a sun-direction vector derived from the canonical selected `Date`. Time scrubbing updates that vector rather than swapping pre-rendered planet images.
- Use restrained shader effects for atmospheric rim light and the transition into night. The surface should remain authored and legible rather than becoming a photorealistic space simulation.
- Project saved-city latitude and longitude into screen coordinates and render their sharp labels and interaction states as accessible SwiftUI overlays above the Metal view.
- Support drag rotation, smooth focus animation, scroll or trackpad zoom, and hit testing without introducing a general-purpose game engine.
- Render continuously only during direct manipulation or animation. When the globe is still, redraw on meaningful state changes so idle GPU and battery use remain negligible.
- Drive the list, globe lighting, selected-city details, and Living Clock from the same observable world-state model.

### Weather and celestial data

- Use Apple WeatherKit for current conditions and hourly forecasts.
- Treat WeatherKit as place-level information for clock rows and selected-city details, not as a source for a global weather layer.
- Cache weather per location and avoid refreshing while the product is closed or inactive.
- A provisional refresh policy is 20–30 minutes for current conditions, with explicit refresh when the user reopens after a stale interval.
- Preserve the last successful weather response for offline use and label it when stale.
- Use WeatherKit’s required Apple Weather attribution and legal link.
- Derive sunrise, sunset, and forecast availability from WeatherKit where available; keep astronomical calculations isolated behind a service boundary so behaviour can be verified independently.

### Living Clock scene system

- Keep the operational Places, compact-panel, and Globe backgrounds stable. Weather-reactive environmental treatment belongs only to Living Clock.
- Classify the featured place into ten bounded visual weather families—clear, partial cloud, overcast, low visibility, wind, rain, storm, snow, ice or wintry conditions, and extreme heat—and combine them with day, twilight, and night for a 30-state scene catalogue. Map all 34 WeatherKit conditions explicitly to one family or, only for unknown future values and unavailable weather, to a neutral solar-phase fallback.
- Preserve the selected **C — Deep Vapour** clear-day, rainy-twilight, and cloudy-night proofs as the visual anchors for clear/day, rain/twilight, and overcast/night. Extend their shared cinematic language across the remaining 27 scenes; do not regenerate the anchors merely to begin the larger catalogue. The complete 1672×941 catalogue is accepted for V1 after native crop, contrast, performance, and bundle verification. During M11, inspect it on final target displays and prepare faithful higher-resolution versions only if the visible improvement justifies the added bundle cost.
- Begin with approved full-bleed static scenes. Full-window background masters are opaque; transparency is reserved for independently composited atmospheric or celestial overlays.
- Treat local looping video as an optional refinement, not a prerequisite. Prove clear day, rainy twilight, and cloudy night first; keep the approved still as each video's poster, loading, failure, and Reduce Motion presentation.
- Keep generated scene assets free of text and interaction. Render all times, weather, place names, controls, and accessibility semantics as native interface content above them.
- Use an aspect-fill presentation with composition-safe overscan and an authored focal point so one scene remains intentional from the supported compact window through full screen.
- Advance the featured place every 60 seconds by default using a restrained dissolve rather than a literal slide. Provide manual previous/next navigation and clear position context that remains understandable with large Worlds.
- Pause automatic advance while the user is interacting or exploring time. Pause all motion when the Living Clock is hidden or inactive; do not introduce an independent weather-refresh loop.
- Respect Reduce Motion, Reduce Transparency, increased contrast, and reduced-flashing preferences. Lightning or similar flashes must disappear when reduced flashing is requested, and no essential state may depend on motion or colour.
- Bundle accepted imagery and video locally. Living Clock never performs runtime AI generation or downloads presentation media.

### Local data and privacy

- Persist Worlds, saved places, and preferences locally using a small Codable store and `AppStorage`; a database is unnecessary for 1.0.
- The native app requires no account or general application backend. The approved shared-link exception is a narrowly scoped immutable-snapshot service addressed by opaque bearer identifiers, coupled to one bounded cached WeatherKit REST capability. It stores no editable Worlds, profiles, presence, synchronization, or continuing sender-recipient relationship.
- Do not require precise location. The user can choose a home city manually; optional location permission may be offered only as a convenience.
- Native-app network access should be limited to WeatherKit, any Apple-provided location lookup needed for explicit city search, and the explicit creation or opening of a shared World link.
- Sharing is always an explicit user action. The preview must show exactly which World name, display names, cities, and coordinates will leave the Mac and disclose that the recipient's page may request Apple Weather for those shared coordinates through Mondo's service.

### Distribution

- Sandboxed Mac App Store application.
- Paid upfront; provisional price target is **US$19.99**, subject to positioning and beta feedback.
- Treat the shared World link as the version 1.0 acquisition surface: it opens without installation, demonstrates the exact World through Places and Globe, and leads prominently to the Mac App Store.
- After installation, let the same HTTPS link be pasted into the clean-launch/shared-import flow. Do not expose a document download, public file association, or backward-compatibility path for the unused provisional format.
- Keep direct Slack support out of version 1.0; ordinary links and the standard macOS share sheet are sufficient.
- Full-screen Living Clock ships in the App Store app.
- The version 1.0 Living Clock may ship with the complete static scene catalogue if generated-video quality, bundle size, power use, or looping does not meet the release bar; video is an enhancement over the same approved scene contract, not a separate product promise.
- A true screensaver plug-in, if ever pursued, would be a separately distributed and notarized direct-download product.

## Version 1.0 quality bar

The product is not ready merely when every feature exists. Version 1.0 should meet these experience conditions:

- Opening the panel feels immediate.
- Every displayed time remains correct through daylight-saving transitions and date boundaries.
- Scrubbing is smooth and all representations remain synchronized.
- The interface is fully usable with keyboard and VoiceOver.
- The clock remains useful without weather or connectivity.
- Idle CPU and network activity are negligible.
- Nothing looks like a generic settings dashboard or forecast app.
- The default composition is good enough that most users never need to customize its appearance.
- The Living Clock is beautiful enough to serve as the product’s primary marketing demonstration.
- A new user understands that Mondo is about the people and places they care about, not merely timezone conversion.
- A shared World link opens reliably in current desktop browsers, represents the intended immutable World, and remains understandable at ordinary laptop sizes.
- Its Places and Globe views share one selected instant, present current/hourly Apple Weather honestly when available, remain useful without weather, and expose no editing or persistence affordances.
- The App Store invitation is prominent without obscuring the World, and the same shared link opens or pastes into a clean Mondo installation and imports the matching snapshot faithfully.
- An exported World imports faithfully on a clean installation without an account, hidden network dependency, or silent overwrite.
- First launch never persists the five-place development seed. Ordinary onboarding creates a one-place private `My World` only after Home confirmation; import-led onboarding creates that private World and the independent imported copy from one recipient choice.

## Open product decisions

The default-surface and first-run home-city decisions are resolved in the decision log: Mondo opens from its menu-bar panel, while first run requires the person to choose their city explicitly without location permission or a timezone-derived shortcut.

1. Should the menu-bar item show only an icon, local time, or one chosen remote time?
2. How many visual systems should launch with 1.0: one adaptive system or several authored palettes?
3. Should multilingual local greetings earn a place in 1.0, or follow once linguistic quality can be assured?
4. The final native handoff is `mondoclock://share/<code>` from `https://mondoclock.com/s/<code>`.
5. Should a second import of the same World offer replacement, duplication, or an explicit merge—and can version 1.0 remain snapshot-only by supporting only the first two?
6. Should sharing the selected instant separately from a World be a 1.0 feature or a small follow-up?
7. Is macOS 15 compatibility worth the additional design constraints, or should the app be intentionally macOS 26-native?
8. The final product name is **Mondo Clock**; final application-icon production remains an M11 release task.
9. What retention, expiry, revocation, and deletion promise should users see for immutable hosted World links?
10. After version 1.0, is there evidence that locally bundled loops materially improve Living Clock enough to justify their download size and energy cost? Version 1.0 ships the complete static scene system with restrained native transitions.

## Reference sources

- [Jason Fried’s Omarchy world clock demonstration](https://x.com/jasonfried/status/2094225265069379678)
- [DHH’s announcement that the clock is intended for Omarchy 4.1](https://x.com/dhh/status/2094286817910501779)
- [Bauhaus Clock](https://bauhausclock.com/)
- [Apple: MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra)
- [Apple: WeatherKit](https://developer.apple.com/weatherkit/)
- [Apple: TimeZone](https://developer.apple.com/documentation/foundation/timezone)
- [Apple: Mac App Store review requirements](https://developer.apple.com/app-store/review/guidelines/)
- [Zone Bar](https://sindresorhus.com/zone-bar)
- [Dato](https://sindresorhus.com/dato)
- [Overlap](https://apps.apple.com/us/app/overlap-world-clock/id1516950324?platform=mac)
- [World Clock Pro](https://worldclock.pro/mac)
- [Elsewhen](https://apps.apple.com/us/app/elsewhen-menu-bar-world-clock/id6787928976?mt=12)
