# Satin enamel — second Blender proof

September 5, 2026. Lance authorized a second pass with richer continental artwork and lighting calculated like Meridian. Built and rendered on Hooli as `clockdev`. Version 1 remains intact. This is an authoring review, not accepted native/web integration.

## Start with these views

1. [Day/night boundary at 16:00 UTC](01-africa-europe.png): actual Meridian Sun calculation, studio softbox disabled, minimal ambient fill, blue atmosphere retained.
2. [Continental detail at 12:00 UTC](02-africa-day-detail.png): the same camera with more of Africa and Europe in daylight.
3. [Later at 18:00 UTC](03-africa-later.png): the boundary advances west and reveals more settlement emission, while the outer atmosphere remains.
4. [Version 1 maps under the same 12:00 lighting](09-v1-maps-same-light.png): compare directly with image 02. Camera, Sun, material parameters, exposure and atmosphere are held fixed; only colour, normal and roughness maps change.

All dates above are **2026-09-05**. The time is deliberately fixed for repeatable review; it is not a reading of the user's currently selected app time.

Additional views: [Americas](04-americas.png), [Asia/Pacific](05-asia-pacific.png), [date line](06-dateline.png), [north pole](07-north-pole.png), [south pole](08-south-pole.png). Their individual UTC times are in `review-views.json`.

## What changed

- Replaced the broad, manually positioned desert and latitude colour blends with original pigments guided by historical climate regions, elevation, local relief and glaciated areas. Forest, savannah, steppe, desert, plateau, mountain and ice treatments now differ. Climate edges are softened; they are not political boundaries.
- Upgraded terrain from six-arc-minute GMT elevation with a 31.5 km filter to three-arc-minute elevation with a 15.7 km filter. Output stays 4096×2048. Source refinement adds geographic detail without increasing the runtime texture dimensions.
- Added direction-independent pigment variation from local height, slope and relief. There is no directional hillshade, painted sunlight or baked terminator in the colour map. Terrain shading still responds to the light through the normal map.
- Varied material roughness with surface treatment; broadened the coat reflection and reduced fine enamel grain and specular strength. Larger glints remain visible at some Sun angles and are open for visual review.
- Ported the current native `SunPosition` approximation to `solar.py`, with an explicit coordinate conversion into Blender. The Sun location drives both physical light and the night-emission mask. The old studio softbox has zero energy; ambient strength dropped from 0.10 to 0.008.
- Kept the original soft blue outer aura and the same recorded settlement emission. Removed Natural Earth's artificial Null Island polygon from the land mask.

The daylight calculation now matches the app/web algorithm. Cycles brightness, specular response and twilight shading are still a Blender material preview, not a claim of identical Metal/WebGL pixels. Native rim-colour variation and runtime material support remain pending.

## Evidence

- `solar-qa.json`: four instants compared against an executed copy of the current web `sunDirection` function; maximum component difference was **0.0**. The source SHA-256 is recorded. Sixteen city/time checks confirm the Blender axis conversion preserves daylight dot products.
- `map-qa.json`: eight exported maps pass dimensions and checksum checks; every 4K PNG has matching first/last columns; nine land/ocean coordinate samples pass.
- `climate-georeference.json`: input is 3600×1800, WGS84, 0.1° pixels, origin at −180°/90°; alignment verified from GeoTIFF tags.
- Nine renders were visually inspected, including the controlled map comparison, different longitudes, poles, and moving day/night boundary. No obvious longitude split or pole pinching appeared. Full runtime rotation, marker placement, loading/performance and user acceptance are still open.

## Sources and rights

The new artwork uses geographic measurements and classifications as constraints; no satellite photographs are used as surface colour.

- **Elevation:** [GMT Earth relief](https://www.generic-mapping-tools.org/remote-datasets/earth-relief.html), SRTM15+ v2.7, eight 03m gridline-registered tiles. `gmt-data-server.txt` records scale 0.5 m, offset 0 and the 15.7 km filter. The script handles the signed JPEG2000 sample representation explicitly. Underlying reference: Tozer et al. (2019), DOI 10.1029/2019EA000658. Retain source attribution for any distribution review.
- **Climate geography:** Beck et al. (2023), *High-resolution (1 km) Köppen-Geiger maps for 1901–2099 based on constrained CMIP6 projections*, [paper](https://doi.org/10.1038/s41597-023-02549-6), [GeoTIFF dataset](https://figshare.com/articles/dataset/koppen_geiger_tif_zip/21937571). Uses only the historical **1991–2020, 0.1°** layer, not projections. Dataset license: CC0. Archive MD5 matches the provider's value. This guides an artistic palette; it is not live weather or a claim about current vegetation.
- **Coastlines, lakes, ice and settlements:** Natural Earth 1:10m data, [public-domain terms](https://www.naturalearthdata.com/about/terms-of-use/). Ice also receives an authored altitude-based pearl treatment. Night emission remains the stylized populated-place map from v1, not observed light intensity.
- **Original work:** palette, regional colour blending, direction-independent terrain pigment treatment, roughness, enamel material and atmospheric preview rig.

`source-manifest.json` records download URLs and input SHA-256 values; `map-manifest.json` records output sizes, hashes and colour spaces. Colour/night maps are sRGB; roughness/normal/height are non-colour data. The height export is 16-bit. 2K WebP derivatives remain candidates for the web proof.

## Hooli scene and repeatability

Canonical directory: `/Users/clockdev/Developer/meridian-globe-lab/satin-v2`.

Open **Open Satin Enamel Globe v2.command** in the Hooli lab, or:

```sh
ssh hooli-clockdev 'open -a /Users/clockdev/Applications/Blender.app /Users/clockdev/Developer/meridian-globe-lab/satin-v2/meridian-satin-v2.blend'
```

The master opens at 16:00 UTC. Its maps and selected concept reference are packed. The preview aura belongs to the review camera, as in v1; use camera view when evaluating it. `solar.apply_solar_time(scene, ISO_TIMESTAMP)` updates the Sun and recorded review instant together. Changing the scene's text property alone does not recalculate the light.

Scripts: `fetch_sources.py`, `make_maps.py`, `build_globe.py`, `solar.py`, `review_globe.py`, `verify_solar.py`, and `check_maps.py`. Source data, dependencies, full maps and editable Blender files remain on Hooli. Small review images, scripts and evidence are also retained beside this README. Version 2 reuses v1's isolated Python environment and settlement-emission map.

Next: Lance reviews the revised colour/relief and the day/night treatment. Native and web asset replacement, shader integration, time scrubbing, marker checks and performance validation have not started. Follow the [exploration checklist](../../../meridian-globe-exploration.md) after this appearance review.
