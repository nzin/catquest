# Level 9: a slightly shorter floor and jungle (plan)

Status: built, and `make check-jungle JUNGLES=12` finishes all 12 maps. Not yet
played by a person.

## Aim

The floor and the jungle are a bit too long. The mine and the cart ride are not
to be changed.

## Where the time went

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

| | Before | After |
| --- | --- | --- |
| Floor from the start to the giant tree, average | about 239 tiles | about 216 (-9%) |
| Checker's time on the floor, maps 1 to 6 | 64 s | 57 s |
| Checker's time in the jungle, maps 1 to 6 | 65 s | 52 s |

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

## Checked

- The 12 maps include map 8, one of the shortest (`gate` 299): its ride fits.
- None of maps 1 to 2000 is shorter than 299.
- The `spiders` piece takes the checker 5 to 20 s, with no retries.

Left to do: `make run` with `START_LEVEL=9`, and say whether the floor and the
jungle are now short enough.

A given seed will draw a different map afterwards, mine included.

## If it is still too long

Start each grove with 5 tiles of floor instead of 7 (`ENTRY`), 6 tiles in all.
This goes under 299, so one `plunge` has to come out of `CartTrack.RUN`.

## Second cut (branch `level-9-rework`)

Still too long, so:

- One piece in each grove (grove 2 and grove 3 had two).
- One monkey under the trees, not two. (A second was put back afterwards, at the
  west end of the floor; the times below are from before that.)
- No floating islands at the start, and a clearing 6 tiles shorter.
- The ride lost `gap`, `beam`, a `plunge` and `two_gaps` from `CartTrack.RUN`.

The mine is not changed.

Average of 12 maps played by the checker, on the way that must be taken. The
mine differs a little only because a seed now draws another maze.

| Part | Before (s) | After (s) |
| --- | --- | --- |
| Floor | 69 | 56 |
| Trees | 51 | 36 |
| Mine | 239 | 229 |
| Ride and end | 46 | 36 |
| Total | 404 | 357 |

Over 3000 maps the floor is 146 to 174 tiles (was 204 to 228), and the ride 159
to 187 (was 217 to 241). `make check-jungle JUNGLES=24` finishes all 24 maps and
`make check-cart` has no failure. Not yet played by a person.

## Third cut: the opening

The start was slow up to the first spider, and the tube above it long.

- The first spider is 10 tiles from where the cat starts, not 18.
- The step before it, and its coins, are gone. The water and the crate stay.
- The clearing is 22 tiles, not 30, so the tube to the mine is 31 tiles, not 39.
- To keep room for the ride on the shortest maps, `beams` lost 2 tiles of plain
  rail.

With this and the second monkey, 12 maps played by the checker are 3 s shorter
than after the second cut. Over 3000 maps the floor is 138 to 166 tiles.
`make check-jungle JUNGLES=24` finishes all 24 maps with no death, and
`make check-cart` has no failure.

## A vine in the opening

The opening now asks for something. This replaces the step, water and crate
above.

- A vine over thorns, which do not kill, to learn on. It is the one that was the
  first under the trees, moved to the start.
- Then 2 tiles of water to jump, which does, and the spider.
- The clearing stays 22 tiles, so the tube stays 31.
- Trees stand between the tube's posts. No post or tree stands in the water.
