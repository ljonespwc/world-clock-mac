# World Clock Decision Log

Durable decisions for the product and its development environment. The product brief remains authoritative for detailed scope.

## 2026-08-31 — Naming

- Private repository: `ljonespwc/world-clock-mac`.
- Xcode project and target: `WorldClock`.
- Provisional customer-facing display name: `Meridian`.
- The repository and code target remain neutral if the display name changes.

## 2026-08-31 — Development environment

- Hooli is the dedicated native build host.
- Native work runs under the separate standard macOS user `clockdev` at `/Users/clockdev/Developer/world-clock-mac`.
- The personal Mac remains the Codex control, documentation, review, and publishing machine, with a checkout at `/Users/lancejones/projects/world-clock-mac`.
- Xcode, Derived Data, signing credentials, platform components, and build artifacts stay on Hooli.
- SSH is the normal development path. Screen Sharing with one virtual display is used for visual inspection and private GUI prompts; High Performance is preferred when available and useful.
- Gavin and OpenClaw remain outside the initial build loop. Any later testing role must be constrained and must not receive signing credentials or direct access to the `clockdev` working tree.

## 2026-08-31 — Development access and toolchain isolation

- The personal Mac connects to the World Clock account with the dedicated SSH alias `hooli-clockdev`; `ssh hooli` remains the separate `lanceclone` operational connection.
- Hooli accesses only this private repository through a repository-scoped GitHub deploy key. Personal GitHub credentials are not copied to Hooli.
- Xcode 26.6 is installed system-wide, but `/Users/clockdev/.zshenv` sets `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` only for `clockdev`.
- Hooli’s base command-line tool selection remains `/Library/Developer/CommandLineTools` so Gavin’s environment is not changed.
- Install and use only macOS development support for version 1.0. Mobile, Watch, TV, and Vision simulators and the optional predictive-code model are omitted.
- Run native builds and tests with reduced process priority.

## 2026-08-31 — Platform and distribution

- Native Swift and SwiftUI Mac application.
- Provisional minimum deployment target: macOS 15 on Apple silicon.
- Mac App Store distribution with a paid-upfront model.
- No iPhone, iPad, Apple Watch, Apple TV, or Vision Pro targets in version 1.0.

## 2026-08-31 — Globe rendering

- The globe is a custom Metal renderer hosted in SwiftUI through `NSViewRepresentable` and `MTKView`.
- Begin with bundled compressed 4K daytime and static nighttime-light textures; evaluate 8K only after measuring visible benefit and resource cost.
- Derive the day/night terminator from the shared selected instant and a shader sun-direction vector.
- Render accessible city labels and interaction state as sharp SwiftUI overlays.
- Redraw continuously only during manipulation or animation.
- Do not introduce Unity or another general-purpose game engine.

## 2026-08-31 — Globe scope

- The globe communicates geography, time, daylight, and human presence.
- It does not visualize live or forecast weather.
- No satellite feed, radar, precipitation tiles, cloud maps, or licensed meteorological raster service is required.
- WeatherKit remains place-level information for saved-city rows and selected-city details.
