class_name EscapeGenerator
## Level 10, the Last Cart: a mine to get out of by cart, once its line is mended.
##
## It begins where level 9 ended, in the hollow tree, where a lift (TreeLift)
## goes down to the mine and up to the tree tops (Canopy), from which hollow logs
## and chutes (TreeSlide) lead down to the river.
##
## Under the ground, from the top: a great hall where the line of the cart runs on
## a scaffold; a row of small rooms; a great cavern with a second river; another
## row of rooms. Only pipes (PipeNet) join the small rooms to each other.
##
## The ground and what is under it is one grid of the characters of CaveRooms
## (see Cave), in tiles, row 0 at the top: the surface on top, the station of the
## cart under it, and the deep mine at the bottom. The canopy is above the grid,
## at rows below 0. The map is fixed; the map number changes the order of the
## pieces of the two rides.

const WIDE := 96
const HIGH := 72

const STATION := 24        # the deck of the scaffold: feet stand on its top
const HALL_TOP := 16       # first open row of the great hall
const HALL_FLOOR := 34     # its floor
const HALL_EAST := 84      # its east wall; past it the line goes on in a passage
const UPPER := 43          # the floor row of the small rooms over the river
const LOWER := 68          # and of those under it
const ROOM_HIGH := 6       # open rows of a small room
const CAVERN := [47, 58]   # first open row of the river cavern, and its bed
const GROUND := 12         # of the surface, where it is low
const EARTH := 15          # above this row the rock is soil and grass

const CANOPY := -10        # the floor row of the tree tops
const START := 6           # column where the cat wakes up, in the hollow tree
const HOUSE_FRONT := 14.5  # its front door, facing east: the tree of level 9, turned round
const HOUSE_CHEST := 5.0   # where level 9 ended
const LIFT := 8            # first column of the shaft of the lift, three wide
const CART := 26           # where the cart waits
const BROKEN := [44, 66]   # first column of each hole in the line, two tiles wide
const GATE := 90           # the gate of the tunnel

## The levers and their gates share these numbers. The lever of the lift has no
## gate.
const TUNNEL_WIRE := 0
const KEY_WIRE := 1        # the gate before the key
const LIFT_WIRE := 2

## The small rooms: [first column, columns, floor row]. H is the hub, under the
## hall, with a shaft up to it; F has the key, and the pipe to the river.
const ROOMS := {
	"F": [4, 14, UPPER], "H": [22, 20, UPPER], "A": [46, 14, UPPER], "C": [66, 16, UPPER],
	"B": [22, 16, LOWER], "D": [46, 14, LOWER], "E": [66, 16, LOWER],
}
const SHAFT := 28          # first column of the three from the hub up to the hall

## Where each room spits the cat out, from its ceiling: a column.
const SPOUTS := {"F": 14, "H": 36, "A": 51, "C": 76, "B": 27, "D": 48, "E": 70}

## The pipes: from a mouth in the floor of a room [room, column], to the spout of
## another, through [column, row] of the grid. They cross the hall and the cavern.
const PIPES := [
	["H", 24, "A", [[24.5, 45], [44, 45], [44, 20], [51.5, 20]]],
	["H", 33, "B", [[33.5, 51], [27.5, 51]]],
	["H", 39, "C", [[39.5, 45], [44.8, 45], [44.8, 28], [76.5, 28]]],
	["A", 47, "H", [[47.5, 45], [43, 45], [43, 31], [36.5, 31]]],
	["A", 57, "D", [[57.5, 53], [48.5, 53]]],
	["C", 67, "E", [[67.5, 51], [70.5, 51]]],
	["C", 79, "F", [[79.5, 49], [20, 49], [20, 31], [14.5, 31]]],
	["B", 23, "H", [[23.5, 70], [19, 70], [19, 28], [36.5, 28]]],
	["B", 36, "E", [[36.5, 70], [42, 70], [42, 49], [70.5, 49]]],
	["D", 57, "H", [[57.5, 70], [42.8, 70], [42.8, 31], [36.5, 31]]],
	["E", 67, "H", [[67.5, 70], [62.5, 70], [62.5, 20], [36.5, 20]]],
	["E", 79, "A", [[79.5, 70], [84, 70], [84, 30], [51.5, 30]]],
	["F", 16, "H", [[16.5, 45], [20.6, 45], [20.6, 30], [36.5, 30]]],
]

const RIVER := 37          # column where the river starts, at the dock
const DOCK := 9            # row of the dock
const WATER_BELOW := 30.0  # pixels of the water under its banks
const LANDING := 81        # first column of the bank where the log stops

