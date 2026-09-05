# World Clock for Mac

Private product and engineering repository for **Meridian**, a native macOS world clock with portable, shareable Worlds. Durable technical names remain `world-clock-mac` and `WorldClock`.

## Current status

Product definition, the two-machine development environment, M1 through M10.5, and M10.7 are accepted and complete: the functional native product, its accessibility and quality foundation, Meridian's complete visual system, and the 30-scene Deep Vapour Living Clock. M10.6 shared World web-viewer and link-distribution work has resumed and remains the single current milestone. Its local viewer and live WeatherKit path are under review; the approved satin-enamel globe is integrated and verified in both native Meridian and the isolated web candidate, but M10.6 transport, remaining viewer refinements, deployment, and acceptance remain open. M10.7 ships as a static V1 experience with 60-second saved-place rotation, direct selection, a restrained native dissolve, and an honest neutral fallback. M11 will inspect the accepted 1672×941 scenes on final target displays and prepare higher-resolution versions only if the visible benefit justifies the bundle cost. Video motion is deferred beyond V1. M11 has not begun; see `CHECKLIST.md`, `docs/m10-6-web-execution-contract.md`, `docs/m10-7-visual-production-contract.md`, `docs/m10-7-review.md`, and `docs/decision-log.md`.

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
