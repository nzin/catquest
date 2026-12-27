class_name CastleGenerator
## Level 10, the Sky Castle: a maze of islands in the air over the lava, and the
## castle beyond them. In tiles: x to the right, h upwards.
##
## The islands sit on a grid. The map number picks which twelve places are taken
## and how they are joined: always a few ways across to the castle, dead ends,
## and two levers to find, one for the drawbridge and one for the portcullis.
## Every island can be reached, and left again, by links that work both ways. A
## spring, a cannon and a barred short cut come on top of those.
##
## The tower's column splits the map in three: black rock to its left, where the
## cat starts, the tower, and castle stone to its right. No way leads from the
## rock to the castle but through the tower.

const LAVA := -2.2     # elevation of the lava sea: the castle floats clear of it

const COLUMNS := 5
const TOWER := 2       # the middle column: nothing half way up, the climb is inside
const ROWS := 3
const ISLANDS := 12
const WIDE := 8        # tiles of an island
const PITCH := 17      # from an island to the next: 9 tiles of air between them
const RISE := 4.5      # from a row to the next
const FIRST := 12      # tile where the first column starts

# What joins two islands sideways depends on what they are made of. Fire balls and
# stones that give way belong to the black rock, boards to the castle and its
# tower, and platforms go anywhere. At most one of them swings. Fire balls only
# leap between solid rocks, never among stones, and only on the bottom row: out
# of the lava, they would otherwise cross whatever hangs underneath.
const ROCK_LOW := ["fire", "movers", "fire", "stones", "fire", "movers"]
const ROCK_HIGH := ["movers", "stones", "movers", "stones", "movers", "stones"]
const STONE := ["bridge", "movers", "bridge", "movers", "bridge", "movers"]
const UP := ["lift", "ledges", "lift", "ledges", "lift", "ledges"]


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	for list in ["ground", "rocks", "floors", "movers", "springs", "stones", "balls",
			"saws", "safe", "decor", "planks", "supports", "islands", "links", "levers"]:
		plan.castle[list] = []

	var web := {}
	while web.is_empty():
		web = _web(random)
	_build_islands(plan, web, random)
	_build_links(plan, web, random)
	_build_castle(plan, web)
	return plan


# ------------------------------------------------------------------------ the web

# One throw at which places are taken and how they are joined. Empty if it does
# not make a good maze: throw again.
static func _web(random: RandomNumberGenerator) -> Dictionary:
	var start := Vector2i(0, 0)
	var door := Vector2i(COLUMNS - 1, random.randi_range(1, ROWS - 1))    # up in the sky

	var spare: Array[Vector2i] = []
	for column in COLUMNS:
		for row in ROWS:
			var cell := Vector2i(column, row)
			if cell != start and cell != door and column != TOWER:
				spare.append(cell)
	_shuffle(spare, random)
	var cells: Array[Vector2i] = [start, door, Vector2i(TOWER, 0), Vector2i(TOWER, ROWS - 1)]
	cells.append_array(spare.slice(0, ISLANDS - cells.size()))

	# Join them all, the tower first, then add a way or two round.
	var pairs: Array[Vector2i] = []    # x: the left or lower island, y: the other
	for a in cells.size():
		for b in cells.size():
			var step: Vector2i = cells[b] - cells[a]
			if step == Vector2i(1, 0) or step == Vector2i(0, 1):
				pairs.append(Vector2i(a, b))
	_shuffle(pairs, random)
	var group: Array = range(cells.size())
	var joined: Array[Vector2i] = [Vector2i(2, 3)]
	_merge(group, 2, 3)
	var others: Array[Vector2i] = []
	for pair in pairs:
		if group[pair.x] == group[pair.y]:
			others.append(pair)
		else:
			joined.append(pair)
			_merge(group, pair.x, pair.y)
	if joined.size() != cells.size() - 1:
		return {}    # some island is out of reach
	for i in mini(random.randi_range(1, 2), others.size()):
		joined.append(others.pop_back())

	# Few ways to the castle, but more than one, and dead ends for the levers.
	var ways := _ways(joined, 0, 1, {0: true})
	if ways < 2 or ways > 3:
		return {}
	var ends: Array = range(2, cells.size()).filter(func(i: int) -> bool:
		return joined.filter(func(p: Vector2i) -> bool: return p.x == i or p.y == i).size() == 1)
	if ends.size() < 2:
		return {}
	_shuffle(ends, random)

	var web := {cells = cells, links = [], levers = ends.slice(0, 2), ends = ends}
	for pair in joined:
		var kind := "tower" if pair == Vector2i(2, 3) else \
			("across" if cells[pair.y].y == cells[pair.x].y else "up")
		web.links.append({kind = kind, a = pair.x, b = pair.y, type = "two_way"})
	if not _add_one_way(web, pairs.filter(func(p: Vector2i) -> bool: return not p in joined)):
		return {}
	return web


