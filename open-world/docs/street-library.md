# Street Library (Android preview 16)

The city now uses **14 Poly Haven CC0 prop models and nine new photographic scans**. These changes apply outside the shops, across the existing 36-block road map. No route, shop entrance, economy item, road collision, streamed cell size, or APK package/signing identity changed.

| District | Wall and ground palette | New road-height details |
| --- | --- | --- |
| Foundry | Copper/red factory brick, warm soot-toned curbs, repaired asphalt | Loading shutter, chipped concrete barriers, drums, steel street pole and fire hydrant |
| Meridian Gardens | Pale sandstone, herringbone paving, muted olive planting beds | Two tree silhouettes replace box canopies, public benches, wood planters, shrub beds and park sculpture |
| Neon Exchange | Lavender-gray ceramic facades, deep ink trim, square plaza tiles | Repeated streetside furniture, street poles and planter clusters through Signal Plaza |
| Canalworks | Blue-green corrugated steel, aged cobbled asphalt, ochre dock trim | Utility hut roller shutter, cargo drums and quay stones |
| Skyline Heights | Cool precast concrete, light neutral walks, steel blue trim | North boulevard seating pads, tall street poles, tree pockets and sculpture |

The [street mesh manifest](../assets/city/street_library/source-manifest.json) records the model pages, authors, original and shipped triangle counts, source-file hashes, and shipped GLB hashes. The [scan manifest](../assets/city/district_materials/source-manifest.json) records texture sources and channel packing. Both catalogs use [Poly Haven's CC0 license](https://polyhaven.com/license); redistribution is permitted. No Blender add-on account, subscription, or paid item was used.

- Blender selected one clean variant from source files with alternatives, grounded the meshes at the origin, simplified the geometry and kept the source material detail small enough for mobile. Unmodified sources stay outside the project.
- Near-road models use one MultiMesh per type, per active district block. Far buildings and road geometry remain resident as before. No new live Light3D nodes, shadow-casting street props, or gameplay collision.
- A repair patch chooses one of two asphalt scans using the road's existing noise sample; no overlay geometry or additional texture sample in the repaired pixels. The façade/ground shader swaps existing slots by district instead of adding passes.
- The smoke tour tests all connections, street asset import/budget, off-road prop origins and streamed block activation. Preview frames are captured from Godot's Compatibility renderer. Desktop renderer checks are not Android FPS measurements.

To regenerate, place the verified provider glTF files and their includes under an external source cache, one directory per asset, with its exact source receipt saved as `source.json`. Cache the official Poly Haven model index there as `model-index.json` for author credits. The input layout matches the source-file map in the manifest.
```sh
python tools/art/prepare_street_textures.py /path/to/verified/cache
blender -b --python-exit-code 1 --python tools/art/build_street_library.py -- /path/to/verified/cache "$PWD/assets/city/street_library"
python tools/art/build_district_scans.py assets/city/district_materials /path/to/scan/cache
```
