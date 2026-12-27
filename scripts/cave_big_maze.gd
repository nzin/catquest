class_name CaveBigMaze
## Level 8: the maze of level 7 (CaveMaze), 7 by 5, with three things more.
##
## Some rooms are two rooms high: a floor below, a platform and two balconies
## above it, with ways out on both levels. Levers open gates far from them, which
## bar the ways to the keys and the chest; a lever and its gate share a number and
## a colour. Some rooms have a gate across them that a pressure plate holds open
## for a few seconds (CaveRoomMaker.MAZE_PLATE).
##
## A "cell" is a place of the grid; a tall room takes two of them.

const COLUMNS := 7
const ROWS := 5
const TALL := 4          # rooms two cells high
const LEVERS := 4
const PLATES := 3        # rooms with a plate, at most
const DANGEROUS := 16    # rooms, at most, plate rooms among them
const BALCONY := 4       # width of the balconies of a tall room

const WIDE := CaveMaze.WIDE
const HIGH := CaveMaze.HIGH
const TOP := CaveMaze.TOP
const FLOOR := CaveMaze.FLOOR
const LEFT := CaveMaze.LEFT
const RIGHT := CaveMaze.RIGHT
const UP := CaveMaze.UP
const DOWN := CaveMaze.DOWN
const STEPS := CaveMaze.STEPS


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	var design := _design(random)
	plan.maze = design
	plan.rooms = [0]
	for row in ROWS:
		plan.floors.append(TOP + row * HIGH + FLOOR)

	var links: Array = design.links
	var grid: Array = []    # strings, one for each row of the map
	for row in TOP + ROWS * HIGH:
		grid.append("#".repeat(COLUMNS * WIDE))
	for index in links.size():
		_draw_room(grid, design, index, random)
	for index: int in design.tall:
		_open_tall(grid, _cell(index))
	# The ways up go through the floor of the cell above, so they come last.
	for index in links.size():
		if links[index] & UP:
			CaveMaze._draw_way_up(grid, _cell(index), random)
	_place_switches(grid, design, random)

	for row in grid.size():
		plan.cave.append(grid[row])
		for column in grid[row].length():
			match grid[row][column]:
				"o":
					plan.coins.append(Vector2(column, row))
				"@":
					plan.spawn_column = column
	return plan


static func _cell(index: int) -> Vector2i:
	return CaveMaze.cell_of_index(index, COLUMNS)


static func _index(cell: Vector2i) -> int:
	return CaveMaze.index_of(cell, COLUMNS)


## The room of a cell: a tall one goes by its upper cell.
static func room_of(design: Dictionary, index: int) -> int:
	return index - COLUMNS if design.tall.has(index - COLUMNS) else index


## The cells of a room.
static func cells_of(design: Dictionary, room: int) -> Array[int]:
	if design.tall.has(room):
		return [room, room + COLUMNS]
	return [room]


# ------------------------------------------------------------------- the maze

# Like that of CaveMaze, and also:
# tall: {upper cell of a tall room: true}, gates: [the left cell of each passage a
# lever bars], levers: [the cell of each lever], in an order that opens them all.
static func _design(random: RandomNumberGenerator) -> Dictionary:
	while true:
		var design := {"size": Vector2i(COLUMNS, ROWS), "tall": _pick_tall(random)}
		design.links = _tree(random, design.tall)
		if _place_goals(random, design) and _place_gates(random, design):
			_place_dangers(random, design)
			return design
	return {}


static func _pick_tall(random: RandomNumberGenerator) -> Dictionary:
	var tall := {}
	var taken := {}
	while tall.size() < TALL:
		var upper := random.randi_range(0, COLUMNS * (ROWS - 1) - 1)
		if taken.has(upper) or taken.has(upper + COLUMNS):
			continue
		tall[upper] = true
		taken[upper] = true
		taken[upper + COLUMNS] = true
	return tall


