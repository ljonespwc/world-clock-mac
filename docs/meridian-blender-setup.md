# Meridian Blender setup on Hooli

Verified September 5, 2026. Blender authoring and rendering run on **Hooli as `clockdev`**. The personal Mac handles Codex coordination, image review, and web-view testing. Native Meridian development and future isolated app tests remain on Hooli.

## Installed components

| Component | Hooli location / version |
| --- | --- |
| Blender | `/Users/clockdev/Applications/Blender.app` — 5.2.1 LTS, Apple silicon |
| Isolated asset lab | `/Users/clockdev/Developer/meridian-globe-lab` |
| Blender MCP source | `vendor/blender-mcp` in the lab; package 1.9.1, addon protocol 5 |
| Pinned source commit | `c5f35d9cc54451d785ac4c00c48bf9e98a2e8db9` from `ahujasid/blender-mcp` |
| Dependency environment | `vendor/blender-mcp/.venv`, created with `uv sync --frozen --no-dev` |
| Lab-local uv | `bin/uv` — 0.12.10; no Hooli Homebrew installation needed |
| Blender addon | `/Users/clockdev/Library/Application Support/Blender/5.2/scripts/addons/blender_mcp.py` |

The official Blender installer was checksum-verified before installation:

- Source: `https://download.blender.org/release/Blender5.2/blender-5.2.1-macos-arm64.dmg`
- SHA-256: `6409e21de80994db5f4c4a34486b6fd43cea21085b912f7491c53e923acb65a3`

At setup, Hooli had 32 GiB of RAM and approximately 236 GiB available disk space. These are snapshots, not ongoing resource guarantees.

## Open and control Blender

Use Screen Sharing for the `clockdev` desktop. In the lab folder, open **Open Meridian Blender Lab.command**, or run from the personal Mac:

```sh
ssh hooli-clockdev 'open -a /Users/clockdev/Applications/Blender.app /Users/clockdev/Developer/meridian-globe-lab/meridian-setup.blend'
```

Blender must be running in the `clockdev` GUI session for MCP commands to execute. Background Blender is suitable for direct Python/render jobs, but this addon's queued MCP commands require the GUI event loop.

The enabled addon starts a listener on **127.0.0.1:9876 on Hooli**. The personal Codex configuration contains `blender-hooli`, invoking:

```sh
/usr/bin/ssh -T -o BatchMode=yes hooli-clockdev /Users/clockdev/Developer/meridian-globe-lab/run-mcp.sh
```

The remote wrapper runs the lab's pinned MCP environment. It sets `DISABLE_TELEMETRY=true`; Blender addon telemetry consent is also disabled. No asset-service credentials or external model-generation services were configured. No public listener or local Blender runtime is needed.

The exact SSH transport was verified through an MCP client. The active Codex task's tool catalogue had not refreshed during setup; if the tools do not appear on a subsequent turn, refresh the MCP connection or restart Codex when convenient. This does not invalidate the tested remote bridge.

## Verification and current scene

The setup check created a plain blue sphere, camera, and two lights through MCP; saved the scene; rendered a PNG; inspected scene data; and captured the viewport. A separate background Blender process reopened the saved document and confirmed four scene objects and the packed selected reference. The MCP check passed again after removing the personal-Mac runtime.

Files in the Hooli lab:

- `meridian-setup.blend` — connection-test scene only; **not the authored Earth or accepted satin-enamel material**.
- `reference/02-satin-enamel.png` — selected visual reference, also packed into the saved scene.
- `configure_blender.py`, `setup_scene.py`, `run-mcp.sh`, `verify_mcp.py` — setup and verification sources. `setup_scene.py` intentionally refuses to replace an existing document or unfamiliar scene.
- `evidence/setup-render.png`, `evidence/blender-viewport.png`, `evidence/mcp-verification.json`, `evidence/post-migration-check.txt` — render and connection evidence.

To repeat the read-only connection and viewport check on Hooli:

```sh
ssh hooli-clockdev '/Users/clockdev/Developer/meridian-globe-lab/vendor/blender-mcp/.venv/bin/python /Users/clockdev/Developer/meridian-globe-lab/verify_mcp.py --on-hooli'
```

## Personal-Mac cleanup and next step

After Hooli verification, removed the personal Blender cask, the uv formula installed for this task, the task-created uv interpreter/cache directories, the migrated temporary lab, and the specific Blender/uv installer downloads. The removed files occupied approximately 1.4 GiB. Existing Python installations, other Homebrew packages, globe concepts, exact prompts, and project documents were preserved. Only the lightweight SSH MCP configuration remains for Blender control.

The [first authored satin-enamel proof](design/globe-exploration/blender-proof/README.md) is now saved at `/Users/clockdev/Developer/meridian-globe-lab/satin-v1/meridian-satin-v1.blend` and opened in Hooli's Blender GUI through MCP. Use **Open Satin Enamel Globe.command** in the lab to reopen it. Seven review renders, unlit maps, generation scripts, provenance and export checks are retained. The original setup sphere remains a separate connection-test file.

Next: Lance reviews the actual Blender material and atmosphere using the [exploration checklist](meridian-globe-exploration.md). Native app builds, shader changes, globe asset replacement, web implementation changes and deployment remain outside this authoring proof.

The [second proof](design/globe-exploration/blender-proof-v2/README.md) is now the current review candidate: `satin-v2/meridian-satin-v2.blend`, opened with **Open Satin Enamel Globe v2.command**. It adds richer geographic colour and detail, a verified port of Meridian's Sun calculation, and nine review renders. Version 1 and its launcher remain available for comparison.

Current candidate: [version 3 measured night-light proof](design/globe-exploration/blender-proof-v3/README.md), `satin-v3/meridian-satin-v3.blend`, opened with **Open Satin Enamel Globe v3.command**. Only night emission changed; v2's richer daylight maps and atmosphere are preserved. The source is the historical NASA Black Marble 2016 composite. All preceding scenes and launchers remain available.
