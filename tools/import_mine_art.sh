#!/bin/bash
# The art of the mine cart ride, copied (and shrunk) from assets/ into art/mine/,
# and what is seen outside the mine into art/jungle/. Run by import_art.sh, or on
# its own. A git worktree has no assets/: the one of the main checkout is used,
# or give another folder with ASSETS=.
set -euo pipefail
cd "$(dirname "$0")/.."

assets="${ASSETS:-assets}"
if [ ! -d "$(echo "$assets"/Megaminecreationpack*)" ]; then
  assets="$(git rev-parse --git-common-dir)/../assets"
fi

# The folders end with a code that changes from one download to another.
track="$(echo "$assets"/Minecarttrackpieces*)"
mine="$(echo "$assets"/Megaminecreationpack*)/PNGS"
jungle="$(echo "$assets"/Megajunglesceneconstruction*)"
blocks="$(echo "$assets"/Junglelevelbuildingblocks*)/pngs"

mkdir -p art/mine art/jungle

# shrink <largest side in pixels> <file> <name in art>
shrink() {
  sips -Z "$1" "$2" --out "art/$3.png" >/dev/null
}
# keep <file> <name in art>
keep() {
  cp "$1" "art/$2.png"
}

keep "$track/cart/mine-cart-no-buffers-no-wheels.png" mine/cart
keep "$track/cart/mine-cart-wheel.png" mine/wheel
keep "$track/track-pieces/straight-piece-one.png" mine/rail_1
keep "$track/track-pieces/straight-piece-two.png" mine/rail_2
# The end of the rail before a gap, broken on its right, and after it.
keep "$track/track-pieces/broken-end-piece-one-right.png" mine/rail_broken_right
keep "$track/track-pieces/broken-end-piece-one-left.png" mine/rail_broken_left
keep "$track/track-pieces/end-piece-left.png" mine/buffer
keep "$track/struts/leg-2.png" mine/leg
keep "$track/struts/span-2.png" mine/brace

keep "$mine/props/wood_pieces/wood_pice_05.png" mine/beam
keep "$mine/props/wood_pieces/wood_pice_long.png" mine/pole
keep "$mine/props/chain_piece_long.png" mine/chain
keep "$mine/props/rope_02.png" mine/rope
keep "$mine/props/mine_carts_and_rail/stilt_01.png" mine/stilt
shrink 200 "$mine/props/miners_lamp.png" mine/lamp
shrink 1024 "$mine/backgrounds/dark_brown.png" mine/wall
shrink 1024 "$mine/backgrounds/foreground_roof_long.png" mine/roof
for i in 1 2 3; do
  shrink 1024 "$mine/backgrounds/rock_pillar_0$i.png" "mine/pillar_$i"
done
for colour in blue orange purple; do
  shrink 200 "$mine/backgrounds/crystal_$colour.png" "mine/crystal_$colour"
done
for t in center_01 center_04 top_edge bottom_edge right_edge top_right bottom_right; do
  keep "$mine/rock_tiles/$t.png" "mine/rock_$t"
done

for i in 1 2 3; do
  shrink 1366 "$jungle/background/farground_0$i.png" "jungle/far_$i"
done
shrink 1366 "$jungle/enviromental_assets/trees/tree_top_1.png" jungle/canopy
keep "$blocks/straight-top-1.png" jungle/ground_top_1
keep "$blocks/straight-top-2.png" jungle/ground_top_2
keep "$blocks/repeating-block-1.png" jungle/ground_fill
shrink 320 "$jungle/enviromental_assets/bushes/bush_1_bright_green.png" jungle/bush
shrink 220 "$jungle/enviromental_assets/bushes/plant_bright_green.png" jungle/plant

echo "Mine art imported."
