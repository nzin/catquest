#!/bin/bash
# The art of the guards, shrunk from assets/ into art/guards/: the mole and its
# mud balls and the rat, of level 9's mine, and the rock golem, for a later
# level. Run by import_art.sh,
# or on its own. A git worktree has no assets/: the one of the main checkout is
# used, or give another folder with ASSETS=.
set -euo pipefail
cd "$(dirname "$0")/.."

assets="${ASSETS:-assets}"
if [ ! -d "$(echo "$assets"/Animatedmole*)" ]; then
  assets="$(git rev-parse --git-common-dir)/../assets"
fi

# The folders end with a code that changes from one download to another.
mole="$(echo "$assets"/Animatedmole*)"
rat="$(echo "$assets"/Enemyrats*)/keyframes"
golem="$(echo "$assets"/Rockgolemgamesprites*)/keyframes"

mkdir -p art/guards

# frames <largest side in pixels> <prefix of the files> <name in art>
frames() {
  for file in "$2"_[0-9][0-9][0-9].png; do
    sips -Z "$1" "$file" --out "art/guards/$3_${file##*_}" >/dev/null
  done
}

# The mole faces left: the game mirrors it to face right.
frames 256 "$mole/keyframes/__mole_come_out_left" mole_come
frames 256 "$mole/keyframes/__mole_idle_left" mole_idle
frames 256 "$mole/keyframes/__mole_throw_left" mole_throw
frames 256 "$mole/keyframes/__mole_whacked_left" mole_whacked
frames 256 "$mole/keyframes/__mole_go_in_left" mole_go
for i in 1 2 3 4 5 6; do
  sips -Z 96 "$mole/spriter_files_png_parts/mud_ball/mud_ball_0$i.png" \
    --out "art/guards/mud_ball_00$i.png" >/dev/null
done
sips -Z 96 "$mole/spriter_files_png_parts/mud_ball/splat.png" --out art/guards/splat.png >/dev/null

frames 256 "$rat/__brown_yellow_eyes_walk" rat_walk
frames 256 "$rat/__brown_yellow_eyes_idle" rat_idle
frames 256 "$rat/__brown_yellow_eyes_bite" rat_bite
frames 256 "$rat/__brown_yellow_eyes_die" rat_die

frames 256 "$golem/__golem_warm_rock_walk" golem_walk
frames 256 "$golem/__golem_warm_rock_idle" golem_idle
frames 256 "$golem/__golem_warm_rock_punch" golem_punch
frames 256 "$golem/__golem_warm_rock_die" golem_die
