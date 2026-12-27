class_name CaveRoomMaker
## Builds rooms of the Ice Caverns from rules about what the cat can jump, in the
## characters of CaveRooms. A room is drawn from a number. tools/rooms.gd tries
## numbers ahead of time, with CaveCheck and then in the game itself, and lists
## in CaveSeeds those that pass: only these are ever played.
##
## The rules: climb one tile at a time, gaps of two tiles at most, two clear
## tiles above every ledge, nothing dangerous where the cat comes back after a
## death, never two dangers on one jump, floor to wait on before a timed one.

const ENTRY := 4    # tiles of safe floor at each end of a room

## The kinds of rooms level 6 picks from, for the places that are not a key's.
const POOL := ["pits", "bats", "spiders", "plate", "chasm", "lever", "icicles", "spikes"]
const KEY_KINDS := ["yellow key", "blue key"]
## The dangerous rooms of the maze (CaveMaze): all of one width, flat, with safe
## floor at both ends. CaveMaze takes their rows 5 to 12.
const MAZE_KINDS := ["maze pits", "maze bridge", "maze bats", "maze spiders", "maze spikes",
	"maze icicles"]
const MAZE_WIDTH := 18
const MAZE_PLATE := "maze plate"    # for the rooms of level 8 only


## A room of this kind (one of POOL or KEY_KINDS), from those CaveSeeds lists as
## checked.
static func build(kind: String, random: RandomNumberGenerator) -> Array:
	var seeds: Array = CaveSeeds.SEEDS[kind]
	return draw(kind, seeds[random.randi_range(0, seeds.size() - 1)])


## The room of this kind drawn from this number, checked or not. Empty when the
## rules could not be followed.
static func draw(kind: String, seed_value: int) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	match kind:
		"pits":    # pits, sometimes a crumbling bridge, spikes, icicles
			return _draw_pits(random)
		"bats":    # a bat flying over each pit
			return _draw_bats(random)
		"spiders":    # spiders on the floor, ledges over them
			return _draw_spiders(random)
		"plate":    # run to the gate before it shuts
			return _draw_plate(random)
		"chasm":    # ledges over a long bed of spikes
			return _draw_chasm(random)
		"lever":    # climb to the lever that opens the gate
			return _draw_lever(random)
		"icicles":    # one icicle after another
			return _draw_icicles(random)
		"spikes":    # spikes that come and go
			return _draw_spikes(random)
		"yellow key":
			return _draw_climb(random)
		"blue key":
			return _draw_blue(random)
		"maze pits":
			return _draw_maze_pits(random)
		"maze bridge":
			return _draw_maze_bridge(random)
		"maze bats":
			return _draw_maze_bats(random)
		"maze spiders":
			return _draw_maze_spiders(random)
		"maze spikes":
			return _draw_maze_spikes(random)
		"maze icicles":
			return _draw_maze_icicles(random)
		"maze plate":
			return _draw_maze_plate(random)
	return []


## Can the cat get through this room, both ways, and fetch its key?
static func passes(room: Array) -> bool:
	return not room.is_empty() and _waitable(room) and CaveCheck.problem(room) == ""


# Icicles are the one danger the check does not see: each needs two tiles of bare
# floor on either side, to stop on before it and to land on after it.
static func _waitable(room: Array) -> bool:
	for row in room.size():
		var column: int = room[row].find("i")
		while column >= 0:
			var below := row + 1
			while not room[below][column] in "#=-":
				below += 1
			for near in range(column - 2, column + 3):
				if not room[below][near] in "#=" or room[below - 1][near] in "~s":
					return false
			column = room[row].find("i", column + 1)
	return true


# ------------------------------------------------------------------- drawing

# A grid of `width` columns: rock above `top` and from the floor down, a passage
# on rows 8 and 9 at both sides, walls above the passage.
static func _empty(width: int, top: int) -> Array:
	var room: Array = []
	for row in 13:
		var line := ""
		for column in width:
			var rock := row < top or row >= 10
			if row < 8 and (column == 0 or column == width - 1):
				rock = true
			line += "#" if rock else "."
		room.append(line)
	return room


static func _put(room: Array, column: int, row: int, letters: String) -> void:
	var line: String = room[row]
	room[row] = line.substr(0, column) + letters + line.substr(column + letters.length())


# A pit `width` tiles wide, with spikes at the bottom.
static func _pit(room: Array, column: int, width: int) -> void:
	_put(room, column, 10, ".".repeat(width))
	_put(room, column, 11, "^".repeat(width))


