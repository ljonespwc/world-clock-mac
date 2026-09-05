# Meridian globe asset provenance

Meridian's production globe uses an authored satin-enamel surface constrained by real geography, terrain, climate regions, ice, and measured nighttime illumination. It is not a photographic Earth skin and it is not a live raster feed. The concept direction was explored with generated imagery; the runtime maps were then built deterministically from the sources below.

The native and web renderers share the same geographic identity and runtime Sun calculation. Each renderer applies its own material shading, so exact pixel parity is not required.

## Native production package

All four native maps are 4096 × 2048, equirectangular, north-up, Greenwich-centred, and joined at the date-line seam. Longitude repeats and latitude clamps in the renderer.

| Bundled file | Colour handling | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| `WorldClock/Resources/EnamelGlobe/basecolor-4k.png` | sRGB | 3,922,126 | `dfd76c0cf2206e70b685865cd0c9696b24ae72a6d467077dd462316eeff6f543` |
| `WorldClock/Resources/EnamelGlobe/night-emission-4k.png` | sRGB | 865,493 | `4d992c2a2d092cbcfb9f2f7d685221e56387f82d25550435b5855d2569f5fd40` |
| `WorldClock/Resources/EnamelGlobe/normal-4k.png` | linear data | 5,513,948 | `5d3b50b2433806d0e44bac6e6486b52d96506926203c5dbe96ed07cde47d699a` |
| `WorldClock/Resources/EnamelGlobe/roughness-4k.png` | linear data | 705,695 | `cdf18436dd773e2d3f749237551699939eb5091c5a7f9b1c34e94af7daca4b7e` |

The normal-map basis is east, north, outward. Image V increases southward, but the green channel points north. The geometric sphere normal controls the solar terminator; the normal map affects material relief only. The atmosphere remains a runtime shader treatment and is not baked into any map.

## Web production package

The shared viewer carries optimized 2048 × 1024 derivatives in its own static asset directory. The authoritative package and manifest are retained at `docs/design/globe-exploration/runtime-web/`.

| File | Colour handling | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| `earth-day.webp` | sRGB | 154,618 | `9805ac8735b81b96b4b1c86dcf687f033c0f1741c7b3bbe64adf3207e49f089d` |
| `earth-night.webp` | sRGB | 90,240 | `5dc839ab8e96e49f825857c603cd688246b7716d5303420d6e650c5d77fe6692` |
| `earth-normal.png` | linear data | 1,407,484 | `e1b8ca1a4136259de5ec41652247779320b3acab916505e332577d93bec190e1` |
| `earth-roughness.png` | linear data | 202,496 | `99115119508bb12321581f2bc179ea9f5da1ddc98e0af73a5aa166248d1b5e01` |

The normal derivative was box-downsampled, seam-averaged, assigned neutral pole rows, renormalized, and stored losslessly. Roughness was box-downsampled and seam-averaged. The web manifest records these transformations.

## Day surface inputs

The surface colour is original Meridian artwork. Measurements and classifications constrain geography; no satellite photograph is used as daytime colour.

- **Coastlines, lakes, ice, and geographic masks:** Natural Earth 1:10m data, distributed in the public domain under [Natural Earth terms](https://www.naturalearthdata.com/about/terms-of-use/).
- **Terrain:** [GMT Earth relief](https://www.generic-mapping-tools.org/remote-datasets/earth-relief.html), SRTM15+ v2.7, using eight three-arc-minute gridline-registered tiles and a 15.7 km filter. Underlying reference: Tozer et al. (2019), DOI 10.1029/2019EA000658.
- **Climate palette constraint:** Beck et al. (2023), historical 1991–2020 Köppen-Geiger 0.1-degree layer, [paper](https://doi.org/10.1038/s41597-023-02549-6) and [dataset](https://figshare.com/articles/dataset/koppen_geiger_tif_zip/21937571), licensed CC0. It guides artistic regional pigment; it is not live weather or a claim about current vegetation.
- **Original Meridian treatment:** deep cobalt oceans, turquoise shallows, jade land, apricot deserts, pearl ice, direction-independent terrain pigment variation, enamel roughness, and runtime material response.

Input download URLs and checksums are recorded in `docs/design/globe-exploration/blender-proof-v2/source-manifest.json`. Output settings and checksums are recorded in `docs/design/globe-exploration/blender-proof-v2/map-manifest.json`.

## Night illumination input

Night emission uses NASA Earth Observatory's 2016 Black Marble grayscale composite from Suomi NPP VIIRS observations: [source page](https://science.nasa.gov/earth/earth-observatory/earth-at-night/maps/) and [source GeoTIFF](https://assets.science.nasa.gov/content/dam/science/esd/eo/images/imagerecords/144000/144897/BlackMarble_2016_3km_gray_geo.tif).

Processing area-resampled the measured grayscale field to the target dimensions, applied one uniform warm RGB multiplier `[1, 0.78, 0.48]`, equalized date-line edge texels, and kept polar rows dark. No synthetic settlement points, invented connecting lines, or population-derived brightness were added.

This is historical observed illumination—not current population, live lights, or calibrated radiance. Industrial and other non-residential sources may be present. Credit: NASA Earth Observatory / Suomi NPP VIIRS / Black Marble team. NASA's [media usage guidelines](https://www.nasa.gov/nasa-brand-center/images-and-media/) apply; no endorsement is implied.

The source checksum, complete transformation, output hashes, and coordinate samples are recorded in `docs/design/globe-exploration/blender-proof-v3/night-manifest.json`.

## Authoring and reproducibility

The editable Blender scenes, full source downloads, and build environments remain in the isolated Hooli asset lab at `/Users/clockdev/Developer/meridian-globe-lab`. Review scripts, map-generation scripts, manifests, representative renders, and native integration evidence are mirrored under `docs/design/globe-exploration/`.

The former NASA Blue Marble day JPEG and earlier Black Marble night JPEG were removed from the shipping target when the satin-enamel package became the production candidate. They remain recoverable from Git history and the isolated globe lab; the app does not ship both texture families.