# A cannon and a barred short cut sideways, and a spring upwards, between
# islands that are not joined yet.
static func _add_one_way(web: Dictionary, free: Array) -> bool:
	var cells: Array = web.cells
	var across := free.filter(func(p: Vector2i) -> bool: return cells[p.x].y == cells[p.y].y)
	# The cannon and the portcullis stand to the right, where the ledges or the
	# lift of the second row would be in their way.
	var cannons := across.filter(func(p: Vector2i) -> bool:
		return cells[p.x].y != 1 or not web.links.any(func(l: Dictionary) -> bool:
			return l.a == p.x and l.kind == "up"))
	# A portcullis is a thing of the castle: none among the black rocks.
	var shortcuts := cannons.filter(func(p: Vector2i) -> bool: return cells[p.x].x >= TOWER)
	if shortcuts.is_empty():
		return false
	var shortcut: Vector2i = shortcuts[0]
	cannons = cannons.filter(func(p: Vector2i) -> bool: return p.x != shortcut.x)
	if cannons.is_empty():
		return false
	var cannon: Vector2i = cannons[0]
	web.links.append({kind = "cannon", a = cannon.x, b = cannon.y, type = "one_way"})
	web.links.append({kind = "shortcut", a = shortcut.x, b = shortcut.y, type = "extra"})

	# The spring needs an end of its island that nothing sideways leaves from, or
	# it would throw whoever walks by.
	for pair: Vector2i in free:
		if cells[pair.x].x != cells[pair.y].x:
			continue
		for side in [-1, 1]:
			var taken: bool = web.links.any(func(l: Dictionary) -> bool:
				# Above, a portcullis would stop the flight and a cannon catch it.
				if side > 0 and l.a == pair.y and l.kind in ["cannon", "shortcut"]:
					return true
				if cells[l.a].y != cells[l.b].y:
					return false
				return l.a == pair.x if side > 0 else l.b == pair.x)
			if pair.x == 1 and side > 0:    # the drawbridge leaves from there
				taken = true
			if not taken:
				web.links.append({kind = "spring", a = pair.x, b = pair.y, type = "one_way",
					side = side})
				return true
	return false


# How many ways there are from one island to another, never twice through one.
static func _ways(pairs: Array, at: int, to: int, gone: Dictionary) -> int:
	if at == to:
		return 1
	var total := 0
	for pair: Vector2i in pairs:
		var next := pair.y if pair.x == at else (pair.x if pair.y == at else -1)
		if next >= 0 and not gone.has(next):
			gone[next] = true
			total += _ways(pairs, next, to, gone)
			gone.erase(next)
		if total > 3:
			break
	return total


static func _merge(group: Array, a: int, b: int) -> void:
	var from: int = group[b]
	for i in group.size():
		if group[i] == from:
			group[i] = group[a]


static func _shuffle(list: Array, random: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):    # a shuffle that follows the seed
		var j := random.randi_range(0, i)
		var swap: Variant = list[i]
		list[i] = list[j]
		list[j] = swap


# -------------------------------------------------------------------- the islands

