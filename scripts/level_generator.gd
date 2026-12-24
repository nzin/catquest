class_name LevelGenerator
## Builds a level out of short random "chunks". Every chunk respects what the cat
## can do (climb 1 tile, cross a 2 tile gap), so each level can be finished.

enum Chunk { FLAT, STEP_UP, STEP_DOWN, WATER, ISLAND, CRATE }

const MIDDLE_LENGTH := 80
const MAX_ELEVATION := 2


static func generate(seed_value: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	var ground := plan.ground
	var height := 1
	var previous := Chunk.FLAT

	# Quiet start: the cat sleeps here.
	_fill(ground, 22, height)
	plan.left_wall_column = 12
	plan.spawn_column = 16
	for i in 3:
		plan.coins.append(Vector2(19 + i, height + 0.5))

	var middle_end := ground.size() + MIDDLE_LENGTH
	while ground.size() < middle_end:
		var chunk := _pick(random, height, previous)
		var start := ground.size()

		match chunk:
			Chunk.FLAT:
				var length := random.randi_range(4, 6)
				_fill(ground, length, height)
				if random.randi_range(0, 1) == 0:
					for i in range(1, length - 1):
						plan.coins.append(Vector2(start + i, height + 0.5))
			Chunk.STEP_UP, Chunk.STEP_DOWN:
				height += 1 if chunk == Chunk.STEP_UP else -1
				_fill(ground, random.randi_range(4, 6), height)
				plan.coins.append(Vector2(start + 1.5, height + 1.2))
			Chunk.WATER:
				_fill(ground, 2, LevelPlan.GAP)
				# Coins arc over the water and show the jump to make.
				plan.coins.append(Vector2(start - 0.5, height + 1.0))
				plan.coins.append(Vector2(start + 0.5, height + 1.6))
				plan.coins.append(Vector2(start + 1.5, height + 1.0))
				# Landing is level or one tile lower, never higher.
				if height > 0 and random.randi_range(0, 2) == 0:
					height -= 1
				_fill(ground, 4, height)
			Chunk.ISLAND:
				_fill(ground, 8, height)
				var width := random.randi_range(2, 3)
				var elevation := height + 1.5
				plan.platforms.append({"column": start + 3, "elevation": elevation, "width": width})
				for i in width:
					plan.coins.append(Vector2(start + 3 + i, elevation + 0.5))
			Chunk.CRATE:
				_fill(ground, 7, height)
				plan.crates.append(Vector2i(start + 3, height))
				plan.coins.append(Vector2(start + 3, height + 2.0))

		previous = chunk

	# Quiet end with the chest, on the base floor: it cannot be walked under.
	var end := ground.size()
	_fill(ground, 19, 0)
	plan.chest_column = end + 6
	plan.right_wall_column = end + 10
	return plan


static func _fill(ground: Array[int], length: int, elevation: int) -> void:
	for i in length:
		ground.append(elevation)


static func _pick(random: RandomNumberGenerator, height: int, previous: Chunk) -> Chunk:
	while true:
		var chunk := random.randi_range(0, Chunk.size() - 1) as Chunk
		if chunk == previous:
			continue
		if chunk == Chunk.STEP_UP and height >= MAX_ELEVATION:
			continue
		if chunk == Chunk.STEP_DOWN and height <= 0:
			continue
		return chunk
	return Chunk.FLAT    # never reached
