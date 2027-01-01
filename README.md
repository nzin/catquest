# Cat Quest

A small side-scrolling platformer prototype: Godot 4.8 (**standard build**) and
GDScript, so it can be built for the web. The C# version is on the other branches;
run `make clean` after switching between them.

<table>
<tr>
<td><img src="docs/screenshots/level-01.jpg" alt="Level 1" width="400"><br>Level 1</td>
<td><img src="docs/screenshots/level-04.jpg" alt="Level 4: black widows under the floors" width="400"><br>Level 4: black widows under the floors</td>
</tr>
<tr>
<td><img src="docs/screenshots/level-06.jpg" alt="Level 6: the Ice Caverns" width="400"><br>Level 6: the Ice Caverns</td>
<td><img src="docs/screenshots/level-09.jpg" alt="Level 9: the Jungle and the Mine" width="400"><br>Level 9: the Jungle and the Mine</td>
</tr>
<tr>
<td><img src="docs/screenshots/level-10.jpg" alt="Level 10: the Last Cart" width="400"><br>Level 10: the Last Cart</td>
<td><img src="docs/screenshots/level-11.jpg" alt="Level 11: the Pirate Isles" width="400"><br>Level 11: the Pirate Isles</td>
</tr>
</table>

## Run

```bash
make run
```

`make` alone lists the other targets. `make run SEED=1234` replays a map.
Godot is expected in `/Applications/Godot.app`; otherwise pass `GODOT=/path/to/it`.

## Levels

Finishing a level leads to the next; level 12 then goes on with new games
of itself.

1. Short and gentle, with a few floating floors.
2. Longer, with paths of floating floors and platforms to hop on over the water.
3. Longer again, with more of those paths and a double water crossing. It also
   has optional routes through the sky: climb the small floating rocks to reach a
   chain of islands. A missed jump only drops you back to the ground (or into the
   water, if there is some below).
4. Like level 3, with stacks of floors up to three high. Black widows walk slowly
   on the ground underneath some of them: take the floors to get over them.
   Touching one is deadly, but jump on one, here or in any level, and it sees
   stars for a moment. The coins are all up on the floors.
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
   floors and cannons, with rope conveyors between them. There a tube carries the
   cat on west, over the start and through a cliff, into the mine: a maze of 20
   rooms, 5 by 4, as in level 8, with its own small map. Numbered levers open
   gates elsewhere, plates hold gates for a few seconds, and two more levers, at
   far ends of the maze, light the lamps that open the vault at its bottom right.
   There are the other key and a mine cart: it leaves the mine, runs east under
   the whole level and bursts up out of the grass by the hollow tree (Space hops
   it, Down ducks; nothing on the ride can kill, a miss costs coins). Three golden
   fish are hidden on the way. Floating islands over the floor at the start make
   an optional way. Falling from the trees is safe. The map number picks the
   pieces of the groves and draws the mine.
10. The Last Cart: it begins where level 9 ended, at home in the hollow tree.
   A lift in the trunk goes down to an old mine, whose only way out is a cart.
   The line has two holes, the gate of its tunnel is shut and its brake is
   locked. In the deep mine are one rail, the key of the brake and a lever that
   frees the lift to go up to the tree tops, where the other rail is: cross them
   and pipes and chutes carry you down to the river. A ride on a log (Space hops
   the boulders) leads to the winch house with the lever of the gate, and a hatch
   drops back to the line. Up lays a rail. Then the cart runs straight out of the
   mine, through the cliff and over a wooden bridge that falls behind it. The map
   number changes the order of the pieces of both rides; the map itself is always
   the same. `make check-escape` plays it.
11. The Pirate Isles: four islands and a port. Find five pirate things, then
   take the ship. Each thing has one way there: the treetops to a crow's nest
   seen from the start, lianas up to a hut and its cannon, a mine cart under the
   sea, lianas up to a second hut, and a drifting log across the open sea.
   Monkeys up in the trees throw coconuts, and exploding bananas at the port:
   watch for the shadow. Crabs walk the sand: jump over them, or on them to stun
   them for a moment. The sea is deadly. The springboard of the first hut leads
   up to the treetops, full of coins. The islands are the same in every game. `make isles` starts there, and
   `make check-isles` plays it.
