#!/bin/bash
# The art of level 10, the Season Garden, copied (and shrunk) from assets/ into
# art/season/. Spring is already there (import_art.sh); this adds winter, and the
# flower of the blossom. Run by import_art.sh, or on its own. A git worktree uses
# the assets/ of the main checkout, or give another folder with ASSETS=.
set -euo pipefail
cd "$(dirname "$0")/.."

assets="${ASSETS:-assets}"
if [ ! -d "$(echo "$assets"/Winterscenecreationkit*)" ]; then
  assets="$(git rev-parse --git-common-dir)/../assets"
fi

# The folders end with a code that changes from one download to another.
winter="$(echo "$assets"/Winterscenecreationkit*)/PNGS"
spring="$(echo "$assets"/Springthemedgameassetcollection*)"

mkdir -p art/season/tiles

# shrink <largest side in pixels> <file> <name in art/season>
shrink() {
  sips -Z "$1" "$2" --out "art/season/$3.png" >/dev/null
}

# The same nine tiles as the spring ones.
for t in block-outer-corner-with-platform-top-left block-top-with-platform-horizontal-repeating \
         block-outer-corner-with-platform-top-right block-left-edge-vertical fill-texture \
         block-right-edge-vertical island-left-end island-center-repeating island-right-end; do
  cp "$winter/tileset/separate_tiles/$t.png" art/season/tiles/
done

props="$winter/environmental_props"
shrink 300 "$props/snow_hill.png" snow_hill
shrink 300 "$props/bare_bush.png" bare_bush
shrink 300 "$props/bramble.png" bramble
shrink 360 "$props/bushes/bush_01_green_01.png" bush_snow
shrink 700 "$props/trees/large_trunk_01.png" trunk_brown
shrink 700 "$props/trees/large_trunk_02.png" trunk_grey
shrink 420 "$props/trees/pine_green_01_snow_01.png" pine_1
shrink 420 "$props/trees/pine_green_02_snow_01.png" pine_2
shrink 256 "$winter/platformer_props/stone_block.png" stone
shrink 1200 "$winter/background/farground_mountains.png" far_mountains
shrink 600 "$winter/background/purple_mountain_01.png" mountain_1
shrink 600 "$winter/background/light_purple_mountain_01.png" mountain_2
shrink 600 "$winter/background/blue_monutain_01.png" mountain_3
for i in 1 3 4; do
  shrink 600 "$winter/background/cloud_0$i.png" "cloud_$i"
done
cp "$winter/background/sky_colora.png" art/season/sky.png

shrink 454 "$spring/environmental_props/flowers/dogwood_pink.png" blossom_flower