# A gate across the passage, with rock from row `top` down to it so that there is
# no way round, from the column before the gate to the end of the room.
static func _gate(room: Array, column: int, top: int) -> void:
	var width: int = room[0].length()
	for row in range(top, 8):
		_put(room, column - 1, row, "#".repeat(width - column + 1))
	_put(room, column, 8, "G")
	_put(room, column, 9, "G")


static func _draw_pits(random: RandomNumberGenerator) -> Array:
	# Three obstacles, at least one of them a plain pit.
	var kinds := ["pit"]
	var others := ["pit", "pit", "bridge", "spikes"]
	for i in 2:
		var kind: String = others[random.randi_range(0, others.size() - 1)]
		kinds.insert(random.randi_range(0, kinds.size()), kind)
		if kind != "pit":
			others.erase(kind)    # one bridge and one row of timed spikes at most

	var obstacles: Array = []    # [kind, first column, width]
	var floors: Array = []       # [first column, width] between the two ends
	var column := ENTRY
	for i in kinds.size():
		var kind: String = kinds[i]
		var width := 1            # timed spikes take one tile of floor
		if kind == "pit":
			width = random.randi_range(1, 2)
		elif kind == "bridge":
			width = 4
		# Spikes in the floor need room to wait on both sides.
		if kind == "spikes":
			column += 1
		obstacles.append([kind, column, width])
		column += width
		if kind == "spikes":
			column += 1
		if i < kinds.size() - 1:
			var floor_width := random.randi_range(2, 5)
			floors.append([column, floor_width])
			column += floor_width
	var room := _empty(column + ENTRY, 6)

	for obstacle: Array in obstacles:
		var kind: String = obstacle[0]
		var at: int = obstacle[1]
		var width: int = obstacle[2]
		if kind == "spikes":
			_put(room, at, 9, "~")
			continue
		_pit(room, at, width)
		if kind == "bridge":    # crumbling ice over half of it
			_put(room, at + (0 if random.randi_range(0, 1) else 2), 10, "--")
			_put(room, at + 1, 8, "o")
			_put(room, at + 3, 8, "o")
		else:
			_put(room, at + width / 2, 8, "o")

	# Icicles only over floor wide enough to stop on, away from the entrances.
	for part: Array in floors:
		if part[1] >= 5 and random.randf() < 0.7:
			_put(room, part[0] + part[1] / 2, 6, "i")
	return room


static func _draw_bats(random: RandomNumberGenerator) -> Array:
	var pits: Array[Vector2i] = []    # first column and width
	var column := ENTRY + random.randi_range(1, 2)
	for i in random.randi_range(2, 3):
		var width := random.randi_range(1, 2)
		pits.append(Vector2i(column, width))
		column += width + random.randi_range(5, 7)    # floor to wait on
	var last := pits[pits.size() - 1]
	var room := _empty(last.x + last.y + ENTRY + 1, 6)
	for pit in pits:
		_pit(room, pit.x, pit.y)
		# Back and forth at the height of a full jump: a low hop passes under.
		_put(room, pit.x - 2, 7, "b".repeat(6))
		_put(room, pit.x, 8, "o".repeat(pit.y))
	return room


static func _draw_spiders(random: RandomNumberGenerator) -> Array:
	var sections := random.randi_range(1, 2)
	var parts: Array = []    # [first step, ledge, ledge length, second step]
	var column := ENTRY
	for i in sections:
		var run := random.randi_range(6, 9) if sections == 1 else random.randi_range(4, 6)
		var first := column
		var ledge := first + 2 + random.randi_range(0, 1)
		var second := ledge + run + 2 + random.randi_range(0, 1)
		parts.append([first, ledge, run + 2, second])
		column = second + 2 + random.randi_range(5, 6)
	var room := _empty(parts[-1][3] + 2 + ENTRY, 6)
	for i in parts.size():
		var part: Array = parts[i]
		# A step up, a long ledge over the spider, a step down.
		_put(room, part[0], 9, "==")
		_put(room, part[1], 8, "=".repeat(part[2]))
		_put(room, part[3], 9, "==")
		_put(room, part[1] + 1, 9, "s".repeat(part[2] - 2))
		for coin in range(part[1] + 1, part[1] + part[2] - 1, 2):
			_put(room, coin, 7, "o")
		# Sometimes an icicle between two spiders.
		if i > 0 and random.randf() < 0.5:
			var from: int = parts[i - 1][3] + 2
			if part[0] - from >= 5:
				_put(room, from + (part[0] - from) / 2, 6, "i")
	return room


