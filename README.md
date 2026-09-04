# World Clock for Mac

Private product and engineering repository for **Meridian**, a native macOS world clock with portable, shareable Worlds. Durable technical names remain `world-clock-mac` and `WorldClock`.

## Current status

Product definition, the two-machine development environment, and M1 through M10.5 are accepted and complete: the functional native product, its accessibility and quality foundation, and Meridian's complete visual and interaction system. M10.6 shared World web viewer and link distribution is in progress under a fenced local-web execution contract; native integration, transport selection, and deployment have not begun. A quarantined M10.7 three-family visual proof may run in parallel, but M10.7 implementation remains gated behind M10.6. M11 App Store release-candidate work follows; see `CHECKLIST.md`, `docs/m10-6-web-execution-contract.md`, `docs/m10-7-visual-production-contract.md`, and `docs/decision-log.md`.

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
