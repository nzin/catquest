class_name QuestCenote
extends QuestPlace
## The second island of level 12: a cenote, a deep well of turquoise water open to
## the sky, with a grotto off each side of its floor. One walks to its west rim
## from the wreck. Ledges lead down to a jetty and a rowing boat (see QuestBoat).
## West, a grotto whose stalactites fall, then a tall one with, up its ledges, the
## lever of the gate to the other side. East, past that gate, a low grotto of
## bats, to duck under, and a tall one with, up its ledges, the piece of the map.
## A rope lift goes back up, to the east rim, where the flying taxi comes for who
## has the piece.

const WIDE := 76
const PART := 1
## The floor of the water, in tiles under the ground: all heights here are from it.
const BASE := -9.7
const RIM := 9.7                  # the ground, above
const WATER := 1.0
const DECK := 1.25                # where the cat sits, in the boat
const ROCK_TOP := 1.7             # the jetties and the landings
## The well open to the sky, from and to.
const WELL := Vector2(26.0, 46.0)
## The walls between the grottoes, one column thick, from the ground down to an
## arch. The gate is in the last but one.
const ARCHES := [13, 25, 46, 59]
const ARCH_FOOT := 3.2
## The roofs: from, to, height. The stalactites hang from the first.
const ROOFS := [Vector3(14, 25, 5.6), Vector3(2, 13, 8.6), Vector3(47, 59, 4.6), Vector3(60, 76, 8.6)]
## The stone at the two ends: from, to, top.
const LANDINGS := [Vector3(0.0, 6.0, ROCK_TOP), Vector3(70.0, 76.0, ROCK_TOP)]
## Jetties along the well, the boat passing under: from, to.
const JETTIES := [Vector2(26.0, 33.6), Vector2(41.4, 46.0)]
const MOORINGS := [34.8, 7.2, 68.6]    # the boat's: in the well, west, east
const WEST_END := 7.2             # how far the boat goes
const EAST_END := 68.6
const DEEP := 40.0                # pixels of water over its paws, and the cat is lost
const RIM_VIEW := 560.0
## Down from the rim to the jetty: from, to, height.
const DESCENT := [Vector3(26.6, 29.2, 8.1), Vector3(29.8, 32.4, 6.5), Vector3(26.6, 29.2, 4.9),
	Vector3(29.8, 32.4, 3.3)]
## Up to the lever, in the western grotto, and to the piece, in the eastern.
const LEVER_STEPS := [Vector3(6.2, 8.8, 3.1), Vector3(2.6, 5.2, 4.5), Vector3(6.0, 9.2, 5.9)]
const PIECE_STEPS := [Vector3(66.6, 69.4, 3.1), Vector3(71.0, 73.8, 4.5), Vector3(66.4, 69.6, 5.9)]
const LEVER := 8.0
const PIECE := Vector2(67.4, 6.7)
const GATE := 46.5
## The rope lift: its left end. It waits a moment at the foot and at the rim.
const LIFT := 43.9
const LIFT_WIDE := 2.0
const LIFT_ROUND := 9.0
const TAXI := 54.0                # the column on the east rim where the taxi takes one
const STALACTITES := [22.0, 19.0, 16.0]
const HANG := 1.6                 # seconds a stalactite hangs quiet
const TREMBLE := 0.6
const FALL := 0.8
const GROW := 0.5
const ROUND := HANG + TREMBLE + FALL + GROW
const SPIKE := 0.95               # its length, in tiles
## The bats: from and to (column and height), seconds there and back, and when.
const BATS := [[49.0, 2.05, 52.4, 2.05, 2.6, 0.0], [53.4, 2.05, 56.8, 2.05, 3.0, 0.4]]
const COINS := [Vector2(27.9, 8.7), Vector2(31.1, 7.1), Vector2(27.9, 5.5), Vector2(31.1, 3.9),
	Vector2(20.5, 1.9), Vector2(17.5, 1.9), Vector2(11.0, 1.9), Vector2(3.9, 5.1),
	Vector2(50.0, 1.6), Vector2(55.0, 1.6), Vector2(63.0, 1.9), Vector2(72.4, 5.1),
	Vector2(10.0, 10.2), Vector2(56.0, 10.2),
	# Along the sand, from the wreck to the well.
	Vector2(3.0, 10.2), Vector2(4.0, 10.2), Vector2(5.0, 10.2), Vector2(9.0, 10.2), Vector2(11.0, 10.2),
	Vector2(12.6, 11.3), Vector2(13.6, 11.7), Vector2(14.6, 11.3), Vector2(16.5, 11.6), Vector2(18.5, 11.6),
	Vector2(21.0, 11.3), Vector2(22.0, 11.7), Vector2(23.0, 11.3)]

