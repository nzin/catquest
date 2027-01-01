class_name MineMaze
## The mine of level 9: a maze like that of level 8 (CaveBigMaze), 5 rooms by 4,
## in the cliff west of the start. The top right room is the way in: the tube from
## the trees ends there. The bottom right one is the vault, the end of the maze:
## the blue key and the cart, behind a gate that opens once both lamps are lit,
## each by a lever at a far end of the maze. On the way, tall rooms, numbered
## levers that open gates far from them, pressure plates and dangers. A golden
## fish hides in a dead end.
##
## Its top stands over the grass: the floor of the way in is as high as the trees
## (see JungleGenerator.MOUTH_H), and the rest goes down into the soil.

const COLUMNS := 5
const ROWS := 4
const TALL := 2          # rooms two cells high
const LEVERS := 3        # numbered, each for a gate somewhere else
const PLATES := 2        # rooms with a plate, at most
const DANGEROUS := 9     # rooms, at most, plate rooms among them
# On medium only, in the rooms with no danger of their own: these on the floor,
# in turn, and the bats.
const FLOOR_GUARDS := ["mole", "rat", "mole", "rat"]
const BAT_GUARDS := 3
# The columns of a room a guard keeps to: clear of its two sides, where the
# cat comes back after a death and where the levers are.
const GUARD_FROM := 4
const GUARD_TO := 14
# No ice down a mine.
const KINDS := ["maze pits", "maze bridge", "maze bats", "maze spiders", "maze spikes"]
const ENTRANCE := Vector2i(COLUMNS - 1, 0)
const VAULT := Vector2i(COLUMNS - 1, ROWS - 1)
const KEY := 8           # column of the vault room
const CART := 13         # past the key; its rails go out on the right
const LAMP_WIRES := [10, 11]    # the levers that light the lamps
const VAULT_WIRE := 12

const WIDE := CaveMaze.WIDE
const HIGH := CaveMaze.HIGH
const TOP := CaveMaze.TOP
const FLOOR := CaveMaze.FLOOR
const TILES_WIDE := COLUMNS * WIDE
const TILES_HIGH := TOP + ROWS * HIGH


## The floor row of the rooms of this row of the maze.
static func floor_of(row: int) -> int:
	return TOP + row * HIGH + FLOOR


## {cave: the grid, maze: the design, as CaveBigMaze._design, with `lamps` and
## `fish_room`, coins: how many, lamps, key, fish: in tiles, cart: its column and
## floor row, guards: see _guards}
static func generate(random: RandomNumberGenerator) -> Dictionary:
	var design := _design(random)
	var grid: Array = []    # strings, one for each row
	for row in TILES_HIGH:
		grid.append("#".repeat(TILES_WIDE))
	for index in design.links.size():
		_draw_room(grid, design, index, random)
	for index: int in design.tall:
		CaveBigMaze._open_tall(grid, _cell(index))
	# The ways up go through the floor of the cell above, so they come last.
	for index in design.links.size():
		if design.links[index] & CaveMaze.UP:
			CaveMaze._draw_way_up(grid, _cell(index), random)
	_place_switches(grid, design, random)

	# Solid all down the face of the cliff, then the way out for the cart.
	for row in grid.size():
		grid[row] = grid[row].substr(0, TILES_WIDE - 1) + "#"
	var bottom := floor_of(VAULT.y)
	for row in FLOOR:
		CaveMaze._put(grid, VAULT, WIDE - 1, row, ".")

	var coins := 0
	var cave := PackedStringArray()
	for row: String in grid:
		cave.append(row)
		coins += row.count("o")

	var hoard := _cell(design.fish_room)
	var far := CaveBigMaze._far(design.links[design.fish_room], random)
	var lamp_row := bottom - 4
	return {"cave": cave, "maze": design, "coins": coins,
		"floors": range(ROWS).map(floor_of),
		"lamps": [Vector2(VAULT.x * WIDE - 2, lamp_row), Vector2(VAULT.x * WIDE + 1.5, lamp_row)],
		"key": Vector2(VAULT.x * WIDE + KEY + 0.5, bottom - 0.55),
		"cart": Vector2(VAULT.x * WIDE + CART + 0.5, bottom),
		"guards": _guards(cave, design),
		"fish": Vector2(hoard.x * WIDE + far + 0.5, floor_of(hoard.y) - 2.7)}