## A second river, in the cavern. A pipe goes down to it from room F, past the
## key: [column of its mouth, through [column, row]]. It ends over the raft.
const RIVER_PIPE := [5, [[5.5, 45], [8.7, 45], [8.7, 47.62]]]
const BLACK_WATER := 52    # row of the water where the raft starts
## Its pieces change places with the map number, on each side of the waterfall:
## rock to duck under (=), boulders to hop (_) and bats to duck under (~).
const BLACK_HIGH := ["---====---", "---__-----", "---~~~~---"]
const BLACK_LOW := ["--===---__----", "--__----====--"]
const BLACK_FALL := "----V-------"
## The shore it ends at: [first column, floor row] of solid ground up to the east
## wall of the cavern. On it, the mouth of the pipe back up to the deck of the
## hall: its column, then through [column, row].
const SHORE := [86, 54]
const HOME_MOUTH := 90
const HOME_PIPE := [[90.5, 57], [92.6, 57], [92.6, 18], [19.5, 18], [19.5, 21.6]]

## The pieces of the river: those of a list change places with the map number,
## rapids stay between them.
## Boulders only: nothing to duck under on the river.
const RIVER_PIECES := ["----__----", "-----__---", "------__--"]
const RAPIDS := "\\\\"
const RIVER_END := "--__----"

## The cart's line, from where it waits: level all the way. To the gate and past
## it, then the tunnel, the mouth in the cliff, the bridge and the far cliff.
const STATION_CELLS := 66
const TUNNEL_PIECES := ["----__----", "----====----", "-----___----"]
const BRIDGE_PIECES := ["----__------", "------___-----", "----==------",
	"---__----__----"]
const FAR_CLIFF := 9       # cells of rail on the far cliff, up to the buffer

## The canopy, from the lift eastwards: [column, tiles over its floor, width].
const TREES := {
	"boards": [[11, 0, 3], [16, 0, 3], [29, 0, 3], [41.5, 0, 4], [45.5, 4, 10], [48.5, 6, 7],
		[57, 4, 7], [71, 4, 13], [22.5, 2, 1.5]],
	"crumbles": [[21, 0, 2], [25, 0, 2]],
	"ferry": [32.2, 38.8, 2.5, 0],         # its two places, its width
	"spring": [44.3, 0],
	"spider": [49.5, 4, 5],
	"thorns": [59.5, 4, 2],
	"cannon": [63.0, 4],
	"coins": [[12, 0.5], [13.5, 1.5], [15, 2.0], [17, 0.5], [20, 1.6], [24, 1.6], [28, 1.6],
		[31, 0.5], [34, 0.7], [36, 0.7], [38, 0.7], [44.3, 2.5], [44.3, 3.8], [47, 4.5],
		[51, 6.5], [53, 6.5], [60.5, 6.0], [66, 6.0], [68, 6.0], [75, 4.5], [79, 4.5]],
}
## The way down, from the far end of the canopy to the dock: hollow logs and
## chutes, through [column, row] of the grid (rows over it are below 0). Coins are
## [part, how far along it, how high over the chute in pixels].
const SLIDE := {
	"parts": [
		["pipe", [[82.0, -14], [83.6, -13.8], [84.6, -12.6], [83.8, -11.3], [82.0, -11]]],
		["chute", [[82.0, -11], [76.0, -9.8], [70.0, -7]]],
		["pipe", [[70.0, -7], [68.0, -6], [66.0, -4.8], [63.5, -4.6]]],
		["chute", [[63.5, -4.6], [57.0, -3.2], [52.0, -0.6], [48.5, -0.2], [45.0, 2.0]]],
		["pipe", [[45.0, 2.0], [43.5, 3.0], [42.0, 3.3], [40.8, 3.8]]],
		["chute", [[40.8, 3.8], [38.6, 6.0], [37.4, 7.4]]],
		["pipe", [[37.4, 7.4], [36.6, 7.9], [35.8, 8.0]]],
	],
	"coins": [[1, 0.2, 0], [1, 0.35, 0], [1, 0.55, 90], [1, 0.75, 0],
		[3, 0.12, 0], [3, 0.25, 90], [3, 0.4, 0], [3, 0.55, 0], [3, 0.7, 90], [3, 0.85, 0],
		[5, 0.35, 0], [5, 0.65, 0]],
}


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level

	var grid: Array = []    # rows of one-character strings
	for row in HIGH:
		var cells: Array = []
		cells.resize(WIDE)
		cells.fill("#")
		grid.append(cells)

	var data := {}
	_surface(grid, data)
	_station(grid, data)
	_hall(grid, data)
	_rooms(grid, data)
	_river(grid, data, random)
	_line(data, random)
	_black_river(data, random)

	for cells: Array in grid:
		plan.cave.append("".join(cells))
	plan.maze = {
		"wires": data.wires, "gates": [TUNNEL_WIRE, KEY_WIRE], "size": Vector2i(1, 1),
	}
	plan.rooms = [0]
	plan.escape = data

	# Only their number counts, for the score: those of the grid and of the rides.
	var coins := CartTrack.new(data.river).coins().size() + CartTrack.new(data.line).coins().size()
	coins += CartTrack.new(data.black).coins().size()
	for row in plan.cave:
		coins += row.count("o")
	coins += TREES.coins.size() + SLIDE.coins.size()
	for i in coins:
		plan.coins.append(Vector2.ZERO)
	return plan