var boat: QuestBoat
var bats: Array[QuestBat] = []
var lift: CastleParts.Mover
var clock := 0.0          # of the stalactites
var gate_open := false
var lever: CastleParts.Lever
var _lifted := 0.0        # the gate: 0 shut, 1 up
var _piece: Node2D
var _water: Node2D
var _spikes: Node2D
var _gate: Node2D
var _gate_body: StaticBody2D
var _art := {}
var _stones: Array[Texture2D] = []


func _ready() -> void:
	for name: String in ["cave/platform-short",
			"cave/platform-left-edge", "cave/platform-right-edge", "cave/top-edge-square",
			"cave/flat-color-square", "pirate/sand/sand_top", "castle/portcullis"]:
		_art[name.get_file()] = Art.tex(name)
	_stones = QuestMaze.earth_pictures()
	_build_backs()
	_build_rock()
	_build_floors()
	_build_wells()
	_add_crab(14.0, 21.0, 0.0, "red")    # on the way to the well
	for data: Array in BATS:
		var bat := QuestBat.new(at(data[0], data[1]), at(data[2], data[3]), data[4], data[5])
		add_child(bat)
		bats.append(bat)
	_spikes = _drawing(1, _draw_stalactites)
	_gate = _drawing(1, _draw_gate)
	_gate_body = CastleParts.box(Rect2(at(GATE - 0.2, ARCH_FOOT), Vector2(0.4 * T, (ARCH_FOOT - 0.4) * T)), false)
	add_child(_gate_body)
	lever = CastleParts.Lever.new()
	lever.position = at(LEVER, LEVER_STEPS[2].z)
	lever.pulled.connect(_open_gate)
	add_child(lever)
	lift = CastleParts.Mover.new({"kind": "slide", "w": LIFT_WIDE, "period": LIFT_ROUND, "phase": 0.0,
		"a": {"x": origin + LIFT, "y": BASE + ROCK_TOP}, "b": {"x": origin + LIFT, "y": BASE + RIM}})
	add_child(lift)
	boat = QuestBoat.new()
	boat.position = at(MOORINGS[0], DECK)
	add_child(boat)
	_bound_boat()
	_piece = _map_piece(PIECE, PART)
	_build_coins()
	_water = _drawing(3, _draw_water)


## Heights count from the floor of the water.
func at(column: float, height: float) -> Vector2:
	return super(column, height + BASE)


func coins() -> Array:
	return COINS


func arrival() -> Vector2:
	return at(2.0, RIM)


# From the rim one looks down into the well, and the view goes down with the cat.
# Walking there from the wreck, it lowers as one nears.
func lowest_view() -> float:
	var deep := clampf((cat.position.y - Art.GROUND_Y) / (2.0 * T), 0.0, 1.0)
	var near := clampf((cat.position.x / T - origin - WELL.x + 8.0) / 6.0, 0.0, 1.0)
	return lerpf(lerpf(360.0, RIM_VIEW, near), at(0.0, 0.0).y - 200.0, deep)


func fell(spot: Vector2) -> bool:
	return spot.y > at(0.0, WATER).y + DEEP


## What a stalactite does, `later` seconds from now: 0 hanging, 1 trembling,
## 2 falling, 3 growing again.
func stalactite(index: int, later := 0.0) -> int:
	var t := _beat(index, later)
	if t < HANG:
		return 0
	if t < HANG + TREMBLE:
		return 1
	return 2 if t < HANG + TREMBLE + FALL else 3


func _beat(index: int, later: float) -> float:
	return fposmod(clock + later + index * ROUND / 3.0, ROUND)


