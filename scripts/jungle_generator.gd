class_name JungleGenerator
## Lays out level 9 from its seed, in tiles: x along the floor, h above it. The
## seed picks which pieces fill the groves, draws the maze of the mine, and a few
## things on the floor; the shape of the level does not change: from west to
## east, the mine in its cliff, the start, the floor under the trees and the
## hollow tree. The way goes east along the floor, west through the trees, down
## the mine and east again under it all.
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

# The hollow tree at the end, from where the floor before it begins.
const GIANT_SPRING := 0.5
const DOOR_1 := 12.0
const SIGN_EVERY := 18    # tiles between two arrow signs on the floor
# The floor under the trees, west to east: vines over thorns, then monkeys, then
# the temple, which ends just short of the giant tree.
const UNITS := ["briar", "vine", "vines", "monkey", "monkey", "monkey"]
const WIDE := {"briar": 8, "vine": 13, "vines": 17, "monkey": 14}    # tiles each
const TEMPLE_BACK := 33    # from where it starts to `gate`
const TEMPLE_WIDE := 27
const LEDGE_H := 1.35      # of the temple's button: a jump from it stays under the stakes
const CLEAR_OF_BUDS := 3   # tiles around the springboards that appear on the floor
const DOOR_2 := 17.0
const CHEST := 21.5
const END := 23.5
const WAY_OUT := 3.0      # where the cart bursts out of the ground

# The mine (MineMaze) fills the west end of the map: its right side is the face of
# the cliff. The floor of its way in is as high as the floor of the groves.
const WEST := MineMaze.TILES_WIDE
const MOUTH_H := BASE_H
const START := 5          # of the cat, from the cliff
# The tube from the trees to the mine: [tiles from the cliff, h], after its mouth,
# over the clearing and into the rock.
const PIPE := [[29.0, 9.4], [20.0, 8.2], [12.0, 9.4], [5.0, 7.4], [1.5, 5.4],
	[-1.0, 5.0], [-4.5, 5.0]]


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level

	var jungle := {"decks": [], "crumbles": [], "thorns": [], "springs": [], "cannons": [],
		"spiders": [], "coins": [], "ferries": [], "buds": [], "entries": [], "groves": [],
		"fish": [], "islands": [], "signs": [], "route": {}, "west": WEST,
		"briars": [], "vines": [], "monkeys": [], "temple": {}, "blocked": []}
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
	var gate := WEST + ceili(length) + CLEARING
	jungle.gate = gate

	_groves(jungle, picks, gate + 2.0)
	_floor(plan, jungle, random, gate)
	_pipe(jungle)
	_gate(jungle, gate)
	_clearing_islands(jungle, random)
	_signs(plan, jungle, gate)
	jungle.mine = MineMaze.generate(random)
	jungle.spring_at = gate + WAY_OUT - jungle.mine.cart.x    # of the ride, from the cart

	# Coins in the order they count: the ride's are counted with them.
	var total: int = jungle.coins.size() + jungle.mine.coins \
		+ CartTrack.coin_count(jungle.spring_at)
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
			jungle.mouth = Vector2(end - JunglePieces.PIPE_AT.x, BASE_H + JunglePieces.PIPE_AT.y)
			route.append({"name": "key", "ops": ops + [["pipe"]]})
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
		var column: int = WEST + island[0]
		jungle.islands.append({"column": column, "elevation": island[1], "width": island[2],
			"art": random.randi_range(1, 3)})
		if island[2] > 2:
			for i in island[2]:
				jungle.coins.append(Vector2(column + i + 0.5, island[1] + 0.5))
	var ops: Array = []
	for hop: Array in [[9.6, 11.2], [11.8, 14.8], [15.8, 18.8], [19.8, 22.8], [27.2, 30.2],
			[33.8, 37.5]]:
		ops.append(["hop", WEST + hop[0], WEST + hop[1]])
	ops.append(["warp", WEST + 9.5, 0.0])
	jungle.route.islands = {"name": "islands", "ops": ops}


