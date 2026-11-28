# Canyon Lab V2 — continuous sandstone canyon

Status: prototype, pending owner visual review. Main game unchanged.

V1 baseline: 240,499 placed triangles, 165 components.
V2 measured from generated GLB re-import: 64,880 placed triangles, 103 components, 7 unique geometry meshes. Reduction: 73.02%.
Both continuous cliff meshes: 21,720 triangles each; watertight after welding duplicated UV seam vertices.
Wall length: 156 m. Two embedded sandstone PBR materials, each with 2048x1024 base-color, normal and metallic-roughness maps. Six images in total. Export size: 14,048,336 bytes.
Four reused boulder meshes and a vertex-colored floor.

Method: ring-section mesh construction with irregular cliff crest, wandering centerline, variable passage width, recessed vertical fractures and broad sedimentary terraces. Procedural material fields baked directly to UV textures (not high-to-low sculpt baking). Python/VTK local prototype, not Blender. VTK visual review uses base color; normal/roughness runtime appearance and Android performance remain unverified. End-cap UVs are provisional; exterior cliffs and ground detail need improvement.

The GLB, generation script, and renders are delivered through the accompanying chat; no binary asset is integrated into the game or published on main. This record is not production approval.
