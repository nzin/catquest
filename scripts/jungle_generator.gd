class_name JungleGenerator
## Lays out level 9 from its seed, in tiles: x along the floor, h above it. The
## seed picks which pieces fill the groves and which rooms the mine, and a few
## things on the floor; the shape of the level does not change.
##
## The result is in LevelPlan.jungle, with "route": the way through, in segments
## that tools/jungle.gd plays by pressing the keys.

const BASE_H := 5.0       # the floor of the groves
const GAP := 8.0          # between two groves, crossed by the rope conveyor
const FERRY_WIDE := 2.5
const ENTRY := 7.0        # of wooden floor where a grove begins
const EXIT := 4.0         # and where the conveyor leaves it
const CLEARING := 36      # the floor before the trees: the only deadly part of it
const BUD_H := 1.5        # the little boards the springboards of the floor sit on;
# those of the second and third groves ("buds") appear once the grove is reached

# The castle gate, from its first tile.
const GIANT_SPRING := 0.5
const LANDING := 9.0      # where the great cannon sets the cat down
const DOOR_1 := 12.0
const SIGN_EVERY := 18    # tiles between two arrow signs on the floor
const DOOR_2 := 17.0
const CHEST := 21.5
const END := 23.5

# The mine lies under the grass by the castle: its row 0 is the ground the cat
# walks on. A shaft, rooms on both sides, and three floors.
const MINE_AT := -41              # its left column, from the gate
const HOLE := [35, 38]            # its columns where the shaft is open to the sky
const CHIMNEY := 44               # the column the cart is thrown up, to the grass
const MINE_WIDE := 81
const MINE_HIGH := 23
const FLOORS := [7, 14, 21]     # rows
const SHAFT := [34, 46]         # columns
const SPAWN_COLUMN := 40
const VAULT_KEY := 53
const VAULT_CART := 56
const TUNNEL := 60        # from this column the cart's way out, over a drop
const LAMP_WIRES := [10, 11]    # the levers that light them
const VAULT_WIRE := 12


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level

	var jungle := {"decks": [], "crumbles": [], "thorns": [], "springs": [], "cannons": [],
		"spiders": [], "coins": [], "ferries": [], "buds": [], "entries": [], "groves": [],
		"fish": [], "islands": [], "signs": [], "route": {}}
	var picks: Array = []
	var length := 0.0
	for slots: Array in JunglePieces.GROVES:
		var names: Array = []
		for options: Array in slots:
			names.append(options[random.randi_range(0, options.size() - 1)])
		picks.append(names)
		length += ENTRY + names.reduce(func(sum: float, n: String) -> float:
			return sum + JunglePieces.PIECES[n].w, 0.0)
	length += 2 * EXIT + 2 * GAP + JunglePieces.KEY_PIECE.w
	var gate := ceili(length) + CLEARING
	jungle.gate = gate

	_groves(jungle, picks, gate + 2.0)
	_floor(plan, jungle, random, gate)
	_gate(jungle, gate)
	_clearing_islands(jungle, random)
	_signs(plan, jungle, gate)
	jungle.mine = _mine(random)
	jungle.mine_left = gate + MINE_AT

	# Coins in the order they count: the ride's are counted with them.
	var total: int = jungle.coins.size() + jungle.mine.coins + CartTrack.coin_count()
	for i in total:
		plan.coins.append(Vector2.ZERO)
	plan.jungle = jungle
	return plan


# ----------------------------------------------------------------------- groves

