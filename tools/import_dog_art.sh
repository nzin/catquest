#!/bin/bash
# Copies the frames of the dog from assets/ into art/dog/, under the game's names.
set -euo pipefail
cd "$(dirname "$0")/.."
# DOG_SRC: where the pack is, if not in assets/ (as in a git worktree).
src="${DOG_SRC:-assets/2danimateddoggamesprite_DxCssjvKpF}/KEYFRAMES"
out="art/dog/alsatian"
mkdir -p "$out"

# copy <name in the pack> <number there> <game name> <game number>
copy() {
  cp "$src/__alsation_${1}_$(printf %03d "$2").png" "$out/${3}_$(printf %03d "$4").png"
}

# game name : name in the pack : frames. The bark is played when pulling a lever.
for set in idle:idle:20 run:run:8 jump:jump:14 scratch:bark:8 sit_down:to_sit:6 \
           sitting:sitting_idle:20; do
  IFS=: read -r name source count <<<"$set"
  for ((i = 0; i < count; i++)); do
    copy "$source" "$i" "$name" "$i"
  done
done

# The pack has no sleeping dog: the end of its fall is lying with the eyes shut,
# and the same fall backwards is a dog getting up.
copy die 8 sleeping 0
copy die 9 sleeping 1
for ((i = 0; i < 10; i++)); do
  copy die $((9 - i)) wake "$i"
done