static func _build_islands(plan: LevelPlan, web: Dictionary,
		random: RandomNumberGenerator) -> void:
	for i in web.cells.size():
		var cell: Vector2i = web.cells[i]
		var x := float(FIRST + PITCH * cell.x)
		var h := RISE * cell.y
		var zone := "rock" if cell.x < TOWER else ("castle" if cell.x > TOWER else "tower")
		plan.castle.islands.append({cell = cell, x = x, h = h, zone = zone})
		# Down drops through an island only where there is a way up to it.
		var drop: bool = web.links.any(func(l: Dictionary) -> bool:
			return l.b == i and (l.kind == "up" or l.kind == "tower"))

		if i == 0:    # quiet start on the slope of the volcano: the cat sleeps here
			plan.castle.ground.append({x = x, h = h, w = float(WIDE)})
			plan.left_wall_column = int(x) - 1
			plan.spawn_column = int(x) + 3
		elif zone == "rock":
			plan.castle.rocks.append({x = x, h = h, w = WIDE, drop = drop})
		else:    # the tower draws its own two floors
			plan.castle.floors.append({x = x, h = h, w = WIDE, drop = drop, bare = zone == "tower"})
		# A building on some castle islands, where nothing is above them: on the
		# doorstep, always.
		var open: bool = range(1, ROWS).all(func(up: int) -> bool:
			return not web.cells.has(cell + Vector2i(0, up)))
		if zone == "castle" and open and (i == 1 or random.randf() < 0.5):
			plan.castle.decor.append({kind = "hall", x = x + 1.0, h = h, w = 6, tall = 2})

		# Checkpoints keep clear of what would throw the cat.
		var low := x + 0.5
		var high := x + WIDE - 0.5
		for link: Dictionary in web.links:
			if link.a != i:
				continue
			if link.kind == "cannon":
				high = x + 5.0
			elif link.kind == "shortcut":
				high = minf(high, x + 5.5)
			elif link.kind == "spring" and link.side > 0:
				high = minf(high, x + 6.0)
			elif link.kind == "spring":
				low = x + 2.0
		_safe(plan, low, high, h)

		if i in web.levers:
			var opens: String = "bridge" if i == web.levers[0] else "gate"
			plan.castle.levers.append({x = x + 3.9, h = h, opens = opens, island = i})
		var count := 4 if i in web.ends else 2
		if i != 1:
			_coins(plan, x + 3.0, h + 0.45, count)


# ---------------------------------------------------------------------- the links

static func _build_links(plan: LevelPlan, web: Dictionary,
		random: RandomNumberGenerator) -> void:
	var low := ROCK_LOW.duplicate()
	var high := ROCK_HIGH.duplicate()
	var stone := STONE.duplicate()
	_shuffle(low, random)
	_shuffle(high, random)
	_shuffle(stone, random)
	var sideways: Array = web.links.filter(func(l: Dictionary) -> bool: return l.kind == "across")
	var swinging: Dictionary = {}
	if random.randf() < 0.6 and not sideways.is_empty():
		swinging = sideways[random.randi_range(0, sideways.size() - 1)]
	var up := UP.duplicate()
	_shuffle(up, random)

	for link: Dictionary in web.links:
		var a: Dictionary = plan.castle.islands[link.a]
		var edge: float = a.x + WIDE    # where the air starts, to the right
		match link.kind:
			"across":
				# From the rock to the tower, neither kind: a platform.
				var bag: Array = []
				if a.cell.x >= TOWER:
					bag = stone
				elif a.cell.x + 1 < TOWER:
					bag = low if a.cell.y == 0 else high
				link.kind = "swing" if is_same(link, swinging) else \
					(bag.pop_front() if not bag.is_empty() else "movers")
				_across(plan, link.kind, edge, a.h, random)
			"up":
				link.kind = up.pop_front() if not up.is_empty() else "ledges"
				if link.kind == "lift":
					_lift(plan, a, random)
				else:
					_ledges(plan, a)
			"tower":
				_tower(plan, a)
			"cannon":
				plan.castle.cannon = {x = a.x + 6.8, h = a.h}
				for coin in [Vector2(2, 3.3), Vector2(4, 4.3), Vector2(6, 4.6), Vector2(8, 4.3)]:
					plan.coins.append(Vector2(a.x + 6.3, a.h) + coin)
			"spring":
				var x: float = a.x + (7.4 if link.side > 0 else 0.6)
				plan.castle.springs.append({x = x, h = a.h, kind = "up"})
				for i in 2:
					plan.coins.append(Vector2(x - 0.5, a.h + 2.3 + i))
			"shortcut":
				link.by = "movers"
				_across(plan, link.by, edge, a.h, random)
				# A ledge is left beyond the portcullis, to land on from the far side.
				plan.castle.button = {x = a.x + 1.5, h = a.h, seconds = 2.2}
				# With an island above, the wall of the gate reaches up to it.
				var roofed: bool = web.cells.has(a.cell + Vector2i(0, 1))
				plan.castle.gate = {x = a.x + 6.5, h = a.h, over = 1, roofed = roofed}
	plan.castle.links = web.links