static func _draw_plate(random: RandomNumberGenerator) -> Array:
	var pits: Array[Vector2i] = []
	var column := random.randi_range(4, 6)
	for i in 2:
		var width := random.randi_range(1, 2)
		pits.append(Vector2i(column, width))
		column += width + random.randi_range(2, 4)
	var gate := column - random.randi_range(0, 1)
	var room := _empty(gate + 4, 6)
	_gate(room, gate, 6)
	for pit in pits:
		_pit(room, pit.x, pit.y)
		_put(room, pit.x, 8, "o".repeat(pit.y))
	_put(room, 2, 9, "P")
	_put(room, gate + 2, 9, "P")    # for the way back
	return room


# The ledges of a road from the floor at ENTRY over spikes: [first column, length,
# row] of each. The ledge `high` is on row 8, the first and the last on row 9.
static func _road(random: RandomNumberGenerator, count: int, high := -1) -> Array[Vector3i]:
	var ledges: Array[Vector3i] = []
	var column := ENTRY
	for i in count:
		var row := 9
		if i > 0 and i < count - 1:
			row = 8 if i == high else random.randi_range(8, 9)
		column += 1 if i == 0 else random.randi_range(1, 2)
		var length := random.randi_range(2, 3)
		ledges.append(Vector3i(column, length, row))
		column += length
	return ledges


# The ledges of a road, and the spikes under them.
static func _lay_road(room: Array, ledges: Array[Vector3i]) -> void:
	var last := ledges[ledges.size() - 1]
	_pit(room, ENTRY, last.x + last.y + 1 - ENTRY)
	for ledge in ledges:
		_put(room, ledge.x, ledge.z, "=".repeat(ledge.y))


static func _draw_chasm(random: RandomNumberGenerator) -> Array:
	var ledges := _road(random, random.randi_range(5, 6))
	var last := ledges[ledges.size() - 1]
	var room := _empty(last.x + last.y + 1 + ENTRY, 6)
	_lay_road(room, ledges)
	for ledge in ledges:
		_put(room, ledge.x + random.randi_range(0, ledge.y - 1), ledge.z - 1, "o")
	# Crumbling ice between two short gaps, if there is such a place.
	var icy := range(1, ledges.size() - 1).filter(func(i: int) -> bool:
		return ledges[i].x - ledges[i - 1].x - ledges[i - 1].y == 1 \
			and ledges[i + 1].x - ledges[i].x - ledges[i].y == 1)
	if not icy.is_empty():
		var ice: Vector3i = ledges[icy[random.randi_range(0, icy.size() - 1)]]
		_put(room, ice.x, ice.z, "-".repeat(ice.y))
	return room


# `count` ledges (first column and length) going up one row at a time from `base`,
# turning back at the walls, the last `top_length` long. `base` comes first in
# the result. Empty if they run into a wall.
static func _zigzag(random: RandomNumberGenerator, base: Vector2i, count: int, width: int,
		top_length: int) -> Array[Vector2i]:
	var ledges: Array[Vector2i] = [base]
	var at := base
	var direction := 1 if at.x < 5 or random.randi_range(0, 1) else -1
	for step in count:
		var length := top_length if step == count - 1 else random.randi_range(2, 3)
		var gap := random.randi_range(1, 2)
		var column := at.x + at.y + gap if direction > 0 else at.x - gap - length
		if column < 2 or column + length > width - 2:    # turn back at the walls
			direction = -direction
			column = at.x + at.y + gap if direction > 0 else at.x - gap - length
		if column < 2 or column + length > width - 2:
			return [] as Array[Vector2i]
		at = Vector2i(column, length)
		ledges.append(at)
		if random.randf() < 0.15:
			direction = -direction
	return ledges


# Lays a climb whose first ledge is on row `bottom`, with a coin on every ledge
# between the first and the last.
static func _lay_climb(random: RandomNumberGenerator, room: Array, ledges: Array[Vector2i],
		bottom: int) -> void:
	for step in ledges.size():
		var ledge := ledges[step]
		_put(room, ledge.x, bottom - step, "=".repeat(ledge.y))
		if step > 0 and step < ledges.size() - 1:
			_put(room, ledge.x + random.randi_range(0, ledge.y - 1), bottom - step - 1, "o")