static func _cell(index: int) -> Vector2i:
	return CaveMaze.cell_of_index(index, COLUMNS)


static func _index(cell: Vector2i) -> int:
	return CaveMaze.index_of(cell, COLUMNS)


# ------------------------------------------------------------------ the guards

# The guards of the medium difficulty, as {kind: "mole", "rat" or "bat",
# from, to: columns it goes between, floor: row, start: 0 to 1, way: 1 or -1}.
# Those on the floor go to the rooms of the levers first. They have dice of their own, so that the mine of a
# map number does not change with them.
static func _guards(cave: PackedStringArray, design: Dictionary) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = hash("".join(cave))
	var held: Array = design.levers + design.lamps
	var first: Array = []    # rooms with a lever
	var others: Array = []
	for room in _rooms(design):
		if design.dangers.has(room) or _cell(room) in [ENTRANCE, VAULT]:
			continue
		if room in held or (design.tall.has(room) and room + COLUMNS in held):
			first.append(room)
		else:
			others.append(room)
	var rooms: Array = CaveGenerator._shuffled(first, random) \
		+ CaveGenerator._shuffled(others, random)

	var guards: Array = []
	var bare: Array = []    # rooms still with no guard
	for room: int in rooms:
		var cell := _cell(room) + (Vector2i.DOWN if design.tall.has(room) else Vector2i.ZERO)
		var run := _longest_floor(cave, cell)
		if guards.size() < FLOOR_GUARDS.size() and run.y - run.x >= 3:
			guards.append(_guard(FLOOR_GUARDS[guards.size()], run.x, run.y, cell, random))
		else:
			bare.append(cell)
	for cell: Vector2i in CaveGenerator._shuffled(bare, random).slice(0, BAT_GUARDS):
		guards.append(_guard("bat", cell.x * WIDE + GUARD_FROM, cell.x * WIDE + GUARD_TO,
			cell, random))
	return guards


static func _guard(kind: String, from: int, to: int, cell: Vector2i,
		random: RandomNumberGenerator) -> Dictionary:
	return {"kind": kind, "from": from, "to": to, "floor": floor_of(cell.y),
		"start": random.randf(), "way": 1.0 if random.randi_range(0, 1) else -1.0}


# The longest stretch of rock floor of a room for a beast to walk: not a hatch,
# which a cat jumps up through, and away from any lever. As columns, from and to.
static func _longest_floor(cave: PackedStringArray, cell: Vector2i) -> Vector2i:
	var row := floor_of(cell.y)
	var best := Vector2i.ZERO
	var start := -1
	for column in range(cell.x * WIDE + GUARD_FROM, cell.x * WIDE + GUARD_TO + 1):
		var walks: bool = column < cell.x * WIDE + GUARD_TO and cave[row][column] == "#" \
			and cave[row - 1][column] in [".", "o"] \
			and not "L" in cave[row - 1].substr(column - 1, 3)
		if walks and start < 0:
			start = column
		elif not walks and start >= 0:
			if column - start > best.y - best.x:
				best = Vector2i(start, column)
			start = -1
	return best


# ------------------------------------------------------------------- the maze

static func _design(random: RandomNumberGenerator) -> Dictionary:
	while true:
		# No chest and no keys for the map: the castle has the chest.
		var design := {"size": Vector2i(COLUMNS, ROWS), "tall": _pick_tall(random),
			"start": ENTRANCE, "chest": Vector2i(-9, -9), "keys": {}}
		design.links = CaveBigMaze._tree(random, design.tall, COLUMNS, ROWS)
		if _place_goals(design) and _place_gates(random, design):
			_place_dangers(random, design)
			return design
	return {}