# ---------------------------------------------------------------------- drawing

static func _fill(grid: Array, column: int, row: int, wide: int, high: int,
		letter: String) -> void:
	for y in range(row, row + high):
		for x in range(column, column + wide):
			grid[y][x] = letter


static func _open(grid: Array, column: int, row: int, wide: int, high: int) -> void:
	_fill(grid, column, row, wide, high, ".")


static func _put(grid: Array, column: int, row: int, text: String) -> void:
	for i in text.length():
		grid[row][column + i] = text[i]


# The sky, the hills up to the river head, the water and the winch house.
static func _surface(grid: Array, data: Dictionary) -> void:
	# The floor row of every column, from the left edge.
	for column in range(2, WIDE - 2):
		var floor_row := GROUND
		if column in [31]:
			floor_row = 11
		elif column == 32:
			floor_row = 10
		elif column >= 33 and column < RIVER:
			floor_row = DOCK
		_open(grid, column, 0, 1, floor_row)

	# Two waters on the way, the second with one stone that gives way.
	_open(grid, 15, GROUND, 2, 2)
	_open(grid, 28, GROUND, 3, 2)
	_put(grid, 29, GROUND, "-")
	data.pools = [[15, 17, GROUND], [28, 31, GROUND]]

	# A spider, and the floor over it.
	_put(grid, 20, GROUND - 1, "ssssss")
	_put(grid, 18, GROUND - 2, "========")

	# A way up to a few coins.
	_put(grid, 29, 7, "===")
	_put(grid, 25, 5, "===")

	for coin: Array in [[14, 11], [15, 10], [16, 10], [17, 11], [19, 9], [21, 9],
			[23, 9], [25, 11], [28, 10], [29, 10], [30, 10], [30, 6], [27, 4], [26, 4], [34, 8],
			[86, 10], [88, 10]]:
		_put(grid, coin[0], coin[1], "o")


# The passage of the gate, the shaft of the lift and the hatch down.
static func _station(grid: Array, data: Dictionary) -> void:
	_open(grid, HALL_EAST, STATION - 4, GATE + 4 - HALL_EAST, 4)
	_open(grid, LIFT, GROUND, 3, HALL_TOP - GROUND)
	# The hatch: a fall from the winch house into the passage, and no way back.
	_open(grid, 86, GROUND, 3, STATION - 4 - GROUND)
	_put(grid, 86, GROUND, "===")

	data.wires = {}
	_gate(grid, data, GATE, STATION - 4, 4, TUNNEL_WIRE)
	_lever(grid, data, 84, GROUND - 1, TUNNEL_WIRE)


# The great hall: the deck of the scaffold at STATION, ways up to it from the
# floor, and ledges over it.
static func _hall(grid: Array, data: Dictionary) -> void:
	_open(grid, 3, HALL_TOP, HALL_EAST - 3, HALL_FLOOR - HALL_TOP)
	_put(grid, 3, STATION, "=".repeat(HALL_EAST - 3))
	for column: int in [13, 51, 73]:    # to jump up through, one after the other
		for row in range(HALL_FLOOR - 2, STATION, -2):
			_put(grid, column, row, "==")
	for ledge: Array in [[36, 22], [57, 22], [58, 20], [78, 22]]:
		_put(grid, ledge[0], ledge[1], "===")

	for spider: Array in [[38, 7], [60, 7]]:
		_put(grid, spider[0], HALL_FLOOR - 1, "s".repeat(spider[1]))
	_put(grid, 62, 28, "bbbbbbb")

	for coin: Array in [[4, 22], [5, 22], [12, 23], [31, 23], [33, 22], [35, 23], [37, 20],
			[52, 23], [54, 22], [56, 23], [59, 18], [74, 23], [76, 22], [78, 23], [79, 20],
			[14, 31], [52, 27], [74, 29], [20, 33], [22, 33], [46, 33], [48, 33], [68, 33]]:
		_put(grid, coin[0], coin[1], "o")


