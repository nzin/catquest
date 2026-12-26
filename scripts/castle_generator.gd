class_name CastleGenerator
## Level 9, the Sky Castle: a climb over the lava, from floating rock to floating
## rock, up to a castle in the sky. In tiles: x to the right, h upwards.
##
## A section starts at the right edge of a landing and ends the same way, so the
## ones in the middle can follow each other in any order: the map number picks it.

const LAVA := -1.5     # elevation of the lava sea
const CROSSINGS := ["movers", "lifts", "springs", "swings", "stones"]
const CASTLE := ["cannon", "tower", "drawbridge", "courtyard", "keep"]    # always in this order


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	var castle := plan.castle
	for list in ["ground", "rocks", "floors", "walls", "movers", "springs", "stones",
			"balls", "saws", "safe", "sections", "decor", "planks"]:
		castle[list] = []

	# Quiet start on the slope of the volcano: the cat sleeps here.
	castle.ground.append({x = 10.0, h = 0.0, w = 16.0})
	castle.safe.append({x0 = 14.0, x1 = 25.0, h = 0.0})
	plan.left_wall_column = 12
	plan.spawn_column = 16
	_coins(plan, 19, 0.5, 3)
	var at := Vector2(26, 0)    # x, h

	var order := CROSSINGS.duplicate()
	for i in range(order.size() - 1, 0, -1):    # a shuffle that follows the seed
		var j := random.randi_range(0, i)
		var swap: String = order[i]
		order[i] = order[j]
		order[j] = swap

	for name in order + CASTLE:
		castle.sections.append({name = name, x = at.x, h = at.y})
		match name:
			"movers": at = _movers(plan, at.x, at.y)
			"lifts": at = _lifts(plan, at.x, at.y)
			"springs": at = _springs(plan, at.x, at.y)
			"swings": at = _swings(plan, at.x, at.y)
			"stones": at = _stones(plan, at.x, at.y)
			"cannon": at = _cannon(plan, at.x, at.y)
			"tower": at = _tower(plan, at.x, at.y)
			"drawbridge": at = _drawbridge(plan, at.x, at.y)
			"courtyard": at = _courtyard(plan, at.x, at.y)
			"keep": at = _keep(plan, at.x, at.y)
	castle.end = at.x
	return plan


# A floating rock, to stand on. Checkpoints are kept half a tile from its ends.
static func _rock(plan: LevelPlan, x: float, h: float, w: int, safe := true) -> void:
	plan.castle.rocks.append({x = x, h = h, w = w})
	if safe:
		plan.castle.safe.append({x0 = x + 0.5, x1 = x + w - 0.5, h = h})


# The walkway of the castle: the same to stand on, in stone.
static func _floor(plan: LevelPlan, x: float, h: float, w: int) -> void:
	plan.castle.floors.append({x = x, h = h, w = w})


static func _safe(plan: LevelPlan, x0: float, x1: float, h: float) -> void:
	plan.castle.safe.append({x0 = x0, x1 = x1, h = h})


static func _coins(plan: LevelPlan, column: float, elevation: float, count: int) -> void:
	for i in count:
		plan.coins.append(Vector2(column + i, elevation))


# A platform going to and fro between two places (its left end and its floor).
static func _slide(plan: LevelPlan, a: Vector2, b: Vector2, period: float, phase: float,
		w := 3.0) -> void:
	plan.castle.movers.append({kind = "slide", a = a, b = b, period = period, phase = phase, w = w})


# A platform hanging from a chain, `arc` radians to each side.
static func _swing(plan: LevelPlan, anchor: Vector2, period: float, phase: float) -> void:
	plan.castle.movers.append({kind = "swing", anchor = anchor, length = 4.0, arc = PI / 4,
		period = period, phase = phase, w = 2.5})


# Two platforms sliding sideways, in turn: they meet in the middle.
static func _movers(plan: LevelPlan, x: float, h: float) -> Vector2:
	_slide(plan, Vector2(x + 0.5, h), Vector2(x + 6, h), 5.0, 0.0)
	_slide(plan, Vector2(x + 10, h + 1), Vector2(x + 15, h + 1), 5.0, 0.5)
	_rock(plan, x + 19, h + 1, 6)
	_coins(plan, x + 4, h + 1.0, 3)
	_coins(plan, x + 12, h + 2.0, 3)
	_coins(plan, x + 21, h + 1.5, 2)
	return Vector2(x + 25, h + 1)