## The height of its point, as it falls from the roof into the water.
func stalactite_point(index: int, later := 0.0) -> float:
	var roof: float = ROOFS[0].z
	if stalactite(index, later) != 2:
		return roof - SPIKE
	var t := (_beat(index, later) - HANG - TREMBLE) / FALL
	return lerpf(roof - SPIKE, WATER - SPIKE, t * t)


func step(delta: float) -> void:
	super(delta)
	clock += delta
	for i in STALACTITES.size():    # a splash as each strikes the water
		if stalactite(i, -delta) == 2 and stalactite(i) == 3 and absf(cat.position.x
				- at(STALACTITES[i], 0.0).x) < 5.0 * T:
			Sound.play("splash", -12.0)
	lever.step(cat)
	if gate_open and _lifted < 1.0:
		_lifted = move_toward(_lifted, 1.0, delta * 0.9)
		_bound_boat()
		_gate.queue_redraw()
	boat.step(cat, delta)
	for bat in bats:
		bat.step(delta)
	rigging.work(cat, delta)
	_spikes.queue_redraw()
	if _reaches(_piece):
		_take_piece(_piece)
		told.emit("QUEST_PIECE")


func _open_gate() -> void:
	gate_open = true
	_gate_body.process_mode = Node.PROCESS_MODE_DISABLED
	Sound.play("gate")
	told.emit("QUEST_GATE_UP")


func _bound_boat() -> void:
	boat.from_x = at(WEST_END, 0.0).x
	boat.to_x = at(EAST_END, 0.0).x if _lifted > 0.8 else at(GATE - 1.1, 0.0).x


func hurts(body: Rect2) -> bool:
	# Ducked in the boat, it shows that much less.
	if boat.aboard and boat.ducked:
		body = Rect2(body.position + Vector2(0, 34), body.size - Vector2(0, 34))
	for bat in bats:
		if bat.hits(body):
			told.emit("QUEST_BAT")
			return true
	for i in STALACTITES.size():
		if stalactite(i) == 2:
			var point := at(STALACTITES[i], stalactite_point(i))
			if Rect2(point + Vector2(-20, -SPIKE * T), Vector2(40, SPIKE * T)).intersects(body):
				told.emit("QUEST_STALACTITE")
				Sound.play("crumble")
				return true
	return super(body)


func hint() -> String:
	var column := cat.position.x / T - origin
	var height := (at(0.0, 0.0).y - cat.position.y) / T
	if not boat.aboard:
		if height > RIM - 0.2 and column > WELL.y and not found:
			return "QUEST_NO_TAXI"
		return ""
	if not gate_open and column > GATE - 4.0:
		return "QUEST_GATE"
	if column > 47.0 and column < 59.0:
		return "QUEST_DUCK"
	return "QUEST_BOAT" if column > WELL.x and column < WELL.y else ""


# Any stone underfoot is a place to come back to, but not the lift, nor the
# crab's beat.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if boat.aboard or crabs.any(func(crab: IslesCrab) -> bool: return crab.guards(spot)):
		return current
	var column := spot.x / T - origin
	var height := (at(0.0, 0.0).y - spot.y) / T
	if column > LIFT - 0.4 and column < LIFT + LIFT_WIDE + 0.3 and height > ROCK_TOP + 0.1 and height < RIM - 0.1:
		return current
	return spot


## After a death the boat waits at the mooring nearest to where the cat is put
## back.
func reset() -> void:
	super()
	boat.leave(cat)
	var column := cat.position.x / T - origin
	var near: float = MOORINGS[0]
	for mooring: float in MOORINGS:
		if absf(mooring - column) < absf(near - column) and (gate_open or mooring < GATE):
			near = mooring
	boat.moor(at(near, 0.0).x)
	clock = 0.0
	for bat in bats:
		bat.reset()


func _physics_process(delta: float) -> void:
	_bob(_piece)
	_water.queue_redraw()


