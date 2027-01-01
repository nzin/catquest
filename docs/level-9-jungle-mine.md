# Level 9: the Jungle and the Mine (plan)

The cat walks through the jungle to a home in a hollow tree with two locked doors. One key is
high in the trees, the other deep in a mine. The way goes through the trees first, then
through the mine.

Status: the whole level is built and playable (`START_LEVEL=9 make run`), and
`make check-jungle` plays it by its keys. It has not been tuned by a person yet.
Numbers are starting values.

## Decided

| Subject | Choice |
| --- | --- |
| Shape | One path: the floor east, the trees west, the mine down, the cart east |
| Way into the trees | The giant tree, by the hollow tree |
| Mine | In a cliff west of the start, one world: in by a tube, out by the cart |
| Mine map | Small, top right, only underground, rooms shown once visited |
| Jungle | Three themed groves joined by rope conveyors; the key is in the third |
| Falling from the trees | Safe: the cat only loses height |
| Mine | A maze like that of level 8, drawn from the map number |
| Minecart | The way out, with the mine key: it rolls by itself, jump and duck |
| Cart route | Out of the bottom right of the maze, east under everything, up by the hollow tree |
| Big moments | The tube over the start and through the cliff; the cart bursts out of the ground |
| Danger on the ride | None can kill: a miss costs coins |
| Difficulty | Teach a thing where it cannot kill, then test it |
| Secrets | Three golden fish |
| Length | More than 10 minutes, restarting at the grove or room |
| Maps | The pieces of the groves and the whole mine change with the seed; the order of the parts does not |
| Numbering | This is level 9, the last one |
| Code base | The committed Sky Castle code; the uncommitted trial work is not used |
| First thing built | The minecart ride |

## The map

```
 |        |
 |       <=== tube === grove 3 (KEY) ~rope~ grove 2 ~rope~ grove 1
 |  MINE  |                                                   ^ giant tree
 |  5 x 4 |  start ==== floor: clearing ==== under the trees =+== tree HOLLOW [door][door] chest
 |--------|----------------------------------------------------------------^---------------
 |   cart >>>>>>>>>>>>>>>>>>>>>>>> the ride, under everything >>>>>>>>>>>>>>+
 |--------|
   the cliff
```

The groves run **back** over the floor, from the giant tree towards the start.
The player walks under them first and sees what is up there, and the tube from the
third grove crosses the start and goes into the cliff, in sight from the beginning.

## Play, part by part

### 1. The floor (about 1.5 min)

A platform level, about 215 tiles. The clearing, then three stretches under the
trees.

- **Clearing** (first 30 tiles, open sky): water gaps, crates, one spider. It
  warms up the player and is the only deadly part of the floor.
- **Vines:** a narrow patch of thorns to jump, one just too wide to jump, to
  learn the vine on, and a wide one on two vines that swing against each other.
- **Monkey alley:** two monkeys hang from boughs and throw coconuts, which kill.
- **Temple ruin:** past a broken wall, a button up on a ledge lowers a stone slab
  into the ground for 6 seconds. The ledge is 5.5 tiles from the gate, so the gate is seen to
  open. Once through, it stays down and so does the button. A golden fish hangs
  high over the wall beyond.
- **By the hollow tree:** the giant tree with its springboard and the two doors,
  close together. A short look at the doors says what to do.

**Under the trees only the coconuts kill,** on both difficulties. The cat lands
there when it falls from a grove, so thorns only knock it back and spill 3 coins.
After a death the cat comes back out of the monkeys' reach.

**No floor of the ruin is higher than 1.5 tiles,** as the first grove's stakes
are overhead. Stakes only hurt a cat that lands on them.

The trees are in sight from the start but cannot be reached from there: **arrow
signs** on the floor lead right to the giant tree by the hollow tree, the last one
pointing up at the springboard.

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
- **The tube:** past the key, on the last floor, a tube takes the cat over the
  three groves' worth of floor to the west and through the cliff, into the mine.
  It does not take a cat without the key, as there is no way back.

### 3. The mine

The mine is in a cliff that closes the west of the map. Its top stands over the
grass: the floor of the way in is as high as the floors of the groves, and the
rest goes down into the soil. From outside only the face of the cliff shows:
soil with grass down its edge, ledges, vines, crystals, a great stone head at its
foot and a boarded-up door of the mine out of reach. It fades away once the cat
is inside, and the view follows the cat down.

