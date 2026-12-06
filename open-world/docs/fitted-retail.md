# Fitted retail (Android preview 15)

Four walk-in shops use nine real-world, textured assets adapted from Poly Haven's CC0 model catalog. The exact source pages, authors, download SHA-256 values, mobile triangle counts, dimensions and final GLB hashes are in [the receipt](../assets/interiors/library_real/source-manifest.json). No paid downloads, redistribution-restricted materials, or runtime downloads.

- Talon: upholstered delivery seating, a laptop and order binder.
- Forge: real steel tool cart, tool chest, cordless drill and parts crate.
- Prism: storage cart at the prep station, mixing tins, crate and batch binder.
- Bay & Beam: a leather lounge chair, stock cart, bench tools and storage. The four functional purchasable samples are still the garage versions, not the decoration models.

Godot loads only the current room's new props after showing the entry overlay. Each uses the existing baked shop shader; none adds a runtime light. Ambient occlusion is folded into the diffuse texture, with 256–512px JPEG budget, so the shader still needs one diffuse texture fetch on these meshes. Room layouts preserve the shop desk, door, parking, and economy scripts. New larger objects have fixed, simple box collision; bench details ride existing furniture footprints.

## Reproduction

Fetch the glTF files and included paths recorded in the manifest into an external cache (one directory per asset), with its recorded file map saved as `source.json` in each asset directory. Match every original SHA-256 before use. Then run:

```sh
python tools/art/prepare_retail_textures.py /path/to/verified/cache
blender -b --python-exit-code 1 --python tools/art/build_retail_library.py -- /path/to/verified/cache "$PWD/assets/interiors/library_real"
```

The approved output contains nine unique meshes: 17,539 triangles total versus 111,931 upstream, and 1,144,448 bytes before packaging. Those are asset counts, not device frame-rate measurements. For engine behavior run the Android preview CI, including the automatic-entry/retail-material smoke tests and Compatibility renderer view captures.
