# World Clock Working Agreements

This repository is the canonical home for the World Clock for Mac product and implementation.

## Sources of truth

- Read `README.md`, `CHECKLIST.md`, `docs/product-brief.md`, `docs/decision-log.md`, and `docs/development-runbook.md` before product or implementation work.
- `docs/product-brief.md` is the product source of truth.
- `docs/decision-log.md` records durable decisions made across Codex tasks.
- `CHECKLIST.md` records milestone progress and the single next implementation target.
- `docs/development-runbook.md` records the non-secret personal-Mac/Hooli operating procedure.
- Treat visual studies as direction, not pixel-perfect implementation specifications.

## Development boundary

- The personal-Mac checkout at `/Users/lancejones/projects/world-clock-mac` is the Codex control and documentation workspace.
- The Hooli checkout at `/Users/clockdev/Developer/world-clock-mac` is the native build and execution workspace.
- Do not install Xcode, create Derived Data, run native builds, or add Apple signing material on the personal Mac.
- Run Xcode builds and tests on Hooli as `clockdev`. Do not build from Gavin's `lanceclone` account.
- Use Screen Sharing only for native visual inspection, interactive Xcode work, and private Apple-account or signing prompts. Prefer SSH for routine coding and verification.
- Pull or fetch before remote work and preserve uncommitted changes in either checkout.

## Scope and safety

- Keep the app native Swift and SwiftUI. The globe is a focused MetalKit component hosted inside SwiftUI.
- Do not add a backend, user accounts, analytics, AI, calendar access, meeting features, or global weather layers unless the product brief is explicitly changed.
- Version 1.0 Worlds are named local collections shared as explicit snapshot files and preview images. Do not turn them into live workspaces, synchronization, presence, team administration, or a Slack API integration.
- Never commit Apple credentials, signing certificates, provisioning material, SSH private keys, `.env` files, here.now credentials, Xcode user data, Derived Data, or build artifacts.
- Keep changes simple, scoped, reversible, and suitable for a solo developer.

## Documentation publishing

- Build the site with `./scripts/build-doc-site.sh`.
- Publish the generated `.build/site/` folder using the local here.now skill and the existing permanent slug `sturdy-cipher-2f5s`.
- Verify the live page after publishing; a successful upload alone is not completion.