static func _pick_tall(random: RandomNumberGenerator) -> Dictionary:
	var tall := {}
	var taken := {_index(ENTRANCE): true, _index(VAULT): true}
	while tall.size() < TALL:
		var upper := random.randi_range(0, COLUMNS * (ROWS - 1) - 1)
		if taken.has(upper) or taken.has(upper + COLUMNS):
			continue
		tall[upper] = true
		taken[upper] = true
		taken[upper + COLUMNS] = true
	return tall


# The number of ways out of a room to other rooms.
static func _exits(design: Dictionary, room: int) -> int:
	var exits := 0
	for index in CaveBigMaze.cells_of(design, room) if not design.tall.has(room) \
			else [room, room + COLUMNS]:
		for way: int in CaveMaze.STEPS:
			if design.links[index] & way:
				var other := _index(_cell(index) + CaveMaze.STEPS[way])
				if _room_of(design, other) != room:
					exits += 1
	return exits


static func _room_of(design: Dictionary, index: int) -> int:
	return index - COLUMNS if design.tall.has(index - COLUMNS) else index


static func _rooms(design: Dictionary) -> Array[int]:
	var rooms: Array[int] = []
	for index in COLUMNS * ROWS:
		if _room_of(design, index) == index:
			rooms.append(index)
	return rooms


# The lamp levers at dead ends far from the way in and from each other, the vault
# a dead end entered from the left, and somewhere for the fish.
static func _place_goals(design: Dictionary) -> bool:
	var vault := _index(VAULT)
	var start := _index(ENTRANCE)
	if design.links[vault] != CaveMaze.LEFT:
		return false
	var ends: Array[int] = []
	for room in _rooms(design):
		if room != vault and room != start and _exits(design, room) == 1:
			ends.append(room)
	if ends.size() < 2:
		return false
	var from_start := CaveMaze._distances(design.links, start, COLUMNS)
	var first := ends[0]
	for room in ends:
		if from_start[room] > from_start[first]:
			first = room
	ends.erase(first)
	var from_first := CaveMaze._distances(design.links, first, COLUMNS)
	var second := ends[0]
	for room in ends:
		if mini(from_start[room], from_first[room]) \
				> mini(from_start[second], from_first[second]):
			second = room
	if from_start[first] < 4 or mini(from_start[second], from_first[second]) < 3:
		return false
	ends.erase(second)
	design.lamps = [first, second]

	# The fish: at another dead end if there is one, else as far as can be.
	var spare: Array[int] = ends
	if spare.is_empty():
		spare = _rooms(design).filter(func(room: int) -> bool:
			return not room in [vault, start, first, second])
	var fish := spare[0]
	for room in spare:
		if from_start[room] > from_start[fish]:
			fish = room
	design.fish_room = fish
	return true


# As in level 8: gates on the ways to the lamps and the vault, and for each a
# lever that can be reached with the gates before it open.
static func _place_gates(random: RandomNumberGenerator, design: Dictionary) -> bool:
	var start := _index(ENTRANCE)
	var vault := _index(VAULT)
	var vault_gate := vault - 1    # its own gate is on its left
	var goals: Array = [vault] + design.lamps
	var passages := {}    # on the ways to the goals, by their left cell
	for goal: int in goals:
		var cells := CaveBigMaze.path(design.links, start, goal, COLUMNS)
		for i in cells.size() - 1:
			if absi(cells[i + 1] - cells[i]) == 1:
				passages[mini(cells[i], cells[i + 1])] = true
	var closed: Array = []
	var used := {vault_gate: true, vault: true}    # cells beside a gate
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
	for room: int in goals + [start, design.fish_room]:
		taken[_room_of(design, room)] = true
	var gates: Array = []
	var levers: Array = []
	var before := {}
	while not closed.is_empty():
		var region := CaveBigMaze.reachable(design.links, start, closed + [vault_gate], COLUMNS)
		if gates.is_empty() and region.size() < 4:
			return false
		var border := closed.filter(
			func(passage: int) -> bool: return region.has(passage) != region.has(passage + 1))
		if border.is_empty():
			return false
		var gate: int = border[random.randi_range(0, border.size() - 1)]
		var from_gate := CaveMaze._distances(design.links, gate, COLUMNS)
		var fresh: Array = []    # rooms far enough, opened by the last lever
		var rooms: Array = []    # any far enough
		for cell: int in region:
			var room := _room_of(design, cell)
			if taken.has(room) or from_gate[cell] < 2:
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
		taken[_room_of(design, lever)] = true
		gates.append(gate)
		levers.append(lever)
		closed.erase(gate)
		before = region
	design.gates = gates
	design.levers = levers
	return true