func _drawing(z: int, how: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(how)
	add_child(node)
	return node


# Behind: each grotto its own colour; the far wall of the well, broken at its top,
# with the jungle behind it and the sun coming down; pillars and crystals.
func _build_backs() -> void:
	IslesScenery.jungle(self, (origin + WELL.x - 3.0) * T, (origin + WELL.y + 3.0) * T, 1221)
	var back := _drawing(-11, func() -> void: pass)
	var bottom := at(0.0, 0.0).y + 600
	var rooms := [[0, 14, Color("2c5446")], [14, 26, Color("243f66")], [26, 46, Color("4d7f86")],
		[46, 60, Color("3a2650")], [60, WIDE, Color("2c5446")]]
	back.draw.connect(func() -> void:
		var low := Color("0c1c24")
		for room: Array in rooms:
			var left: float = (origin + room[0]) * T
			var right: float = (origin + room[1]) * T
			var high: Color = room[2]
			var top := Art.GROUND_Y + 40.0
			back.draw_polygon([Vector2(left, top), Vector2(right, top), Vector2(right, bottom),
				Vector2(left, bottom)], [high, high, low, low])
		# The top of the far wall of the well: no two stones alike.
		var rim := PackedVector2Array([Vector2((origin + WELL.x) * T, Art.GROUND_Y + 44)])
		var x := (origin + WELL.x) * T
		var i := 0
		while x < (origin + WELL.y) * T:
			var high := 8.0 + (i * 41 % 57)
			rim.append(Vector2(x, Art.GROUND_Y + 36 - high))
			rim.append(Vector2(x + 30, Art.GROUND_Y + 26 - high))
			x += 62.0 + (i * 29 % 46)
			i += 1
		rim.append(Vector2((origin + WELL.y) * T, Art.GROUND_Y - 20))
		rim.append(Vector2((origin + WELL.y) * T, Art.GROUND_Y + 44))
		back.draw_colored_polygon(rim, Color("5f8a80"))
		back.draw_polyline(rim.slice(1, rim.size() - 1), Color("2b4a44"), 6.0, true)
		for strata in 4:    # ledges of the rock, down the far wall
			var y := Art.GROUND_Y + 130.0 + strata * 170.0
			var line := PackedVector2Array()
			var sx := (origin + WELL.x) * T
			var j := 0
			while sx <= (origin + WELL.y) * T:
				line.append(Vector2(sx, y + (j * 37 % 23) - 11))
				sx += 96.0
				j += 1
			back.draw_polyline(line, Color(0.08, 0.2, 0.2, 0.3), 9.0, true)
		# The sun through the mouth.
		for beam: Array in [[28.0, 3.0, 0.6], [35.0, 2.4, 1.6], [41.0, 2.0, -1.4]]:
			var bx: float = (origin + beam[0]) * T
			var foot := at(0.0, WATER).y
			back.draw_polygon([Vector2(bx, Art.GROUND_Y - 4), Vector2(bx + beam[1] * T, Art.GROUND_Y - 4),
				Vector2(bx + (beam[1] + beam[2] + 0.8) * T, foot), Vector2(bx + (beam[2] - 0.8) * T, foot)],
				[Color(1.0, 0.97, 0.8, 0.24), Color(1.0, 0.97, 0.8, 0.24), Color(1.0, 0.97, 0.8, 0.0),
				Color(1.0, 0.97, 0.8, 0.0)]))
	for data: Array in [[4.0, 1, 0.75], [11.0, 3, 0.6], [18.0, 2, 0.45], [23.0, 4, 0.4], [34.0, 5, 0.9],
			[40.0, 1, 0.7], [50.0, 2, 0.45], [55.5, 3, 0.4], [63.0, 4, 0.8], [73.0, 1, 0.9]]:
		var pillar := Art.standing("cave/pillar_%d" % data[1], at(data[0], 0.3), data[2], -10)
		pillar.modulate = Color(0.3, 0.52, 0.6, 0.5)
		add_child(pillar)
	# Crystals, a colour to each grotto, each with its glow.
	for data: Array in [[3.0, "cave/crystal_2", 0.55], [11.0, "cave/crystal_2", 0.4],
			[15.0, "mine/crystal_blue", 0.7], [23.5, "cave/crystal_1", 0.4], [38.0, "cave/crystal_1", 0.45],
			[48.0, "mine/crystal_purple", 0.65], [53.0, "cave/crystal_3", 0.4],
			[57.6, "mine/crystal_purple", 0.5], [65.0, "mine/crystal_orange", 0.6], [74.5, "cave/crystal_4", 0.6]]:
		var glow := Sprite2D.new()
		glow.texture = Art.tex("cave/glow")
		glow.position = at(data[0], 0.6)
		glow.scale = Vector2(1.8, 1.8)
		glow.modulate = Color(0.6, 0.85, 1.0, 0.5)
		glow.z_index = -8
		add_child(glow)
		add_child(Art.standing(data[1], at(data[0], -0.05), data[2], -6))


# The rock of the island around: over the grottoes, the walls between them, which
# also stop the cat, and the sea's side of it all.
func _build_rock() -> void:
	for roof: Vector3 in ROOFS:
		var from := at(roof.x, roof.z)
		add_child(CastleParts.box(Rect2(from.x, Art.GROUND_Y, (roof.y - roof.x) * T,
			from.y - Art.GROUND_Y), false))
	for column: int in ARCHES:
		var foot := at(column, ARCH_FOOT)
		add_child(CastleParts.box(Rect2(foot.x, Art.GROUND_Y, T, foot.y - Art.GROUND_Y), false))
	# Under the sand, over the western landing.
	add_child(CastleParts.box(Rect2(at(0.0, RIM), Vector2(2.0 * T, (RIM - ROCK_TOP) * T)), false))
	# Outside, under the sand. West of column 0 the wreck's own sand goes on.
	var outside := _drawing(-9, func() -> void: pass)
	outside.draw.connect(func() -> void:
		for column: int in range(1, WIDE + 9):
			if column < 2 or column >= WIDE:
				_block(outside, (origin + column) * T, Art.GROUND_Y + 30, 14.0 * T)
		# Under the rounded end of the wreck's sand, set in as it is.
		_block(outside, origin * T + 28, Art.GROUND_Y + 64, 14.0 * T)
		for column in range(1, 2):    # column 0 keeps the rounded end of the wreck's sand
			outside.draw_texture_rect(_art["sand_top"], Rect2((origin + column) * T, Art.GROUND_Y - 32, T, T),
				false))    # as the beach is
	var rock := _drawing(-5, func() -> void: pass)
	rock.draw.connect(func() -> void: _draw_rock(rock))


func _block(node: Node2D, x: float, y: float, tall: float) -> void:
	var tint := Color(0.78, 0.66, 0.52)
	var row := 0
	while row * T < tall - 1:
		var part := minf(T, tall - row * T)
		var stone := _stones[0 if posmod(int(x / T) * 5 + row * 3, 7) < 5 else 1]
		node.draw_texture_rect_region(stone, Rect2(x, y + row * T, T, part),
			Rect2(0, 0, stone.get_width(), stone.get_height() * part / T), tint.darkened(row * 0.03))
		row += 1


# The face of a wall of stone, where it meets the air: `air` is the side of it,
# -1 west and 1 east. A dark edge, a lit lip and its shade on what is behind.
func _face(node: Node2D, column: float, air: float, top: float, bottom: float) -> void:
	var x := (origin + column) * T
	var tall := bottom - top
	node.draw_polygon([Vector2(x, top), Vector2(x + air * 56, top), Vector2(x + air * 56, bottom),
		Vector2(x, bottom)], [Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55)])
	node.draw_rect(Rect2(x - air * 22 - 8, top, 16, tall), Color("c2a67e"))
	node.draw_rect(Rect2(x - air * 7 - 9, top, 18, tall), Color("1c100a"))