static func _rooms(grid: Array, data: Dictionary) -> void:
	for room: Array in ROOMS.values():
		_open(grid, room[0], room[2] - ROOM_HIGH, room[1], ROOM_HIGH)
	# The hub: planks up the shaft into the hall.
	_open(grid, SHAFT, HALL_FLOOR, 3, UPPER - ROOM_HIGH - HALL_FLOOR)
	for row in range(UPPER - 2, HALL_FLOOR, -2):
		_put(grid, SHAFT, row, "===")
	_open(grid, 3, CAVERN[0], 91, CAVERN[1] - CAVERN[0])
	_fill(grid, SHORE[0], SHORE[1], 94 - SHORE[0], CAVERN[1] - SHORE[1], "#")

	# F: the key, behind the gate of a lever elsewhere.
	_gate(grid, data, 11, UPPER - ROOM_HIGH, ROOM_HIGH, KEY_WIRE)
	# A: the lever that frees the lift, under bats.
	_lever(grid, data, 54, UPPER - 1, LIFT_WIRE)
	_put(grid, 52, UPPER - 3, "bbbb")
	# C: a spider, and a ledge over it.
	_put(grid, 69, UPPER - 1, "sssss")
	_put(grid, 70, UPPER - 2, "==")
	# B: the lever of the key's gate, past spikes.
	_put(grid, 30, LOWER - 1, "^^")
	_lever(grid, data, 33, LOWER - 1, KEY_WIRE)
	# D: the rail on a high ledge, over spikes.
	_put(grid, 50, LOWER - 2, "==")
	_put(grid, 53, LOWER - 4, "===")
	_put(grid, 53, LOWER - 1, "^^")
	# E: a golden fish on a ledge.
	_put(grid, 72, LOWER - 2, "==")
	_put(grid, 75, LOWER - 1, "^^")

	for coin: Array in [[9, 42], [27, 42], [31, 42], [36, 42], [49, 41], [52, 42], [55, 42],
			[70, 40], [71, 40], [73, 42], [25, 67], [30, 65], [31, 65], [51, 65], [70, 67],
			[73, 65], [75, 65], [76, 65]]:
		_put(grid, coin[0], coin[1], "o")

	data.key = Vector2(7.5, UPPER - 0.5)
	data.rails = [Vector2(54.5, LOWER - 4 - 0.45), Vector2(73.0, CANOPY - 4 - 0.45)]
	data.fish = [Vector2(73.0, LOWER - 2 - 0.45), Vector2(23.2, CANOPY - 2 - 0.45)]


# A gate as high as the passage.
static func _gate(grid: Array, data: Dictionary, column: int, row: int, high: int,
		wire: int) -> void:
	_fill(grid, column, row, 1, high, "G")
	data.wires[Vector2i(column, row)] = wire


static func _lever(grid: Array, data: Dictionary, column: int, row: int, wire: int) -> void:
	_put(grid, column, row, "L")
	data.wires[Vector2i(column, row)] = wire


# The river falls three tiles from the dock to the landing: its bed follows it.
static func _river(grid: Array, data: Dictionary, random: RandomNumberGenerator) -> void:
	var pieces := _shuffled(RIVER_PIECES.duplicate(), random)
	var text := ""
	for piece: String in pieces:
		text += piece + RAPIDS
	text += RIVER_END
	data.river = text

	var track := CartTrack.new(text)
	for column in range(RIVER, LANDING):
		var x := (column - RIVER) * Art.TILE
		# The deepest of the two sides of the column.
		var water := maxf(track.height(x), track.height(x + Art.TILE)) + WATER_BELOW
		var bed := DOCK + int(water / Art.TILE) + 1
		_open(grid, column, 0, 1, bed)
		if bed < GROUND:    # the hill the river runs on
			_fill(grid, column, bed, 1, GROUND - bed, "#")


static func _line(data: Dictionary, random: RandomNumberGenerator) -> void:
	var text := "-".repeat(STATION_CELLS)
	text += "----------"
	for piece: String in _shuffled(TUNNEL_PIECES.duplicate(), random):
		text += piece
	text += "------"
	data.mouth = text.length()    # the cell where the line comes out of the cliff
	text += "--------"
	for piece: String in _shuffled(BRIDGE_PIECES.duplicate(), random):
		text += piece
	text += "----------"
	data.far_cliff = text.length()
	text += "-".repeat(FAR_CLIFF)
	data.line = text


static func _black_river(data: Dictionary, random: RandomNumberGenerator) -> void:
	var text := "----"
	for piece: String in _shuffled(BLACK_HIGH.duplicate(), random):
		text += piece
	text += BLACK_FALL
	for piece: String in _shuffled(BLACK_LOW.duplicate(), random):
		text += piece
	data.black = text + "------"


static func _shuffled(list: Array, random: RandomNumberGenerator) -> Array:
	for i in range(list.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[other]
		list[other] = kept
	return list
