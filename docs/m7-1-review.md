# M7.1 Globe Marker and Background Review

## Status

M7.1 is accepted and complete. On 2026-09-02 Lance selected **B — deep ink blue-charcoal** and accepted the corrected city-marker geometry and restrained home halo. The production shader now contains only the selected background; the temporary selector and rejected gray-blue and warm off-white branches are removed. M8 has not begun.

The work started from `a1437dda549eada7e98bf67680176bf3d3eb3979`, with the personal-Mac checkout, Hooli checkout, and `origin/main` all at the same commit and tree.

## Marker result

- Marker dots are positioned directly from the geographic projection. Label measurement and placement no longer offset the dot.
- Labels sit beside the dot with an eight-point visual gap and try the opposite side when the preferred side would clip, collide with an accepted label, or cover another marker.
- Selected and home labels receive placement priority. Crowded lower-priority labels can stay hidden until hover or keyboard focus; their dots are never removed.
- One SwiftUI button owns the dot, gap, and visible label. Both the New York dot and the Vancouver label were selected in the native Hooli build, updating the canonical focused place, detail panel, and globe rotation.
- The home marker keeps a stable center dot. Only its outer ring breathes on a four-second cycle. Selected-place treatment remains a separate solar ring.

Evidence:

- `.build/review/m7-1/01-existing-gray-blue.jpg` — corrected home marker geometry at the matched Vancouver focus
- `.build/review/m7-1/04-dot-selection-new-york.jpg` — New York focused by selecting its dot
- `.build/review/m7-1/05-label-selection-vancouver.jpg` — Vancouver focused by selecting its adjacent label
- `.build/review/m7-1/06-home-halo-breathing.jpg` — representative breathing-halo phase
- `.build/review/m7-1/07-home-halo-reduce-motion-static.jpg` — quiet static halo with Reduce Motion forced through the native review harness
- `.build/review/m7-1/08-selected-deep-ink-production.jpg` — final selector-free Release build using the permanent deep ink treatment

## Matched background study

Every capture uses the same 900 by 600 native window, Vancouver focus, globe rotation and scale, selected instant, lighting, atmosphere, markers, and weather fixture. The accepted atmosphere shader remains unchanged and no stars were added.

| Candidate | Evidence | Tradeoff |
| --- | --- | --- |
| A — existing gray-blue | `.build/review/m7-1/01-existing-gray-blue.jpg` | Familiar and balanced, but the globe and atmospheric edge have the least separation from the field. |
| B — deep ink blue-charcoal | `.build/review/m7-1/02-deep-ink-blue-charcoal.jpg` | Gives the globe the clearest silhouette and strongest quiet depth. The center lift preserves the accepted haze while darker edges frame the object without adding stars. It is the most overtly cinematic option. |
| C — warm off-white | `.build/review/m7-1/03-warm-off-white.jpg` | Integrates directly with Meridian's paper surface and feels editorial, but the bright field reduces the atmosphere's apparent falloff and makes the globe read more like an isolated object. |

Decision: **B — deep ink blue-charcoal**. Lance selected it because it clarifies the globe, marker, and accepted atmospheric limb while keeping the surface quiet. The selected values are now wired directly into the production fragment shader with no runtime selector or alternate background branches.

## Motion and idle behavior

The first native idle measurement exposed a roughly 7% CPU cost from a SwiftUI timeline updating the halo at 24 fps. That implementation was removed. The final halo uses a Core Animation layer, leaving SwiftUI and the Metal renderer event-driven.

- Visible, stationary Release globe with breathing halo: five samples settled at 0.3% CPU, about 180 MB resident memory, and five to six threads.
- Globe window closed: five samples were 0.0% CPU, about 62 MB resident memory, and five threads.
- The Metal view remains `enableSetNeedsDisplay = true` and `isPaused = true`; halo animation does not request Metal frames.
- When the globe disappears, SwiftUI removes the halo view and `dismantleNSView` removes its Core Animation. Under Reduce Motion, no animation is installed and the ring uses a fixed quiet opacity and scale.

## Verification

Performed on Hooli as `clockdev`:

- Focused `GlobeIntegrationTests`: 10 passed, 0 failed.
- Complete test suite: 97 passed, 0 failed.
- `git diff --check`: passed.
- `plutil -lint WorldClock.xcodeproj/project.pbxproj`: passed.
- Clean reduced-priority unsigned Release build with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`: passed.
- Release executable: universal `x86_64 arm64`.
- Native dot selection, label selection, breathing halo, static Reduce Motion treatment, all three matched backgrounds, visible idle, and closed-window idle were inspected directly through Screen Sharing.
- The selector-free production Release build was inspected again after the decision. Its stationary globe settled at 0.3% CPU; after closing the globe, the process settled at 0.0% CPU.

## Closeout boundary

The selected production treatment, marker geometry, home halo, and closeout verification are complete. Personal-Mac and Hooli scoped changes are byte-identical. M8, ambient mode, Worlds, sharing, App Store work, and later milestones remain outside this task.
