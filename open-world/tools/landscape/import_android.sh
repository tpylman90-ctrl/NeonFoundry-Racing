#!/bin/sh
set -eu
godot --headless --editor --import
for name in bark sediment scree woodland salt_sand sediment_relief; do
    sed -i 's@^compress/mode=0$@compress/mode=2@' "assets/city/landscape/$name.jpg.import"
done
for name in foundry_day foundry_dusk; do
    sed -i 's@^compress/mode=0$@compress/mode=1@;s@^compress/lossy_quality=.*$@compress/lossy_quality=0.95@' "assets/city/landscape/$name.jpg.import"
done
godot --headless --editor --import
