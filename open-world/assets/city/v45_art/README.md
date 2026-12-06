# V45 optional art sample

Original project art curated from the published assets/world-library commit
ab8a0c25175d67131ab561b90ebbd49f3e31e452 of NeonFoundry-Racing.

- Batch 02 models: Prism Finish, Bay & Beam, North Belt Transit Canopy,
  Civic Plaza Information Kiosk, Covered Utility Trench. They retain the
  original relative models/atlas paths.
- Batch 03: Twin Ditch Delineators, a standalone lightweight roadside pair.
- Batch 05: two 512 px surface sets, aged asphalt and broomed sidewalk.
  The budget runtime preset uses the original albedo and normal files,
  a uniform roughness, and no unused third texture channel.

Art set placement is deliberately opt-in and local to the gameplay caller.
No assets are loaded until mounted or materials called. No entrances,
collision bodies, light sources, scenes, map geometry, or gameplay scripts
are included in the assets. Filenames and art bytes are unmodified from the
source commit; SHA-256 values are in SHA256SUMS.txt.
