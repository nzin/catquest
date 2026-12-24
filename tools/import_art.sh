#!/bin/bash
# Copies the art the game uses from assets/ (ignored by Godot) into art/.
# Usage: tools/import_art.sh [cat_color]
# Colors: white_cat (default) orange_cat orange_patch black_cat black_cat_yellow_eyes
#         black_and_white_cat grey_cat sandy_cat tan_cat
set -euo pipefail
cd "$(dirname "$0")/.."
color="${1:-white_cat}"
cat_src="assets/animatedcatgamecharacterpack--14604e838r2l0z058z/keyframes"
spring="assets/Springthemedgameassetcollection_Y8ZwKq1nFB"

if [ ! -f "$cat_src/__${color}_idle_000.png" ]; then
  echo "Unknown cat color: $color" >&2
  exit 1
fi

mkdir -p art/cat art/tiles/purple art/tiles/pink art/props art/env art/bg art/water

# game name : name in the pack ("tranistion" is the pack's own spelling)
for pair in idle:idle run:run jump:jump sleeping:sleeping wake:sleep_transition_from \
            sit_down:sit_tranistion_to sitting:sitting; do
  name="${pair%%:*}"; source="${pair##*:}"
  for file in "$cat_src/__${color}_${source}"_[0-9][0-9][0-9].png; do
    number="${file##*_}"
    cp "$file" "art/cat/${name}_${number}"
  done
done

tiles="block-outer-corner-with-platform-top-left block-top-with-platform-horizontal-repeating
       block-outer-corner-with-platform-top-right block-left-edge-vertical fill-texture
       block-right-edge-vertical island-left-end island-center-repeating island-right-end"
for t in $tiles; do
  cp "$spring/tilesets/purple_tile_set/seperate_tiles/$t.png" art/tiles/purple/
  cp "$spring/tilesets/pink_tile_set/tiles/$t.png" art/tiles/pink/
done

cp "$spring"/platformer_props/spinning_coin/gold_coin_*.png art/props/
cp "$spring"/platformer_props/{chest_closed,chest_open,crate_01,sign_post_light_with_paper}.png art/props/
cp "$spring"/environmental_props/trees/*.png art/env/
cp "$spring"/environmental_props/bushes/*.png art/env/
cp "$spring"/environmental_props/flowers/{tulip_red,tulip_yellow,tulip_white,snowdrop_pink,dogwood_blue}.png art/env/
cp "$spring"/environmental_props/plants/{grass_green_01,grass_green_02,fiddle_head_large_green_01}.png art/env/
cp "$spring"/environmental_props/{rock_bare,rock_grass_top}.png art/env/
cp "$spring"/background/{sky_stripe,background_mountains,cloud_02,cloud_03,cloud_04}.png art/bg/
cp "$spring"/background/foreground_hill_*.png art/bg/
cp "$spring"/tilesets/animated_water_tiles/{fill,water_tile_frame_*}.png art/water/

echo "Art imported with $color."