# Plate rooms where one has to cross, then dangers in the other flat rooms.
static func _place_dangers(random: RandomNumberGenerator, design: Dictionary) -> void:
	var special: Array = [_index(ENTRANCE), _index(VAULT)]
	var holding: Array = design.lamps + design.levers + [design.fish_room]
	var through: Array = []
	var others: Array = []
	for room in _rooms(design):
		if design.tall.has(room) or design.links[room] & (CaveMaze.UP | CaveMaze.DOWN) \
				or room in special:
			continue
		if design.links[room] == CaveMaze.LEFT | CaveMaze.RIGHT and not room in holding:
			through.append(room)
		else:
			others.append(room)
	through = CaveGenerator._shuffled(through, random)
	var dangers := {}
	for room: int in through.slice(0, PLATES):
		dangers[room] = CaveRoomMaker.MAZE_PLATE
	others = CaveGenerator._shuffled(others + through.slice(PLATES), random)
	var kinds := CaveGenerator._shuffled(KINDS, random)
	for i in mini(others.size(), DANGEROUS - dangers.size()):
		dangers[others[i]] = kinds[i % kinds.size()]
	design.dangers = dangers


# ------------------------------------------------------------------- drawing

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
		CaveMaze._put(grid, cell, 0, row, "." if ways & CaveMaze.LEFT else "#")
		CaveMaze._put(grid, cell, WIDE - 1, row, "." if ways & CaveMaze.RIGHT else "#")

	var holds: bool = index in design.levers or index in design.lamps \
		or index == design.fish_room or cell == ENTRANCE or cell == VAULT
	if not design.dangers.has(index) and not holds:    # some coins
		var column := random.randi_range(3, WIDE - 7)
		for i in 3:
			CaveMaze._put(grid, cell, column + i, FLOOR - 1, "o")


# The levers and their gates, those of the vault and the lamps, and which tile
# belongs to which: the numbered ones first, then one for each plate room.
static func _place_switches(grid: Array, design: Dictionary,
		random: RandomNumberGenerator) -> void:
	var wires := {}    # tile -> number
	var lever := func(index: int, wire: int) -> void:
		var at := _cell(index)
		# Never where a ledge or a plate is: the ends of a room.
		var column := CaveBigMaze._far(design.links[index], random)
		CaveMaze._put(grid, at, column, FLOOR - 1, "L")
		wires[Vector2i(at.x * WIDE + column, floor_of(at.y) - 1)] = wire
	var gate := func(cell: Vector2i, wire: int) -> void:
		for row in [FLOOR - 2, FLOOR - 1]:
			CaveMaze._put(grid, cell, WIDE - 1, row, "G")
			wires[Vector2i(cell.x * WIDE + WIDE - 1, TOP + cell.y * HIGH + row)] = wire

	for i in design.gates.size():
		lever.call(design.levers[i], i)
		gate.call(_cell(design.gates[i]), i)
	for i in 2:
		lever.call(design.lamps[i], LAMP_WIRES[i])
	gate.call(VAULT + Vector2i.LEFT, VAULT_WIRE)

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