# A spanning tree (Kruskal) in which the two cells of a tall room are joined
# from the start.
static func _tree(random: RandomNumberGenerator, tall: Dictionary, columns := COLUMNS,
		rows := ROWS) -> Array:
	var links: Array = []
	var group: Array = []
	for index in columns * rows:
		links.append(0)
		group.append(index)
	var join := func(a: int, b: int) -> void:
		var from: int = group[b]
		for index in group.size():
			if group[index] == from:
				group[index] = group[a]
	for upper: int in tall:
		links[upper] |= DOWN
		links[upper + columns] |= UP
		join.call(upper, upper + columns)

	var walls: Array = []    # [weight, cell, way, the cell on the other side]
	for index in columns * rows:
		var cell := CaveMaze.cell_of_index(index, columns)
		if cell.x < columns - 1:
			walls.append([random.randf() * 0.6, index, RIGHT, index + 1])
		if cell.y < rows - 1:
			walls.append([random.randf(), index, DOWN, index + columns])
	walls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for wall: Array in walls:
		if group[wall[1]] == group[wall[3]]:
			continue
		links[wall[1]] |= wall[2]
		links[wall[3]] |= LEFT if wall[2] == RIGHT else UP
		join.call(wall[1], wall[3])
	return links


# The number of ways out of a room to other rooms.
static func _exits(design: Dictionary, room: int) -> int:
	var exits := 0
	for index in cells_of(design, room):
		for way: int in STEPS:
			if design.links[index] & way:
				var other := _index(_cell(index) + STEPS[way])
				if room_of(design, other) != room:
					exits += 1
	return exits


static func _rooms(design: Dictionary) -> Array[int]:
	var rooms: Array[int] = []
	for index in COLUMNS * ROWS:
		if room_of(design, index) == index:
			rooms.append(index)
	return rooms


# A regular room with no way up or down.
static func _flat(design: Dictionary, index: int) -> bool:
	return room_of(design, index) == index and not design.tall.has(index) \
		and design.links[index] & (UP | DOWN) == 0


static func _distances(design: Dictionary, from: int) -> Array:
	return CaveMaze._distances(design.links, from, COLUMNS)


# The cells from one to another, both included.
static func path(links: Array, from: int, to: int, columns: int) -> Array[int]:
	var far := CaveMaze._distances(links, to, columns)
	var cells: Array[int] = [from]
	while cells.back() != to:
		var here: int = cells.back()
		for way: int in STEPS:
			if links[here] & way:
				var next := CaveMaze.index_of(CaveMaze.cell_of_index(here, columns) + STEPS[way],
					columns)
				if far[next] < far[here]:
					cells.append(next)
					break
	return cells


# The chest, the start and the two keys.
static func _place_goals(random: RandomNumberGenerator, design: Dictionary) -> bool:
	var chests: Array[int] = []    # a dead end entered from the left
	var ends: Array[int] = []
	var flat := 0
	for room in _rooms(design):
		if _flat(design, room):
			flat += 1
			if design.links[room] == LEFT:
				chests.append(room)
		if _exits(design, room) == 1:
			ends.append(room)
	if flat < 11 or chests.is_empty() or ends.size() < 4:
		return false

	var chest := chests[random.randi_range(0, chests.size() - 1)]
	var from_chest := _distances(design, chest)
	var start := -1
	for room in _rooms(design):
		if _flat(design, room) and room != chest \
				and (start < 0 or from_chest[room] > from_chest[start]):
			start = room
	ends.erase(chest)
	ends.erase(start)
	if ends.size() < 2:
		return false
	var from_start := _distances(design, start)
	var first := ends[0]
	for room in ends:
		if from_start[room] > from_start[first]:
			first = room
	ends.erase(first)
	var from_first := _distances(design, first)
	var second := ends[0]
	for room in ends:
		if mini(from_start[room], from_first[room]) \
				> mini(from_start[second], from_first[second]):
			second = room
	if from_start[first] < 7 or mini(from_start[second], from_first[second]) < 4:
		return false
	var keys := [first, second]
	if random.randi_range(0, 1):
		keys.reverse()
	design.start = _cell(start)
	design.chest = _cell(chest)
	design.keys = {"K": _cell(keys[0]), "J": _cell(keys[1])}
	return true