# From one island to the next on the same row. `edge` is where the first ends;
# the other starts 9 tiles further. Each looks the same from both sides.
static func _across(plan: LevelPlan, kind: String, edge: float, h: float,
		random: RandomNumberGenerator) -> void:
	match kind:
		"movers":    # one platform, to and fro
			_slide(plan, Vector2(edge + 0.25, h), Vector2(edge + 5.75, h), 5.0, random.randf())
			_support(plan, "gantry", edge, h, 2.2)
			# At the height of a cat that rides: no jumping.
			for x in [2.5, 4.5, 6.5]:
				plan.coins.append(Vector2(edge + x - 0.5, h + 0.45))
		"stones":
			for x in [1.25, 3.75, 6.25]:
				plan.castle.stones.append({x = edge + x, h = h, w = 1.5})
				plan.coins.append(Vector2(edge + x + 0.25, h + 0.45))
		"bridge":    # boards that give way between two sound ends: run
			_support(plan, "handrail", edge, h)
			for x in [0.0, 7.5]:
				plan.castle.planks.append({x = edge + x, h = h, w = 1.5})
			for i in 4:
				plan.castle.stones.append({x = edge + 1.5 + 1.5 * i, h = h, w = 1.5, wood = true})
			for x in [2.5, 4.5, 6.5]:
				plan.coins.append(Vector2(edge + x - 0.5, h + 0.45))
		"fire":    # two solid rocks, and fire between them
			for x in [1.75, 5.25]:
				plan.castle.rocks.append({x = edge + x, h = h, w = 2, drop = false})
				plan.coins.append(Vector2(edge + x + 0.5, h + 0.45))
			var phase := random.randf()
			var second: float = 0.9 if random.randf() < 0.5 else 8.1
			for ball in [[4.5, 0.0], [second, 0.5]]:
				plan.castle.balls.append({x = edge + ball[0], bottom = h - 4.0, top = h + 2.6,
					phase = fposmod(phase + ball[1], 1.0)})
		"swing":
			_support(plan, "gantry", edge, h, 4.2)
			var anchor := Vector2(edge + 4.5, h + 4.2)
			plan.castle.movers.append({kind = "swing", anchor = anchor, length = 4.0,
				arc = PI / 4, period = 3.2, phase = random.randf(), w = 2.5})
			for angle in [-0.45, 0.0, 0.45]:
				plan.coins.append(anchor + Vector2(4.0 * sin(angle) - 0.5, -4.0 * cos(angle) + 0.45))


# The ways up keep to the left from the first row and to the right from the
# second, so that the one that arrives and the one that leaves do not cross.
static func _lift(plan: LevelPlan, a: Dictionary, random: RandomNumberGenerator) -> void:
	var x: float = a.x + (1.0 if a.cell.y == 0 else 4.5)
	_slide(plan, Vector2(x, a.h + 0.3), Vector2(x, a.h + RISE), 5.0, random.randf(), 2.5)
	# Its pulley hangs from an arm of the island above.
	plan.castle.supports.append({kind = "arm", x = x - 0.85, to = x + 1.6, h = a.h + RISE})
	for i in 3:    # up the shaft, picked up on the ride
		plan.coins.append(Vector2(x + 0.75, a.h + 1.4 + i))


static func _ledges(plan: LevelPlan, a: Dictionary) -> void:
	var places: Array = [0.8, 2.6] if a.cell.y == 0 else [5.2, 3.6]
	for i in 2:
		var x: float = a.x + places[i]
		var h: float = a.h + 1.5 * (i + 1)
		plan.castle.planks.append({x = x, h = h, w = 1.8, drop = true})
		plan.castle.supports.append({kind = "ropes", x = x, h = h, w = 1.8, from = a.h + RISE})
		plan.coins.append(Vector2(x + 0.4, h + 0.45))