# The trees are seen from the start, but the way up is the giant tree by the
# tree: arrow signs lead along the floor to it, the last one pointing up. They
# stand on flat ground, clear of crates, low coins and boards.
static func _signs(plan: LevelPlan, jungle: Dictionary, gate: int) -> void:
	var clear := func(c: int) -> bool:
		return range(c - 1, c + 2).all(func(i: int) -> bool:
				return plan.ground[i] == 0 and not plan.crates.has(Vector2i(i, 0))) \
			and not jungle.coins.any(func(at: Vector2) -> bool:
				return at.y < 1.7 and absf(at.x - c - 0.5) < 1.0) \
			and not jungle.buds.any(func(b: Dictionary) -> bool: return absf(b.x - c) < 3.0) \
			and not jungle.blocked.any(func(b: Array) -> bool: return c > b[0] and c < b[1])
	var wanted: Array = range(WEST + 8, gate - 10, SIGN_EVERY)
	wanted.append(gate - 2)
	for i in wanted.size():
		for step: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7]:
			if clear.call(wanted[i] + step):
				jungle.signs.append({"column": wanted[i] + step,
					"up": i == wanted.size() - 1})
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
	plan.left_wall_column = 0    # the far end of the mine
	plan.spawn_column = WEST + START
	plan.right_wall_column = gate + int(END)

	# The clearing: water, a step, a crate and a spider.
	for i in 3:
		jungle.coins.append(Vector2(WEST + 10.5 + i, 0.5))
	for start: int in [WEST + 13, WEST + 24]:
		for i in 2:
			plan.ground[start + i] = LevelPlan.GAP
		for dx in [-0.2, 1.0, 2.2]:
			jungle.coins.append(Vector2(start + dx, 1.6 if dx == 1.0 else 1.1))
	for i in 3:
		plan.ground[WEST + 18 + i] = 1
		jungle.coins.append(Vector2(WEST + 18.5 + i, 1.5))
	plan.crates.append(Vector2i(WEST + 16, 0))
	jungle.spiders.append([WEST + 27.0, 0.0, 8.0])
	for i in 4:
		jungle.coins.append(Vector2(WEST + 28.5 + i * 1.5, 1.8))

	# Under the trees: nothing that can kill, as the cat lands here when it falls.
	var temple := gate - TEMPLE_BACK
	jungle.route.floor = _stretches(jungle, random, temple)
	jungle.route.floor.append(_temple(plan, jungle, temple))


# The vines and the monkeys, one after the other up to the temple, as far apart
# as there is room for, and clear of the springboards that appear on the floor.
static func _stretches(jungle: Dictionary, random: RandomNumberGenerator, end: int) -> Array:
	var buds: Array = jungle.buds.map(func(b: Dictionary) -> float: return b.x)
	buds.sort()
	var spots: Array = []
	for gap in range(8, -1, -1):
		spots = _fit(WEST + CLEARING + 3, gap, buds)
		if spots[-1] + WIDE[UNITS[-1]] <= end:
			break
	assert(spots[-1] + WIDE[UNITS[-1]] <= end, "no room for the floor")

	var route: Array = []
	for i in UNITS.size():
		var x: int = spots[i]
		var ops: Array = [["travel", x + 1.0]]
		match UNITS[i]:
			"briar":    # thorns narrow enough to jump: they show what thorns do
				_briar(jungle, x + 3.0, 2.0)
				for dx: Array in [[3.0, 1.5], [4.0, 1.9], [5.0, 1.5]]:
					jungle.coins.append(Vector2(x + dx[0], dx[1]))
				ops.append(["hop", x + 2.4, x + 5.8])
			"vine":    # the first: too wide to jump, but little more, to learn on
				_briar(jungle, x + 4.75, 3.0)
				ops.append(["catch", jungle.vines.size(), x + 3.0])
				_vine(jungle, x + 6.25, random.randf() * TAU)
				ops.append(["swing", -1])
			"vines":
				_briar(jungle, x + 3.5, 9.0)
				var first: int = jungle.vines.size()
				# Swinging against each other: they come close, to pass from one on.
				var phase := random.randf() * TAU
				_vine(jungle, x + 6.25, phase)
				_vine(jungle, x + 9.75, phase + PI)
				ops.append_array([["catch", first, x + 3.0], ["swing", first + 1], ["swing", -1]])
			"monkey":
				jungle.monkeys.append([x + 7.0, x + 3.0, x + 11.0])
				for dx: Array in [[4.5, 0.5], [5.5, 0.5], [6.5, 1.6], [7.5, 1.6], [8.5, 0.5],
						[9.5, 0.5]]:
					jungle.coins.append(Vector2(x + dx[0], dx[1]))
				ops.append(["travel", x + 13.0])
		route.append({"name": "%s %d" % [UNITS[i], i], "ops": ops})
	return route


