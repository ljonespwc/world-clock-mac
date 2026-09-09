# M11 Build 2 review

Date: September 8, 2026

Status: Accepted after Lance's hands-on visual and interaction review and final native verification. This checkpoint records the accepted source before the signed archive, TestFlight upload, or App Store build replacement.

## Candidate boundary

Build 2 makes one coherent late-V1 correction:

- Finder launch and Dock reopen show the main Places/Globe window.
- The menu-bar item still opens the compact panel.
- Living Clock is a top-centred `1440 × 330` strip rather than a large destination window.
- Home remains first. Up to six complete place cards are visible; chevrons page through additional places without reordering them.
- Each card shows local time, `TODAY`/`TOMORROW` plus its actual local date, temperature and condition, daylight phase, and the next sunrise or sunset.
- The selected card owns the background scene and uses one complete bright blue-violet outline across every scene rather than a detached or phase-changing underline. The calm 60-second rotation remains. Cards are passive readouts while Forecast is closed; opening Forecast makes them direct place selectors because that action then updates the visible forecast.
- **Forecast** toggles a 600-point tray below the Living Clock, keeping its top edge fixed and updating immediately with the selected card. The normal presentation fits current details, the next 12 hours, and seven daily forecasts without a vertical scrollbar; short displays and accessibility sizing retain scrolling as a fallback. Automatic place rotation pauses while the tray is open. Existing weather readouts elsewhere in Mondo continue to open the focused weather window.
- Forecast headings keep the Living Clock's person-first identity on one line—for example, `ETHAN (AVEIRO)`—with the full local date alone beneath it. Coming Days labels its aligned `PRECIP.`, `LOW`, and `HIGH` columns so the percentages and temperature pairs are immediately legible.
- One weather-scene canvas is pre-sized for the strip and forecast tray, then clipped to the compact window while the tray is closed. Opening or closing the tray therefore reveals more of the same fixed artwork without recropping or moving it. Changing places keeps the existing tray stationary and crossfades only its contents.
- Time travel selects the applicable hourly reading and local daily range. A moment outside WeatherKit's available forecast range is labelled unavailable rather than borrowing live conditions, while the background remains in the modern 30-scene system using the appropriate day, twilight, or night clear plate. The retired procedural Sun/Moon renderer, drift code, and 3.5 MB of obsolete assets are no longer compiled or bundled.
- Card content uses symmetric vertical padding in a fixed-height centred layout. The active outline and glass-state transition complete in a crisp 0.16 seconds independently of the calmer 1.2-second weather-scene dissolve.
- The Living Clock Forecast control and the expanded-window World selector suppress the stray square AppKit focus surround while retaining keyboard focus and accessibility semantics.
- The title block, place cards, overflow chevrons, Forecast control, and conditional Return to Now control use compact scene-aware dark glass: stronger over daylight and lighter over twilight/night. Their white type remains legible across bright, grey, and dark scene plates without dimming the full weather image.

The forecast reuses the existing `WeatherCoordinator`, current cache, unit preference, and one canonical selected instant. It does not add another polling loop, weather attribution surface, severe-weather alert system, account, backend, or World mutation.

## Automated verification

- Focused Living Clock, weather, cache, and presentation suite: 53 passed.
- Focused responsive strip, paging, and forecast-geometry suite after final sizing correction: 29 passed.
- Focused Globe animation rerun after suppressing automatic launch UI in XCTest: passed.
- Complete Debug suite: 200 passed, 0 failed.
- Clean universal Release with Swift warnings treated as errors: succeeded; `x86_64 arm64`.
- Release metadata: `1.0 (2)`.
- Settled daylight-strip sample on Hooli: `0.0%` CPU and about `113 MB` RSS.
- `git diff --check`: clean in both checkouts.

The sole Release log warning is Xcode's expected App Intents metadata-extraction skip because Mondo does not link App Intents.

## Hands-on gate

1. Launch Mondo from Finder, close its windows without quitting, then click the Dock icon; the main Places/Globe window should appear each time.
2. Click the menu-bar globe; the compact panel should still appear rather than the main window.
3. Open Living Clock. Confirm the `1440 × 330` strip opens wide near the top, its title block aligns with the first card, and it resizes without clipped or wrapped cards.
4. Check several places across date boundaries. Confirm each card's local time, `TODAY`/`TOMORROW`, calendar date, weather, daylight/night/twilight wording, and next sunrise/sunset agree.
5. In a World with more than six places, use both chevrons. Home must stay first, saved order must not shuffle, and the selected outline/background must stay synchronized.
6. With Forecast closed, confirm cards remain readable but do not respond as controls; wait through one automatic rotation and confirm its full-card outline changes crisply while the scene dissolves calmly. Open Forecast, click several cards, and confirm the scene and forecast follow the selection and an off-page selected place is brought into view.
7. Toggle **Forecast** open and closed several times. Confirm the same Living Clock window grows downward without moving its top edge, switching cards updates the open tray, and current detail, horizontal hourly forecast, daily forecast, units, and Retry/unavailable behavior remain complete. Confirm personal entries use `NAME (CITY)` above a separate full local date, city-only entries do not duplicate their city, and Coming Days aligns every percentage and temperature under `PRECIP.`, `LOW`, and `HIGH`. At the normal size, confirm Lance, Tina, Connor, and other complete-weather entries do not produce a vertical scrollbar; on a deliberately short display, confirm the capped tray remains vertically scrollable. Confirm a weather readout elsewhere still opens the focused weather window.
   The upper scene must not shift or recrop, and changing cards must not slide competing forecast trays through one another. While exploring a moment outside the available WeatherKit forecast, confirm the tray says the forecast is unavailable and the background remains a modern phase-appropriate scene—never the retired standalone moon or sun.
8. Move focus away from and back to the main window after using its World selector, and do the same after using Living Clock's Forecast control. Neither control should acquire a square blue system focus surround.
9. Select places with bright daylight, grey/overcast, twilight, and night scenes. Confirm the title block, cards, chevrons, Forecast, and Return to Now remain plainly legible without a full-window dark veil.
10. Use keyboard navigation and VoiceOver through the strip, chevrons, Forecast tray, hourly items, and daily rows; also check Reduce Motion and larger text.

Lance accepted this gate after testing the revised Living Clock and its final interaction and contrast refinements. The remaining release work is the signed `1.0 (2)` archive, Organizer validation, TestFlight upload/pass, App Store build replacement, and any necessary Living Clock screenshot replacement.
