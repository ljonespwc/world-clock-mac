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
- No Apple signing identity or provisioning material has been added.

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
- The App Store is authenticated under `clockdev` for Xcode updates, but Apple Developer signing is not configured yet.
- Signing and App Store distribution belong to the release milestone unless an earlier task explicitly requires them.

## Current implementation handoff

Read [`../CHECKLIST.md`](../CHECKLIST.md) for the authoritative current milestone, acceptance gate, and next-task prompt. M1 through M5 are accepted; the single next task is **M5R — Core code and architecture review**. Review the complete local foundation, including clock surfaces, search and editing, globe presentation, Metal coordination, shared state, accessibility, keyboard behaviour, and native performance. Resolve material findings before M6; do not add WeatherKit or later product scope during the review. Verify the checklist and Git history at the start of every task rather than inferring that this handoff remains current.
