# Satin enamel — first Blender proof

September 5, 2026. Built and rendered on Hooli as `clockdev` in Blender 5.2.1 LTS, using Cycles with the Apple M4 Metal GPU. This is an editable authoring proof for Lance's review; native and web integration are pending.

## Review

- [Africa and Europe — daylight](01-africa-europe.png)
- [Same camera — moved sunlight and night emission](02-africa-night.png)
- [Americas](03-americas.png), [Asia and Pacific](04-asia-pacific.png)
- [Date-line seam](05-dateline.png), [north pole](06-north-pole.png), [south pole](07-south-pole.png)

The first pair holds the camera, surface and studio softbox fixed while moving the Sun. Sun direction also drives the night-emission mask. The blue outer aura is independent of sunlight. Preview lighting, highlights, shadows and atmosphere are absent from the exported surface maps.

The seven views were visually inspected. No obvious seam split or pole pinching appeared. The maps passed dimension and checksum checks, exact matching of the first/last columns in all 4K PNGs, and nine land/ocean coordinate samples. These are authoring checks, not runtime marker or full-rotation acceptance. See [map QA](map-qa.json) and [map manifest](map-manifest.json).

## Editable source on Hooli

Canonical directory: `/Users/clockdev/Developer/meridian-globe-lab/satin-v1`.

- `meridian-satin-v1.blend`: complete scene with packed base colour, roughness, normal, night-emission maps and selected concept reference.
- `make_maps.py`: deterministic geographic rasterization and original pigment/material-map generation.
- `build_globe.py`: repeatable sphere, UVs, materials, separate lighting and atmosphere rig; saves the master and daylight render.
- `review_globe.py`: alternate cameras and lighting views; does not overwrite the master scene.
- `check_maps.py`: focused export checks.
- `sources/`: retained geographic inputs. `maps/`: 4096×2048 PNG masters, including a 16-bit height map, and 2048×1024 WebP colour/night candidates.
- `mcp-open-proof.json`: verification that the authored scene opened in Hooli's Blender GUI, with seven objects and five packed images.

Small script and manifest copies are retained beside this README. Heavy sources, Python dependencies, maps and the Blender document remain on Hooli.

To open the saved proof from the personal Mac:

```sh
ssh hooli-clockdev 'open -a /Users/clockdev/Applications/Blender.app /Users/clockdev/Developer/meridian-globe-lab/satin-v1/meridian-satin-v1.blend'
```

Alternatively, double-click **Open Satin Enamel Globe.command** in the Hooli lab. Use the camera view for atmosphere review: its outer aura is a procedural plane attached to the review camera. It is a preview equivalent of Meridian's analytical glow, not an exportable atmospheric mesh. The inner shell is a simplified view-angle treatment; native daylight-dependent rim colour still belongs to the later renderer proof.

Move **Preview Sun — move to change time of day** to relight the surface and reveal different night lights. The separate softbox is a studio material-review aid. It is not a proposed additional physical Sun in Meridian. The existing renderers need explicit normal/roughness and satin-highlight support to reproduce this finish; swapping only the colour images would not reproduce the Blender material.

## Provenance and material

No satellite photographs or generated perspective images are used as surface textures. The selected generated image 02 is packed solely as an art-direction reference.

- Coastlines and lakes: Natural Earth 1:10m land/lakes GeoJSON from `nvkelso/natural-earth-vector`. [Natural Earth terms](https://www.naturalearthdata.com/about/terms-of-use/) place the data in the public domain. Supersampled polygon masks constrain the authored colour treatment; coastlines are generalized.
- Relief: [GMT Earth relief](https://www.generic-mapping-tools.org/remote-datasets/earth-relief.html), `earth_relief_06m_g.grd`, SRTM15 Earth Relief v2.7 at six arc minutes, filtered to a 31.5 km full width. Source elevation work: [SRTM15+ at Scripps](https://topex.ucsd.edu/WWW_html/srtm15_plus.html), Tozer et al. (2019), DOI 10.1029/2019EA000658. Elevation data, not photographic colour; retain its provenance for distribution review.
- Night emission: 5,764 Natural Earth populated-place points with population above 15,000, weighted and softened into amber marks. These are stylized recorded settlements, not measured nighttime light intensities. Coverage needs a geographic review before acceptance.
- Colour: original cobalt ocean, turquoise coast, jade land, apricot dry-region and pearl ice palette. Regional blends and seeded spherical pigment variation are authored atlas conventions, not current climate, vegetation, snow or weather observations.
- Finish: nonmetallic Principled material, IOR 1.48, coat weight 0.22, coat roughness 0.34; mapped roughness and terrain normals, fine procedural enamel grain. Height and normals are intentionally exaggerated for the physical-object study; geometry retains a spherical silhouette.
- Colour and night maps use sRGB; roughness, normal and height are non-colour data. UVs are equirectangular, north up, Greenwich at centre, date line at the seam. The shader/Blender vertical UV convention is handled in the scene script.

Input and output SHA-256 values are recorded in the manifest. The 2K colour/night WebPs total about 163 KB; runtime transfer size and fidelity are not yet accepted.

## Immediate next step

Lance reviews this real Blender material against selected concept 02: colour richness, satin sheen, terrain relief and the softness/width of the atmosphere. Stronger glints remain visible in some angles and may need tuning. Keep the current app intact while this appearance is reviewed. After the Blender direction is accepted, prepare the separately scoped isolated native proof on Hooli, with marker alignment, time scrubbing and performance checks from the [exploration checklist](../../../meridian-globe-exploration.md).