# Gates on the ways to the keys and the chest, and for each a lever that can be
# reached with the gates before it open.
static func _place_gates(random: RandomNumberGenerator, design: Dictionary) -> bool:
	var start := _index(design.start)
	var goals: Array = [_index(design.chest), _index(design.keys.K), _index(design.keys.J)]

	# The passages on the ways to the goals, by their left cell.
	var passages := {}
	for goal: int in goals:
		var cells := path(design.links, start, goal, COLUMNS)
		for i in cells.size() - 1:
			if absi(cells[i + 1] - cells[i]) == 1:
				passages[mini(cells[i], cells[i + 1])] = true
	var closed: Array = []
	var used := {}    # cells beside a gate
	for passage: int in CaveGenerator._shuffled(passages.keys(), random):
		if used.has(passage) or used.has(passage + 1):
			continue
		closed.append(passage)
		used[passage] = true
		used[passage + 1] = true
		if closed.size() == LEVERS:
			break
	if closed.size() < LEVERS:
		return false

	var taken := {}    # rooms that already hold something
	for room: int in goals + [start]:
		taken[room_of(design, room)] = true
	var gates: Array = []
	var levers: Array = []
	var before := {}
	while not closed.is_empty():
		var region := reachable(design.links, start, closed, COLUMNS)
		if gates.is_empty() and region.size() < 9:
			return false
		var border := closed.filter(
			func(passage: int) -> bool: return region.has(passage) != region.has(passage + 1))
		if border.is_empty():
			return false
		var gate: int = border[random.randi_range(0, border.size() - 1)]
		var from_gate := _distances(design, gate)
		var fresh: Array = []    # rooms far enough, opened by the last lever
		var rooms: Array = []    # any far enough
		for cell: int in region:
			var room := room_of(design, cell)
			if taken.has(room) or from_gate[cell] < 3:
				continue
			# A dead end is where one looks for a lever: three times as likely.
			for i in 3 if _exits(design, room) == 1 else 1:
				rooms.append(cell)
				if not before.has(cell):
					fresh.append(cell)
		if rooms.is_empty():
			return false
		var pool := fresh if not fresh.is_empty() else rooms
		var lever: int = pool[random.randi_range(0, pool.size() - 1)]
		taken[room_of(design, lever)] = true
		gates.append(gate)
		levers.append(lever)
		closed.erase(gate)
		before = region
	design.gates = gates
	design.levers = levers
	return true


## The cells one can get to from `from` with these passages (given by their left
## cell) barred.
static func reachable(links: Array, from: int, closed: Array, columns: int) -> Dictionary:
	var seen := {from: true}
	var next: Array[int] = [from]
	while not next.is_empty():
		var index: int = next.pop_front()
		for way: int in STEPS:
			if links[index] & way == 0:
				continue
			var other := CaveMaze.index_of(CaveMaze.cell_of_index(index, columns) + STEPS[way],
				columns)
			if (way == RIGHT and index in closed) or (way == LEFT and other in closed):
				continue
			if not seen.has(other):
				seen[other] = true
				next.append(other)
	return seen


# Plate rooms where one has to cross, then dangers in the other flat rooms.
static func _place_dangers(random: RandomNumberGenerator, design: Dictionary) -> void:
	var special: Array = [_index(design.start), _index(design.chest)]
	var through: Array = []
	var others: Array = []
	var holding: Array = special + [_index(design.keys.K), _index(design.keys.J)] + design.levers
	for room in _rooms(design):
		if not _flat(design, room) or room in special:
			continue
		if design.links[room] == LEFT | RIGHT and not room in holding:
			through.append(room)
		else:
			others.append(room)
	through = CaveGenerator._shuffled(through, random)
	var dangers := {}
	for room: int in through.slice(0, PLATES):
		dangers[room] = CaveRoomMaker.MAZE_PLATE
	others = CaveGenerator._shuffled(others + through.slice(PLATES), random)
	var kinds := CaveGenerator._shuffled(CaveRoomMaker.MAZE_KINDS, random)
	for i in mini(others.size(), DANGEROUS - dangers.size()):
		dangers[others[i]] = kinds[i % kinds.size()]
	design.dangers = dangers


# ------------------------------------------------------------------- drawing