# Turns one ledge of a climb, neither the first nor the last, to crumbling ice.
# False if none can take it.
static func _ice(random: RandomNumberGenerator, room: Array, ledges: Array[Vector2i],
		bottom: int) -> bool:
	var icy := range(1, ledges.size() - 1).filter(
		func(step: int) -> bool: return _takes_ice(ledges, step))
	if icy.is_empty():
		return false
	var step: int = icy[random.randi_range(0, icy.size() - 1)]
	_put(room, ledges[step].x, bottom - step, "-".repeat(ledges[step].y))
	return true


# The cat jumps off crumbling ice from where it lands, without a run up. That
# works where the climb turns back, or between two gaps of one tile. Elsewhere
# the check mostly refuses the room, which is slow, so ice is not put there.
static func _takes_ice(ledges: Array[Vector2i], step: int) -> bool:
	var below := ledges[step - 1]
	var here := ledges[step]
	var above := ledges[step + 1]
	if (here.x > below.x) != (above.x > here.x):
		return true
	return _gap(below, here) == 1 and _gap(here, above) == 1


static func _gap(a: Vector2i, b: Vector2i) -> int:
	return b.x - a.x - a.y if b.x > a.x else a.x - b.x - b.y


static func _draw_climb(random: RandomNumberGenerator) -> Array:
	var width := random.randi_range(20, 24)
	var room := _empty(width, 1)
	# The first ledge is on row 9, the one with the key on row 3.
	var first := Vector2i(random.randi_range(3, 7), random.randi_range(2, 3))
	var ledges := _zigzag(random, first, 6, width, random.randi_range(3, 4))
	if ledges.is_empty():
		return []
	_lay_climb(random, room, ledges, 9)
	_put(room, ledges[0].x, 8, "o")
	_put(room, ledges[6].x + ledges[6].y / 2, 2, "K")
	if not _ice(random, room, ledges, 9):
		return []

	# Spikes on the floor, where no ledge is in the way.
	var spikes := random.randi_range(8, width - 6)
	if room[9].substr(spikes - 2, 5) == ".....":
		_put(room, spikes, 9, "~")
	return room


static func _draw_blue(random: RandomNumberGenerator) -> Array:
	# A road over the spikes, and from one of its ledges a climb to the key.
	var count := random.randi_range(5, 6)
	var high := random.randi_range(1, count - 2)
	var road := _road(random, count, high)
	var last := road[road.size() - 1]
	var width := last.x + last.y + 1 + ENTRY
	var room := _empty(width, 1)
	_lay_road(room, road)
	var climb := _zigzag(random, Vector2i(road[high].x, road[high].y), 3, width, 3)
	if climb.is_empty():
		return []    # rows 8 to 5
	for ledge in road:
		if ledge.x != road[high].x:
			_put(room, ledge.x, ledge.z - 1, "o")
	_lay_climb(random, room, climb, 8)
	var top := climb[3]
	_put(room, top.x + 1, 4, "J")
	# A bat over the key: it takes a careless jump up there.
	_put(room, clampi(top.x - 3, 2, width - 11), 2, "b".repeat(9))
	return room


static func _draw_lever(random: RandomNumberGenerator) -> Array:
	var width := random.randi_range(19, 22)
	var gate := width - 4
	var room := _empty(width, 1)
	_gate(room, gate, 1)
	var first := Vector2i(random.randi_range(3, 6), random.randi_range(2, 3))
	var ledges := _zigzag(random, first, 3, gate - 1, 3)    # rows 9 to 6
	if ledges.is_empty():
		return []
	_lay_climb(random, room, ledges, 9)
	_put(room, ledges[0].x, 8, "o")
	_put(room, ledges[3].x + 1, 5, "L")
	return room


static func _draw_icicles(random: RandomNumberGenerator) -> Array:
	var columns: Array[int] = []
	var column := ENTRY + random.randi_range(2, 3)
	for i in random.randi_range(3, 4):
		columns.append(column)
		column += random.randi_range(6, 8)
	var room := _empty(columns[-1] + 2 + ENTRY + 1, 6)
	for i in columns.size():
		_put(room, columns[i], 6, "i")
		if i > 0:
			# Halfway to the last one: a coin, and sometimes a pit to hop.
			var middle := (columns[i - 1] + columns[i]) / 2
			if random.randf() < 0.5:
				_pit(room, middle, 1)
			_put(room, middle, 8, "o")
	return room


