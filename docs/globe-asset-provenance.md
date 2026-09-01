# Meridian globe texture provenance

Meridian bundles two static, offline, equirectangular Earth textures. They preserve observed geography and are not generated or artistically invented approximations.

## Day surface

- Bundled file: `WorldClock/Resources/earth-day-4k.jpg`
- Source work: NASA Earth Observatory, **December, Blue Marble Next Generation**
- Source record: https://visibleearth.nasa.gov/images/74218/december-blue-marble-next-generation/74226l
- Downloaded source: https://eoimages.gsfc.nasa.gov/images/imagerecords/74000/74218/world.200412.3x5400x2700.jpg
- Source credit: Reto Stöckli, NASA Earth Observatory; Terra MODIS data
- Source dimensions: 5400 × 2700 JPEG
- Transformation: resized once with macOS `sips` to 4096 × 2048 and JPEG quality 78; no crop, repainting, generated detail, or geographic alteration
- Bundled SHA-256: `2cefb54295f73434f5c2b9fe082511f738557d439016d03a3bb9f8db625c3c79`

## Night surface

- Bundled file: `WorldClock/Resources/earth-night-4k.jpg`
- Source work: NASA Earth Observatory, **Earth at Night (Black Marble) 2016 Color Maps**
- Source record: https://visibleearth.nasa.gov/images/144898/earth-at-night-black-marble-2016-color-maps/144957l
- Downloaded source: https://eoimages.gsfc.nasa.gov/images/imagerecords/144000/144898/BlackMarble_2016_3km.jpg
- Source credit: NASA Earth Observatory image by Joshua Stevens, using Suomi NPP VIIRS data from Miguel Román, NASA GSFC
- Source dimensions: 13500 × 6750 JPEG
- Transformation: resized once with macOS `sips` to 4096 × 2048 and JPEG quality 82; no crop, repainting, generated detail, or geographic alteration
- Bundled SHA-256: `4139b3793f26e30f3808feb99506aa85054b367864ce9b7a3c428a97f1a1eee5`

## Rights and attribution

NASA’s media usage guidelines state that NASA images and texture-map media generally are not subject to copyright in the United States and may be used factually without implying NASA endorsement; NASA should be acknowledged as the source. The source records identify NASA Earth Observatory imagery and do not mark either selected asset as third-party copyrighted material.

- NASA Images and Media Usage Guidelines: https://www.nasa.gov/nasa-brand-center/images-and-media/
- Meridian uses no NASA insignia, logotype, person likeness, or endorsement claim.
- The app should retain a NASA/Earth Observatory acknowledgement in its eventual credits or legal surface before release.

## Resolution decision

M5 retains the compressed 4096 × 2048 pair required by the product brief. On Hooli, a temporary 8192 × 4096 candidate pair was produced from NASA's 21600 × 10800 day source and 13500 × 6750 night source, then measured with the same `MTKTextureLoader` options used by Meridian (`sRGB`, top-left origin, and generated mipmaps).

- Matched 900-pixel Retina review crops showed no material visible improvement at Meridian's rendered globe size.
- Metal load time for the pair rose from 0.093 seconds at 4K to 0.166 seconds at 8K.
- Maximum resident set size in the isolated loader process rose from 121,864,192 bytes to 427,507,712 bytes; peak memory footprint rose from 165,774,032 bytes to 503,366,616 bytes.
- Compressed texture payload rose from about 1.9 MB to 6.5 MB, adding about 4.6 MB to the application before other packaging effects.
- Each uncompressed BGRA8 texture grows from approximately 32 MiB at 4K to approximately 128 MiB at 8K before mipmaps, making the two-texture base cost roughly 64 MiB versus 256 MiB.

The 8K pair is therefore not adopted for M5. Its memory and load penalties are substantial, while the visible benefit at the actual product scale is negligible.