It is a maze as in level 8 (`scripts/mine_maze.gd`): 5 rooms by 4, two of them
two rooms high, with ways up and down and dead ends.

| In the maze | What it does |
| --- | --- |
| Way in | The top right room, where the tube ends |
| Three numbered levers | Each opens the gate of its number, somewhere else |
| Two plate rooms at most | A plate holds the gate of its room for a few seconds |
| Dangers | Pits, crumbling bridges, bats, spiders, spikes; a death brings the cat back to the side of the room |
| Two lamp levers | At dead ends far from the way in and from each other; both lamps open the vault |
| Vault | The bottom right room, the end of the maze: the key, and the cart on its rails |
| Golden fish | In another dead end, or the farthest room left |
| Guards (medium only) | Two moles that throw mud and two rats, rooms of the levers first, and 3 more bats that swoop: in rooms with no danger of their own |
| Rats | Down the mine they have the place of the spiders, on both difficulties |

A small map, top right, only in the mine, shows it as in level 8, rooms once
visited and stubs for the ways not taken, with the lamp levers (white diamonds),
the two lamps by the vault gate, the key, the cart, the golden fish and the way
in (`scripts/mine_map.gd`). No icicles: there is no ice down a mine.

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

The route is one long run to the right, out of the mine and under the whole level:
a dive, a hop, another, hanging ropes, a beam, two beams, a plunge, two gaps close
together, hop and duck close together, a plunge, a wide gap, the last mix, and a
great spring. The ropes come before the first beam, to learn the duck for free.
The length depends on the map: what is missing is made up with more of the same
pieces and plain rail.

The spring throws the cart up old timbers and out of the grass between the giant
tree and the doors. The cat hops out, the cart stays there, and planks cover the
hole.

A missed hop bounces the cart out of the gap, and a hit beam knocks the cat down:
both spill coins, and the ride goes on.

### 5. The hollow tree

A home carved inside one giant trunk, cut open, with leaves overhead. The outer
door is its front door, at the left edge of the trunk, with nothing but open
ground before it.

The **first key opens the outer door, the second the inner one**. The cat arrives
with both. Behind them, the chest. No
extra fight: the cart just before is the finale.

## Keeping it fun

- **One new thing at a time**, first where a miss costs nothing.
- **Coins show the way:** arcs over gaps, a trail along the right spring.
- **A breather after each test:** conveyor ride, the plain rooms of the maze.
- **The goal is seen early:** the doors before the loops, the vault and its dark
  lamps on the map once the cat has been beside them.
- **The level ends with a ride**, then the doors open: the reward comes at once.
- **Golden fish**, one per area, behind a harder or hidden way. All three give a
  life (medium difficulty).

## What the seed changes

| Changes | Does not change |
| --- | --- |
| Which 3 or 4 pieces fill each grove, and their order | Grove order and theme |
| The whole maze of the mine | Its size, its way in and its vault |
| The length of the ride | Its hazards and their order |
| Where the three fish are | The hollow tree and the floor clearing |

Every piece of a grove is entered and left at the same height, so any order works
(the rule of the cave rooms of levels 5 to 8). Start with two pieces per slot,
add more once the level is fun.

## As built

| Part | Where |
| --- | --- |
| Pieces of the groves, each with its route | `scripts/jungle_pieces.gd` |
| Vines, monkeys and temple of the floor | `scripts/jungle_floor.gd` |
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

- The floor is about 215 tiles, not 120: the groves need the room.
- The mine was under the grass by the hollow tree, entered by a hole, with the
  cart running to and fro under it, and a great cannon flew the cat from the key
  of the trees back to the hollow tree. It is now in the cliff west of the start.
- The giant tree's springboard sits on a board above the floor, so that the cat
  can walk under it to the doors.
- Each grove has two pieces (one that teaches, one that tests), each picked from
  two. The first grove has only its test, and the `spiders` piece of the second
  has one spider: see `level-9-shorter.md`.
- The mine was first a shaft with three branches of hand-drawn rooms; it is now a
  maze drawn from the map number. Its rooms are the verified ones of level 8.
- The golden fish of the mine cannot be fetched once the cart has left: there is
  no way back in.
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
