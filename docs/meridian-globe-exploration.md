# Meridian authored globe — exploration checklist

**Date:** September 5, 2026

**Status:** Lance approved the visual direction and authorized native/web adoption. The four-map satin-enamel renderer is now integrated into the normal native source and verified in a privately signed Hooli review build with real saved Worlds, real Now, live WeatherKit, time travel, Return to Now, marker focus, and the retained blue atmosphere. The optimized four-map web adaptation is also integrated and verified locally across Chrome, Firefox, WebKit, and the actual in-app browser with real WeatherKit. No runtime acceptance, commit, push, deployment, or M10.6 acceptance is implied.
**Immediate next step:** Leave one native review app plus one local browser URL for Lance's cross-surface visual acceptance. The [integration handoff](meridian-globe-integration-handoff.md) records the approved assets, verified boundaries, and remaining hands-on checks.

## Intent

Create a globe that feels like a beautifully crafted physical object, with the richness of enamel or glazed ceramic. It should be more colourful, playful, and distinctly Meridian than the current satellite imagery, while remaining a useful geographic expression of the selected time.

Satin enamel is the selected material direction. Image 02 anchors its softer sheen and rich colour: deep cobalt oceans, turquoise coastal shallows, jade land, warm apricot deserts, pearl ice, subtle terrain relief, a narrow atmospheric edge, and warm amber night lights. Preserve clear continents and readable place markers. Any reduction in relief remains a refinement to review, not an approved change to the selected reference.

The Mac app is the primary experience. The web globe supports sharing and discovery: it should carry the same recognizable identity, but does **not** need identical shading, lighting, detail, or material fidelity. Visual parity is not an acceptance gate.

**Atmosphere retained:** Lance explicitly requested the current subtle light-blue atmospheric glow on September 5. Keep it independent of the enamel maps and visible on both day and night sides. The existing native shader has a constant soft outer aura and an inner rim whose blue colour/brightness changes with daylight. Preserve that character without turning it into a hard outline or a broad fog overlay.

## Technical approach

Both globes calculate a sphere in a shader and sample latitude/longitude maps; neither imports a model. Native Metal now uses the approved 4K colour, emission, normal, and roughness maps. The M10.6 WebGL adaptation uses optimized 2K derivatives of the same authored identity. See [native shader](../WorldClock/GlobeShaders.metal), [current asset provenance](globe-asset-provenance.md), and the web candidate's `web/shared-world-viewer/src/globe.ts` in its isolated worktree.

Use Blender as the authoring studio. Save the editable scene and a repeatable generation/export script, then bake the surface into maps that the existing renderers can consume. A shared `.glb` is not required. A genuinely displaced mesh would be a separate implementation decision; first explore the appearance of relief through surface shading.

**Lighting belongs to the running app.** Export surface colour without baked sunlight, terminator, cast shadows, camera highlights, or atmosphere. Keep night emission separate. Meridian must calculate the moving day/night boundary from its canonical selected instant; any material highlights and relief lighting must respond at runtime. A beautiful Blender preview is a concept, not proof of the in-app result.

Use geographic data to constrain coastlines and city alignment, while authoring original colour and material treatment. Generated images establish art direction; they are not authoritative geography or interchangeable views of a finished spherical texture. Night lights also need a deliberate source and treatment, rather than arbitrary generated lights presented as observed settlements.

## 1. Choose the material

- [x] Generate three concepts: polished enamel, softer satin enamel, and glazed ceramic. Saved with exact prompts in [the concept folder](design/globe-exploration/README.md).
- [x] Hold globe size, camera angle, background, and light direction broadly consistent using the same generated geographic reference; minor geographic differences remain between concepts.
- [x] Show a useful daylight surface and a visible transition toward night against Meridian's deep ink background. No labels or interface baked into the art.
- [ ] Review richness, colour, coastal clarity, terrain detail, glare, and room for readable markers at the actual app scale.
- [x] Lance selects image 02, satin enamel, specifically endorsing its softer sheen. No further visual adjustments requested.

## 2. Author one complete surface

- [x] Establish an isolated asset lab outside production resources and the active M10.6 worktree: `/Users/clockdev/Developer/meridian-globe-lab` on Hooli.
- [x] Set up and verify Blender control through MCP: Blender 5.2.1 LTS and a pinned MCP bridge on Hooli, controlled through `ssh hooli-clockdev`. Scene creation, saving, rendering, viewport capture, and reopening passed. See [setup evidence](meridian-blender-setup.md).
- [x] Create one geographically constrained master surface; retain sources, material settings, and the editable scene/script. First proof saved as `satin-v1/meridian-satin-v1.blend` in the Hooli lab.
- [x] Export seamless 2:1 world maps with north at the top, Greenwich at horizontal centre, and the date line at the horizontal seam; verify alignment against Meridian's coordinates. Export dimensions, exact 4K edge equality and nine coordinate samples pass; runtime marker acceptance remains separate.
- [x] Start with unlit surface colour and separate night emission. The isolated native proof now explicitly supports normal and roughness maps for the selected enamel material.
- [ ] Inspect the seam, poles, small islands, coastal cities, and night-light placement through a full rotation.
- [x] Produce a 4K native candidate and an optimized web derivative. Record source provenance, transformations, dimensions, and checksums. Candidate PNG maps and 2K colour/night WebPs are retained on Hooli with a manifest; no runtime adoption yet.