static func _groves(jungle: Dictionary, picks: Array, start: float) -> void:
	var x0 := start
	for grove in picks.size():
		var route: Array = []
		var u := 0.0
		# Its first floor: the great one under the giant tree, or past the conveyor.
		var back := 4.0 if grove == 0 else 0.0
		jungle.decks.append([x0 - ENTRY, BASE_H, ENTRY + back])
		jungle.entries.append({"x": x0 - 3.0, "h": BASE_H, "grove": grove,
			"from": x0 - ENTRY, "to": x0 + back})
		if grove > 0:
			jungle.buds.append({"x": x0 - 1.5, "h": BUD_H, "grove": grove})
		u = ENTRY

		for name: String in picks[grove]:
			var piece: Dictionary = JunglePieces.PIECES[name]
			var at := x0 - u
			if u > ENTRY:
				jungle.entries.append({"x": at - 1.5, "h": BASE_H, "grove": grove,
					"from": at - 3.0, "to": at})
			route.append({"name": name, "ops": _place(jungle, piece, at, grove)})
			u += piece.w

		var end := x0 - u
		if grove < picks.size() - 1:
			jungle.decks.append([end - EXIT, BASE_H, EXIT])
			jungle.entries.append({"x": end - 2.0, "h": BASE_H, "grove": grove,
				"from": end - EXIT, "to": end})
			var leave := end - EXIT
			jungle.ferries.append({"a": leave - FERRY_WIDE, "b": leave - GAP, "h": BASE_H,
				"w": FERRY_WIDE})
			for i in 4:
				jungle.coins.append(Vector2(leave - 1.5 - i * 1.7, BASE_H + 0.6))
			route.append({"name": "conveyor", "ops": [["ferry", jungle.ferries.size() - 1]]})
			x0 = leave - GAP
		else:
			jungle.entries.append({"x": end - 1.5, "h": BASE_H, "grove": grove,
				"from": end - 3.0, "to": end})
			var ops := _place(jungle, JunglePieces.KEY_PIECE, end, grove)
			jungle.key = Vector2(end - JunglePieces.KEY_AT.x, BASE_H + JunglePieces.KEY_AT.y)
			jungle.long_cannon = Vector2(end - JunglePieces.LONG_CANNON_AT.x,
				BASE_H + JunglePieces.LONG_CANNON_AT.y)
			route.append({"name": "key", "ops": ops + [["long_shot"]]})
			end -= JunglePieces.KEY_PIECE.w
		jungle.groves.append({"left": end, "right": start if grove == 0 else jungle.groves[-1].left})
		jungle.route["grove_%d" % grove] = route

	# A golden fish above the second grove's conveyor, up two more floors.
	var leave: float = jungle.ferries[1].a + FERRY_WIDE
	jungle.decks.append([leave + 0.5, BASE_H + 1.5, 1.5])
	jungle.decks.append([leave + 2.5, BASE_H + 3.0, 1.5])
	jungle.fish.append(Vector2(leave + 3.2, BASE_H + 3.7))
	jungle.route.grove_1.insert(jungle.route.grove_1.size() - 1, {"name": "tree fish",
		"ops": [["hop", leave + 3.5, leave + 1.3], ["hop", leave + 1.7, leave + 3.2], ["drop"]]})


# Little rocks up to two islands over the clearing, like the sky routes of levels
# 3 and 4. They stop well short of the trees: no way to the key from there.
static func _clearing_islands(jungle: Dictionary, random: RandomNumberGenerator) -> void:
	for island: Array in [[10, 1.5, 2], [14, 3.0, 2], [18, 4.5, 2], [22, 6.0, 5], [29, 6.0, 5]]:
		jungle.islands.append({"column": island[0], "elevation": island[1], "width": island[2],
			"art": random.randi_range(1, 3)})
		if island[2] > 2:
			for i in island[2]:
				jungle.coins.append(Vector2(island[0] + i + 0.5, island[1] + 0.5))
	jungle.route.islands = {"name": "islands", "ops": [["hop", 9.6, 11.2], ["hop", 11.8, 14.8],
		["hop", 15.8, 18.8], ["hop", 19.8, 22.8], ["hop", 27.2, 30.2], ["hop", 33.8, 37.5],
		["warp", 9.5, 0.0]]}


# The trees are seen from the start, but the way up is the giant tree by the
# castle: arrow signs lead along the floor to it, one pointing down at the hole
# of the mine and the last one up. They stand on flat ground, clear of crates,
# low coins and boards.
static func _signs(plan: LevelPlan, jungle: Dictionary, gate: int) -> void:
	var clear := func(c: int) -> bool:
		return range(c - 1, c + 2).all(func(i: int) -> bool:
				return plan.ground[i] == 0 and not plan.crates.has(Vector2i(i, 0))) \
			and not jungle.coins.any(func(at: Vector2) -> bool:
				return at.y < 1.7 and absf(at.x - c - 0.5) < 1.0) \
			and not jungle.buds.any(func(b: Dictionary) -> bool: return absf(b.x - c) < 3.0)
	var hole: int = gate + MINE_AT + HOLE[0]
	var wanted: Array = range(8, hole - 8, SIGN_EVERY)
	wanted.append(hole - 2)
	wanted.append(gate - 2)
	for i in wanted.size():
		for step: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7]:
			if clear.call(wanted[i] + step):
				jungle.signs.append({"column": wanted[i] + step,
					"up": i == wanted.size() - 1, "down": i == wanted.size() - 2})
				break


