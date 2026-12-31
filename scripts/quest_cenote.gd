class_name QuestCenote
extends QuestPlace
## The second island of level 12: a cenote, a deep well of turquoise water, and
## the grottoes that lead off it. The mine cart comes out on a shelf at the foot
## of the well, where a rowing boat lies (see QuestBoat). East from there, under
## arches of rock: a grotto whose stalactites fall; a tall one shut by a gate,
## its lever up on the ledges; a low one of bats, to duck under; and a second well,
## where two vines swing up to the piece of the map and the flying taxi waits.

const WIDE := 76
const PART := 1
## The floor of the water, in tiles under the ground: all heights here are from it.
const BASE := -9.7
const WATER := 1.0
const DECK := 1.25                # where the cat sits, in the boat
const ROCK_TOP := 1.7             # the shelf where the cart stops, and the landings
const LANDINGS := [Vector2(0.0, 5.0), Vector2(29.0, 31.0), Vector2(57.4, 59.2)]
const MOORINGS := [5.9, 31.9, 60.1]    # the boat's, by each landing
const DEEP := 40.0                # pixels of water over its paws, and the cat is lost
## The walls between the grottoes, one column thick, from the sky down to an arch.
const ARCHES := [11, 27, 43, 55]
const ARCH_FOOT := 3.2
## The roofs: from, to, height. The two wells have none: they are open to the sky.
const ROOFS := [Vector3(12, 27, 5.6), Vector3(28, 43, 8.6), Vector3(44, 55, 4.6)]
const STALACTITES := [16.0, 20.0, 24.0]
const HANG := 1.6                 # seconds a stalactite hangs quiet
const TREMBLE := 0.6
const FALL := 0.8
const GROW := 0.5
const ROUND := HANG + TREMBLE + FALL + GROW
const SPIKE := 0.95               # its length, in tiles
## The ledges of the gated grotto, up to the lever: from, to, height.
const STEPS := [Vector3(31.8, 34.4, 3.1), Vector3(35.0, 37.4, 4.5), Vector3(38.0, 40.8, 5.9)]
const LEVER := 39.8
const GATE := 43.5
const LEDGE := Vector3(59.6, 64.0, 3.1)     # from, to, height: the last well
const HIGH := Vector3(69.1, 76.0, 7.5)      # and where the vines lead
const VINES := [[66.1, 9.7, 4.3, 0.0], [68.3, 10.9, 4.0, 0.0]]
const PIECE := Vector2(70.4, 8.3)
const TAXI := 72.6                # the column on the high ledge where the taxi takes one
## The bats: from and to (column and height), seconds there and back, and when.
const BATS := [[46.0, 2.05, 49.4, 2.05, 2.6, 0.0], [50.4, 2.05, 53.8, 2.05, 3.0, 0.4]]
const COINS := [Vector2(8.6, 1.9), Vector2(10.0, 1.9), Vector2(14.0, 1.9), Vector2(18.0, 1.9),
	Vector2(22.0, 1.9), Vector2(26.0, 1.9), Vector2(33.0, 3.6), Vector2(36.2, 5.0),
	Vector2(38.8, 6.4), Vector2(48.0, 1.6), Vector2(52.0, 1.6), Vector2(62.0, 3.6),
	Vector2(73.8, 8.0), Vector2(75.0, 8.0)]

var boat: QuestBoat
var bats: Array[QuestBat] = []
var clock := 0.0          # of the stalactites
var gate_open := false
var reached := 0          # the last landing the boat has got to
var lever: CastleParts.Lever
var _lifted := 0.0        # the gate: 0 shut, 1 up
var _piece: Node2D
var _water: Node2D
var _spikes: Node2D
var _gate: Node2D
var _gate_body: StaticBody2D
var _art := {}