static func _fit(from: int, gap: int, buds: Array) -> Array:
	var spots: Array = []
	var x := from
	for unit: String in UNITS:
		for bud: float in buds:
			if bud > x - CLEAR_OF_BUDS and bud < x + WIDE[unit] + CLEAR_OF_BUDS:
				x = ceili(bud) + CLEAR_OF_BUDS
		spots.append(x)
		x += WIDE[unit] + gap
	return spots


static func _briar(jungle: Dictionary, x: float, width: float) -> void:
	jungle.briars.append([x, width])
	jungle.blocked.append([x - 1.0, x + width + 1.0])


# A vine over the thorns, and coins at the two ends of its swing. (None in the
# middle: it cannot be touched while hanging.)
static func _vine(jungle: Dictionary, x: float, phase: float) -> void:
	jungle.vines.append([x, phase])
	for dx: float in [-0.9, 0.9]:
		jungle.coins.append(Vector2(x + dx, 2.5))


# The ruin, from `x`: a broken wall, a button up on a ledge, the gate, near enough
# to be seen to open, and past it a golden fish high over a second broken wall.
# No floor here is higher than 1.5: the first grove is overhead, with its stakes,
# and no jump from the ruin may end on top of them. The gate stands between the
# two places where they can be, whichever piece the grove has.
static func _temple(plan: LevelPlan, jungle: Dictionary, x: int) -> Dictionary:
	var door := x + 17.5
	var button := door - 5.5
	var spot := x + 24
	jungle.temple = {"from": x, "button": button, "gate": door, "stones": [[x + 6, 2], [spot, 2]],
		"ledge": LEDGE_H}
	jungle.blocked.append([x - 1.0, x + TEMPLE_WIDE + 1.0])
	jungle.decks.append([button - 1.0, LEDGE_H, 2.0])    # up: walking by does not press it
	for i in 2:
		jungle.coins.append(Vector2(button - 0.5 + i, 2.3))
	for stone: Array in jungle.temple.stones:
		for i in stone[1]:
			plan.ground[stone[0] + i] = 1
			jungle.coins.append(Vector2(stone[0] + i + 0.5, 1.5))
	jungle.fish.append(Vector2(spot + 1.0, 3.4))    # only from the top of the wall
	return {"name": "temple", "ops": [["travel", x + 2.0], ["gate_shut", door],
		["travel", button - 4.0], ["hop", button - 2.6, button], ["gate_open"],
		["travel", door + 2.0],
		["travel", spot - 1.0], ["hop", spot - 0.8, spot + 0.6], ["jump_up"],
		["travel", x + TEMPLE_WIDE + 3.5]]}


# The tube from the last floor of the trees into the mine, as TreeSlide wants it:
# corners in tiles of the screen.
static func _pipe(jungle: Dictionary) -> void:
	var mouth: Vector2 = jungle.mouth
	var corners: Array = [mouth, mouth + Vector2(-3.0, 0.2)]
	for corner: Array in PIPE:
		corners.append(Vector2(WEST + corner[0], corner[1]))
	jungle.pipe = {"coins": [], "parts": [["pipe", corners.map(func(at: Vector2) -> Array:
		return [at.x, Art.surface_y(at.y) / Art.TILE])]]}


static func _gate(jungle: Dictionary, gate: int) -> void:
	# The giant tree: a springboard on a board, high enough to walk under.
	jungle.springs.append({"x": gate + GIANT_SPRING, "h": BUD_H, "kind": "up", "dir": 1})
	jungle.decks.append([gate + GIANT_SPRING - 0.8, BUD_H, 1.6])
	var spring: float = gate + GIANT_SPRING

	jungle.route.giant = {"name": "giant tree", "ops": [["travel", spring + 2.0],
		["bounce", spring + 1.8, spring, gate - 1.0]]}