# One piece, its u = 0 at x = `at`, going left. Returns its route, in x.
static func _place(jungle: Dictionary, piece: Dictionary, at: float, grove: int) -> Array:
	for kind in ["decks", "crumbles", "thorns"]:
		for d: Array in piece.get(kind, []):
			jungle[kind].append([at - d[0] - d[2], BASE_H + d[1], d[2]])
	for s: Array in piece.get("springs", []):
		jungle.springs.append({"x": at - s[0], "h": BASE_H + s[1], "kind": s[2], "dir": -1})
	for c: Array in piece.get("cannons", []):
		jungle.cannons.append({"x": at - c[0], "h": BASE_H + c[1], "dir": -1})
	var first_spider: int = jungle.spiders.size()
	for s: Array in piece.get("spiders", []):
		jungle.spiders.append([at - s[0] - s[2], BASE_H + s[1], s[2]])
	for c: Array in piece.get("coins", []):
		jungle.coins.append(Vector2(at - c[0], BASE_H + c[1]))

	var ops: Array = []
	for op: Array in piece.route:
		match op[0]:
			"run":
				ops.append(["run", at - op[1]])
			"hop":
				ops.append(["hop", at - op[1], at - op[2]])
			"wait_spider":
				ops.append(["wait_spider", first_spider + op[1], at - op[2]])
			_:
				ops.append(op.duplicate())
	return ops


# ------------------------------------------------------------------------ floor

static func _floor(plan: LevelPlan, jungle: Dictionary, random: RandomNumberGenerator,
		gate: int) -> void:
	for i in gate + int(END) + 8:
		plan.ground.append(0)
	plan.left_wall_column = 6
	plan.spawn_column = 9
	plan.right_wall_column = gate + int(END)

	# The clearing: water, a step, a crate and a spider.
	for i in 3:
		jungle.coins.append(Vector2(10.5 + i, 0.5))
	for start in [13, 24]:
		for i in 2:
			plan.ground[start + i] = LevelPlan.GAP
		for dx in [-0.2, 1.0, 2.2]:
			jungle.coins.append(Vector2(start + dx, 1.6 if dx == 1.0 else 1.1))
	for i in 3:
		plan.ground[18 + i] = 1
		jungle.coins.append(Vector2(18.5 + i, 1.5))
	plan.crates.append(Vector2i(16, 0))
	jungle.spiders.append([27.0, 0.0, 8.0])
	for i in 4:
		jungle.coins.append(Vector2(28.5 + i * 1.5, 1.8))

	# Under the trees: steps and crates, and nothing that can hurt.
	var buds: Array = jungle.buds.map(func(b: Dictionary) -> float: return b.x)
	var x := CLEARING + 4
	while x < gate - 14:
		var width := random.randi_range(3, 5)
		var clear := buds.all(func(b: float) -> bool: return b < x - 5 or b > x + width + 5)
		if clear:
			match random.randi_range(0, 2):
				0:
					for i in width:
						plan.ground[x + i] = 1
						jungle.coins.append(Vector2(x + i + 0.5, 1.5))
				1:
					plan.crates.append(Vector2i(x + 1, 0))
					jungle.coins.append(Vector2(x + 1.5, 1.6))
					jungle.coins.append(Vector2(x + 2.5, 1.6))
				_:
					for i in 3:
						jungle.coins.append(Vector2(x + i + 0.5, 0.5))
		x += width + random.randi_range(5, 9)

	# A golden fish over the trees' floor, up a step and a board.
	var spot := CLEARING + 8
	while not range(spot - 2, spot + 8).all(func(c: int) -> bool:
			return plan.ground[c] == 0 and not plan.crates.has(Vector2i(c, 0)) \
				and buds.all(func(b: float) -> bool: return absf(b - c) > 5.0)):
		spot += 1
	for i in 3:
		plan.ground[spot + i] = 1
	jungle.decks.append([spot + 3.5, 2.4, 1.5])
	jungle.fish.append(Vector2(spot + 4.3, 3.0))
	jungle.route.floor_fish = [["travel", spot - 2.0], ["hop", spot - 0.9, spot + 1.3],
		["hop", spot + 2.6, spot + 4.3], ["run", spot + 6.5]]


