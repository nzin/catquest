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

# The rides: the pedalled flying taxi (a sheet of 5 by 3 frames) and the airship.
taxi="$(echo "$assets"/Flyingcontraption2*)/spritesheets"
airship="$(echo "$assets"/Animatedairship*)/pngs/icons"
shrink 1440 "$taxi/__flying_contraption_flying.png" taxi
shrink 800 "$airship/airship_no_roof_no_cannon.png" airship

# The other islands: the monkey village and its temple, and the professor's.
monkey="$(echo "$assets"/Animated2Dmonkeysprite*)/keyframes"
chest="$(echo "$assets"/Springthemed*)/platformer_props"

# frames <prefix of the files> <first> <how many> <step> <size> <name in art>
frames() {
  local i
  for ((i = 0; i < $3; i++)); do
    shrink "$5" "$1$(printf %03d $(($2 + i * $4))).png" "$6_$(printf %03d $i)"
  done
}

# The chief of the monkeys, sitting.
frames "$monkey/__monkey_crouched_idle_" 0 20 1 240 chief
shrink 160 "$chest/chest_closed.png" chest

# The Maya temple behind the village.
temple="$(echo "$assets"/2dtemple*)/PNGS"
shrink 1024 "$temple/background/tiling_background.png" temple_wall
shrink 1024 "$temple/floor/floor_no_crack.png" temple_floor
shrink 360 "$temple/doors_and_windows/door_not_animated/door_open_no_stairs.png" temple_door
shrink 360 "$temple/doors_and_windows/door_not_animated/door_open_stairs_up.png" temple_door_up
shrink 360 "$temple/doors_and_windows/animatable_door_pieces/door.png" temple_gate
shrink 260 "$temple/doors_and_windows/windows/window.png" temple_window
shrink 520 "$temple/doors_and_windows/windows/window_beam.png" temple_beam
for n in 01 02 03; do
  shrink 600 "$temple/foreground/blocks_along_top_$n.png" "temple_lintel_$n"
done
shrink 460 "$temple/foreground/blocks_along_bottom_statue.png" temple_idol
shrink 640 "$temple/foreground/complete_pillar.png" temple_pillar
shrink 460 "$temple/foreground/broken_pillar.png" temple_broken
for n in 01 02; do
  shrink 140 "$temple/foreground/spider_web_$n.png" "temple_web_$n"
done
shrink 170 "$temple/items/ceiling_spike.png" temple_spike
for colour in brown green yellow; do
  shrink 140 "$temple/items/pots/pot_01_$colour.png" "pot_$colour"
done
shrink 140 "$temple/items/pots/pot_02_grey.png" pot_grey
for n in 1 2 3 4 5; do
  shrink 260 "$temple/items/torch/torch_lit_0$n.png" "torch_$n"
done

# The crystal over its gate, which the sunlight opens.
cave="$(echo "$assets"/cavelevelcreationpack*)/crystals"
shrink 220 "$cave/orange/crystal-1.png" sun_crystal

# The professor's island: machines that no longer work, his buttons and notes.
mine="$(echo "$assets"/Megamine*)/PNGS/props"
buttons="$(echo "$assets"/animated2dpushbutton*)/PNGS/button_type_1"
shrink 220 "$mine/winch_machine/winch_machine_wheel.png" wheel_spoked
shrink 320 "$mine/winch_machine/winch_machine_base.png" winch
shrink 420 "$mine/bucket_wheel/bucket_wheel.png" bucket_wheel
shrink 120 "$mine/pulleys/pulley_01.png" pulley_gold
shrink 120 "$mine/pulleys/pulley_02.png" pulley_rust
shrink 110 "$mine/rack_and_pinyon_lift/pi"*on.png gear
shrink 280 "$mine/rack_and_pinyon_lift/container.png" tank
shrink 160 "$mine/winch_machine/hook.png" crane_hook
shrink 180 "$chest/sign_post_light_with_paper.png" note
for colour in red blue green yellow; do
  shrink 120 "$buttons/button_type_01_${colour}_01.png" "button_${colour}_up"
  shrink 120 "$buttons/button_type_01_${colour}_02.png" "button_${colour}_down"
done