# The one side passage of a cell decides which end of it is the far one.
static func _far(ways: int, random: RandomNumberGenerator) -> int:
	if ways & (LEFT | RIGHT) == LEFT:
		return WIDE - 3
	if ways & (LEFT | RIGHT) == RIGHT:
		return 2
	return WIDE - 3 if random.randi_range(0, 1) else 2


static func _draw_room(grid: Array, design: Dictionary, index: int,
		random: RandomNumberGenerator) -> void:
	var cell := _cell(index)
	var ways: int = design.links[index]
	if design.dangers.has(index):
		var room := CaveRoomMaker.build(design.dangers[index], random)
		for row in HIGH:
			CaveMaze._put(grid, cell, 0, row, room[5 + row])
	else:
		for row in FLOOR:
			CaveMaze._put(grid, cell, 1, row, ".".repeat(WIDE - 2))

	# The passages to the sides, two tiles high.
	for row in [FLOOR - 2, FLOOR - 1]:
		CaveMaze._put(grid, cell, 0, row, "." if ways & LEFT else "#")
		CaveMaze._put(grid, cell, WIDE - 1, row, "." if ways & RIGHT else "#")

	if cell == design.chest:
		# Both doors, with rock above them, then the chest.
		for door: Array in [["D", 7], ["E", 10]]:
			for row in FLOOR - 2:
				CaveMaze._put(grid, cell, door[1], row, "#")
			for row in [FLOOR - 2, FLOOR - 1]:
				CaveMaze._put(grid, cell, door[1], row, door[0])
		CaveMaze._put(grid, cell, WIDE - 4, FLOOR - 1, "C")
		return
	if cell == design.start:
		CaveMaze._put(grid, cell, 4, FLOOR - 1, "@")
		return
	for key: String in design.keys:
		# In a tall room, the key is up on a balcony.
		if cell == design.keys[key]:
			CaveMaze._put(grid, cell, _far(ways, random), FLOOR - 1, key)
			return
	if not design.dangers.has(index) and not index in design.levers:    # some coins
		var column := random.randi_range(3, WIDE - 7)
		for i in 3:
			CaveMaze._put(grid, cell, column + i, FLOOR - 1, "o")


# Takes the floor out from under the upper cell of a tall room, leaving a
# balcony at each side. The way up from below brings the platform between them.
static func _open_tall(grid: Array, cell: Vector2i) -> void:
	for row in range(FLOOR, HIGH):
		CaveMaze._put(grid, cell, 1, row, ".".repeat(WIDE - 2))
	CaveMaze._put(grid, cell, 1, FLOOR, "=".repeat(BALCONY))
	CaveMaze._put(grid, cell, WIDE - 1 - BALCONY, FLOOR, "=".repeat(BALCONY))


# The levers, their gates, and which tile belongs to which: a number for each
# pair, those of the levers first, then one for each plate room.
static func _place_switches(grid: Array, design: Dictionary,
		random: RandomNumberGenerator) -> void:
	var wires := {}    # tile -> number
	for i in design.gates.size():
		var at := _cell(design.levers[i])
		var ways: int = design.links[design.levers[i]]
		# Never where a ledge or a plate is: the ends of a room.
		var column := _far(ways, random)
		CaveMaze._put(grid, at, column, FLOOR - 1, "L")
		wires[Vector2i(at.x * WIDE + column, TOP + at.y * HIGH + FLOOR - 1)] = i

		var gate := _cell(design.gates[i])
		for row in [FLOOR - 2, FLOOR - 1]:
			CaveMaze._put(grid, gate, WIDE - 1, row, "G")
			wires[Vector2i(gate.x * WIDE + WIDE - 1, TOP + gate.y * HIGH + row)] = i

	var number := LEVERS
	for index: int in design.dangers:
		if design.dangers[index] != CaveRoomMaker.MAZE_PLATE:
			continue
		var cell := _cell(index)
		for row in HIGH:
			for column in range(1, WIDE - 1):
				var tile := Vector2i(cell.x * WIDE + column, TOP + cell.y * HIGH + row)
				if grid[tile.y][tile.x] in "PG":
					wires[tile] = number
		number += 1
	design.wires = wires
