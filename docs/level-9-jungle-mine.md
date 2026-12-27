# Level 9: the Jungle and the Mine (plan)

The cat walks through the jungle to a castle with two locked doors. One key is
high in the trees, the other deep in a mine. Either can be fetched first.

Status: the whole level is built and playable (`START_LEVEL=9 make run`), and
`make check-jungle` plays it by its keys. It has not been tuned by a person yet.
Numbers are starting values.

## Decided

| Subject | Choice |
| --- | --- |
| Shape | A floor leading to the castle, with one loop above and one below |
| Entries | Mine door and giant tree both at the castle gate: no long walk back |
| Jungle | Three themed groves joined by rope conveyors; the key is in the third |
| Falling from the trees | Safe: the cat only loses height |
| Mine | A central shaft and three short branches |
| Minecart | The way out, with the mine key: it rolls by itself, jump and duck |
| Big moments | The cart bursts out of the hillside; a cannon shot to the castle |
| Danger on the ride | None can kill: a miss costs coins |
| Difficulty | Teach a thing where it cannot kill, then test it |
| Secrets | Three golden fish |
| Length | More than 10 minutes, restarting at the grove or room |
| Maps | Pieces inside each area change with the seed; skeleton and order do not |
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
  start ==== floor: clearing ===== under the trees ====> CASTLE GATE [door][door] chest
                                                        |        ^
                                                        v        |  minecart
                                              MINE    shaft      |
                                              lever branch --+   |
                                              hazard branch -+-> vault (KEY)
                                              bonus end
```

The groves run **back** over the floor, from the giant tree towards the start.
The player walks under them first and sees what is up there, and the cannon shot
from the third grove crosses the whole jungle back to the castle.

## Play, part by part

### 1. The floor (about 1.5 min)

A normal platform level, about 120 tiles.

- **Clearing** (first 30 tiles, open sky): water gaps, crates, one spider. It
  warms up the player and is the only deadly part of the floor.
- **Under the trees:** terraces, crates and coins, **no water and no spiders**, so
  that a fall from any grove is harmless. Ledges above are out of jumping reach.
- **Castle gate:** the two doors, the mine door and the giant tree with its
  springboard, all on one screen or two. A short look at the doors says what to do.

The trees are in sight from the start but cannot be reached from there: **arrow
signs** on the floor lead right to the giant tree by the castle, and the last one
points up at its springboard.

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
  flies over the three groves to the castle gate. It is a scripted flight: a real
  ballistic shot cannot go 100 tiles.

### 3. The mine (about 4 to 5 min)

Up at the mine door fades to the mine. The shaft has a way back up.

| Place | What the cat does |
| --- | --- |
| Shaft (hub) | Sees the vault gate with its two dark lamps, one per branch |
| Lever branch | Levers that open and close plank gates; lights lamp 1 |
| Hazard branch | Bats, crumbling planks, spikes; a lever lights lamp 2 |
| Bonus end | A side way with coins and the golden fish |
| Vault | The key, and the cart waiting on its rails |

About six to eight rooms, two or three per branch.

### 4. The minecart (about 40 s)

The cat sits in the cart, which rolls by itself. Space hops the cart; holding Down
sinks the cat into it, under a low beam.

| Value | Start at |
| --- | --- |
| Speed | 550 px/s, up to 700 on the last downhill |
| Seen ahead | 9 tiles (the camera leads), about 1.5 s of warning |
| Hop | The cat's own jump: about 4.5 tiles long at 550 px/s |
| Widest gap | 3 tiles |
| A miss | 5 coins fly out and the cart slows: nothing on the ride kills |

Order of the ride: an easy hop over a tiny gap (coins draw the arc), a high beam
to duck, each a few times, then hop and duck close together, a downhill, and the
cart **flies off the end of the track** out of the hillside into daylight, landing
at the castle gate. The cat hops out and the cart stays there.

The ride has no cut: the cart sets off from the vault, its rails running on into
the tunnel. The tunnel is not really under the castle, so the whole ride is moved
there just before the mouth of the mine comes in sight, while only tunnel is on
screen (`_come_outside` in `scripts/jungle_level.gd`).

A missed hop bounces the cart out of the gap, and a hit beam knocks the cat down:
both spill coins, and the ride goes on. Hanging ropes come first, to learn the
duck for free.

### 5. The castle

The **first key brought opens the outer door, the second the inner one**, whatever
their order, so the first loop always shows progress. Behind them, the chest. No
extra fight: the cannon or the cart just before is the finale.

## Keeping it fun

- **One new thing at a time**, first where a miss costs nothing.
- **Coins show the way:** arcs over gaps, a trail along the right spring.
- **A breather after each test:** conveyor ride, arriving at the shaft.
- **The goal is seen early:** the doors before the loops, the vault gate before
  the branches, the key before the cat can reach it.
- **Each loop ends with a ride**, then the doors open: the reward comes at once.
- **Golden fish**, one per area, behind a harder or hidden way. All three give a
  life (medium difficulty).

## What the seed changes

| Changes | Does not change |
| --- | --- |
| Which 3 or 4 pieces fill each grove, and their order | Grove order and theme |
| Which rooms fill each mine branch | Shaft, three branches, vault |
| The segments of the ride, after the teaching ones | First hop and first beam |
| Where the three fish are | Castle gate and floor clearing |

Every piece of a grove is entered and left at the same height, so any order works
(the rule of the cave rooms of levels 5 to 8). Start with two pieces per slot,
add more once the level is fun.

## As built

| Part | Where |
| --- | --- |
| Pieces of the groves and rooms of the mine, each with its route | `scripts/jungle_pieces.gd` |
| Layout from the seed | `scripts/jungle_generator.gd` |
| The level: three places (above, mine, ride), doors, keys, camera | `scripts/jungle_level.gd` |
| Rope conveyor, crumbling planks, thorns, keys, golden fish | `scripts/jungle_parts.gd` |
| The mine: the Ice Caverns' traps and switches in rock and wood | `scripts/mine_cave.gd` |
| Checker | `tools/jungle.gd` (`make check-jungle JUNGLES=12`) |
| Art | `tools/import_jungle_art.sh`, `tools/import_mine_art.sh` |

Where the build differs from the plan above:

- The floor is about 270 tiles, not 120: the groves need the room.
- The giant tree's springboard sits on a board above the floor, so that the cat
  can walk under it to the doors.
- Each grove has two pieces (one that teaches, one that tests), each picked from
  two. Each mine branch has two rooms picked from three.
- The bats of the mine fly a little higher than in the Ice Caverns, and the one
  over the crumbling planks only covers the middle: with its full sweep there was
  no fair moment to cross.
- No new music or sounds: the mine and the ride use the cave music.
- Added after the first play: floating islands (the art of levels 3 and 4) over
  the floor at the start. An upper canopy above the groves was tried and taken
  out again.

## Still to do

- Play it: time it, and tune the speed of the ride, the groves and the mine.
- Add pieces to the groves and rooms to the mine once it is fun.

## Open points

- **Lives in medium difficulty.** Three lives for a level of 12 minutes is harsh.
  Built as proposed: each key found gives one life, and so do the three fish.
- **Time.** If a first run takes more than 15 minutes, cut a piece per grove
  before raising the clock.
- **Other plans numbered 9 and 10** (the volcano and avalanche branches, the Fire
  Keep draft): their numbers have to be settled before merging.