# Two rows at once, climbed from inside.
static func _tower(plan: LevelPlan, a: Dictionary) -> void:
	plan.castle.decor.append({kind = "tower", x = a.x, h = a.h, rise = 2 * RISE})
	var places := [1.4, 3.9, 1.4, 3.9, 1.4]
	for i in places.size():
		var x: float = a.x + places[i]
		var h: float = a.h + 1.5 * (i + 1)
		plan.castle.planks.append({x = x, h = h, w = 1.8, drop = true})
		# Two rope ladders: the lowest board of each side tells where they end.
		if i < 2:
			plan.castle.supports.append({kind = "ropes", x = x, h = h, w = 1.8,
				from = a.h + 2 * RISE})
		plan.coins.append(Vector2(x + 0.4, h + 0.45))


# --------------------------------------------------------------------- the castle

# Beyond the doorstep: the drawbridge, the courtyard with its saws and its
# portcullis, and the keep.
static func _build_castle(plan: LevelPlan, web: Dictionary) -> void:
	var door: Dictionary = plan.castle.islands[1]
	var x: float = door.x + WIDE
	var h: float = door.h
	plan.castle.bridge = {x = x, h = h, w = 7.0}
	for i in 4:
		plan.coins.append(Vector2(x + 1.5 + i, h + 0.45))

	x += 7.0
	plan.castle.floors.append({x = x, h = h, w = 18})
	_safe(plan, x + 0.5, x + 2.5, h)
	_safe(plan, x + 15.5, x + 17.5, h)
	plan.castle.saws.append({x0 = x + 4.0, x1 = x + 6.5, h = h, period = 2.4, phase = 0.0})
	plan.castle.saws.append({x0 = x + 9.0, x1 = x + 11.5, h = h, period = 2.4, phase = 0.5})
	plan.castle.keep_gate = {x = x + 14.0, h = h, over = 5}
	_coins(plan, x + 4.75, h + 1.6, 2)
	_coins(plan, x + 9.75, h + 1.6, 2)
	_coins(plan, x + 15.0, h + 0.45, 3)
	plan.castle.decor.append({kind = "hall", x = x + 1.0, h = h, w = 16, tall = 3})

	# A spring and a lift up to the top of the keep, where the chest is.
	x += 18.0
	plan.castle.finale = {x = door.x + WIDE, h = h, keep = x}
	plan.castle.floors.append({x = x, h = h, w = 4})
	plan.castle.springs.append({x = x + 2.5, h = h, kind = "up"})
	plan.castle.floors.append({x = x + 5, h = h + 4, w = 4})
	_safe(plan, x + 5.5, x + 8.5, h + 4)
	_slide(plan, Vector2(x + 10, h + 3.5), Vector2(x + 10, h + 7), 4.5, 0.0, 2.5)
	plan.castle.floors.append({x = x + 13, h = h + 7, w = 10})
	_safe(plan, x + 13.5, x + 17.5, h + 7)
	_coins(plan, x + 6, h + 4.45, 2)
	_coins(plan, x + 15, h + 7.45, 3)
	plan.castle.chest = {x = x + 19.0, h = h + 7}
	plan.castle.decor.append({kind = "door", x = x + 21.0, h = h + 7})
	plan.castle.decor.append({kind = "keep", x = x + 14.0, h = h + 7})
	plan.right_wall_column = int(x) + 23


# ------------------------------------------------------------------------ pieces

static func _safe(plan: LevelPlan, x0: float, x1: float, h: float) -> void:
	plan.castle.safe.append({x0 = x0, x1 = x1, h = h})


# Posts on both sides of the air to the right of `edge`.
static func _support(plan: LevelPlan, kind: String, edge: float, h: float,
		tall := 0.0) -> void:
	plan.castle.supports.append({kind = kind, x0 = edge - 0.2,
		x1 = edge + PITCH - WIDE + 0.2, h = h, tall = tall})


static func _coins(plan: LevelPlan, column: float, elevation: float, count: int) -> void:
	for i in count:
		plan.coins.append(Vector2(column + i, elevation))


# A platform going to and fro between two places (its left end and its floor).
static func _slide(plan: LevelPlan, a: Vector2, b: Vector2, period: float, phase: float,
		w := 3.0) -> void:
	plan.castle.movers.append({kind = "slide", a = a, b = b, period = period, phase = phase, w = w})
