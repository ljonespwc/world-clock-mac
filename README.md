# World Clock for Mac

Private product and engineering repository for a native macOS world clock with portable, shareable Worlds. The provisional display name is **Meridian**; durable technical names remain `world-clock-mac` and `WorldClock`.

## Current status

Product definition, the two-machine development environment, and M1 through M10 are accepted and complete: the Metal globe proof, application foundation, world-now clock experience, shared time travel, personal place management and search, the integrated living globe, the local-foundation architecture review, place-level WeatherKit, native Mac interaction, the final globe marker and deep ink background treatment, the adaptive Living Clock, local snapshot-based Worlds sharing, and the accessibility, offline-behaviour, and quality pass. M10.5 visual identity and interaction refinement is in progress as the single current milestone. M10.6 shared World web viewer and link distribution follows, then M10.7 Living Clock scenes and featured-place rotation, before M11 App Store release-candidate work; see `CHECKLIST.md`, `docs/m10-review.md`, and `docs/m10-5-design-refinement.md`.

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