# Two lifts, with a ledge between them.
static func _lifts(plan: LevelPlan, x: float, h: float) -> Vector2:
	_slide(plan, Vector2(x + 1, h), Vector2(x + 1, h + 5), 6.0, 0.0)
	_rock(plan, x + 5, h + 5, 4)
	_slide(plan, Vector2(x + 10, h + 4), Vector2(x + 10, h + 8), 5.0, 0.0)
	_rock(plan, x + 14, h + 8, 6)
	for i in 3:
		plan.coins.append(Vector2(x + 2, h + 2.0 + i))
	_coins(plan, x + 6, h + 5.5, 2)
	_coins(plan, x + 16, h + 8.5, 3)
	return Vector2(x + 20, h + 8)


# A red spring up to a ledge, then a blue one that throws the cat over the lava.
static func _springs(plan: LevelPlan, x: float, h: float) -> Vector2:
	_rock(plan, x + 1, h, 4, false)
	_safe(plan, x + 1.5, x + 2.3, h)
	plan.castle.springs.append({x = x + 3.5, h = h, kind = "up"})
	_rock(plan, x + 6, h + 4, 6, false)
	_safe(plan, x + 6.5, x + 9.5, h + 4)
	plan.castle.springs.append({x = x + 11, h = h + 4, kind = "far"})
	_rock(plan, x + 16, h + 4, 7)
	for i in 3:
		plan.coins.append(Vector2(x + 3, h + 2.0 + i))
	_coins(plan, x + 13, h + 6.5, 3)
	_coins(plan, x + 19, h + 4.5, 3)
	return Vector2(x + 23, h + 4)


# Two platforms swinging against each other.
static func _swings(plan: LevelPlan, x: float, h: float) -> Vector2:
	_swing(plan, Vector2(x + 4.5, h + 4.2), 3.2, 0.0)
	_swing(plan, Vector2(x + 13, h + 4.2), 3.2, 0.5)
	_rock(plan, x + 17.8, h, 5)
	_coins(plan, x + 4, h + 1.8, 2)
	_coins(plan, x + 8.25, h + 2.5, 2)
	_coins(plan, x + 12.5, h + 1.8, 2)
	_coins(plan, x + 19, h + 0.5, 3)
	return Vector2(x + 22.8, h)


# Crumbling stones, with balls of fire leaping between them.
static func _stones(plan: LevelPlan, x: float, h: float) -> Vector2:
	var places := [[1.5, 0.0], [5.0, 0.5], [8.5, 0.5], [12.0, 0.0]]
	for place in places:
		plan.castle.stones.append({x = x + place[0], h = h + place[1], w = 1.5})
		plan.coins.append(Vector2(x + place[0] + 0.25, h + place[1] + 0.8))
	for i in 3:
		plan.castle.balls.append({x = x + [4.0, 7.5, 11.0][i], bottom = h - 4.0, top = h + 2.6,
			phase = i / 3.0})
	_rock(plan, x + 15, h, 5)
	_coins(plan, x + 16, h + 0.5, 3)
	return Vector2(x + 20, h)


# The cannon fires across to the castle. Too far, and too high, to jump.
static func _cannon(plan: LevelPlan, x: float, h: float) -> Vector2:
	_rock(plan, x + 1, h, 6, false)
	_safe(plan, x + 1.5, x + 3.5, h)
	plan.castle.cannon = {x = x + 5.0, h = h}
	_floor(plan, x + 14, h + 3, 7)
	_safe(plan, x + 14.5, x + 20.5, h + 3)
	for coin in [Vector2(7, 3.3), Vector2(9, 4.3), Vector2(11, 4.6), Vector2(13, 4.3)]:
		plan.coins.append(Vector2(x, h) + coin)
	plan.castle.decor.append({kind = "tower", x = x + 17.5, h = h + 3})
	return Vector2(x + 21, h + 3)


