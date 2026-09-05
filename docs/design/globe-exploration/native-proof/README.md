# Satin enamel — isolated native proof

September 5, 2026. **Built and installed on Hooli; native appearance inspected, interaction review partial.** Lance authorized this native proof after endorsing the v2 daytime artwork and v3 measured night lights. This is not production adoption or M10.6 web integration.

![Native Metal evening render](01-africa-evening.png)

These images are offscreen renders of the app's compiled Metal library using its current projection and SunPosition implementation. They are not Blender images or screenshots of an inspected app window.

## Review location

- Hooli worktree: `/Users/clockdev/Developer/meridian-globe-lab/native-proof`, branch `codex/globe-enamel-native-proof`, based on `0e7ffb007aa42cce7f0fb902cb33a713525b51ed`.
- Installed candidate: `/Users/clockdev/Applications/Meridian Review.app`.
- Start or restart the proof: `/Users/clockdev/Developer/meridian-globe-lab/Open Native Enamel Proof.command`.
- Original shader and original NASA maps, in the same build: `/Users/clockdev/Developer/meridian-globe-lab/Compare Original Native Globe.command`.
- Both launchers refuse to interrupt the app if its executable has changed since this installation, protecting a later task's review build.
- Previous accepted review bundle retained at `/Users/clockdev/Developer/meridian-globe-lab/native-proof/.build/accepted-review/WorldClock.app`. Restoring that copy to the canonical review location after quitting the proof restores the previous executable and assets.

The installed proof is an **ad hoc signed Debug build**, with the existing disposable in-memory sample World and unavailable-weather fixture. It uses September 5, 2026 at 18:00 UTC as its fixed reference Now, opens Globe, and supports the existing shared time controls. Return to Now returns to that fixture instant. It does not exercise live WeatherKit or real wall-clock progression. Saved Worlds are not the review fixture's persistence store. Use the launcher for repeatable review rather than opening the executable without its review arguments.

## Changes

- Four offline 4096×2048 maps: v2 authored base colour, normal and roughness; v3 measured night emission. Installed maps match the authoring masters exactly; see [asset checksums](asset-qa.json).
- Colour and emission load as sRGB; normals and roughness load as linear data. All have mipmaps, longitude repetition and latitude edge clamping.
- Terrain normals use the map's east/north/outward basis. A broad dielectric highlight and restrained smooth topcoat follow the camera and runtime Sun; no baked lighting or imported model.
- Day/night blending continues to use the geometric sphere normal and the existing SunPosition input, preserving the canonical time boundary independently of relief. Night emission appears on the dark side.
- The original outer atmosphere and inner rim calculations are retained verbatim. Grid lines from the old surface treatment are omitted in the enamel material.
- Projection, marker semantics, drag, zoom, focus animation, redraw scheduling and Reduce Motion code are unchanged. The only non-renderer code changes are DEBUG review setup using the existing in-memory fixture.
- The original shader remains available solely for this isolated comparison. Remove that experiment switch if the candidate is later adopted; no permanent theme selector is proposed.

The implementation is retained as [a source patch](native-proof.patch). The four maps remain on Hooli; their provenance and preparation scripts are in the preceding [v2](../blender-proof-v2/README.md) and [v3](../blender-proof-v3/README.md) records. No native source or resource in either main checkout was changed, and the M10.6 worktree was untouched.

## Verified

- All **177 existing tests pass**, including globe projection/focus, canonical selected-instant lighting and time-travel integration. The final DEBUG review-hook changes were included in this run.
- Debug build and universal `arm64 x86_64` Release build pass with Swift warnings treated as errors. Release was rebuilt after the final review-hook changes.
- Installed signature passes strict verification. The installed Mach-O UUID matches the built Debug executable; ad hoc signing changes its file hash. Compiled Metal library and all four texture files match the built resources. See [installation record](install-qa.json).
- Seven geographic/time views and the frozen original comparison rendered successfully through the actual compiled Metal library. Asia's city networks, the Nile, the date line and both polar views were inspected in these renders.
- 803,840 exterior pixels are byte-identical between original and enamel for matching uniforms. This checks the unchanged atmosphere/background outside the sphere.
- Texture formats, dimensions, mipmaps and successful GPU completion are asserted in [the offscreen review harness](render-review.swift). It compiles alongside the unchanged `WorldClock/GlobeMath.swift` on Hooli.
- The first M4 offscreen measurement at 1200×1200, one sample, gave approximately **0.44 ms median GPU time** for enamel versus **0.19 ms** for the original, over 60 rotating views after warm-up. This is GPU work time, not displayed frame rate; the actual app uses four samples.
- Texture allocation is **140.1 MiB versus 86.0 MiB** (about 54 MiB extra). Initial texture loading in that run was **0.18 s versus 0.04 s**. These are one-process measurements, not cold app-launch benchmarks. Latest exact values are in [renderer QA](renderer-qa.json).
- The installed process was observed at 0.0% CPU and about 201 MiB RSS while the remote session was locked. This is only a locked-session snapshot; it does not close visible-globe idle/performance review.

Build/test logs and xcresult remain inside the Hooli worktree's `.build` directory. No build products, maps, signing material or authoring dependencies were copied to the personal Mac.

## Remaining native pass

The clockdev session was unlocked with Lance's authorization. The actual native window was inspected at two window sizes and multiple zoom levels: enamel relief and the blue atmosphere are visible, with Vancouver correctly on the coast. Scroll zoom in/out and native-menu navigation between Places and Globe worked. The app returned to 0.0% CPU when settled. Several remote click, drag and shortcut attempts did not reliably produce their intended action, so full rotation, city selection and time-scrub acceptance remain open. Process sampling showed an idle main event loop rather than an app hang; the cause of the input inconsistency was not established. The proof was restarted into its default globe view for Lance's hands-on review. No renderer changes were made during this pass.

- [ ] Review the actual window at normal and large sizes: colour, satin sheen, readable labels and blue atmosphere on both sides.
- [ ] Drag through a full rotation, zoom both ways, and focus Vancouver, London, Tokyo and Sydney. Check coastal marker alignment and date-line/polar behaviour.
- [ ] Scrub time through daylight and darkness at fixed orientation; confirm coherent lights, terrain shading and terminator motion, then use Command–R.
- [ ] Check appearance during focus/drag motion and settled visible-globe CPU/memory against the original comparison; check Reduce Motion behaviour.
- [ ] Lance accepts or requests appearance refinements. Production adoption and the web adaptation follow only after that review.

## Other views

![Native daylight detail](02-africa-day.png)

![Measured Asian night lights](03-asia-night.png)

[Americas](04-americas.png) · [Date line](05-dateline.png) · [North polar view](06-north-pole.png) · [South polar view](07-south-pole.png) · [Original under the same evening light](08-original-comparison.png)
