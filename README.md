# Cat Quest

A small side-scrolling platformer prototype: Godot 4.8 (**standard build**) and
GDScript, so it can be built for the web. The C# version is on the other branches;
run `make clean` after switching between them.

## Run

```bash
make run
```

`make` alone lists the other targets. `make run SEED=1234` replays a map.
Godot is expected in `/Applications/Godot.app`; otherwise pass `GODOT=/path/to/it`.

## Levels

Finishing a level leads to the next; level 10 then goes on with new maps.

1. Short and gentle, with a few floating floors.
2. Longer, with paths of floating floors and platforms to hop on over the water.
3. Longer again, with more of those paths and a double water crossing. It also
   has optional routes through the sky: climb the small floating rocks to reach a
   chain of islands. A missed jump only drops you back to the ground (or into the
   water, if there is some below).
4. Like level 3, with stacks of floors up to three high. Black widows walk slowly
   on the ground underneath some of them: take the floors to get over them.
   Touching one is deadly. The coins are all up on the floors.
5. The Ice Caverns, with their own music, up to level 8: rooms to cross in an
   order that changes with the map. Pull levers and step on pressure plates to
   open gates, find the key, open the door, reach the chest. Watch for spikes,
   crumbling ledges, spiders and bats (a short tap on Space passes under them). A
   death brings the cat back to the entrance of the room; keys and pulled levers
   are kept.
6. Deeper in the caverns, with two keys. The yellow key opens a door halfway;
   the blue one, further on, opens the last door. Icicles fall from the ceiling
   and some spikes come and go. Between the lever and the chest every room is built from rules: pits, bats, spiders, a plate run, a long
   chasm, a lever climb, icicles or timed spikes, four of these eight on each
   map, plus the two climbs to the keys.
7. The maze: 24 rooms on a grid, with ways up and down and dead ends. The yellow
   and the blue key are at the end of two of them, and the chest is behind two
   doors at the end of a third. To go up, jump from ledge to ledge through the
   hatch above; Down drops back. A small map (top right) shows the rooms you have
   been in and the ways not yet taken. A death brings the cat back to the side of
   the room it came in by.
8. A larger maze, 7 by 5, with rooms twice as high (a floor below, a platform and
   balconies above, ways out on both). Four levers each open a gate far away that
   bars the way to a key or to the chest: lever and gate share a number and a
   colour, on screen and on the small map. A few rooms have a gate that a
   pressure plate holds open for a few seconds.
9. The Jungle and the Mine: a home in a hollow tree with two locked doors. One key is at the far
   end of three groves of trees, crossed by springboards, a village of wooden
   floors and cannons, with rope conveyors between them; a great cannon then
   flies the cat back to the hollow tree. The other key is in the mine: a maze of 18
   rooms under the grass, entered by a hole near the hollow tree, as in level 8, with
   its own small map. Numbered levers open gates elsewhere, plates hold gates for
   a few seconds, and two more levers, at far ends of the maze, light the lamps
   that open the vault at its far left. There a mine cart waits: it leaves the
   mine, runs to and fro under it and bursts up out of the grass (Space hops it,
   Down ducks; nothing on the ride can kill, a miss costs coins). Either key can
   be fetched first. Three golden fish are hidden on the way. Floating islands
   over the floor at the start make an optional way. Falling from the trees is
   safe. The map number picks the pieces of the groves and draws the mine.
10. The Sky Castle: a maze of islands in the air over a sea of lava, different
   for each map number. Twelve islands on three heights make three zones: black
   rock where the cat starts, a tower in the middle, climbed from inside and the
   only way across, and the blue stone of the castle beyond. Fire balls and
   crumbling stones belong to the rock, wooden bridges to the castle; sliding
   platforms, lifts, hanging boards and at most one swing are found anywhere.
   Down drops back through an island onto the one below.
   There are two or three ways across, and dead ends: two of them hold the
   levers that lower the drawbridge and open the keep. A small map shows the
   islands visited and the levers found. Three extras are not needed to finish:
   a red spring up to the next row, a cannon to the next island (Space fires it
   when the barrel points right) and a short cut behind a portcullis that a
   button raises for two seconds. Beyond the drawbridge come the saws of the
   courtyard and the keep, with the chest. A death brings the cat back to the
   last safe spot; a pulled lever stays pulled.

### The rooms of levels 6 to 8

The map number picks them from a list of rooms checked in advance
(`scripts/cave_seeds.gd`): each was drawn by the rules, passed by the check, then
crossed in the real game, both ways, fetching its key. Icicles are switched off
for that last step: the rules leave floor to wait on before each one.

```bash
make check-rooms   # play through every listed room again (about 4 minutes)
make rooms         # draw a new list, then play through it
make check-maze    # check 200 mazes of levels 7 to 9, and play 40 of 7 and 8
```

Run `make check-rooms` after changing how the cat moves, the cave or its dangers,
and `make rooms` after changing the rules of the rooms or the check.

The mazes of levels 7 to 9 are built for each map number from a few parts: the dangerous
rooms come from the same list, the ways up are drawn by `scripts/cave_maze.gd`.
`make check-maze` checks every passage of many mazes both ways, then plays some of
levels 7 and 8 in the game: a death in each dangerous room, the levers of level 8,
both keys and the chest (`make check-jungle` plays the mine of level 9). Run it after changing anything the mazes are made of; it takes a
while.