## 3. Prove the result in Meridian

- [x] Test the candidate in an isolated native renderer before production adoption; preserve rollback evidence in the Hooli lab and Git history rather than shipping duplicate textures or a comparison switch.
- [x] Tune the native material first, then adapt the web treatment for a strong sharing experience. Both renderer-specific implementations are complete without pursuing pixel matching.
- [x] Verify moving sunlight, night emission, time scrubbing, and Return to Now in the signed native app. No fixed painted highlight or shadow fights the selected time.
- [x] Preserve the subtle light-blue atmosphere around both the day and night sides, with a soft outer falloff and the existing restrained daylight variation inside the edge.
- [ ] Verify drag, zoom, focus, marker alignment, label readability, polar views, and the date-line seam. Native drag, focus, marker alignment, and temporal movement passed; the complete native/web seam, pole, and zoom matrix remains part of final acceptance.
- [x] Review the native result on Hooli as `clockdev` and the web result in the in-app browser, including a 390-point narrow viewport. Lance's visual acceptance remains separate.
- [x] Measure load time, memory, manipulation smoothness, and idle behaviour against the existing globe. Native settled samples passed with 0.0–0.3% CPU visible, 0.0% hidden, about 281 MB RSS after four 4K textures loaded, about 69 MB after the main window closed, six sleeping threads, and zero sockets. The web local ready sample was 203 ms versus 156 ms, its 90-frame median/p95 interval was 16/17 ms versus 16/18 ms, and both visible and Places-hidden idle samples produced zero extra draws or requests. Browser tests cover Reduce Motion; actual GPU allocation remains unmeasured.
- [ ] Lance accepts the actual runtime result before production replacement; record the accepted assets and any intentionally simpler web treatment.

## Scope and handoff

This checklist records the exploration direction. It does not change milestone acceptance or authorize production replacement, deployment, or edits to the other agent's M10.6 work. Coordinate integration after the isolated proof is accepted. Preserve the existing selected instant, geographic state, marker semantics, offline native assets, and place-level weather boundary.

Blender authoring and the subsequent isolated native implementation are complete enough for runtime review. The native proof loads v2 colour/normal/roughness and v3 measured night emission, with explicit material shading and the retained atmosphere. Offscreen renders cover several longitudes, the date line and both poles. Full interactive rotation, small-island/coastal-marker accuracy, visible-app performance and Lance's native acceptance remain open.

**Second pass, September 5:** Lance requested a clearer, app-like day/night boundary and richer continental detail, then authorized the proposed refinement. Version 2 uses the same Sun algorithm as Meridian, disables studio fill, adds historical climate-guided original pigments and finer elevation, and retains the blue atmosphere. Four solar cases match the current web calculation exactly; nine rendered views include a controlled v1/v2 map comparison. See [v2 evidence and sources](design/globe-exploration/blender-proof-v2/README.md). This advances the Blender review, not runtime acceptance.

**Night refinement, September 5:** Lance liked v2 but rejected the scattered-dot appearance at night, requesting more accurate settlement representation. Version 3 replaces only the night texture with warm-tinted NASA Black Marble 2016 measured illumination. Five reviewed renders show coherent metropolitan/coastal networks and the Nile corridor. Daytime map hashes remain identical to v2. Newer annual sources checked require account access; the historical date and remaining recency limitation are explicit in [v3 notes](design/globe-exploration/blender-proof-v3/README.md).

## Decision record

- **Confirmed by Lance:** A crafted physical-object character; enamel/glazed-ceramic richness; runtime lighting; stylistic consistency without exact Mac/web replication.
- **Material selected:** Image 02 — satin enamel, selected by Lance on September 5, 2026: "That's got the softer sheen. I love it."
- **Execution host:** Lance chose Hooli for Blender authoring/rendering as well as native app development. The personal Mac remains the coordination, image-review, and web-test surface. Verified migration and local cleanup completed September 5, 2026.
- **Concept and source locations:** [First material study and exact prompts](design/globe-exploration/README.md); generated with the built-in image tool on September 5, 2026. Satin enamel and ceramic use polished enamel as their shared edit reference. These are concept images, not production assets.
- **Runtime proof and acceptance:** Isolated Hooli proof, normal signed native integration, and optimized web adaptation are complete. Automated and coordinator visual checks pass; Lance's final cross-surface visual acceptance remains pending. See [native proof record](design/globe-exploration/native-proof/README.md) and [integration handoff](meridian-globe-integration-handoff.md).

## Research references

- [Blender MCP](https://github.com/ahujasid/blender-mcp): community integration for scene, material, and Python control; optional authoring mechanism.
- [Blender render baking](https://docs.blender.org/manual/id/5.0/render/cycles/baking.html): surface colour can be baked separately from direct and indirect lighting.
- [Blender glTF export](https://docs.blender.org/manual/en/5.3/addons/scene_gltf2.html): exported materials do not automatically reproduce Blender's complete material system.
- [Natural Earth land polygons](https://www.naturalearthdata.com/downloads/10m-physical-vectors/10m-land/) and [terms](https://www.naturalearthdata.com/about/terms-of-use/): a possible geographic foundation without satellite photographs; generalized coastlines still require alignment checks.