func _ready() -> void:
	for name: String in ["mine/rock_center_01", "mine/rock_center_04", "cave/platform-short",
			"cave/platform-left-edge", "cave/platform-right-edge", "cave/top-edge-square",
			"cave/flat-color-square", "pirate/sand/sand_top", "castle/portcullis"]:
		_art[name.get_file()] = Art.tex(name)
	_build_backs()
	_build_rock()
	_build_floors()
	_build_wells()
	# A bough reaching out from the rim, that the vines hang from.
	var fork := at(VINES[1][0], VINES[1][1])
	for ends: Array in [[at(VINES[0][0] - 0.6, VINES[0][1] - 0.2), fork], [fork, at(WIDE + 0.4, 9.9)]]:
		var bough := IslesTreetops.Bough.new(ends[0], ends[1])
		bough.z_index = -7
		add_child(bough)
	for data: Array in VINES:
		var vine := IslesLiana.new(at(data[0], data[1]), data[2] * T, data[3])
		vine.z_index = -4
		add_child(vine)
		rigging.lianas.append(vine)
	for data: Array in BATS:
		var bat := QuestBat.new(at(data[0], data[1]), at(data[2], data[3]), data[4], data[5])
		add_child(bat)
		bats.append(bat)
	_spikes = _drawing(1, _draw_stalactites)
	_gate = _drawing(1, _draw_gate)
	_gate_body = CastleParts.box(Rect2(at(GATE - 0.2, ARCH_FOOT), Vector2(0.4 * T, (ARCH_FOOT - 0.4) * T)), false)
	add_child(_gate_body)
	lever = CastleParts.Lever.new()
	lever.position = at(LEVER, STEPS[2].z)
	lever.pulled.connect(_open_gate)
	add_child(lever)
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
	return at(2.0, ROCK_TOP)


func lowest_view() -> float:
	return at(0.0, 0.0).y - 200.0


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
	var column := boat.position.x / T - origin
	reached = maxi(reached, 2 if column >= MOORINGS[2] - 1.0 else (1 if column >= MOORINGS[1] - 1.0 else 0))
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
	boat.from_x = at(MOORINGS[0], 0.0).x
	boat.to_x = at(74.6, 0.0).x if _lifted > 0.8 else at(GATE - 0.9, 0.0).x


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
	if rigging.hanging != null:
		return "ISLES_LIANA"
	if not boat.aboard:
		return ""
	var column := boat.position.x / T - origin
	if not gate_open and column > GATE - 4.0:
		return "QUEST_GATE"
	if column > 43.0 and column < 55.0:
		return "QUEST_DUCK"
	return "QUEST_BOAT" if column < 12.0 else ""


# Any stone underfoot is a place to come back to: the water never moves.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	return current if rigging.hanging != null or boat.aboard else spot


## After a death: the boat waits at the last landing it got to, and so does the
## cat, unless it stood further on.
func reset() -> void:
	super()
	boat.leave(cat)
	boat.moor(at(MOORINGS[reached], 0.0).x)
	clock = 0.0
	for bat in bats:
		bat.reset()
	var landing: Vector2 = LANDINGS[reached]
	if cat.position.x < at(landing.x, 0.0).x:
		cat.respawn(at((landing.x + landing.y) / 2.0, ROCK_TOP))


func _physics_process(delta: float) -> void:
	rigging.step(delta)
	_bob(_piece)
	_water.queue_redraw()


