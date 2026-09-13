# World Clock Development Runbook

This is the non-secret operational guide for working across the personal Mac and the Hooli build host. It records the verified setup without storing passwords, private keys, Apple credentials, or signing material.

## Environment map

| Role | Account and path | Purpose |
|---|---|---|
| Codex control workspace | `/Users/lancejones/projects/world-clock-mac` on the personal Mac | Product documentation, source control, review, and here.now publishing |
| Native development workspace | `/Users/clockdev/Developer/world-clock-mac` on Hooli | Xcode builds, tests, native execution, and visual QA |
| Private GitHub repository | `ljonespwc/world-clock-mac` | Canonical shared Git history |

Hooli project work always runs as the standard macOS user `clockdev`. The `lanceclone` account belongs to Gavin/OpenClaw operations and is not the World Clock build account.

## Start-of-task checks

Begin every implementation task from the personal-Mac checkout:

```sh
cd /Users/lancejones/projects/world-clock-mac
git status --short --branch
git fetch --prune origin
```

Then inspect the Hooli checkout before changing or synchronizing anything:

```sh
ssh hooli-clockdev '
  cd /Users/clockdev/Developer/world-clock-mac &&
  git status --short --branch &&
  git fetch --prune origin
'
```

If either checkout contains unexpected changes, stop and preserve them. Do not overwrite, reset, clean, or pull through them.

Compare the two commits when chronology matters:

```sh
git rev-parse HEAD
ssh hooli-clockdev 'cd /Users/clockdev/Developer/world-clock-mac && git rev-parse HEAD'
```

## SSH access

The personal Mac has two persistent SSH aliases:

- `ssh hooli-clockdev` — the normal World Clock connection as `clockdev`.
- `ssh hooli` — the existing `lanceclone` operational connection. Use it only for read-only host diagnosis or an explicitly authorized administrator task, never for World Clock builds.

The `clockdev` alias uses a dedicated personal-Mac key. Hooli uses a repository-scoped, write-enabled GitHub deploy key for this private repository. Private key files remain in their users’ `.ssh` directories and must never be printed, copied into the project, or committed.

Verify both connection boundaries without exposing key material:

```sh
ssh hooli-clockdev 'printf "user=%s host=%s\n" "$(id -un)" "$(hostname)"'
ssh hooli 'printf "user=%s host=%s\n" "$(id -un)" "$(hostname)"'
```

The expected users are `clockdev` and `lanceclone`, respectively.

## Xcode isolation

Verified setup snapshot on 2026-08-31:

- Hooli: Apple silicon running macOS 26.3.
- Xcode: 26.6, build 17F113, installed in `/Applications/Xcode.app` from the Mac App Store.
- Swift: 6.3.3.
- Metal Toolchain: 17F109, installed through Xcode's component manager for M1 shader compilation.
- Installed development scope: macOS only. iPhone, Watch, TV, and Vision simulators and the optional predictive-code model were not installed.
- M6 live-service validation added a private Apple Development certificate and Xcode-managed provisioning profile to `clockdev`'s local keychain/account state. Neither is repository state and neither may be printed, copied, synchronized, or committed.

Xcode is installed system-wide, but its command-line selection is scoped to `clockdev` through `/Users/clockdev/.zshenv`:

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
```

This is intentional. Under `clockdev`, `xcodebuild` resolves to Xcode 26.6. Without that override, Hooli retains `/Library/Developer/CommandLineTools`, preserving Gavin’s existing command-line environment. Do not replace this with a system-wide `sudo xcode-select --switch`.

Verify the toolchain:

```sh
ssh hooli-clockdev '
  printf "DEVELOPER_DIR=%s\n" "$DEVELOPER_DIR"
  xcodebuild -version
  xcodebuild -checkFirstLaunchStatus
  xcrun swift --version
  printf "base-selection="
  env -u DEVELOPER_DIR xcode-select -p
'
```

Expected results include Xcode 26.6, Swift 6.3.3, and a base selection of `/Library/Developer/CommandLineTools`.

Run native builds and tests at reduced priority so an unusually large compile does not interfere with Gavin:

```sh
ssh hooli-clockdev '
  cd /Users/clockdev/Developer/world-clock-mac &&
  nice -n 10 xcodebuild ...
'
```

Replace `...` with the project, scheme, configuration, destination, and action required by the current milestone. Do not install mobile simulators unless the product scope changes.

## Canonical Hooli review app

Lance should never have to choose among Xcode or milestone build products in Finder. Before handing a native milestone to Lance for Screen Sharing review:

- Quit every running `Mondo` process and verify its executable path rather than assuming the visible menu-bar icon belongs to the newest build.
- Copy the exact verified review bundle to `/Users/clockdev/Applications/Mondo Review.app`, replacing the previous review copy only after the new bundle has passed its required build, signature, entitlement, and source-version checks.
- Launch that explicit Applications-path bundle and confirm it is the only running `Mondo` process and the only World Clock, Meridian, or Mondo bundle returned by Spotlight outside the Trash.
- Keep ordinary Derived Data and `.build` products internal. Do not ask Lance to launch an app from a random Derived Data path or leave milestone-named Derived Data products indexed as public-looking apps.
- State whether the installed review app is signed or unsigned and which live services are expected to work. Signing certificates, team identifiers, provisioning profiles, and account state remain private to Hooli and must not be copied or committed.

The canonical review bundle is disposable operational state, not a repository artifact. Never commit or synchronize it to the personal Mac.

## Git synchronization

The personal-Mac origin uses authenticated HTTPS. The Hooli origin uses its repository-scoped SSH deploy key. Both point to the same private GitHub repository.

After a reviewed change is committed and pushed from the personal Mac, fast-forward Hooli:

```sh
ssh hooli-clockdev '
  cd /Users/clockdev/Developer/world-clock-mac &&
  git pull --ff-only origin main &&
  git status --short --branch