12. The Captain's Treasure: a map torn in three, and one long journey west to
   east over the islands:
   - you start on the beach of a wreck, a navy ship broken in two, its captain's
     cabin locked. The key is up in a crow's nest, over the break by two ropes of
     the rigging, and the ship's cannon shoots you back. Through the cabin, you
     drop to the sand and walk on east, past a crab;
   - to the cenote, a deep well of turquoise water. Ledges lead down to a rowing boat: left and right row, down ducks, Space jumps out.
     West, row between the falling stalactites and climb to the lever of the
     gate; east, past it, duck under the bats and climb to the piece of the map.
     A rope lift goes back up to the other rim, where a flying taxi takes you
     out: steer it up and down for coins;
   - to the professor's island: jungle cliffs covered in machines that no longer
     work. An airship is moored there, for whoever has the whole map. The
     professor's three notes (in a cave under the hill, in a hut up a tree, on a
     tower) give the order of the coloured buttons that open his bunker. It is a
     maze in two wings, and travel pipes join them by way of two lookout huts
     high in the canopy. The last piece of the map is in the second wing, and a
     pipe beside it shoots you back to the airship;
   - to the monkey village, deep in the jungle, where the chief has the treasure
     chest and wants eight bananas for it. Some are on roofs, boughs and vines,
     and three are in the maze under the Maya temple on the way. Its stone gate
     opens to the sun: a beam falls from the sky into the maze, and the mirrors
     down there (Up gives one a quarter turn; only one side shines) must bring
     it up again onto the crystal over the gate. Slits let the light through
     walls and floors, and on medium some mirrors only lead it astray. Watch for
     spikes, bats, saws and steam.

   The level is done as the chest is yours. What you have picked up stays yours
   when you lose a life. The mazes and the order of the buttons change with the
   map; the islands do not. `make quest` starts there, and `make check-quest`
   plays it.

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
pressing the keys, the trees and then the mine, finding its way through the mine
with the same check as in the mazes; run it after changing a piece, the maze, the
level or how the cat moves. The cart ride can be tried on its own with
`make cart` (`SPEED=600`, Left and Right change the speed): its track is drawn in
text in `scripts/cart_track.gd`, and `make check-cart` says how long there is to
press Space at each gap and rides it by the keys.

To start at a given level:

```bash
START_LEVEL=2 make run
```

A new game from the main menu starts at that level too. The web version has no
environment variables, so it always starts at level 1.

In both, `J` on the start screen shows a hidden entry to choose the level: Left
and Right pick it, then Start game.

The game opens on a studio card where the pet roars like a film lion, among
places of the adventure (`scripts/opening_card.gd`), then a short scene
(`scripts/intro.gd`). Any key or click skips both; `START_LEVEL` and `SEED` leave
them out. The card's first picture is also the splash screen, `art/splash.png`:
run `make splash` after changing it.

## Difficulty

Picked in the start menu.

- **Easy** (default): no limit on lives or time. Monkeys do not aim at the pet:
  what they throw comes down right under them.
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
(cat or dog), cat color, music volume, language (English, French, Spanish or
Mandarin Chinese) or exit (up / down go round the entries, left / right change a value).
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
| Level 12: the journey, what islands share | `scripts/quest_level.gd`, `quest_place.gd`, `quest_map.gd` |
| Level 12: the islands | `scripts/quest_wreck.gd`, `quest_cenote.gd`, `quest_boat.gd`, `quest_bat.gd`, `quest_village.gd`, `quest_lab.gd` |
| Level 12: the mazes under the temple and the bunker, the travel pipes | `scripts/quest_maze.gd`, `quest_pipes.gd` |
| Level 12: the flying taxi and the airship | `scripts/quest_flight.gd` |
| Levels 11 and 12: the sea and sand, the lianas and ropes, the crabs | `scripts/isles_scenery.gd`, `isles_rigging.gd`, `isles_crab.gd` |
| Level 9: its trees, its layout, the level itself | `scripts/jungle_pieces.gd`, `jungle_generator.gd`, `jungle_level.gd`, `jungle_parts.gd` |
| Level 9: the maze of the mine, its look and its small map | `scripts/mine_maze.gd`, `mine_cave.gd`, `mine_map.gd` |
| Level 9: the mine cart | `scripts/cart_track.gd`, `cart.gd`, `cart_ride.gd` |
| Music and sound effects | `tools/make_audio.py`, then `make audio` |

`assets/` holds the original packs. They are not in the repository (copy them there
to use `make art`) and Godot ignores the folder (`.gdignore`).
The game only uses the copies in `art/`, made by `tools/import_art.sh` (and
`tools/import_cave_art.sh` for the caverns, `tools/import_quest_art.sh` for
level 12, `tools/import_jungle_art.sh` and
`tools/import_mine_art.sh` for level 9, `tools/import_castle_art.sh` for its
springs and other moving parts, and `tools/import_dog_art.sh` for the dog).

The Chinese characters come from `art/fonts/DroidSansFallback.woff2`, Droid Sans
Fallback (Apache License 2.0, see `art/fonts/LICENSE.txt`), as shipped inside the
Godot editor.
