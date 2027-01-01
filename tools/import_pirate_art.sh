#!/bin/bash
# The art of level 11, the Pirate Isles, copied (and shrunk) from assets/ into
# art/pirate/. Run by import_art.sh, or on its own. As there, a git worktree uses
# the assets/ of the main checkout, or give another folder with ASSETS=.
set -euo pipefail
cd "$(dirname "$0")/.."

assets="${ASSETS:-assets}"
if [ ! -d "$(echo "$assets"/Pirateship*)" ]; then
  assets="$(git rev-parse --git-common-dir)/../assets"
fi

# The folders end with a code that changes from one download to another.
ships="$(echo "$assets"/Pirateship*)/pngs"
parts="$(echo "$assets"/Pirateship*)/parts-and-spriter-file"
items="$(echo "$assets"/Pirateitemcollectables*)/pngs"
sand="$(echo "$assets"/Sandytileset*)/tileset"
monkey="$(echo "$assets"/Animated2Dmonkeysprite*)/keyframes"
vines="$(echo "$assets"/vinecreatorpack*)/PNGS"

mkdir -p art/pirate/sand art/pirate/monkey

# shrink <largest side in pixels> <file> <name in art>
shrink() {
  sips -Z "$1" "$2" --out "art/pirate/$3.png" >/dev/null
}

# The ship that takes the cat home, and two that only sail by.
shrink 900 "$ships/pirate-ship-black-sales.png" ship
shrink 300 "$ships/pirate-ship-white-sales.png" ship_far
shrink 300 "$ships/pirate-ship-black-sales.png" ship_far_black
# The port.
shrink 640 "$ships/port-pngs/port.png" port
shrink 330 "$ships/port-pngs/port-extension-piece.png" port_end
shrink 200 "$parts/pirate-flag.png" flag
# What is to be found, one to an island.
shrink 220 "$items/cutlass.png" cutlass
shrink 220 "$items/wheel-1.png" wheel
shrink 220 "$items/telescope.png" spyglass
shrink 180 "$items/hook.png" hook
shrink 220 "$items/anchors1.png" anchor
# Left lying about.
shrink 160 "$items/rum.png" rum
shrink 320 "$items/anchors2.png" anchor_old
shrink 280 "$items/wheel-2.png" wheel_old

# The ground of the islands: sand, grassy on the hills, stones deep down.
for tile in sand_top sand_left_edge sand_right_edge sand_outer_top_left_sharp \
    sand_outer_top_right_sharp island_end_left_sand island_end_right_sand \
    sand_top_variation_01 sand_top_variation_02 fill \
    stone_to_sand_fill_variation_01 stone_fill_variation_01 stone_fill_variation_02; do
  cp "$sand/$tile.png" "art/pirate/sand/$tile.png"
done

# The huts up in the trees: the castle's tiled roof, timbers, door and windows,
# and the mine's planks for their walls.
castle="$(echo "$assets"/Castlecreatorgameassetmegapack*)/PNGS/PROPS"
mine="$(echo "$assets"/Megaminecreationpack*)/PNGS"
mkdir -p art/pirate/hut
shrink 200 "$castle/roofs/roof left.png" hut/roof_left
shrink 200 "$castle/roofs/roof center repeating.png" hut/roof_middle
shrink 200 "$castle/roofs/roof right.png" hut/roof_right
shrink 200 "$castle/windows_and_doors/wooden_door.png" hut/door
shrink 128 "$castle/windows_and_doors/round_window.png" hut/window_round
shrink 128 "$castle/windows_and_doors/small_wood_window.png" hut/window_square
shrink 128 "$castle/wood_structures/angle_beam_left.png" hut/brace_left
shrink 128 "$castle/wood_structures/angle_beam_right.png" hut/brace_right
shrink 320 "$castle/wood_structures/wood_beam_01.png" hut/beam
shrink 256 "$castle/wood_structures/vertical_beam_01.png" hut/post
shrink 128 "$mine/wood_tiles_and_pieces/center.png" hut/wall
# The fringe of leaves under their decks.
jungle="$(echo "$assets"/Megajunglesceneconstruction*)"
shrink 256 "$(find "$jungle" -name 'grass_top_2.png' | head -1)" hut/leaves

# The end of a liana: its rope is the jungle's vine.
shrink 330 "$vines/vine_end.png" liana_end

# The monkeys up in the trees: hanging, throwing, and swinging for joy.
# monkey_frames <pose in the pack> <how many> <name in art>
monkey_frames() {
  local i
  for ((i = 0; i < $2; i++)); do
    shrink 240 "$monkey/__monkey_$1_$(printf %03d $i).png" "monkey/$3_$(printf %03d $i)"
  done
}
monkey_frames onbranch_idle 20 idle
monkey_frames onbranch_throw 10 throw
monkey_frames onbranch_swinging 10 swing
# The crabs that walk the sand: walking, snapping when the cat is near, seeing
# stars when stomped on, and snapping for joy. The walks are one each way. The
# claws stay out at the sides: raised, a cat would seem to land on them.
crabs="$(echo "$assets"/Piratecrab*)/keyframes/pirate_crabs"
mkdir -p art/pirate/crab
# crab_frames <colour> <pose in the pack> <how many> <name in art>
crab_frames() {
  local i
  for ((i = 0; i < $3; i++)); do
    shrink 240 "$crabs/__${1}_pirate_crab_$2_$(printf %03d $i).png" "crab/$1_$4_$(printf %03d $i)"
  done
}
for colour in red blue; do
  crab_frames $colour walk_left 10 left
  crab_frames $colour walk_right 10 right
  crab_frames $colour walk_left_snapping 10 angry_left
  crab_frames $colour walk_right_snapping 10 angry_right
  crab_frames $colour hurt 16 stunned
  crab_frames $colour idle_snap 10 snap
done
# What they throw, and the smoke of the banana that blows up.
parts_of_monkey="$monkey/../spriter_body_parts"
shrink 124 "$parts_of_monkey/coconut_ammo.png" monkey/coconut
shrink 120 "$parts_of_monkey/banana_ammo.png" monkey/banana
shrink 1024 "$(echo "$assets"/Pirateship*)/smoke-effect/spritesheet/smoke-ring-spritesheet-512px-by-512px-per-frame.png" smoke
