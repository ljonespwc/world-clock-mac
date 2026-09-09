# World Clock for Mac

Private product and engineering repository for **Mondo Clock**, a native macOS world clock with portable, shareable Worlds. The installed application is **Mondo**; durable technical names remain `world-clock-mac` and `WorldClock`.

## Current status

Product definition, the two-machine development environment, and M1 through M10.7 are accepted and complete: the functional native product, its accessibility and quality foundation, Mondo's complete visual system, the read-only Shared World service and browser viewer, and the 30-scene Deep Vapour Living Clock. M10.6 uses a minimal Vercel and Supabase service for immutable short-link snapshots, live WeatherKit presentation, and the native Create Link / Preview / Copy / Share flow. M11's Home-selection, recipient-personalization, Mondo identity, direct-link, source-audit, Shared World weather-hardening, private distribution-signing, Organizer-validation, signed-runtime, Living Clock release-package, and final-screenshot slices are complete. The minimal public Privacy and Support pages are deployed and technically verified, and a field-by-field App Store package is prepared. Signed TestFlight build `1.0 (2)` passed Lance's personal-Mac review; the final post-TestFlight interaction correction is prepared as source build `1.0 (3)` for one last archive, TestFlight pass, App Store build replacement, and separately authorized submission. See `CHECKLIST.md`, `docs/m11-app-store-package.md`, `docs/m11-distribution-readiness.md`, `docs/m11-release-code-audit.md`, and `docs/decision-log.md`.

## Start here

- [`CHECKLIST.md`](CHECKLIST.md) — durable milestone tracker, current next step, acceptance gates, and the prompt for the next Codex task.
- [`docs/product-brief.md`](docs/product-brief.md) — canonical product brief, user stories, feature scope, visual studies, and light architecture.
- [`docs/decision-log.md`](docs/decision-log.md) — durable decisions that should survive across Codex tasks.
- [`docs/development-runbook.md`](docs/development-runbook.md) — non-secret SSH, Hooli, Xcode, Git, Screen Sharing, and credential-boundary operating guide.
- [`AGENTS.md`](AGENTS.md) — working agreements and the personal-Mac/Hooli development boundary.

## Environments

- **Personal Mac:** Codex project, documentation, source review, Git operations, and here.now publishing.
- **Hooli:** Xcode installation, compilation, tests, native execution, signing, and visual inspection through Screen Sharing.
- **GitHub:** canonical shared history at `ljonespwc/world-clock-mac`.

The local checkout on the personal Mac is `/Users/lancejones/projects/world-clock-mac`. The Hooli checkout is `/Users/clockdev/Developer/world-clock-mac`.

## Documentation site

Build the static documentation site with:

```sh
./scripts/build-doc-site.sh
```

The generated site is written to `.build/site/` and is intentionally not committed.
