class_name LevelGenerator
## Builds a level out of short random "chunks". Every chunk starts and ends on
## the base floor and respects what the cat can do (climb 1.5 tiles, cross a 2
## tile gap), so each level can be finished.

enum Chunk { FLAT, TERRACE, WATER, ISLAND, CRATE, CRATES, HIGH, SKYWAY, STONES, CROSSING,
	STAIRS }

const LEVEL_COUNT := 3
const BASE := 0    # elevation of the base floor
const SKY := 7.5   # elevation of the floating islands, above the screen
const SKY_LEVEL := 3       # the level with routes through the sky
const STAIRS_LENGTH := 14
## Room a sky route needs: the stairs and at least three islands.
const ROUTE_LENGTH := 38

## The chunks each level is made of (listed twice: twice as likely). Only
## TERRACE adds ground on top of the base floor; the others add floating floors.
const CHUNKS := {
	1: [Chunk.FLAT, Chunk.TERRACE, Chunk.WATER, Chunk.ISLAND, Chunk.ISLAND, Chunk.CRATE,
		Chunk.HIGH],
	2: [Chunk.TERRACE, Chunk.CRATES, Chunk.ISLAND, Chunk.HIGH, Chunk.HIGH, Chunk.SKYWAY,
		Chunk.SKYWAY, Chunk.WATER, Chunk.STONES],
	3: [Chunk.TERRACE, Chunk.CRATES, Chunk.HIGH, Chunk.SKYWAY, Chunk.SKYWAY, Chunk.SKYWAY,
		Chunk.WATER, Chunk.STONES, Chunk.CROSSING],
}
## How long the middle part of each level is, in tiles.
const MIDDLE_LENGTH := {1: 80, 2: 110, 3: 130}
## Never two of these in a row.
const WATER_CHUNKS := [Chunk.WATER, Chunk.STONES, Chunk.CROSSING]


static func generate(seed_value: int, level := 1) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	var ground := plan.ground
	var previous := Chunk.FLAT

	# Quiet start: the cat sleeps here.
	_fill(ground, 22, BASE)
	plan.left_wall_column = 12
	plan.spawn_column = 16
	for i in 3:
		plan.coins.append(Vector2(19 + i, BASE + 0.5))

	var middle_end: int = ground.size() + MIDDLE_LENGTH[level]
	# The column after which the next stairs to the sky are built. -1: none.
	var next_stairs := -1
	if level == SKY_LEVEL:
		next_stairs = ground.size() + random.randi_range(0, 15)

	while ground.size() < middle_end:
		var start := ground.size()
		var chunk := Chunk.STAIRS
		if next_stairs < 0 or start < next_stairs or start + ROUTE_LENGTH > middle_end:
			chunk = _pick(random, CHUNKS[level], previous)

		match chunk:
			Chunk.FLAT:
				var length := random.randi_range(4, 6)
				_fill(ground, length, BASE)
				for i in range(1, length - 1):
					plan.coins.append(Vector2(start + i, BASE + 0.5))
			Chunk.TERRACE:
				# A short block of raised ground.
				var length := random.randi_range(4, 6)
				_fill(ground, length, BASE + 1)
				plan.coins.append(Vector2(start + 1.5, BASE + 2.2))
				_fill(ground, 3, BASE)
			Chunk.WATER:
				_fill(ground, 2, LevelPlan.GAP)
				# Coins arc over the water and show the jump to make.
				plan.coins.append(Vector2(start - 0.5, BASE + 1.0))
				plan.coins.append(Vector2(start + 0.5, BASE + 1.6))
				plan.coins.append(Vector2(start + 1.5, BASE + 1.0))
				_fill(ground, 4, BASE)
			Chunk.ISLAND:
				_fill(ground, 8, BASE)
				_add_platform(plan, start + 3, BASE + 1.5, random.randi_range(2, 3))
			Chunk.CRATE:
				_fill(ground, 7, BASE)
				_add_crate(plan, start + 3)
			Chunk.CRATES:
				_fill(ground, 10, BASE)
				_add_crate(plan, start + 3)
				_add_crate(plan, start + 7)
			Chunk.HIGH:
				# A small step leads to a wider, higher floor with a tree.
				_fill(ground, 11, BASE)
				_add_platform(plan, start + 1, BASE + 1.5, 2)
				_add_platform(plan, start + 5, BASE + 2.5, 4)
				plan.trees.append(Vector2(start + 7, BASE + 2.5))
			Chunk.SKYWAY:
				# A path of floating floors high above the ground.
				_fill(ground, 17, BASE)
				var top := 2.5 + random.randi_range(0, 1)
				_add_platform(plan, start + 2, BASE + 1.5, 3)
				_add_platform(plan, start + 6, BASE + 2.5, 3)
				_add_platform(plan, start + 10, BASE + top, 4)
				_add_platform(plan, start + 15, BASE + 1.5 + random.randi_range(0, 1), 2)
				plan.trees.append(Vector2(start + 12, BASE + top))
			Chunk.STONES:
				# One floating floor to hop on, halfway over the water.
				_add_stone(plan, random)
				_fill(ground, 2, LevelPlan.GAP)
				_fill(ground, 4, BASE)
			Chunk.CROSSING:
				# Two of them, over a longer stretch.
				_add_stone(plan, random)
				_add_stone(plan, random)
				_fill(ground, 2, LevelPlan.GAP)
				_fill(ground, 4, BASE)
			Chunk.STAIRS:
				# Small floating rocks lead up to a chain of islands. It runs over
				# whatever comes next: an optional route above the ground.
				_fill(ground, STAIRS_LENGTH, BASE)
				for step in 4:
					_add_island(plan, start + 2 + step * 3, 1.5 * (step + 1), 2,
						random.randi_range(1, 3))
				var route_end := _add_islands(plan, random, start + STAIRS_LENGTH, middle_end)
				next_stairs = route_end + random.randi_range(10, 25)

		previous = chunk

	# Quiet end with the chest.
	var end := ground.size()
	_fill(ground, 19, BASE)
	plan.chest_column = end + 6
	plan.right_wall_column = end + 10
	return plan


