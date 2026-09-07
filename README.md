# World Clock for Mac

Private product and engineering repository for **Meridian**, a native macOS world clock with portable, shareable Worlds. Durable technical names remain `world-clock-mac` and `WorldClock`.

## Current status

Product definition, the two-machine development environment, and M1 through M10.7 are accepted and complete: the functional native product, its accessibility and quality foundation, Meridian's complete visual system, the read-only Shared World service and browser viewer, and the 30-scene Deep Vapour Living Clock. M10.6 uses a minimal Vercel and Supabase service for immutable short-link snapshots, live WeatherKit presentation, and the native Create Link / Preview / Copy / Share flow. M11's first bounded slice is implemented, verified, and native-reviewed: explicit Home selection, optional person/place naming during search, recipient-personalized imports, direct shared-link opening and paste-to-import, and a visible Settings quit action. Final interactive-web feedback and deployment remain open before this cross-surface slice closes. M10.7 ships as a static V1 experience with 60-second saved-place rotation, direct selection, a restrained native dissolve, and an honest neutral fallback. The remaining M11 release-candidate work stays separately gated. See `CHECKLIST.md`, `docs/m10-6-web-execution-contract.md`, `docs/m10-6-review.md`, `docs/m10-7-visual-production-contract.md`, `docs/m10-7-review.md`, `docs/m11-onboarding-review.md`, and `docs/decision-log.md`.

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
