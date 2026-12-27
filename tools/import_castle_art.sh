#!/bin/bash
# The art of the Sky Castle (level 10), copied (and shrunk) from assets/ into
# art/castle/. Run by import_art.sh, or on its own.
set -euo pipefail
cd "$(dirname "$0")/.."

# The folders end with a code that changes from one download to another.
castle="$(echo assets/Castlecreatorgameassetmegapack*)/PNGS"
lava="$(echo assets/Lavalevelcreationkit*)/enviroment_pngs"
rock="$(echo assets/Lavathemed2dplatformertileset*)/SEPARATED_TILES/black_with_lava"
spring="$(echo assets/animatedspringboard*)/pngs"
button="$(echo assets/animated2dpushbutton*)/PNGS/button_type_1"
cannon="$(echo assets/Animatedcannon*)/pngs"
winch="$(echo assets/Platformconveyor*)/pngs"
saw="$(echo assets/Animatedfloortrap*)/pngs"
fire="$(echo assets/fireballgameobstacles*)/PNGS/keyframes/yellow"

mkdir -p art/castle

# shrink <largest side in pixels> <file> <name in art/castle>
shrink() {
  sips -Z "$1" "$2" --out "art/castle/$3.png" >/dev/null
}
# keep <file> <name in art/castle>
keep() {
  cp "$1" "art/castle/$2.png"
}

for t in platform_left_end platform_repeating_center platform_right_end top_edge_01 \
         top_edge_02 fill_01 fill_02 left_edge_01 right_edge_01 bottom_edge_01 \
         bottom_edge_02 outer_corner_top_left outer_corner_top_right \
         outer_corner_bottom_left outer_corner_bottom_right; do
  keep "$rock/$t.png" "$t"
done

for t in battlement_low battlement_repeating rampart_repeating fill_02 fill_03 \
         outer_wall_end_left outer_wall_end_right battlement_outer_top_left \
         battlement_outer_top_right outer_rampart_left outer_rampart_right; do
  keep "$castle/RAMPART_TILES/individual_tiles/$t.png" "wall_$t"
done
keep "$castle/PROPS/windows_and_doors/portculis.png" portcullis
keep "$castle/PROPS/windows_and_doors/large_arch.png" arch
keep "$castle/PROPS/wood_structures/vertical_beam_01.png" post
shrink 586 "$castle/PROPS/roofs/flat_round_roof.png" roof
keep "$castle/PROPS/windows_and_doors/gold_window_03.png" window
shrink 256 "$castle/PROPS/windows_and_doors/large_door_open.png" door
shrink 256 "$castle/PROPS/props/flags/hanging_flag.png" banner
shrink 192 "$castle/PROPS/props/flags/flag_bent_a.png" flag
shrink 192 "$castle/PROPS/props/flags/spire_flag_pole.png" flag_pole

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

shrink 1024 "$lava/lava/lava.png" lava
for i in 1 2 3 4 5; do
  shrink 768 "$lava/midground/volcano_0$i.png" "volcano_$i"
done