static func _fill(ground: Array[int], length: int, elevation: int) -> void:
	for i in length:
		ground.append(elevation)


# A floating floor with a row of coins on it.
static func _add_platform(plan: LevelPlan, column: int, elevation: float, width: int) -> void:
	plan.platforms.append({"column": column, "elevation": elevation, "width": width})
	for i in width:
		plan.coins.append(Vector2(column + i, elevation + 0.5))


# Three to five islands in a row, ending before `last_column`. Each can be reached
# from the one before: at most half a tile up over 2 tiles, or level over 3.
# Returns the column where the chain ends.
static func _add_islands(plan: LevelPlan, random: RandomNumberGenerator, first_column: int,
		last_column: int) -> int:
	var column := first_column
	var elevation := SKY
	var end := column
	for i in random.randi_range(3, 5):
		var width := random.randi_range(4, 6)
		if column + width > last_column:
			break
		_add_island(plan, column, elevation, width, random.randi_range(1, 3))
		end = column + width
		var next := clampf(elevation + 0.5 * random.randi_range(-1, 1), SKY - 0.5, SKY + 0.5)
		column = end + (2 if next > elevation else random.randi_range(2, 3))
		elevation = next
	return end


# A floating island with coins on it. `art` picks the picture (1 to 3).
static func _add_island(plan: LevelPlan, column: int, elevation: float, width: int, art: int) -> void:
	plan.sky_islands.append({"column": column, "elevation": elevation, "width": width, "art": art})
	for i in maxi(1, width - 2):
		plan.coins.append(Vector2(column + (0.5 if width == 2 else 1.0 + i), elevation + 0.6))


static func _add_crate(plan: LevelPlan, column: int) -> void:
	plan.crates.append(Vector2i(column, BASE))
	plan.coins.append(Vector2(column, BASE + 2.0))


# Two tiles of water, then a floating floor over two more.
static func _add_stone(plan: LevelPlan, random: RandomNumberGenerator) -> void:
	_fill(plan.ground, 2, LevelPlan.GAP)
	_add_platform(plan, plan.width(), BASE + random.randi_range(0, 1), 2)
	_fill(plan.ground, 2, LevelPlan.GAP)


static func _pick(random: RandomNumberGenerator, chunks: Array, previous: Chunk) -> Chunk:
	while true:
		var chunk: Chunk = chunks[random.randi_range(0, chunks.size() - 1)]
		if chunk == previous or (chunk in WATER_CHUNKS and previous in WATER_CHUNKS):
			continue
		return chunk
	return Chunk.FLAT    # never reached
