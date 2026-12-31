#!/bin/bash
# The art of level 12, the Captain's Treasure, copied (and shrunk) from assets/
# into art/quest/. It also uses level 11's (art/pirate/). Run by import_art.sh, or
# on its own. As there, a git worktree uses the assets/ of the main checkout, or
# give another folder with ASSETS=.
set -euo pipefail
cd "$(dirname "$0")/.."

assets="${ASSETS:-assets}"
if [ ! -d "$(echo "$assets"/Pirateship*)" ]; then
  assets="$(git rev-parse --git-common-dir)/../assets"
fi

ships="$(echo "$assets"/Pirateship*)/pngs"
parts="$(echo "$assets"/Pirateship*)/parts-and-spriter-file"

mkdir -p art/quest

# shrink <largest side in pixels> <file> <name in art>
shrink() {
  sips -Z "$1" "$2" --out "art/quest/$3.png" >/dev/null
}

# The cat's own ship, big enough to walk on.
shrink 1600 "$ships/pirate-ship-black-sales.png" ship
# The navy ship that ran aground, in pieces: its hull, its masts and what is left
# of its sails.
shrink 1400 "$parts/hull.png" hull
shrink 1100 "$parts/left-mast.png" mast_left
shrink 1100 "$parts/right-mast.png" mast_right
shrink 380 "$parts/right-mast-lower-sail.png" sail_big
shrink 240 "$parts/left-mast-top-sail.png" sail_small
shrink 320 "$parts/front-sail.png" sail_front
# And whole, small, for the sea chart.
shrink 240 "$ships/not-pirate-ship.png" chart_wreck

# The other islands: the bat grotto, the monkey village and the volcano.
dragon="$(echo "$assets"/Animateddragon*)/keyframes/__dragon_01_red"
monkey="$(echo "$assets"/Animated2Dmonkeysprite*)/keyframes"
lava="$(echo "$assets"/Lavalevel*)"
rock="$(echo "$assets"/Lavathemed*)/SEPARATED_TILES/black_cooled_lava"
chest="$(echo "$assets"/Springthemed*)/platformer_props"
ball="$(echo "$assets"/fireballgame*)/PNGS/keyframes/yellow"

# frames <prefix of the files> <first> <how many> <step> <size> <name in art>
frames() {
  local i
  for ((i = 0; i < $3; i++)); do
    shrink "$5" "$1$(printf %03d $(($2 + i * $4))).png" "$6_$(printf %03d $i)"
  done
}

# numbered <prefix of the files, numbered from 01> <how many> <size> <name in art>
numbered() {
  local i
  for ((i = 0; i < $2; i++)); do
    shrink "$3" "$1$(printf %02d $((i + 1))).png" "$4_$(printf %03d $i)"
  done
}

# The dragon: asleep, waking, and flying after the cat breathing fire.
frames "${dragon}_die_standing_" 4 1 1 640 dragon_sleep
frames "${dragon}_take_off_" 0 12 1 640 dragon_wake
frames "${dragon}_fire_flying_" 0 12 2 640 dragon_fly
# The chief of the monkeys, sitting.
frames "$monkey/__monkey_crouched_idle_" 0 20 1 240 chief
shrink 160 "$chest/chest_closed.png" chest
shrink 160 "$chest/chest_open.png" chest_open
numbered "$lava/animated_elements/lava_geyser/lava_geyser_head_" 5 240 geyser_head
numbered "$lava/animated_elements/lava_geyser/lava_geyser_repeating_" 7 200 geyser_body
numbered "$lava/animated_elements/lavafall/lava_fall_" 10 240 lava_fall
numbered "$lava/animated_elements/bubble/bubble_" 9 100 bubble
shrink 1100 "$lava/enviroment_pngs/midground/volcano_01.png" volcano
for n in 04 07 11; do
  shrink 420 "$lava/enviroment_pngs/midground/midground_rock_$n.png" "lava_rock_$n"
done
for n in 01 02 03; do
  shrink 128 "$rock/top_edge_$n.png" "rock_top_$n"
  shrink 128 "$rock/fill_$n.png" "rock_fill_$n"
done
numbered "$ball/lavaball_line_x1_" 4 160 fireball