func _drawing(z: int, how: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(how)
	add_child(node)
	return node


# Behind: each grotto its own colour, the sun in the wells, pillars and crystals.
func _build_backs() -> void:
	var back := _drawing(-12, func() -> void: pass)
	var bottom := at(0.0, 0.0).y + 600
	var rooms := [[0, 11, Color("4d7f86")], [11, 27, Color("243f66")], [27, 43, Color("2c5446")],
		[43, 55, Color("3a2650")], [55, WIDE, Color("4d7f86")]]
	back.draw.connect(func() -> void:
		var low := Color("0c1c24")
		for room: Array in rooms:
			var left: float = (origin + room[0]) * T
			var right: float = (origin + room[1]) * T
			var high: Color = room[2]
			back.draw_polygon([Vector2(left, Art.GROUND_Y - 4), Vector2(right, Art.GROUND_Y - 4),
				Vector2(right, bottom), Vector2(left, bottom)], [high, high, low, low])
		# The sun through the two mouths.
		for beam: Array in [[2.0, 2.6, 0.6], [6.5, 1.6, 1.2], [58.0, 3.0, 1.0], [66.0, 2.4, 2.0],
				[72.0, 1.8, -1.5]]:
			var x: float = (origin + beam[0]) * T
			var foot := at(0.0, WATER).y
			back.draw_polygon([Vector2(x, Art.GROUND_Y - 4), Vector2(x + beam[1] * T, Art.GROUND_Y - 4),
				Vector2(x + (beam[1] + beam[2] + 0.8) * T, foot), Vector2(x + (beam[2] - 0.8) * T, foot)],
				[Color(1.0, 0.97, 0.8, 0.24), Color(1.0, 0.97, 0.8, 0.24), Color(1.0, 0.97, 0.8, 0.0),
				Color(1.0, 0.97, 0.8, 0.0)]))
	for data: Array in [[2.5, 1, 0.75], [8.0, 3, 0.6], [15.0, 2, 0.55], [21.5, 4, 0.5], [33.0, 5, 0.85],
			[40.0, 1, 0.7], [47.0, 2, 0.45], [52.5, 3, 0.4], [62.0, 4, 0.8], [70.0, 1, 0.9]]:
		var pillar := Art.standing("cave/pillar_%d" % data[1], at(data[0], 0.3), data[2], -11)
		pillar.modulate = Color(0.3, 0.52, 0.6, 0.5)
		add_child(pillar)
	# Crystals, a colour to each grotto, each with its glow.
	for data: Array in [[13.0, "cave/crystal_1", 0.5], [18.0, "mine/crystal_blue", 0.7],
			[25.4, "cave/crystal_1", 0.4], [29.6, "cave/crystal_2", 0.45], [37.0, "cave/crystal_2", 0.6],
			[45.0, "mine/crystal_purple", 0.65], [50.0, "cave/crystal_3", 0.4],
			[54.2, "mine/crystal_purple", 0.5], [65.0, "mine/crystal_orange", 0.6], [74.5, "cave/crystal_4", 0.6]]:
		var glow := Sprite2D.new()
		glow.texture = Art.tex("cave/glow")
		glow.position = at(data[0], 0.6)
		glow.scale = Vector2(1.8, 1.8)
		glow.modulate = Color(0.6, 0.85, 1.0, 0.5)
		glow.z_index = -8
		add_child(glow)
		add_child(Art.standing(data[1], at(data[0], -0.05), data[2], -6))


# The rock of the island around: outside the wells, over the grottoes, and the
# walls between them, which also stop the cat.
func _build_rock() -> void:
	for roof: Vector3 in ROOFS:
		var from := at(roof.x, roof.z)
		add_child(CastleParts.box(Rect2(from.x, Art.GROUND_Y, (roof.y - roof.x) * T,
			from.y - Art.GROUND_Y), false))
	for column: int in ARCHES:
		var foot := at(column, ARCH_FOOT)
		add_child(CastleParts.box(Rect2(foot.x, Art.GROUND_Y, T, foot.y - Art.GROUND_Y), false))
	var rock := _drawing(-5, func() -> void: pass)
	rock.draw.connect(func() -> void: _draw_rock(rock))


func _draw_rock(rock: Node2D) -> void:
	var stone: Texture2D = _art["rock_center_01"]
	var other: Texture2D = _art["rock_center_04"]
	var tint := Color(0.66, 0.56, 0.46)
	var dark := Color("23150f")
	var block := func(x: float, y: float, tall: float) -> void:
		var row := 0
		while row * T < tall - 1:
			var part := minf(T, tall - row * T)
			rock.draw_texture_rect_region(stone if (int(x / T) + row) % 3 else other,
				Rect2(x, y + row * T, T, part), Rect2(0, 0, 256, 256 * part / T),
				tint.darkened(row * 0.035))
			row += 1
	# Outside the wells, under the sand. The cart's tunnel is cut through it.
	for column: int in range(-10, WIDE + 9):
		if column < 0 or column >= WIDE:
			block.call((origin + column) * T, Art.GROUND_Y + 2 * T, 13.0 * T)
	# Over the grottoes, with a ragged under side.
	for roof: Vector3 in ROOFS + Array(ARCHES).map(func(column: int) -> Vector3:
			return Vector3(column, column + 1, ARCH_FOOT)):
		var under := at(0.0, roof.z).y
		for column in range(int(roof.x), int(roof.y)):
			var x := (origin + column) * T
			block.call(x, Art.GROUND_Y + 40, under - Art.GROUND_Y - 40)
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
	# The sides of the walls and roofs, where they meet the air.
	for column: int in ARCHES:
		for side: float in [0.0, 1.0]:
			rock.draw_rect(Rect2((origin + column + side) * T - 4, Art.GROUND_Y + 40, 8,
				at(0.0, ARCH_FOOT).y - Art.GROUND_Y - 40), dark)
	for side: float in [0.0, float(WIDE)]:
		rock.draw_rect(Rect2((origin + side) * T - 7, Art.GROUND_Y, 14, at(0.0, 0.0).y - Art.GROUND_Y + 600),
			dark)
	# The sand on top, over the grottoes and beside the wells.
	for span: Vector2 in [Vector2(-10, 0), Vector2(11, 56), Vector2(WIDE, WIDE + 9)]:
		for column in range(int(span.x), int(span.y)):
			rock.draw_texture_rect(_art["sand_top"], Rect2((origin + column) * T, Art.GROUND_Y - 6, T, T), false)


# The landings, the ledges, and the bed of the water.
func _build_floors() -> void:
	_wall(0.0)
	_wall(WIDE)
	for landing: Vector2 in LANDINGS:
		add_child(CastleParts.box(Rect2(at(landing.x, ROCK_TOP),
			Vector2((landing.y - landing.x) * T, (ROCK_TOP - WATER + 0.6) * T)), false))
	for ledge: Vector3 in STEPS + [LEDGE, HIGH]:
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
		for landing: Vector2 in LANDINGS:
			var from := at(landing.x, ROCK_TOP) + Vector2(0, -6)
			var high := ROCK_TOP * T + 12
			var wide := (landing.y - landing.x) * T
			var count := ceili(wide / T)
			for i in count:
				var x := from.x + i * wide / count
				floors.draw_texture_rect(_art["flat-color-square"], Rect2(x, from.y + 30, wide / count, high - 30),
					false)
				floors.draw_texture_rect(_art["top-edge-square"], Rect2(x, from.y, wide / count, T), false)
			for side: float in [from.x, from.x + wide - 6]:
				floors.draw_rect(Rect2(side, from.y + 8, 6, high - 8), Color(0.07, 0.05, 0.05))
		for ledge: Vector3 in STEPS + [LEDGE, HIGH]:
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


# Roots and leaves around the two mouths, and what grows on the island.
func _build_wells() -> void:
	for data: Array in [[0.3, 2.6], [1.6, 1.7], [10.4, 2.2], [56.6, 2.4], [74.4, 1.6], [75.6, 3.0]]:
		var vine := Art.standing("jungle/vine_down", Vector2.ZERO, 0.5, -3)
		vine.scale = Vector2(0.4, data[1] * T / vine.texture.get_height())
		vine.position = Vector2((origin + data[0]) * T, Art.GROUND_Y + data[1] * T / 2.0 - 12)
		add_child(vine)
	for thing: Array in [["jungle/bush", -0.6, 0.5], ["jungle/bush_2", -3.4, 0.4],
			["jungle/bush_2", 11.6, 0.5], ["jungle/bush", 19.0, 0.4], ["jungle/bush_2", 31.0, 0.45],
			["jungle/bush", 42.0, 0.5], ["jungle/bush_2", 54.4, 0.5], ["jungle/bush_2", WIDE + 0.6, 0.5],
			["jungle/bush", WIDE + 3.6, 0.4]]:
		add_child(Art.standing(thing[0], Vector2((origin + thing[1]) * T, Art.GROUND_Y + 6), thing[2], -3))
	for palm: Vector2 in [Vector2(-6.0, 3.6), Vector2(15.0, 3.0), Vector2(36.0, 3.8), Vector2(49.0, 2.8),
			Vector2(WIDE + 6.0, 3.0)]:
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
