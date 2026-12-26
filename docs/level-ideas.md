# Next levels

Levels 1 to 4 are "run to the right and reach the chest". These ideas change what
the player does.

| Idea | What the player does | New work | Size |
| --- | --- | --- | --- |
| **Ice Caverns** (chosen) | Explore an underground maze: levers, gates, traps, a key | Solid terrain, traps, switches, hand made rooms | Large |
| **Avalanche** | Outrun a wall of snow on slippery ice | Chasing wall, ice physics, trampolines | Small |
| **The Tower** | Climb while freezing water rises | Vertical level, rising water, crumbling ledges | Medium |
| **Lights Out** | Cross a dark cave with only a circle of light | Darkness, glowing eyes; could be a twist on Ice Caverns | Small to medium |

## Ice Caverns (levels 5 to 8)

In the spirit of the classic trap-and-puzzle platformers, with our own rooms.
The cat still cannot use ladders: it climbs from ledge to ledge.

**Goal:** find the key, open the locked door, reach the chest.

- **Level 5:** one key, and nothing that moves on a timer (no icicles, no spikes
  that come and go).
- **Level 6:** those hazards, plus two keys: a yellow one for a door halfway, a
  blue one for the last door.
- **Level 7:** a maze, with the two keys at dead ends and both doors before the
  chest.
- **Level 8:** a larger maze with tall rooms, levers for far gates and pressure
  plates.

**Structure:** level 5 has rooms drawn by hand (`scripts/cave_rooms.gd`); in
level 6 they are built from rules (see Stage 2). The first and last ones are
fixed, the ones between change with the map number. Every room is
entered on the left and left on the right, at the same height, so any order works.

### Stage 1: first playable (branch `ice-caverns`)

- [x] Solid rock, one way ledges, a camera that follows up and down
- [x] Levers (Up: the cat scratches them) and gates
- [x] Pressure plate with a gate that closes again
- [x] Spikes, timed spikes, crumbling ledges, falling icicles
- [x] Spiders from level 4
- [x] Key, locked door, chest
- [x] Respawn at the entrance of the room; works with medium difficulty
- [x] Bought art (below), with the rock recoloured to ice
  (`scripts/ice_rock.gdshader`); only the pressure plate and the cracks of the
  crumbling ledges are drawn in code
- [x] Bats: two of them in one room, at the height of a full jump
- [x] Level 6 with two keys, a first door and a second key climb
- [x] A plate on each side of the plate gate, so that one can walk back

### Stage 2: more variety

Level 6 builds its rooms from jump rules (`scripts/cave_room_maker.gd`).
`tools/rooms.gd` draws them in advance and keeps those that `scripts/cave_check.gd`
can get through, then crosses each one in the game. The check never goes where a
bat, a spider or a timed spike can be, so the way it finds is safe at any moment,
and it reaches the gate of a plate with time to spare.

- [x] The check
- [x] Generated room of pits and yellow key climb
- [x] Generated bat crossing, spider passage, plate run and blue key climb
- [x] Four more rooms: chasm, lever climb, icicles, timed spikes
- [x] A cave music theme, for all the cavern levels
- [x] Rooms verified in advance, in the game

### Stage 3: a real maze

Level 7 (`scripts/cave_maze.gd`): a grid of 6 by 4 rooms joined as a tree, so it
has real dead ends. Dangers are only in the flat corridors, built and verified like
the rooms of level 6. `tools/maze.gd` checks and plays whole mazes.

- [x] Rooms on a grid, with ways up and down and dead ends
- [x] A small map of the rooms visited
- [ ] Ledge grab (needs a "hanging" picture, which the cat pack does not have):
  left out for now

### Level 8: a larger maze

`scripts/cave_big_maze.gd`, built on the maze of level 7.

- [x] 7 by 5, with four rooms two rooms high
- [x] Four levers opening gates in other rooms, in an order that can always be
  followed; numbers and colours, also on the map
- [x] Rooms with pressure plates

## Opponents

Yes, but few, each asking for something different. Touching one stays deadly.

| Opponent | What it asks | When |
| --- | --- | --- |
| Spider (we have it) | Go over it | Stage 1 |
| Bat flying back and forth over a gap (we have it) | Time the jump, or hop low | Stage 1 |
| Snowman throwing snowballs | Move between two throws | Stage 2 or Avalanche, first choice |
| Slime hopping in a tunnel | Slip under it at the top of its hop | Later |

A later option: let the cat's scratch knock a spider out for a few seconds.

## Art from gamedeveloperstudio.com

All bought or downloaded; the packs go in `assets/`, and
`tools/import_cave_art.sh` copies what the game uses into `art/cave/`.

| Pack | Used for |
| --- | --- |
| Side view door and key | Locked door, key |
| Animated floor spikes | Spikes and timed spikes |
| Levers pack | Levers |
| Cave level creation pack | Rock, ledges, pillars, stalagmites, crystals, icicles, gates |
| Enemy bat | The bats (purple, to stand out from the blue rock) |
| Animated flying bat | Not used: the other bat reads better at this size |
