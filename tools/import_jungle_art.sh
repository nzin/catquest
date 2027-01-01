#!/bin/bash
# The art of level 9, the jungle and the mine, copied (and shrunk) from assets/
# into art/jungle/ and art/mine/ (the cart ride's is in import_mine_art.sh). Run
# by import_art.sh, or on its own. As there, a git worktree uses the assets/ of
# the main checkout, or give another folder with ASSETS=.
set -euo pipefail
cd "$(dirname "$0")/.."

assets="${ASSETS:-assets}"
if [ ! -d "$(echo "$assets"/Megaminecreationpack*)" ]; then
  assets="$(git rev-parse --git-common-dir)/../assets"
fi

# The folders end with a code that changes from one download to another.
jungle="$(echo "$assets"/Megajunglesceneconstruction*)/enviromental_assets"
rocks="$(echo "$assets"/JunglelevelRocks*)/png"
vines="$(echo "$assets"/vinecreatorpack*)/PNGS"
winch="$(echo "$assets"/Platformconveyor*)/pngs"
door="$(echo "$assets"/sideviewdoorandkey*)/PNGS"
spring="$(echo "$assets"/animatedspringboard*)/pngs/green"
cannon="$(echo "$assets"/Animatedcannon*)/pngs/green"
spikes="$(echo "$assets"/Animatedfloorspikes*)"
mine="$(echo "$assets"/Megaminecreationpack*)/PNGS"
castle="$(echo "$assets"/Castlecreatorgameassetmegapack*)/PNGS"
blocks="$(echo "$assets"/Junglelevelbuildingblocks*)/pngs"

temple="$(echo "$assets"/2dtemplelevelinterior*)/PNGS"

mkdir -p art/mine art/jungle art/temple

# shrink <largest side in pixels> <file> <name in art>
shrink() {
  sips -Z "$1" "$2" --out "art/$3.png" >/dev/null
}
# keep <file> <name in art>
keep() {
  cp "$1" "art/$2.png"
}

# The trees.
shrink 700 "$jungle/palms/palm_trunk_2_dark_brown.png" jungle/trunk_1
shrink 700 "$jungle/palms/palm_trunk_3_dark_brown.png" jungle/trunk_2
shrink 420 "$jungle/palms/palm_leaves_1_bright_green.png" jungle/palm_1
shrink 460 "$jungle/palms/palm_leaves_2_light_green.png" jungle/palm_2
shrink 360 "$jungle/trees/branch_leaves_dark_green.png" jungle/leaves_dark
shrink 360 "$jungle/trees/branch_leaves_light_green.png" jungle/leaves_light
shrink 420 "$jungle/trees/fallen_trunk.png" jungle/log
shrink 600 "$jungle/vines/hanging_vine.png" jungle/vine_down
shrink 640 "$jungle/vines/vine_2.png" jungle/vine_sag
keep "$vines/vertical_straight.png" jungle/vine_straight
# The ground.
for i in 1 2 3; do
  shrink 420 "$jungle/flowers/flower_1_$(echo "pink yellow blue" | cut -d' ' -f$i).png" "jungle/flower_$i"
done
shrink 360 "$jungle/bushes/bush_2_bright_green.png" jungle/bush_2
shrink 300 "$jungle/bushes/ground_leaves_dark_green.png" jungle/ground_leaves
shrink 380 "$jungle/rocks/rock_head.png" jungle/rock_head
for i in 2 3 5 7 9; do
  keep "$rocks/$i.png" "jungle/rock_$i"
done

# The rope conveyor between the groves, and the wooden floors.
keep "$winch/platform_coveyor_wooden_base.png" jungle/plank
keep "$winch/pulley.png" jungle/pulley
keep "$winch/rope_repeating.png" jungle/rope

for i in 1 2 3; do
  keep "$spring/green_trampoline_frame_$i.png" "jungle/bud_$i"
done
shrink 512 "$cannon/cannon.png" jungle/cannon_barrel
shrink 320 "$cannon/base.png" jungle/cannon_base
keep "$(find "$spikes" -name small_wood_spike.png | head -1)" jungle/thorn

# The two keys: from the trees, and from the mine.
keep "$door/key_02.png" jungle/key_gold
keep "$door/key_01.png" jungle/key_blue

# The hollow tree at the end.
keep "$castle/PROPS/windows_and_doors/round_window.png" jungle/round_window
keep "$castle/PROPS/props/flags/drapes.png" jungle/drapes
keep "$jungle/trees/branch_leaves_dark_green.png" jungle/crown_dark
keep "$jungle/trees/branch_leaves_bright_green.png" jungle/crown_bright
keep "$jungle/trees/light_trees/old_cut_no_leaves.png" jungle/knot

# The cliff that hides the mine, seen from outside.
keep "$blocks/repeating-block-2.png" jungle/ground_fill_2
keep "$blocks/left-verticle-block-long.png" jungle/cliff_edge    # grass on its right
keep "$blocks/top-right-outer.png" jungle/cliff_corner
keep "$rocks/4.png" jungle/rock_4
shrink 420 "$jungle/rocks/rock_head_2.png" jungle/stone_face
shrink 400 "$mine/props/mine_door_closed.png" mine/door

# The mine.
for i in 1 2 3; do
  keep "$mine/props/post_0$i.png" "mine/post_$i"
done
for side in left_edge right_edge single_platform center; do
  keep "$mine/wood_tiles_and_pieces/platform_no_perspective_$side.png" "mine/wood_$side"
done
for t in center_01 center_04 top_edge bottom_edge left_edge right_edge top_left top_right \
         bottom_left bottom_right; do
  keep "$mine/rock_tiles/$t.png" "mine/rock_$t"
done
for i in 2 3 4; do
  keep "$mine/props/rock_0$i.png" "mine/boulder_$i"
done

# The ruined temple on the floor.
shrink 1024 "$temple/background/tiling_background.png" temple/wall
shrink 480 "$temple/foreground/blocks_along_bottom_01.png" temple/blocks
shrink 480 "$temple/foreground/broken_pillar.png" temple/broken_pillar
shrink 640 "$temple/foreground/complete_pillar.png" temple/complete_pillar
keep "$temple/doors_and_windows/animatable_door_pieces/door_frame.png" temple/door_frame
keep "$temple/doors_and_windows/animatable_door_pieces/door.png" temple/door
for c in brown green blue; do
  shrink 200 "$temple/items/pots/pot_01_$c.png" "temple/pot_$c"
done
for i in 1 2 3 4 5; do
  shrink 256 "$temple/items/torch/torch_lit_0$i.png" "temple/torch_00$((i - 1))"
done

echo "Jungle art imported."