'
```

Use `--ff-only`; never resolve an unexpected remote divergence by resetting or deleting work. End an approved milestone with both checkouts clean and on the same commit.

## Screen Sharing

Use SSH for routine work. Use Screen Sharing only for running-app inspection, animation and window-behaviour judgment, interactive Xcode work, or private Apple and signing prompts.

There are two distinct user sessions on Hooli:

- `lanceclone` — Gavin/OpenClaw’s main desktop.
- `clockdev` — the isolated World Clock desktop.

To open the World Clock desktop from the personal Mac:

1. Open the macOS Screen Sharing app.
2. Start a new connection with Command-N.
3. If `Hooli.local` reopens the existing Lance session, obtain the current configured host address without committing it:

   ```sh
   ssh -G hooli-clockdev 2>/dev/null | awk '/^hostname / {print $2; exit}'
   ```

4. Connect Screen Sharing to that address.
5. Authenticate as the registered user `clockdev`.
6. When told Lance is using the display, choose **Login as yourself: clockdev**, not **Ask for permission to view the display**.
7. Prefer High Performance with one virtual display when available and useful; Standard is acceptable for ordinary inspection.

Never log out, restart, or shut down the `lanceclone` session as part of World Clock work. Closing either Screen Sharing window only disconnects the viewer and is safe; SSH and remote processes continue.

## Credentials and signing

- Passwords, Apple Account credentials, two-factor codes, SSH private keys, signing certificates, provisioning profiles, and here.now credentials never enter the repository or chat.
- Lance handles private authentication directly in Screen Sharing.
- Private development and App Store distribution signing are configured only in `clockdev`'s Hooli keychain and Xcode account state. The repository project stays manual and unsigned, with no developer team, automatic-signing selection, certificate identity, or provisioning-profile value.
- The explicit App ID is `com.lancejones.WorldClock`. WeatherKit must be enabled for it in the Apple Developer portal under both **App Capabilities** and **App Services**. If App Services changes, refresh or regenerate the Xcode-managed profile before rebuilding so the embedded profile carries `com.apple.developer.weatherkit = true`.
- The repository preserves `WorldClock/WorldClock.entitlements` with the WeatherKit entitlement. The certificate and profile remain in Hooli's private keychain/account state.
- M11's first signed `1.0 (1)` Organizer archive and App Store validation pass are recorded in [`m11-distribution-readiness.md`](m11-distribution-readiness.md). Signed runtime regression, beta, metadata completion, and submission remain separate gates.

### Release archive boundary

- Do not create a signed App Store archive through an SSH-launched `xcodebuild` process. The `clockdev` signing key is available to the interactive Hooli desktop session, while SSH archive attempts can reach the signing step and then fail with `errSecInternalComponent` because they cannot use that GUI security session.
- After that failure appears once, do not retry it with different command-line signing overrides. Open the exact reviewed project in Xcode on the `clockdev` desktop, create the archive there with **Product > Archive**, and distribute it through Organizer's normal **Distribute App > App Store Connect > Upload** flow.
- Unsigned archives and manually forced Xcode-managed provisioning profiles are not substitutes for the Organizer path and must not be uploaded.

## Current implementation handoff

Read [`../CHECKLIST.md`](../CHECKLIST.md) for the authoritative current work, acceptance gates, and next-task prompt. M1 through M10.7 are accepted and complete. **M10.6 — Shared World web viewer and link distribution** is deployed and accepted at the temporary production origin; see [`m10-6-web-execution-contract.md`](m10-6-web-execution-contract.md) and [`m10-6-review.md`](m10-6-review.md). M11's bounded Home and recipient-personalization slice is native-accepted. The accepted **Mondo Clock** identity contract is the current bounded M11 implementation slice; domain attachment, production deployment, migration acceptance, and later release work remain separately gated. See [`m11-mondo-identity-migration.md`](m11-mondo-identity-migration.md) and [`m11-onboarding-review.md`](m11-onboarding-review.md). Preserve the accepted foreground, canonical state, exact internal snapshot bytes, privacy boundaries, and catalogue hashes. Never place Supabase, Vercel, or WeatherKit secrets in browser code, shared payloads, fixtures, logs, Git, or the personal-Mac checkout. Verify the checklist, live provider state, and Git history at the start of every task rather than inferring that this handoff remains current.

## M10.6 hosted sharing service

- Current temporary origin: `https://world-clock-shared-viewer.vercel.app`. The accepted public origin is `https://mondoclock.com`; do not attach it, change production configuration, or deploy until Lance separately authorizes the reviewed identity migration.
- Vercel project: `world-clock-shared-viewer` in Lance's personal Vercel scope.
- Supabase project: `world-clock-shared-viewer`, reference `tlxbfixvnenudnchmjjy`, region `us-west-1`, free Nano compute.
- The database contains only `shared_world_snapshots` and `shared_world_rate_buckets`. Row-level security is enabled and browser clients receive no table grants.
- Deployment and preview environments hold the private server settings. Secret values are never printed or copied into this repository. The personal Mac login Keychain entries are named `World Clock Shared Viewer Supabase DB` (`postgres`) and `World Clock Shared Viewer Rate Limit` (`hmac`).
- Link retention is 30 days. The service has no accounts, editable Worlds, listing endpoint, analytics, synchronization, presence, or general weather proxy.
- Before changing production, run the web unit, format, build, and browser suites; verify exact upload/retrieval bytes, direct app handoff, World-specific metadata, unavailable-weather behavior, crawler behavior, and the native Hooli creation flow. Use the Vercel project logs for failure diagnosis without logging bearer codes, document bodies, names, or coordinates.
