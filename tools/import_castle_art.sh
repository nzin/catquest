#!/bin/bash
# The art of what moves (scripts/castle_parts.gd), copied from assets/ into
# art/castle/. Run by import_art.sh, or on its own.
set -euo pipefail
cd "$(dirname "$0")/.."

# The folders end with a code that changes from one download to another.
castle="$(echo assets/Castlecreatorgameassetmegapack*)/PNGS"
rock="$(echo assets/Lavathemed2dplatformertileset*)/SEPARATED_TILES/black_with_lava"
spring="$(echo assets/animatedspringboard*)/pngs"
button="$(echo assets/animated2dpushbutton*)/PNGS/button_type_1"
cannon="$(echo assets/Animatedcannon*)/pngs"
winch="$(echo assets/Platformconveyor*)/pngs"
saw="$(echo assets/Animatedfloortrap*)/pngs"
fire="$(echo assets/fireballgameobstacles*)/PNGS/keyframes/yellow"

mkdir -p art/castle

# keep <file> <name in art/castle>
keep() {
  cp "$1" "art/castle/$2.png"
}

for t in platform_left_end platform_right_end; do
  keep "$rock/$t.png" "$t"
done
keep "$castle/PROPS/windows_and_doors/portculis.png" portcullis
keep "$castle/PROPS/windows_and_doors/large_arch.png" arch

for i in 1 2 3; do
  keep "$spring/red/red_trampoline_frame_$i.png" "spring_up_$i"
  keep "$spring/blue/blue_trampoline_frame_$i.png" "spring_far_$i"
done
keep "$button/button_type_01_red_01.png" button_up
keep "$button/button_type_01_red_02.png" button_down
keep "$cannon/red/base.png" cannon_base
keep "$cannon/red/cannon.png" cannon_barrel
keep "$winch/platform_coveyor_wooden_base.png" plank
keep "$winch/pulley.png" pulley
keep "$saw/saw_whole.png" saw
keep "$saw/track_piece/saw_track_repeating_center.png" saw_track
for i in 1 2 3 4; do
  keep "$fire/lavaball_line_x1_0$i.png" "fire_$i"
done
