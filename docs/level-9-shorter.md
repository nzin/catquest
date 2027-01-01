# Level 9: a slightly shorter floor and jungle (plan)

Status: planned, not built.

## Aim

The floor and the jungle are a bit too long. The mine and the cart ride are not
to be changed.

## Where the time goes

Played by `tools/jungle.gd` on maps 1 to 6. The checker knows the way and never
hesitates, so a person takes longer.

| Part | Seconds |
| --- | --- |
| Floor, up to and including the giant tree | about 64 |
| Jungle, three groves (without the golden fish) | 55 to 80, about 65 |
| Whole level | 446 to 501 |

**The floor is exactly as long as the trees over it** (`gate` in
`scripts/jungle_generator.gd`). Under the trees there are only steps, crates and
coins. So the floor is shortened by shortening the groves, not by itself.

## The change

1. **Grove 1 loses its teaching piece** (`hop_up` / `two_up`, 16 or 20 tiles).
   The cat has just used an upward springboard at the giant tree. The grove is
   then one piece, `far_thorns` or `far_high`.
2. **The `spiders` piece of grove 2 keeps one spider instead of two**, and goes
   from 30 tiles to 21. It is the slowest piece of the jungle: 8 to 34 s, mostly
   waiting for the spiders.

Nothing else: the clearing, the conveyors, grove 3, the key and the tube stay.

| | Now | After |
| --- | --- | --- |
| Floor from the start to the giant tree, average | about 239 tiles | about 216 (-9%) |
| Floor and jungle, checker's time | about 130 s | about 113 s (estimate) |

## The catch: the ride runs under the floor

The cart comes out by the giant tree, so a shorter floor is a shorter ride. The
fixed pieces of the ride (`CartTrack.RUN`) need a floor of at least 299 tiles up
to the giant tree (`gate`), or `CartTrack.to_spring` fails on
`no room for the ride`.

- Today the shortest map has 318.
- After this change the shortest has **exactly 299**. It fits, with nothing to
  spare.
- The ride loses only filler (the `EXTRA` pieces and plain rail), about 23 tiles
  or 4 s on average. Its hazards in `RUN` all stay.
- So: the new `spiders` piece must not be narrower than 21 tiles, and any further
  cut needs a piece taken out of `RUN` first.

## Trade-off

The first far springboard is then over thorns, where a miss hurts. This goes
against "teach a thing where it cannot kill" in `level-9-jungle-mine.md`. If it
feels unfair when played, remove the thorns from `far_thorns` rather than put the
teaching piece back.

## Steps

1. `scripts/jungle_pieces.gd`: remove the first slot of grove 1 in `GROVES`, and
   `hop_up` and `two_up` from `PIECES`.
2. Same file: redraw `spiders` at 21 tiles with one spider, and its `route`.
3. `make check-jungle JUNGLES=12`: every map must still be finished. This also
   plays the ride on the shorter floors.
4. Check the shortest combination (`bridge` or `stairs`, then the new `spiders`),
   which random maps may miss.
5. `make run` with `START_LEVEL=9`: a person plays the floor and jungle and says
   whether it is short enough.
6. Update `docs/level-9-jungle-mine.md`: grove 1 has one piece.

A given seed will draw a different map afterwards, mine included.

## If it is still too long

Start each grove with 5 tiles of floor instead of 7 (`ENTRY`), 6 tiles in all.
This goes under 299, so one `plunge` has to come out of `CartTrack.RUN`.
