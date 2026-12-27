# Level 9: the Jungle and the Mine (plan)

The cat walks through the jungle to a home in a hollow tree with two locked doors. One key is
high in the trees, the other deep in a mine. Either can be fetched first.

Status: the whole level is built and playable (`START_LEVEL=9 make run`), and
`make check-jungle` plays it by its keys. It has not been tuned by a person yet.
Numbers are starting values.

## Decided

| Subject | Choice |
| --- | --- |
| Shape | A floor leading to the hollow tree, with one loop above and one below |
| Entries | An open shaft and the giant tree, both by the hollow tree: no long walk back |
| Mine | In the soil under the hollow tree, one world: drop in, climb out, no fade |
| Mine map | Small, top right, only underground, rooms shown once visited |
| Jungle | Three themed groves joined by rope conveyors; the key is in the third |
| Falling from the trees | Safe: the cat only loses height |
| Mine | A maze like that of level 8, drawn from the map number |
| Minecart | The way out, with the mine key: it rolls by itself, jump and duck |
| Cart route | Out of the far left of the maze, to and fro under it, up by the hollow tree |
| Big moments | The cart bursts out of the ground; a cannon shot to the hollow tree |
| Danger on the ride | None can kill: a miss costs coins |
| Difficulty | Teach a thing where it cannot kill, then test it |
| Secrets | Three golden fish |
| Length | More than 10 minutes, restarting at the grove or room |
| Maps | The pieces of the groves and the whole mine change with the seed; the order of the parts does not |
| Numbering | This is level 9; the Sky Castle becomes level 10 |
| Code base | The committed Sky Castle code; the uncommitted trial work is not used |
| First thing built | The minecart ride |

## The map

```
            grove 3 (KEY)        grove 2              grove 1
          cannons + all   ~rope~ tree village ~rope~ springboards
                |                                          ^
                |  cannon shot                             | giant tree
                +-------------------------------------+    |
                                                      v    |
  start ==== floor: clearing ===== under the trees ==> [hole] tree HOLLOW [door][door] chest
 -------------------------------------------------------------| |------- ^ ------------
          MINE   maze of 6 x 3 rooms              way in (top right)        |
                                                                            |
    +-<- dive --- vault (KEY, cart), bottom left                            |
    +--->---- leg 2 ---->----+                                              |
          +----<---- leg 3 --+                                              |
          +----------------->---- leg 4, great spring ----------------------+
```

The groves run **back** over the floor, from the giant tree towards the start.
The player walks under them first and sees what is up there, and the cannon shot
from the third grove crosses the whole jungle back to the hollow tree.

## Play, part by part

### 1. The floor (about 1.5 min)

A normal platform level, about 120 tiles.

- **Clearing** (first 30 tiles, open sky): water gaps, crates, one spider. It
  warms up the player and is the only deadly part of the floor.
- **Under the trees:** terraces, crates and coins, **no water and no spiders**, so
  that a fall from any grove is harmless. Ledges above are out of jumping reach.
- **By the hollow tree:** the hole of the mine, the giant tree with its springboard and
  the two doors, close together. A short look at the doors says what to do.

The trees are in sight from the start but cannot be reached from there: **arrow
signs** on the floor lead right to the giant tree by the hollow tree. One points down
at the hole of the mine, the last one up at the springboard. The hole is three
tiles wide: jump it, or drop in.

### 2. The jungle (about 4 to 5 min)

Each grove is three or four pieces, and each teaches one thing.

| Grove | Teaches | Test at its end |
| --- | --- | --- |
| 1. Trampolines | Springs up and far | A far spring over thorns |
| 2. Tree village | Wooden floors at three heights, Down to drop, crumbling planks | Spiders on the walkways |
| 3. Cannons | Aim and fire from tree to tree | Springs, planks and cannons together, then the key |

- **Rope conveyor** between groves: a platform that waits for the cat, carries it
  across with coins on the way, and comes back if the cat gets off. A breather.
- **Way back up:** the second and third groves each have a springboard at floor
  level that is not there until the cat has reached that grove: it then appears
  on its board. A fall costs one bounce, and no grove can be skipped.
- **The cannon shot:** taking the key, the cat hops into a last big cannon and
  flies over the three groves to the hollow tree. It is a scripted flight: a real
  ballistic shot cannot go 100 tiles.

### 3. The mine

The mine lies in the soil under the grass: its top row is the ground the cat
walks on, and nothing of it shows but the hole. The view follows the cat down.
Above the floor of the first room, narrow ledges on either side of the hole lead
back out; down its middle it is a clear drop.

It is a maze as in level 8 (`scripts/mine_maze.gd`): 6 rooms by 3, two of them
two rooms high, with ways up and down and dead ends.

| In the maze | What it does |
| --- | --- |
| Way in | The top right room, under the hole |
| Three numbered levers | Each opens the gate of its number, somewhere else |
| Two plate rooms at most | A plate holds the gate of its room for a few seconds |
| Dangers | Pits, crumbling bridges, bats, spiders, spikes; a death brings the cat back to the side of the room |
| Two lamp levers | At dead ends far from the way in and from each other; both lamps open the vault |
| Vault | The far bottom left room: the key, and the cart on its rails |
| Golden fish | In another dead end, or the farthest room left |

