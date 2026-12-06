#!/bin/sh
# Reproduce the fleet-specific Android import settings from the project root.
# New craft have one instance on the showroom and one equipped road instance;
# they never need extra imported shadow proxy or automatic LOD geometry.
set -eu
godot --headless --editor --import
for model in assets/craft/fleet/*.glb.import; do
    sed -i 's@^meshes/generate_lods=true$@meshes/generate_lods=false@;s@^meshes/create_shadow_meshes=true$@meshes/create_shadow_meshes=false@' "$model"
done
for tex in assets/craft/fleet/*.jpg.import; do
    sed -i 's@^compress/mode=0$@compress/mode=2@' "$tex"
done
godot --headless --editor --import