static func _draw_spikes(random: RandomNumberGenerator) -> Array:
	var spikes: Array[Vector2i] = []    # first column and width
	var column := ENTRY + 1
	for i in random.randi_range(3, 4):
		var width := random.randi_range(1, 2)
		spikes.append(Vector2i(column, width))
		column += width + random.randi_range(3, 4)
	var last := spikes[spikes.size() - 1]
	var room := _empty(last.x + last.y + ENTRY + 1, 6)
	for spike in spikes:
		_put(room, spike.x, 9, "~".repeat(spike.y))
		_put(room, spike.x, 7, "o".repeat(spike.y))
	return room


# ----------------------------------------------------------------- maze rooms

# Columns 4 to 13 hold the danger. The rest stays safe to come back to.
static func _maze_room() -> Array:
	return _empty(MAZE_WIDTH, 5)


static func _draw_maze_pits(random: RandomNumberGenerator) -> Array:
	var room := _maze_room()
	var column := random.randi_range(4, 6)
	for i in random.randi_range(1, 2):
		var width := random.randi_range(1, 2)
		_pit(room, column, width)
		_put(room, column, 8, "o".repeat(width))
		column += width + random.randi_range(3, 4)
	return room


static func _draw_maze_bridge(random: RandomNumberGenerator) -> Array:
	var room := _maze_room()
	var at := random.randi_range(5, 9)
	_pit(room, at, 4)
	_put(room, at + (0 if random.randi_range(0, 1) else 2), 10, "--")
	_put(room, at + 1, 8, "o")
	_put(room, at + 3, 8, "o")
	return room


static func _draw_maze_bats(random: RandomNumberGenerator) -> Array:
	var room := _maze_room()
	var pits: Array[Vector2i] = []
	if random.randi_range(0, 1):
		pits.append(Vector2i(random.randi_range(6, 10), random.randi_range(1, 2)))
	else:
		pits.append(Vector2i(5, 1))
		pits.append(Vector2i(random.randi_range(11, 12), 1))
	for pit in pits:
		_pit(room, pit.x, pit.y)
		_put(room, pit.x - 2, 7, "b".repeat(6))
		_put(room, pit.x, 8, "o".repeat(pit.y))
	return room


static func _draw_maze_spiders(random: RandomNumberGenerator) -> Array:
	var room := _maze_room()
	var first := random.randi_range(3, 4)
	var ledge := first + 2 + random.randi_range(0, 1)
	var length := random.randi_range(5, 7)
	_put(room, first, 9, "==")
	_put(room, ledge, 8, "=".repeat(length))
	_put(room, mini(ledge + length + random.randi_range(0, 1), 12), 9, "==")
	_put(room, ledge + 1, 9, "s".repeat(length - 2))
	for coin in range(ledge + 1, ledge + length - 1, 2):
		_put(room, coin, 7, "o")
	return room


# A gate across the room, and a plate on each side of it.
static func _draw_maze_plate(random: RandomNumberGenerator) -> Array:
	var room := _maze_room()
	var gate := random.randi_range(10, 12)
	_gate(room, gate, 5)
	# The low roof starts at the gate, not before it: a pit may end just there,
	# and the cat jumping over it would hit the corner of the roof.
	for row in range(5, 8):
		_put(room, gate - 1, row, ".")
	var column := random.randi_range(4, 5)
	for i in 2:
		var width := random.randi_range(1, 2)
		if column + width > gate - 1:
			break
		_pit(room, column, width)
		_put(room, column, 8, "o".repeat(width))
		column += width + random.randi_range(2, 3)
	_put(room, 2, 9, "P")
	_put(room, gate + 2, 9, "P")    # for the way back
	return room


static func _draw_maze_spikes(random: RandomNumberGenerator) -> Array:
	var room := _maze_room()
	var column := random.randi_range(4, 5)
	for i in 3:
		var width := random.randi_range(1, 2)
		if column + width > 14:
			break
		_put(room, column, 9, "~".repeat(width))
		_put(room, column, 7, "o".repeat(width))
		column += width + random.randi_range(3, 4)
	return room


static func _draw_maze_icicles(random: RandomNumberGenerator) -> Array:
	var room := _maze_room()
	var columns: Array[int] = [random.randi_range(6, 11)]
	if random.randi_range(0, 1):
		columns = [random.randi_range(5, 6), random.randi_range(11, 12)]
	for column in columns:
		_put(room, column, 5, "i")
		_put(room, column, 8, "o")
	return room