# A tower, climbed from inside: in by the door at its foot, up the rungs, and out
# at the top onto a wooden bridge that gives way in the middle.
static func _tower(plan: LevelPlan, x: float, h: float) -> Vector2:
	_floor(plan, x, h, 8)
	_safe(plan, x + 0.5, x + 2.3, h)
	# Walls: the left one starts over the door, the right one stops under the way out.
	plan.castle.walls.append({x = x + 2.6, low = h + 2.6, high = h + 11.5, w = 0.4})
	plan.castle.walls.append({x = x + 8.0, low = h, high = h + 8, w = 0.5})
	plan.castle.walls.append({x = x + 8.0, low = h + 10.8, high = h + 11.5, w = 0.5})
	plan.castle.decor.append({kind = "inside", x = x + 3.0, h = h, w = 5.0, tall = 11.5})
	var rungs := [[6.1, 1.5], [3.1, 3.0], [6.1, 4.4], [3.1, 5.8], [6.1, 7.0]]
	for rung in rungs:
		plan.castle.planks.append({x = x + rung[0], h = h + rung[1], w = 1.8})
		plan.coins.append(Vector2(x + rung[0] + 0.4, h + rung[1] + 0.5))

	plan.castle.planks.append({x = x + 8.5, h = h + 8, w = 2.5})
	for i in 3:
		plan.castle.stones.append({x = x + 11 + 1.5 * i, h = h + 8, w = 1.5, wood = true})
	plan.castle.balls.append({x = x + 13.25, bottom = h + 3, top = h + 10.6, phase = 0.0})
	_floor(plan, x + 15.5, h + 8, 5)
	_safe(plan, x + 8.9, x + 10.5, h + 8)
	_safe(plan, x + 16, x + 20, h + 8)
	_coins(plan, x + 11.5, h + 8.6, 3)
	_coins(plan, x + 17, h + 8.5, 2)
	return Vector2(x + 20.5, h + 8)


# The bridge is up. Its lever is on a high ledge, that a lift goes to.
static func _drawbridge(plan: LevelPlan, x: float, h: float) -> Vector2:
	_floor(plan, x, h, 9)
	_safe(plan, x + 0.5, x + 5.0, h)
	_floor(plan, x + 2, h + 4.5, 3)
	_slide(plan, Vector2(x + 6, h + 0.3), Vector2(x + 6, h + 4.5), 5.0, 0.0, 2.5)
	plan.castle.lever = {x = x + 3.0, h = h + 4.5}
	plan.castle.bridge = {x = x + 9.0, h = h, w = 7.0}
	_floor(plan, x + 16, h, 5)
	_safe(plan, x + 16.5, x + 20.5, h)
	_coins(plan, x + 2, h + 5.0, 3)
	_coins(plan, x + 11, h + 0.5, 4)
	plan.castle.decor.append({kind = "tower", x = x + 18.0, h = h})
	return Vector2(x + 21, h)


# The button raises the portcullis for a few seconds: run, over the saws.
static func _courtyard(plan: LevelPlan, x: float, h: float) -> Vector2:
	_floor(plan, x, h, 25)
	_safe(plan, x + 0.5, x + 5.5, h)
	_safe(plan, x + 20.5, x + 24.5, h)
	plan.castle.button = {x = x + 3.5, h = h, seconds = 5.5}
	plan.castle.saws.append({x0 = x + 7.5, x1 = x + 10.0, h = h, period = 2.4, phase = 0.0})
	plan.castle.saws.append({x0 = x + 13.0, x1 = x + 15.5, h = h, period = 2.4, phase = 0.5})
	plan.castle.gate = {x = x + 19.0, h = h}
	_coins(plan, x + 8.5, h + 1.6, 2)
	_coins(plan, x + 14, h + 1.6, 2)
	_coins(plan, x + 21, h + 0.5, 3)
	plan.castle.decor.append({kind = "windows", x = x + 2.0, h = h})
	return Vector2(x + 25, h)


# A spring and a lift up to the top of the keep, where the chest is.
static func _keep(plan: LevelPlan, x: float, h: float) -> Vector2:
	_floor(plan, x, h, 4)
	plan.castle.springs.append({x = x + 2.5, h = h, kind = "up"})
	_floor(plan, x + 5, h + 4, 4)
	_safe(plan, x + 5.5, x + 8.5, h + 4)
	_slide(plan, Vector2(x + 10, h + 3.5), Vector2(x + 10, h + 7), 4.5, 0.0, 2.5)
	_floor(plan, x + 13, h + 7, 10)
	_safe(plan, x + 13.5, x + 17.5, h + 7)
	_coins(plan, x + 6, h + 4.5, 2)
	_coins(plan, x + 15, h + 7.5, 3)
	plan.castle.chest = {x = x + 19.0, h = h + 7}
	plan.castle.decor.append({kind = "door", x = x + 21.0, h = h + 7})
	plan.castle.decor.append({kind = "tower", x = x + 17.0, h = h + 7})
	plan.right_wall_column = int(x) + 23
	return Vector2(x + 23, h + 7)