Level 9 is assembled by `scripts/jungle_generator.gd`: its trees from the pieces of
`scripts/jungle_pieces.gd`, two for each grove, each with the way through it, and
its mine by `scripts/mine_maze.gd`. `make check-jungle` plays whole maps by
pressing the keys, trees first and mine first, finding its way through the mine
with the same check as in the mazes; run it after changing a piece, the maze, the
level or how the cat moves. The cart ride can be tried on its own with
`make cart` (`SPEED=600`, Left and Right change the speed): its track is drawn in
text in `scripts/cart_track.gd`, and `make check-cart` says how long there is to
press Space at each gap and rides it by the keys.

Level 10 is laid out by `scripts/castle_generator.gd`: the web of islands first,
thrown again until it has few ways across and enough dead ends, then what stands
on it. `make check-castle` plays whole maps of it by pressing the keys, extras
included; run it after changing the level or how the cat moves. `make blocks`
opens a sample of each kind of block and link, to judge the look.

To start at a given level:

```bash
START_LEVEL=2 make run
```

A new game from the main menu starts at that level too. The web version has no
environment variables, so it always starts at level 1.

## Difficulty

Picked in the start menu.

- **Easy** (default): no limit on lives or time.
- **Medium**: 3 lives, and a time limit for each level (1:30, 2:00, 2:30, 3:00,
  4:00, 5:00, 8:00, 15:00, 15:00, 7:00). Water, a trap, an enemy or the clock reaching zero costs a life; after a time-out the
  clock is full again. Every 100 coins, counted over all the levels, give one more
  life, up to 6. No life left is game over: back to the main menu. R (new map) is
  off.

## Web version

```bash
make serve
```

builds the WebAssembly version into `build/web/` and serves it on
http://localhost:8000. It needs the Godot 4.8 web export templates
(Editor > Manage Export Templates). `make web` only builds; the folder can be put
on any static web host.

In a browser: full screen starts with **Start game**, the first Esc only leaves
full screen (press it again for the menu), and there is no "Exit game".

## Controls

Left / Right: move. Space: jump (hold for higher). Down: drop to the floor below.
Up: pull a lever (levels 5, 6, 8, 9 and 10). Space fires the cannons of levels 9
and 10.
Esc: menu (continue, back to the main menu, or exit). R: new map (easy only). Enter: go on after the chest. M: music on/off.

The game starts in full screen, on a menu: start, how to play, difficulty, pet
(cat or dog), cat color, music volume, language (English, French or Mandarin
Chinese) or exit (up / down go round the entries, left / right change a value).
The dog moves and jumps exactly like the cat. Choices are remembered. "How to
play" gives the goal and what each key does; it is in the pause menu too. Falling
in the water or the lava freezes the game for 1 second while the cat blinks, then
it comes back on the last
safe spot and blinks for 1 more second. A spider bite or a trap does the same.

## Where to change things

| What | Where |
| --- | --- |
| Speed, jump, gravity, sleep time | `Cat` node in `scenes/Cat.tscn` (inspector) |
| Levels: length, chunk types, number of spiders | `scripts/level_generator.gd` |
| Spider speed and what counts as a touch | `scripts/spider.gd` |
| Ice Caverns: the rooms, drawn in text | `scripts/cave_rooms.gd` |
| Ice Caverns: the rules the generated rooms are built from | `scripts/cave_room_maker.gd` |
| Ice Caverns: the check that a room can be finished | `scripts/cave_check.gd` |
| Ice Caverns: the list of checked rooms | `tools/rooms.gd`, then `make rooms` |
| Ice Caverns: traps, gates, bats, look | `scripts/cave.gd` |
| The maze of level 7: size, layout, ways up, chest and keys | `scripts/cave_maze.gd` |
| The maze of level 8: tall rooms, levers, gates, plates | `scripts/cave_big_maze.gd` |
| The mazes: the small map | `scripts/maze_map.gd` |
| Lives, coins per life, time limits | top of `scripts/main.gd` |
| Terrain, props, decoration | `scripts/level_builder.gd` |
| Pets, cat colors, volume steps and languages | `scripts/settings.gd` |
| Size and animations of the cat and the dog | `load_look` in `scripts/cat.gd` |
| Texts and translations | `i18n/text.csv` |
| Instructions screen, and the pictures of the keys | `scripts/game_menu.gd`, `scripts/key_icon.gd` |
| Level 9: its trees, its layout, the level itself | `scripts/jungle_pieces.gd`, `jungle_generator.gd`, `jungle_level.gd`, `jungle_parts.gd` |
| Level 9: the maze of the mine, its look and its small map | `scripts/mine_maze.gd`, `mine_cave.gd`, `mine_map.gd` |
| Level 9: the mine cart | `scripts/cart_track.gd`, `cart.gd`, `cart_ride.gd` |
| Level 10: its layout, its rules, what moves in it, its small map | `scripts/castle_generator.gd`, `castle.gd`, `castle_parts.gd`, `sky_map.gd` |
| Level 10: the look of the blocks and of what links them | `scripts/castle_blocks.gd` |
| Music and sound effects | `tools/make_audio.py`, then `make audio` |

`assets/` holds the original packs. They are not in the repository (copy them there
to use `make art`) and Godot ignores the folder (`.gdignore`).
The game only uses the copies in `art/`, made by `tools/import_art.sh` (and
`tools/import_cave_art.sh` for the caverns, `tools/import_jungle_art.sh` and
`tools/import_mine_art.sh` for level 9, `tools/import_castle_art.sh` for level
10 and `tools/import_dog_art.sh` for the dog).

The Chinese characters come from `art/fonts/DroidSansFallback.woff2`, Droid Sans
Fallback (Apache License 2.0, see `art/fonts/LICENSE.txt`), as shipped inside the
Godot editor.