static func _gate(jungle: Dictionary, gate: int) -> void:
	# The giant tree: a springboard on a board, high enough to walk under.
	jungle.springs.append({"x": gate + GIANT_SPRING, "h": BUD_H, "kind": "up", "dir": 1})
	jungle.decks.append([gate + GIANT_SPRING - 0.8, BUD_H, 1.6])
	var spring: float = gate + GIANT_SPRING
	# The flight out of the great cannon.
	var from: Vector2 = jungle.long_cannon + Vector2(0, 1.2)
	var to := Vector2(gate + LANDING, 0)
	jungle.long_shot = {"from": from, "to": to, "arc": 5.0}

	jungle.route.floor = {"name": "floor",
		"ops": jungle.route.floor_fish + [["travel", gate - 2.5]]}    # past the hole
	jungle.route.giant = {"name": "giant tree", "ops": [["travel", spring + 2.0],
		["bounce", spring + 1.8, spring, gate - 1.0]]}


# ------------------------------------------------------------------------- mine

static func _mine(random: RandomNumberGenerator) -> Dictionary:
	var rows: Array[PackedStringArray] = []
	for r in MINE_HIGH:
		var row := PackedStringArray()
		for c in MINE_WIDE:
			row.append("#")
		rows.append(row)
	var put := func(column: int, row: int, text: String) -> void:
		for i in text.length():
			rows[row][column + i] = text[i]

	# The shaft, its two landings, and little steps to climb back up.
	for r in range(1, FLOORS[2]):
		put.call(SHAFT[0], r, ".".repeat(SHAFT[1] - SHAFT[0]))
	for floor_row: int in [FLOORS[0], FLOORS[1]]:
		put.call(SHAFT[0], floor_row, "=".repeat(SHAFT[1] - SHAFT[0]))
		for step in range(1, 7):
			put.call(37 if step % 2 == 1 else 40, floor_row + 7 - step, "==")
	# Above the first floor, narrow ledges on either side up to the hole in the
	# grass: down the middle it is a clear drop.
	put.call(HOLE[0], 0, ".".repeat(HOLE[1] - HOLE[0]))
	for step in range(1, 7):
		put.call(HOLE[0] if step % 2 == 1 else HOLE[1] - 1, FLOORS[0] - step, "=")
	put.call(42, FLOORS[0] - 1, "o")
	for r in [11, 18]:
		put.call(43, r, "oo")

	var wires := {}
	var mine := {"rooms": [], "coins": 0, "route": [], "fish": Vector2.ZERO, "lamps": []}
	var levers := _shuffled(JunglePieces.LEVER_ROOMS.keys(), random)
	var hazards := _shuffled(JunglePieces.HAZARD_ROOMS.keys(), random)

	var stamp := func(room: Dictionary, column: int, floor_row: int, wire: int) -> void:
		for i in 7:
			put.call(column, floor_row - 6 + i, room.rows[i])
			for c in room.rows[i].length():
				if room.rows[i][c] in ["L", "G"]:
					wires[Vector2i(column + c, floor_row - 6 + i)] = wire
	var shifted := func(ops: Array, column: int) -> Array:
		return ops.map(func(op: Array) -> Array:
			var moved := op.duplicate()
			if op[0] in ["run", "wait_spikes"]:
				moved[1] += column
			elif op[0] in ["hop", "wait_bat"]:
				moved[1] += column
				moved[2] += column
			return moved)

	# The lever branch, rightwards from the top.
	var there: Array = []
	var home: Array = []
	for i in 2:
		var room: Dictionary = JunglePieces.LEVER_ROOMS[levers[i]]
		var column: int = SHAFT[1] + 14 * i
		stamp.call(room, column, FLOORS[0], 1 + i)
		mine.rooms.append({"name": levers[i], "from": column, "to": column + 14,
			"floor": FLOORS[0]})
		there.append({"name": levers[i], "ops": shifted.call(room.route, column)})
		home.push_front({"name": levers[i] + " back", "ops": shifted.call(room.back, column)})
	for branch in [[74, FLOORS[0], 77, 0], [1, FLOORS[1], 3, 1]]:    # the lamp levers
		for r in range(1, 6):
			put.call(branch[0], branch[1] - r, "......" if branch[0] > 40 else ".....")
		put.call(branch[2], branch[1] - 1, "L")
		put.call(branch[2] - 1 if branch[3] == 0 else branch[2] + 1, branch[1] - 1, "o")
		wires[Vector2i(branch[2], branch[1] - 1)] = LAMP_WIRES[branch[3]]
	mine.rooms.append({"name": "lamp 1", "from": 74, "to": 80, "floor": FLOORS[0]})
	mine.rooms.append({"name": "lamp 2", "from": 1, "to": 6, "floor": FLOORS[1]})
	mine.route.append_array(there)
	mine.route.append({"name": "lamp 1", "ops": [["run", 77.5], ["up"], ["run", 74]]})
	mine.route.append_array(home)
	mine.route.append({"name": "down", "ops": [["run", 44.0], ["drop_to", FLOORS[1]]]})

	# The hazard branch, leftwards from the middle.
	there = []
	home = []
	for i in 2:
		var room: Dictionary = JunglePieces.HAZARD_ROOMS[hazards[i]]
		var column: int = SHAFT[0] - 14 * (i + 1)
		stamp.call(room, column, FLOORS[1], 0)
		mine.rooms.append({"name": hazards[i], "from": column, "to": column + 14,
			"floor": FLOORS[1]})
		there.append({"name": hazards[i], "ops": shifted.call(room.route, column)})
		home.push_front({"name": hazards[i] + " back", "ops": shifted.call(room.back, column)})
	mine.route.append_array(there)
	mine.route.append({"name": "lamp 2", "ops": [["run", 3.5], ["up"], ["run", 6]]})
	mine.route.append_array(home)
	# Up the shaft and down again, to show that either branch can be done first.
	mine.route.append({"name": "climb", "ops": [["run", 40.0], ["hop", 39.6, 38.0],
		["hop", 38.7, 40.8], ["hop", 40.2, 38.2], ["hop", 38.7, 40.8], ["hop", 40.2, 38.2],
		["hop", 38.7, 40.8], ["hop", 40.3, 38.5]]})
	# Out by the ledges into daylight, and back down the hole.
	mine.route.append({"name": "climb out", "ops": [["run", 37.0], ["hop", 36.9, 35.5],
		["hop", 35.6, 37.5], ["hop", 37.4, 35.5], ["hop", 35.6, 37.5], ["hop", 37.4, 35.5],
		["hop", 35.6, 37.5], ["hop", 37.6, 39.5], ["wait_area", "above"]]})
	mine.route.append({"name": "drop in", "ops": [["run", 36.5], ["drop_to", FLOORS[0]]]})
	mine.route.append({"name": "down again",
		"ops": [["run", 44.0], ["drop_to", FLOORS[2]]]})

	# The bonus end, left of the bottom: coins and a golden fish.
	for r in range(1, 6):
		put.call(20, FLOORS[2] - r, ".".repeat(14))
	put.call(20, FLOORS[2] - 1, ".oo.....--....")
	put.call(20, FLOORS[2] - 2, ".....--.......")
	put.call(20, FLOORS[2] - 3, "..==..........")
	mine.fish = Vector2(23.0, FLOORS[2] - 3.6)
	mine.rooms.append({"name": "bonus", "from": 20, "to": 34, "floor": FLOORS[2]})
	mine.route.append({"name": "bonus", "ops": [["run", 31.0], ["hop", 30.6, 28.9],
		["hop", 28.2, 26.0], ["hop", 25.2, 23.0], ["run", 34.5]]})

	# The vault, behind the gate that the two lamps open.
	for r in range(1, 6):
		put.call(SHAFT[1], FLOORS[2] - r, "..............")
		put.call(SHAFT[1], FLOORS[2] - r, "G")
		wires[Vector2i(SHAFT[1], FLOORS[2] - r)] = VAULT_WIRE
	put.call(49, FLOORS[2] - 1, "o")
	put.call(50, FLOORS[2] - 1, "o")
	mine.rooms.append({"name": "vault", "from": SHAFT[1], "to": 60, "floor": FLOORS[2]})
	for r in range(FLOORS[2] - 5, MINE_HIGH):    # the way out for the cart
		put.call(TUNNEL, r, ".".repeat(MINE_WIDE - TUNNEL))
	mine.lamps = [Vector2(SHAFT[1] - 1.4, FLOORS[2] - 4), Vector2(SHAFT[1] + 2.4, FLOORS[2] - 4)]
	mine.route.append({"name": "vault", "ops": [["run", VAULT_KEY + 0.5],
		["run", VAULT_CART], ["ride"]]})

	var cave := PackedStringArray()
	for row in rows:
		cave.append("".join(row))
		mine.coins += row.count("o")
	mine.cave = cave
	mine.wires = wires
	return mine


static func _shuffled(names: Array, random: RandomNumberGenerator) -> Array:
	for i in range(names.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var swap: Variant = names[i]
		names[i] = names[j]
		names[j] = swap
	return names