func _draw_rock(rock: Node2D) -> void:
	var dark := Color("23150f")
	# Over the grottoes, with a ragged under side.
	for roof: Vector3 in ROOFS + Array(ARCHES).map(func(column: int) -> Vector3:
			return Vector3(column, column + 1, ARCH_FOOT)):
		var under := at(0.0, roof.z).y
		for column in range(int(roof.x), int(roof.y)):
			_block(rock, (origin + column) * T, Art.GROUND_Y + 30, under - Art.GROUND_Y - 30)
		var x := (origin + roof.x) * T
		var right := (origin + roof.y) * T
		rock.draw_rect(Rect2(x, under - 7, right - x, 7), dark)
		var i := 0
		while x < right - 20:
			var long := 14.0 + (i * 37 % 29)
			rock.draw_colored_polygon(PackedVector2Array([Vector2(x, under - 1), Vector2(x + 26, under - 1),
				Vector2(x + 12, under + long * 0.7)]), dark)
			x += 34.0 + (i * 53 % 41)
			i += 1
	# The sides of the walls, where they meet the air.
	for column: int in ARCHES:
		for side: float in [-1.0, 1.0]:
			_face(rock, column + (side + 1.0) / 2.0, side, Art.GROUND_Y + 40, at(0.0, ARCH_FOOT).y)
	# The two ends of the cenote: over the landings, and down into the water.
	var landing := at(0.0, ROCK_TOP).y
	_face(rock, 2.0, 1.0, at(0.0, ROOFS[1].z).y, landing)
	_face(rock, WIDE, -1.0, at(0.0, ROOFS[3].z).y, landing)
	_face(rock, 0.0, 1.0, landing, landing + 600)
	_face(rock, WIDE, -1.0, landing, landing + 600)
	# The sand on top, on both sides of the well.
	for span: Vector2 in [Vector2(2, WELL.x), Vector2(WELL.y, WIDE + 9)]:
		for column in range(int(span.x), int(span.y)):
			rock.draw_texture_rect(_art["sand_top"], Rect2((origin + column) * T, Art.GROUND_Y - 32, T, T), false)


