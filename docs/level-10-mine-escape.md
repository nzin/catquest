# Level 10: the Last Cart

It begins where level 9 ended: at home, in the hollow tree. A lift in the trunk
goes down to an old mine, and the only way out of the mine is the cart. The line
is broken and barred: mend it first, then ride it out of the mine, over a wooden
bridge through the cliff.

## The four jobs

The cart does not move until all four are done. A list top left shows them.

| Job | Where | How |
| --- | --- | --- |
| First rail | Deep mine, far left | Over the spikes; lay it in a hole of the line (Up) |
| Second rail | Tree tops, far end | Lay it in the other hole |
| Gate of the tunnel | Winch house, at the end of the river | Its lever |
| Brake of the cart | Deep mine, far right | The key, behind a gate that a plate opens |

The lift goes down at once, but its way up to the tree tops is stuck: the lever
in the deep mine frees it. So the mine comes first.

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
 station          lift   plank   CART ---hole-------hole-----[gate]> out
                          |
 deep mine  rail <- lever of the lift -+-> pit, spiders, bats, plate gate -> key
```

The loop never asks to walk back the way one came: the last pipe ends by the
log, and the log ends beside the hatch that drops into the station, next to the
gate its lever has just opened.

## The two rides

Both move as the cart of level 9 does (`Cart`), and nothing on them kills: a miss
spills coins.

- **The log:** down the river and its three rapids. Space hops the boulders;
  there is nothing to duck under.
- **The cart:** Space hops, Down ducks. Straight and level. Out of the station over the two mended holes,
  through the gate, along the tunnel, out of the cliff onto a wooden bridge high
  over a gorge, with planks gone and beams, and the bridge falling behind. The
  view draws back to show it. The chest is on the far cliff.

The map number changes the order of the pieces of both rides.

## Where it is

| Part | File |
| --- | --- |
| The map: rock, traps, where things are, the two rides | `scripts/escape_generator.gd` |
| The level: jobs, camera, scenery, water | `scripts/escape_level.gd` |
| Rock and traps (the Cave of the Ice Caverns, in mine and jungle art) | `scripts/escape_cave.gd` |
| The lift, the tree tops, the way down | `scripts/tree_lift.gd`, `canopy.gd`, `tree_slide.gd` |
| What both rides share | `scripts/track_ride.gd` |
| The log, the cart and the bridge | `scripts/log_ride.gd`, `escape_ride.gd` |
| Plays the level by its keys | `tools/escape.gd` (`make check-escape`) |

## Not done

- Nobody has played it: the lengths, the speeds and the traps are first guesses.
- No new music or sounds.
- The map itself does not change with the map number.
- Other plans also claim the number 10.
