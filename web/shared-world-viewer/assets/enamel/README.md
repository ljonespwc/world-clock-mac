# Meridian satin-enamel runtime assets

Copied byte-for-byte on September 5, 2026 from the approved `docs/design/globe-exploration/runtime-web/` package in the personal control checkout. The viewer builds entirely from its own files; it has no dependency on the control checkout, Hooli, Blender or a remote raster service. `manifest.json` records the four shipped hashes, dimensions, normal convention and transformations. `tests/enamel.test.ts` verifies every byte count and hash.

The maps in `public/assets/` are 2048×1024, equirectangular, north at top, Greenwich centered, with the date line at the longitude seam. The total is 1,854,838 bytes. The former two satellite-texture maps are replaced, not shipped as a second theme. The unrelated accepted Places hero remains unchanged.

## Source credits and rights

- **Authored colour, normal and roughness:** Meridian's original palette, regional blending, terrain pigments and material treatment. Geographic constraints come from Natural Earth, GMT SRTM15+ v2.7, and Beck et al.'s historical climate classifications. Colour has no baked Sun, camera highlight or atmosphere. `day-source-manifest.json` preserves the upstream URLs and source hashes; `day-authoring-record.md` is an archival copy of the supplied authoring record (its relative lab links refer to the original handoff, not runtime dependencies).
- **Natural Earth:** land, lakes and glaciers, 1:10m data. [Public-domain terms](https://www.naturalearthdata.com/about/terms-of-use/). No endorsement is implied.
- **Terrain:** GMT's 03m, gridline-registered SRTM15+ v2.7 derivatives, with approximately 15.7 km filtering. Credit Tozer et al. (2019), *Global Bathymetry and Topography at 15 Arc Sec: SRTM15+*, DOI [10.1029/2019EA000658](https://doi.org/10.1029/2019EA000658), and [GMT Earth Relief](https://www.generic-mapping-tools.org/remote-datasets/earth-relief.html). The supplied record carries attribution but does not supply a separate dataset licence text; no blanket CC0 or ownership claim is made for the terrain inputs.
- **Climate:** Beck et al. (2023), historical 1991–2020 0.1° classification, [Figshare dataset](https://figshare.com/articles/dataset/koppen_geiger_tif_zip/21937571), CC0 per supplied source manifest. This constrains the artistic palette; it does not depict current weather or vegetation.
- **Night emission:** NASA Earth Observatory / Black Marble / Suomi NPP VIIRS team, [2016 observed night illumination](https://science.nasa.gov/earth/earth-observatory/earth-at-night/maps/). Uniform warm tint of measured patterns; no invented settlements or population-based intensity. Historical imagery is not live lights, current population or calibrated radiance. `night-source-manifest.json` preserves the source hash, processing and coordinates. `night-authoring-record.md` preserves the supplied source/rights record. Follow [NASA media usage guidance](https://www.nasa.gov/nasa-brand-center/images-and-media/); NASA endorsement is not implied.

Generated images established the material concept. These runtime maps were built deterministically from geographic constraints and authored pigments; the night map is satellite-derived. No image-generation or mapping dependency ships.

## Web treatment

The WebGL renderer uploads all maps with browser unpack colour conversion disabled. Colour and emission are decoded from sRGB in the shader, lit in linear space, and encoded for the canvas. Normals and roughness are sampled as data. Normal green points north even though image V increases southward. Filtered normals are renormalized. This WebGL 1 path filters stored encoded colour texels before shader decoding; it is a simpler web treatment than hardware sRGB mip filtering in Metal.

Longitude repeats; latitude clamps. All maps have mipmaps. [Explicit texture gradients](https://registry.khronos.org/webgl/extensions/EXT_shader_texture_lod/) use the shortest wrapped longitude difference to avoid a blurred date-line stripe. If the two required standard extensions are unavailable, all four maps still render with linear filtering at base level. This compatibility fallback preserves relief and trades some minification smoothness for seam stability.

The original web geometric Sun/daylight boundary, orthographic projection and blue atmosphere remain. Terrain normals only affect diffuse relief and broad dielectric sheen; roughness varies that sheen. Measured emission is gated to night. No alternate clock, camera animation or continuous render loop was added.