# The landings, the jetties, the ledges, and the bed of the water.
func _build_floors() -> void:
	# Its west end is a wall only under the sand, which one walks in by.
	add_child(CastleParts.box(Rect2(origin * T - 10, Art.GROUND_Y + 8, 20, 1400), false))
	_wall(WIDE)
	for landing: Vector3 in LANDINGS:
		add_child(CastleParts.box(Rect2(at(landing.x, landing.z),
			Vector2((landing.y - landing.x) * T, (landing.z - WATER + 0.6) * T)), false))
	var ledges: Array = DESCENT + LEVER_STEPS + PIECE_STEPS
	for jetty: Vector2 in JETTIES:
		ledges.append(Vector3(jetty.x, jetty.y, ROCK_TOP))
	for ledge: Vector3 in ledges:
		var body := CastleParts.box(Rect2(at(ledge.x, ledge.z), Vector2((ledge.y - ledge.x) * T, 20)), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)
	var floors := _drawing(-4, func() -> void: pass)
	floors.draw.connect(func() -> void:
		var bed := at(0.0, 0.0).y - 6
		for column in WIDE:
			var x := (origin + column) * T
			floors.draw_texture_rect(_art["top-edge-square"], Rect2(x, bed, T, T), false)
			for row in range(1, 6):
				floors.draw_texture_rect(_art["flat-color-square"], Rect2(x, bed + row * T, T, T), false)
		for landing: Vector3 in LANDINGS:
			var from := at(landing.x, landing.z) + Vector2(0, -6)
			var high := landing.z * T + 12
			var wide := (landing.y - landing.x) * T
			var count := ceili(wide / T)
			for i in count:
				var x := from.x + i * wide / count
				floors.draw_texture_rect(_art["flat-color-square"], Rect2(x, from.y + 30, wide / count, high - 30),
					false)
				floors.draw_texture_rect(_art["top-edge-square"], Rect2(x, from.y, wide / count, T), false)
			for side: float in [from.x, from.x + wide - 6]:
				floors.draw_rect(Rect2(side, from.y + 8, 6, high - 8), Color(0.07, 0.05, 0.05))
		for jetty: Vector2 in JETTIES:    # posts into the water
			for column: float in [jetty.x + 0.4, (jetty.x + jetty.y) / 2.0, jetty.y - 0.4]:
				var top := at(column, ROCK_TOP)
				floors.draw_rect(Rect2(top.x - 9, top.y + 8, 18, ROCK_TOP * T), Color("241407"))
				floors.draw_rect(Rect2(top.x - 5, top.y + 8, 10, ROCK_TOP * T), Color("7a4f26"))
		for ledge: Vector3 in ledges:
			var top := at(0.0, ledge.z).y - 6
			var span := ledge.y - ledge.x
			var count := ceili(span)
			var wide := span * T / count
			for i in count:
				var name := "platform-short"
				if i == 0:
					name = "platform-left-edge"
				elif i == count - 1:
					name = "platform-right-edge"
				floors.draw_texture_rect(_art[name], Rect2(at(ledge.x, 0.0).x + i * wide, top,
					wide, T * 0.6), false))


