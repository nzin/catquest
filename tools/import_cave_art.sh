#!/bin/bash
# The art of the Ice Caverns, copied (and shrunk) from assets/ into art/cave/.
# Run by import_art.sh, or on its own.
set -euo pipefail
cd "$(dirname "$0")/.."

# The folders end with a code that changes from one download to another.
cave=$(echo assets/cavelevelcreationpack*)
door=$(echo assets/sideviewdoorandkey*)
spikes=$(echo assets/Animatedfloorspikes*)
levers=$(echo assets/leverspack*)
bat=$(echo assets/enemybatgamesprite*)

mkdir -p art/cave

# shrink <largest side in pixels> <file> <name in art/cave>
shrink() {
  sips -Z "$1" "$2" --out "art/cave/$3.png" >/dev/null
}

for t in top-edge-square outer-top-left outer-top-right left-edge-2 bottom-edge-square \
         left-bottom-outer right-bottom-outer flat-color-square \
         platform-left-edge platform-short platform-right-edge; do
  cp "$cave/repeating-tiles/$t.png" art/cave/
done

for i in 1 2 3 4 5; do
  sips --resampleHeight 768 "$cave/background/bg-_pillar_$i.png" --out "art/cave/pillar_$i.png" >/dev/null
done
for i in 1 2 3; do
  shrink 384 "$cave/mid-ground/stag-tite-mite_$i.png" "rock_$i"
done
for i in 1 2 3 4; do
  shrink 192 "$cave/crystals/blue/crystal-$i.png" "crystal_$i"
done
shrink 256 "$cave/crystals/blue/glow.png" glow
shrink 256 "$cave/crystals/blue/shard-2.png" shard_1
shrink 256 "$cave/crystals/blue/shard-3.png" shard_2

shrink 384 "$door/PNGS/door_side.png" door_side
shrink 384 "$door/PNGS/door_open.png" door_open
cp "$door/PNGS/key_02.png" art/cave/key.png
cp "$door/PNGS/key_01.png" art/cave/key_blue.png

# Hidden, showing its tip, and out.
cp "$spikes/keyframes/long_metal/long_metal_spike_01.png" art/cave/spike_1.png
cp "$spikes/keyframes/long_metal/long_metal_spike_02.png" art/cave/spike_2.png
cp "$spikes/keyframes/long_metal/long_metal_spike_04.png" art/cave/spike_3.png

shrink 192 "$levers/PNGS/lever_03_01.png" lever_off
shrink 192 "$levers/PNGS/lever_03_03.png" lever_on

for i in 0 1 2 3 4 5 6 7; do
  shrink 192 "$bat/keyframes/__purple_bat_fly_mouth_closed_00$i.png" "bat_00$i"
done
