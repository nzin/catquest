#!/bin/bash
# Copies the art the game uses from assets/ (ignored by Godot) into art/.
set -euo pipefail
cd "$(dirname "$0")/.."
cat_src="assets/animatedcatgamecharacterpack--14604e838r2l0z058z/keyframes"
spring="assets/Springthemedgameassetcollection_Y8ZwKq1nFB"
sky="assets/Floatingislandenviromentcreationpack--1c5k1p4t952c1p941s/pngs"

mkdir -p art/tiles/purple art/tiles/pink art/props art/env art/bg art/water art/sky

# Every color of the pack, so it can be chosen in the start menu (scripts/Settings.cs).
for color in white_cat orange_cat orange_patch black_cat black_cat_yellow_eyes \
             black_and_white_cat grey_cat sandy_cat tan_cat; do
  mkdir -p "art/cat/$color"
  # Hanging from a liana: one still of the cat up on its hind legs.
  cp "$cat_src/__${color}_beg_005.png" "art/cat/$color/hang_000.png"
  # game name : name in the pack ("tranistion" is the pack's own spelling)
  for pair in idle:idle run:run jump:jump sleeping:sleeping wake:sleep_transition_from \
              sit_down:sit_tranistion_to sitting:sitting scratch:scratch; do
    name="${pair%%:*}"; source="${pair##*:}"
    for file in "$cat_src/__${color}_${source}"_[0-9][0-9][0-9].png; do
      number="${file##*_}"
      cp "$file" "art/cat/$color/${name}_${number}"
    done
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
cp "$spring"/platformer_props/{chest_closed,chest_open,crate_01,sign_post_light_with_paper,sign_post_dark}.png art/props/
cp "$spring"/environmental_props/trees/*.png art/env/
cp "$spring"/environmental_props/bushes/*.png art/env/
cp "$spring"/environmental_props/flowers/{tulip_red,tulip_yellow,tulip_white,snowdrop_pink,dogwood_blue}.png art/env/
cp "$spring"/environmental_props/plants/{grass_green_01,grass_green_02,fiddle_head_large_green_01}.png art/env/
cp "$spring"/environmental_props/{rock_bare,rock_grass_top}.png art/env/
cp "$spring"/background/{sky_stripe,background_mountains,cloud_02,cloud_03,cloud_04}.png art/bg/
cp "$spring"/background/foreground_hill_*.png art/bg/
cp "$spring"/tilesets/animated_water_tiles/{fill,water_tile_frame_*}.png art/water/

# The floating islands of the sky are far larger than needed: shrink the copies.
# shrink <largest side in pixels> <file in the pack> <name in art/sky>
shrink() {
  sips -Z "$1" "$sky/$2.png" --out "art/sky/$3.png" >/dev/null
}
for i in 1 2 3; do
  shrink 1024 "blank_islands/island_$i" "island_$i"
  shrink 384 "trees/tree_${i}_green_1" "tree_$i"
  shrink 384 "trees/tree_$((i + 2))_green_2" "tree_$((i + 3))"
  shrink 256 "bushes_grasses/dark_green/dark_green_bush_0$i" "bush_$i"
  shrink 256 "bushes_grasses/island_grass_green/island_grass_green_0$i" "grass_$i"
done
shrink 128 rocks/rock_1 rock_1
shrink 128 rocks/rock_3 rock_2
shrink 128 flowers/flower_1_red flower_1
shrink 128 flowers/flower_2_blue flower_2
shrink 128 flowers/flower_3_yellow flower_3
for i in 1 2 3 4 5; do
  shrink 512 "clouds/cloud_$i" "cloud_$i"
done
shrink 1080 clouds/sky_color_repeating sky
shrink 345 premade_islands/premade_island_far_off_1 far_island_1
shrink 453 premade_islands/premade_island_far_off_2 far_island_2

# The spider of level 4, shrunk too.
spider="assets/Enemyblackwidowspidergameasset_zkxnremZrP/keyframes"
mkdir -p art/spider
for file in "$spider"/__black_black_widow_{move,idle,bite,hurt}_[0-9][0-9][0-9].png; do
  name="${file##*__black_black_widow_}"
  sips -Z 384 "$file" --out "art/spider/$name" >/dev/null
done
# The stars over a stomped spider: those of the crabs, in the pirate pack.
stars="$(echo assets/Piratecrab*)/spriter_file_png_parts/confused"
for file in "$stars"/__status_effect_01__KO_[0-9][0-9][0-9].png; do
  sips -Z 200 "$file" --out "art/spider/stars_${file##*_}" >/dev/null
done

# The dog, the other pet of the start menu.
tools/import_dog_art.sh

# The Ice Caverns of level 5.
tools/import_cave_art.sh

# The springs, planks and other moving parts of level 9's trees.
tools/import_castle_art.sh

# The mine cart ride.
tools/import_mine_art.sh

# The guards of the mine.
tools/import_guard_art.sh

# Level 9, the jungle and the mine.
tools/import_jungle_art.sh


# The ships and the things of the pirates, level 11.
tools/import_pirate_art.sh

# The wreck and the cat's own ship, level 12.
tools/import_quest_art.sh

echo "Art imported."