A small map, top right, only underground, shows it as in level 8, rooms once
visited and stubs for the ways not taken, with the lamp levers (white diamonds),
the two lamps over the vault gate, the key, the cart, the golden fish and the way
out (`scripts/mine_map.gd`). No icicles: there is no ice down a mine.

### 4. The minecart (about 45 s)

The cat sits in the cart, which rolls by itself. Space hops the cart; holding Down
sinks the cat into it, under a low beam.

| Value | Now |
| --- | --- |
| Speed | 550 px/s, 700 down the slopes |
| Seen ahead | 9 tiles (the camera leads), about 1.5 s of warning |
| Hop | The cat's own jump: about 4.5 tiles long at 550 px/s |
| Widest gap | 3 tiles |
| A miss | 5 coins fly out and the cart slows: nothing on the ride kills |

The route is a switchback, all of it really under the level:

1. **Dive:** out of the far left of the maze, leftwards and down eight tiles, to
   a buffer.
2. **To the right**, four tiles lower, under the mine: a hop, another, hanging
   ropes, a beam, two beams.
3. **Back to the left:** a plunge, two gaps close together.
4. **Right again**, lower still, all the way to the hollow tree: hop and duck close
   together, a plunge, a wide gap, the last mix, and a great spring.

The spring throws the cart up the old timbers past the right end of the mine and
out of the grass between the giant tree and the doors. The cat hops out, the cart
stays there, and planks cover the hole.

A missed hop bounces the cart out of the gap, and a hit beam knocks the cat down:
both spill coins, and the ride goes on. Hanging ropes come before the first beam,
to learn the duck for free.

### 5. The hollow tree

A home carved inside one giant trunk, cut open, with leaves overhead. The outer
door is its front door, at the left edge of the trunk, with nothing but open
ground before it.

The **first key brought opens the outer door, the second the inner one**, whatever
their order, so the first loop always shows progress. Behind them, the chest. No
extra fight: the cannon or the cart just before is the finale.

## Keeping it fun

- **One new thing at a time**, first where a miss costs nothing.
- **Coins show the way:** arcs over gaps, a trail along the right spring.
- **A breather after each test:** conveyor ride, the plain rooms of the maze.
- **The goal is seen early:** the doors before the loops, the vault and its dark
  lamps on the map once the cat has been beside them.
- **Each loop ends with a ride**, then the doors open: the reward comes at once.
- **Golden fish**, one per area, behind a harder or hidden way. All three give a
  life (medium difficulty).

## What the seed changes

| Changes | Does not change |
| --- | --- |
| Which 3 or 4 pieces fill each grove, and their order | Grove order and theme |
| The whole maze of the mine | Its size, its way in and its vault |
| Where the three fish are | The ride, the hollow tree and the floor clearing |

Every piece of a grove is entered and left at the same height, so any order works
(the rule of the cave rooms of levels 5 to 8). Start with two pieces per slot,
add more once the level is fun.

## As built

| Part | Where |
| --- | --- |
| Pieces of the groves, each with its route | `scripts/jungle_pieces.gd` |
| The maze of the mine | `scripts/mine_maze.gd`, after `cave_big_maze.gd` |
| Layout from the seed | `scripts/jungle_generator.gd` |
| The level: above, underground and the ride; doors, keys, camera | `scripts/jungle_level.gd` |
| Rope conveyor, crumbling planks, thorns, keys, golden fish | `scripts/jungle_parts.gd` |
| The mine: the Ice Caverns' traps and switches in rock and wood | `scripts/mine_cave.gd` |
| The small map of the mine | `scripts/mine_map.gd` |
| The cart ride: its track, its physics, what is seen | `scripts/cart_track.gd`, `cart.gd`, `cart_ride.gd` |
| Checker | `tools/jungle.gd` (`make check-jungle JUNGLES=12`) |
| Art | `tools/import_jungle_art.sh`, `tools/import_mine_art.sh` |

Where the build differs from the plan above:

- The floor is about 270 tiles, not 120: the groves need the room.
- The giant tree's springboard sits on a board above the floor, so that the cat
  can walk under it to the doors.
- Each grove has two pieces (one that teaches, one that tests), each picked from
  two.
- The mine was first a shaft with three branches of hand-drawn rooms; it is now a
  maze drawn from the map number. Its rooms are the verified ones of level 8.
- No new music or sounds: the mine and the ride use the cave music.
- Added after the first play: floating islands (the art of levels 3 and 4) over
  the floor at the start. An upper canopy above the groves was tried and taken
  out again.

## Still to do

- Play it: time it, and tune the speed of the ride, the groves and the mine.
- Add pieces to the groves once it is fun.

## Open points

- **Lives in medium difficulty.** Three lives for a level of 12 minutes is harsh.
  Built as proposed: each key found gives one life, and so do the three fish.
- **Time.** The clock is 20 minutes, raised from 15 for the maze: the checker,
  which knows the way, needs 7 to 10. Time a first run by hand.
- **Other plans numbered 9 and 10** (the volcano and avalanche branches, the Fire
  Keep draft): their numbers have to be settled before merging.
