# World Clock for Mac

Private product and engineering repository for a native macOS world clock. The provisional display name is **Meridian**; durable technical names remain `world-clock-mac` and `WorldClock`.

## Current status

Product definition and development-environment setup. The first implementation milestone is a standalone SwiftUI window containing the Metal globe proof.

## Start here

- [`docs/product-brief.md`](docs/product-brief.md) — canonical product brief, user stories, feature scope, visual studies, and light architecture.
- [`docs/decision-log.md`](docs/decision-log.md) — durable decisions that should survive across Codex tasks.
- [`AGENTS.md`](AGENTS.md) — working agreements and the personal-Mac/Hooli development boundary.

## Environments

- **Personal Mac:** Codex project, documentation, source review, Git operations, and here.now publishing.
- **Hooli:** Xcode installation, compilation, tests, native execution, signing, and visual inspection through Screen Sharing.
- **GitHub:** canonical shared history at `ljonespwc/world-clock-mac`.

The local checkout on the personal Mac is `/Users/lancejones/projects/world-clock-mac`. The intended Hooli checkout is `/Users/clockdev/Developer/world-clock-mac`.

## Documentation site

Build the static documentation site with:

```sh
./scripts/build-doc-site.sh
```

The generated site is written to `.build/site/` and is intentionally not committed.