# Roots and leaves over the edges of the well, and what grows on the island.
func _build_wells() -> void:
	for data: Array in [[26.3, 3.2], [27.4, 1.6], [37.0, 2.2], [45.7, 2.6]]:
		var vine := Art.standing("jungle/vine_down", Vector2.ZERO, 0.5, -3)
		vine.scale = Vector2(0.4, data[1] * T / vine.texture.get_height())
		vine.position = Vector2((origin + data[0]) * T, Art.GROUND_Y + data[1] * T / 2.0 - 12)
		add_child(vine)
	for thing: Array in [["jungle/bush", 1.6, 0.5], ["jungle/bush_2", 6.8, 0.4],
			["jungle/bush_2", 11.6, 0.5], ["jungle/bush", 19.0, 0.4], ["jungle/bush_2", 24.6, 0.45],
			["jungle/bush", 47.4, 0.5], ["jungle/bush_2", 62.0, 0.5], ["jungle/bush_2", WIDE + 0.6, 0.5],
			["jungle/bush", WIDE + 3.6, 0.4]]:
		add_child(Art.standing(thing[0], Vector2((origin + thing[1]) * T, Art.GROUND_Y + 6), thing[2], -3))
	for palm: Vector2 in [Vector2(2.6, 3.6), Vector2(8.0, 3.0), Vector2(21.0, 3.8), Vector2(50.0, 2.8),
			Vector2(66.0, 3.6), Vector2(WIDE + 6.0, 3.0)]:
		IslesScenery.palm(self, Vector2((origin + palm.x) * T, Art.GROUND_Y), palm.y)


func _draw_stalactites() -> void:
	for i in STALACTITES.size():
		var state := stalactite(i)
		var point := at(STALACTITES[i], stalactite_point(i))
		var long := SPIKE * T
		if state == 3:    # growing back from the roof
			long *= (_beat(i, 0.0) - HANG - TREMBLE - FALL) / GROW
			point = at(STALACTITES[i], ROOFS[0].z) + Vector2(0, long)
		if state == 1:
			point.x += sin(_time * 55.0) * 3.0
			for side: float in [-14.0, 10.0]:    # and grit comes down from it
				var drop := fmod(_time * 1.7 + side, 1.0)
				_spikes.draw_circle(Vector2(point.x + side, at(0.0, ROOFS[0].z).y + drop * 190.0), 3.0,
					Color("d8c6a8"))
		var top := point - Vector2(0, long)
		var shape := PackedVector2Array([top + Vector2(-24, -4), top + Vector2(24, -4), top + Vector2(9, long * 0.55),
			point, top + Vector2(-11, long * 0.5)])
		_spikes.draw_colored_polygon(shape, Color("8d7a66"))
		_spikes.draw_colored_polygon(PackedVector2Array([top + Vector2(-20, -2), top + Vector2(-6, -2),
			point, top + Vector2(-11, long * 0.5)]), Color("a9967f"))
		shape.append(shape[0])
		_spikes.draw_polyline(shape, Color("23150f"), 5.0, true)


func _draw_gate() -> void:
	var picture: Texture2D = _art["portcullis"]
	var top := at(GATE - 0.5, ARCH_FOOT)
	var tall := at(0.0, 0.3).y - top.y
	var up := tall * _lifted * 0.86
	var part := 1.0 - up / tall
	_gate.draw_texture_rect_region(picture, Rect2(top.x, top.y, T, tall - up),
		Rect2(0, picture.get_height() * (1.0 - part), picture.get_width(), picture.get_height() * part),
		Color(1.4, 1.3, 1.2))


func _draw_water() -> void:
	var left := origin * T
	var right := (origin + WIDE) * T
	var top := at(0.0, WATER).y
	var points := PackedVector2Array()
	var x := left
	while x <= right:
		points.append(Vector2(x, top + sin(x * 0.045 + _time * 2.4) * 2.5))
		x += 32.0
	var line := points.duplicate()
	points.append(Vector2(right, at(0.0, 0.0).y + 600))
	points.append(Vector2(left, at(0.0, 0.0).y + 600))
	_water.draw_colored_polygon(points, Color(0.05, 0.75, 0.75, 0.42))
	_water.draw_polyline(line, Color(0.85, 1.0, 0.98, 0.85), 4.0, true)
