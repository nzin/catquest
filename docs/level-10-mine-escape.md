# Level 10: the Last Cart

The cat is at the bottom of an old mine, and the only way out is the cart. The
line is broken and barred: mend it first, then ride it out of the mine, over a
wooden bridge through the cliff.

## The four jobs

The cart does not move until all four are done. A list top left shows them.

| Job | Where | How |
| --- | --- | --- |
| First rail | Deep mine, far left | Over the spikes; lay it in a hole of the line (Up) |
| Second rail | Surface, high ledges over the river head | Lay it in the other hole |
| Gate of the tunnel | Winch house, at the end of the river | Lever 2 |
| Brake of the cart | Deep mine, far right | The key, behind a gate that a plate opens |

One more gate, of the shaft to the surface, is opened by lever 1, down in the
deep mine. So the mine comes first, then the surface.

## The way round

```
 surface   shaft -> water, spiders, stones -> river head ===log===> winch house
             |                                                         | hatch
 station   [lever 1 gate]  plank   CART ---hole-------hole-----[lever 2 gate]> out
                             |
 deep mine  rail <- lever 1 -+-> pit, spiders, bats, plate gate -> key
```

The loop never asks to walk back the way one came: the log ends beside the hatch
that drops into the station, next to the gate its lever has just opened.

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
| What both rides share | `scripts/track_ride.gd` |
| The log, the cart and the bridge | `scripts/log_ride.gd`, `escape_ride.gd` |
| Plays the level by its keys | `tools/escape.gd` (`make check-escape`) |

## Not done

- Nobody has played it: the lengths, the speeds and the traps are first guesses.
- No new music or sounds.
- The map itself does not change with the map number.
- Other plans also claim the number 10.
