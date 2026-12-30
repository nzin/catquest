# Level 10: the Last Cart

It begins where level 9 ended: at home, in the hollow tree. A lift in the trunk
goes down under the ground, and the only way out from there is the cart. The line
is broken and barred: mend it first, then ride it out, over a wooden bridge
through the cliff.

## The four jobs

The cart does not move until all four are done. A list top left shows them.

| Job | Where | How |
| --- | --- | --- |
| First rail | Room D | On a high ledge over spikes; lay it in a hole of the line (Up) |
| Second rail | Tree tops, far end | Lay it in the other hole |
| Gate of the tunnel | Winch house, at the end of the river over ground | Its lever |
| Brake of the cart | Room F | The key, behind gate 2, whose lever is in room B |

The lift goes down at once, but its way up to the tree tops is stuck: the lever
in room A frees it.

## Under the ground

From the top (rows of the grid in `escape_generator.gd`):

| Part | What is there |
| --- | --- |
| **The great hall** | The line on a wooden scaffold, with the cart. Planks lead from the floor to the deck and over it; spiders and bats. A shaft down to the hub |
| **Upper rooms** | F (the key), H (the hub, 3 mouths), A (lever of the lift, a bat), C (a spider, coins) |
| **The river cavern** | The black river, with its raft |
| **Lower rooms** | B (lever of the key's gate, spikes), D (first rail, spikes), E (golden fish) |

### The pipes (`PipeNet`)

The small rooms are joined only by pipes. The cat jumps into a mouth in a floor,
is carried through the rock, the hall or the cavern, and is shot out of a spout in
the ceiling of another room. They are one way, and from every room one can get
back to the hub. A sign over each mouth says "?" until the cat has been through,
then shows what is at the other end.

| From | Mouths lead to |
| --- | --- |
| H | A, B, C |
| A | H, D |
| B | H, E |
| C | E, F |
| D | H |
| E | H, A |
| F | H, the river |

### The small map (`PipeMap`)

Top right, only under the ground: the hall, the cavern, the rooms the cat has been
in, each with what is still to get or do there, and where the cat is, also inside
a pipe. In a room, a line shows where each mouth already used leads.

### The black river (`BlackRiver`)

In room F, behind the gate and past the key, a pipe goes down onto a raft with a
lantern, in the dark. Space hops boulders; Down ducks under rock hanging from the
roof and under swarms of bats. A waterfall halfway drops three tiles, with coins
along the fall. It stops against a shore: the cat is on its paws again, jumps
ashore, and into the mouth of a pipe that leads back up to the deck of the hall,
by the lift. The raft then waits at the start again; its coins are only counted
once.

## The lift

`TreeLift` hangs in the trunk and stops in the tree tops, in the house and in the
station. It comes to the stop the cat stands on; Up and Down send it on.
In the house and in the tree tops a trapdoor closes the shaft, so the cat is
seen to have a floor there while the boards are elsewhere; it slides into the
trunk to let them through.

## The tree tops

`Canopy`, far above the ground, from the parts of level 9: planks over gaps, two
crumbling planks, the rope conveyor, a springboard, a spider under an upper
floor, thorns, a cannon, and the second rail. A fall is to the ground (walk back
to the lift) or into the river (try again from the last floor).

## The way down

`TreeSlide`, past the second rail: four copper pipes and three wooden chutes in
turn, down to the dock of the river. The cat walks into the first pipe (only once
the rail is picked up) and is carried to the end. On a chute, Space hops for the
coins above it; nothing hurts. The pipes are our own drawings (`art/slide/`): no
bought pack has any. Each is one picture bent along its path, with a mouth at both
ends and collars between.

## The way round

```
 tree tops        lift -> planks, rope, spring, spider, cannon --------.
                   |                                                    | pipes, chutes
 ground    home, the lift            dock <-----------------------------'
                   |                  '===log===> winch house: lever
                   |                                   | hatch
 great hall       lift ......... CART ---hole-------hole-----[gate]> out
                   ^               |
                   |             shaft
 upper rooms       |       F       H       A       C        <- joined by pipes
                   |       '== pipe down
 river cavern      '== pipe <= shore <= raft on the black river
 lower rooms                       B       D       E        <- joined by pipes
```

## The rides over ground

Both move as the cart of level 9 does (`Cart`), and nothing on them kills: a miss
spills coins.

- **The log:** down the river and its three rapids. Space hops the boulders;
  there is nothing to duck under.
- **The cart:** Space hops, Down ducks. Straight and level. Out of the station over the two mended holes,
  through the gate, along the tunnel, out of the cliff onto a wooden bridge high
  over a gorge, with planks gone and beams, and the bridge falling behind. The
  view draws back to show it. The chest is on the far cliff.

The map number changes the order of the pieces of all three rides.

## Where it is

| Part | File |
| --- | --- |
| The map: rock, traps, where things are, the two rides | `scripts/escape_generator.gd` |
| The level: jobs, camera, scenery, water | `scripts/escape_level.gd` |
| Rock and traps (the Cave of the Ice Caverns, in mine and jungle art) | `scripts/escape_cave.gd` |
| The pipes between the rooms, the small map | `scripts/pipe_net.gd`, `pipe_map.gd` |
| The lift, the tree tops, the way down | `scripts/tree_lift.gd`, `canopy.gd`, `tree_slide.gd` |
| What the rides share | `scripts/track_ride.gd` |
| The black river | `scripts/black_river.gd` |
| The log, the cart and the bridge | `scripts/log_ride.gd`, `escape_ride.gd` |
| Plays the level by its keys | `tools/escape.gd` (`make check-escape`) |

## Not done

- Nobody has played it: the lengths, the speeds and the traps are first guesses.
  So are the dark on the black river and how hard the maze of pipes is to
  remember.
- No new music or sounds.
- The map itself does not change with the map number.
- Other plans also claim the number 10.
