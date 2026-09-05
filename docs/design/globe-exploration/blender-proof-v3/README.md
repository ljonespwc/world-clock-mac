# Satin enamel — measured nighttime lighting

September 5, 2026. Lance endorsed the richer v2 daytime globe and requested a more geographically representative night view. This isolated Hooli proof replaces the sparse populated-place dots with measured satellite night-light patterns. Earlier versions remain intact; runtime integration and acceptance remain pending.

## Review views

- [Africa/Europe evening transition](01-africa-evening.png), September 5 at 18:00 UTC. Compare with [v2 at the same camera and time](../blender-proof-v2/03-africa-later.png).
- [Europe, North Africa and the Middle East at night](02-europe-africa-night.png).
- [Americas at night](03-americas-night.png).
- [Asia at night](04-asia-night.png).
- [Daylight check](05-daylight-check.png).

City clusters, coastal development and the Nile corridor follow the source measurements. No connecting lines, random points, invented settlements, or population-based brightness are added. The warm tint is an artistic treatment of the measured pattern. Daylight colour, relief, roughness, atmosphere, Sun calculation, night gate and emission strength remain as in v2.

## Source and accuracy boundary

Uses NASA's openly downloadable **2016 Black Marble grayscale composite**, from Suomi NPP VIIRS observations: [NASA source page](https://science.nasa.gov/earth/earth-observatory/earth-at-night/maps/), [13500×6750 GeoTIFF](https://assets.science.nasa.gov/content/dam/science/esd/eo/images/imagerecords/144000/144897/BlackMarble_2016_3km_gray_geo.tif). Credit NASA Earth Observatory and the Black Marble/Suomi NPP VIIRS team. Follow [NASA media usage guidance](https://www.nasa.gov/nasa-brand-center/images-and-media/) for distribution and preserve attribution; no endorsement is implied.

This depicts **historical observed illumination**, not a census, current population density, live lights or 2026 settlement conditions. Industry and other non-residential light sources may also be present. The source is an already visualized composite, not calibrated radiance values suitable for quantitative comparison.

Newer EOG annual VNL v2.2 and its 2020 artist texture redirected to account login during this task. NASA's newer VNP46A4 science downloads also require Earthdata access; the public GIBS night-light layers inspected exposed only 2012/2016 dates. Those newer sources were not downloaded or silently substituted. The 2016 source is sufficient to test the measured-pattern approach, but it is not claimed to be the most recent possible data. A newer authenticated annual composite remains a data-quality improvement to consider before release if current-era accuracy is required.

## Processing and evidence

- Verified GeoTIFF dimensions, WGS84 coordinates, origin −180°/90°, and pixel spacing of 360/13500 degrees.
- Converted grayscale to 4096×2048 using area resampling, then applied one uniform warm colour multiplier `[1, 0.78, 0.48]`. No extra glow or synthetic geographic content was painted into the map. Matched seam columns and kept polar rows dark. Exported a 2K WebP candidate at quality 95.
- Seven coordinate samples confirm light clusters at Paris, Cairo, Tokyo, Delhi and New York, with low/zero values in the sampled Sahara interior and Pacific locations. See `night-manifest.json` for source/output hashes, transformations and sample intensities.
- `scene-qa.json` verifies the packed daytime colour, normal and roughness maps match v2 byte for byte, and only the night image matches the new export. The studio softbox remains disabled; the saved review time is 18:00 UTC.
- Five rendered views were visually inspected. The measured clusters read substantially more coherently than the previous isolated dots. Native/web brightness, rendering cost, marker readability and final acceptance have not been tested.

## Editable Hooli artifact

Canonical directory: `/Users/clockdev/Developer/meridian-globe-lab/satin-v3`.

Open **Open Satin Enamel Globe v3.command** in the Hooli lab, or:

```sh
ssh hooli-clockdev 'open -a /Users/clockdev/Applications/Blender.app /Users/clockdev/Developer/meridian-globe-lab/satin-v3/meridian-satin-v3.blend'
```

The `.blend` packs the new night map and retains v2's other maps. `make_night.py` creates the night exports; `build_night.py` loads the intact v2 scene and replaces only its night image before saving v3 and rendering. `verify_scene.py` checks packed-image provenance. Scripts reuse the existing isolated Hooli environments and v2 solar helper. Small review images, scripts and manifests are mirrored beside this README; full data and Blender files remain on Hooli.

Next: review the nighttime treatment, then return to the [exploration checklist](../../../meridian-globe-exploration.md) for the separately scoped native proof.
