class_name QuestVillage
extends QuestPlace
## The third island of level 12: the monkeys' village, deep in the jungle, and an
## old Maya temple behind it. The chief, past the temple, has a piece of the map
## and will give it for eight bananas: on a roof, up the boughs, up where a
## springboard throws, beyond two vines, past a swinging board, and three in the
## temple: on a ledge over a hole, up in its loft, and down in the crypt before the
## idol. The way through the temple is shut by a stone gate: its lever is in the
## loft. Bananas taken stay taken. With the piece, the chief lends an airship.

const WIDE := 104
const PART := 2
const LANDS := [[3, 20, 0], [22, 34, 0], [36, 64, 0], [92, 104, 0]]    # between them, water, and the temple
const PIER := 3.2
const CHIEF := 96.4
const DOCK := 101.5           # where the chief's airship waits
const BANANAS := [Vector2(9.2, 2.45), Vector2(17.0, 4.2), Vector2(68.4, 5.1), Vector2(74.6, -2.75),
	Vector2(33.8, 5.25), Vector2(80.8, 2.05), Vector2(55.0, 8.75), Vector2(26.0, 6.65)]
## The temple. Its floor has two holes: one drops into the crypt, one leads out.
const TEMPLE := Vector2(64.5, 90.0)     # its walls: the west door, the gate
const HALL := [Vector2(64.0, 79.0), Vector2(82.0, 86.0), Vector2(88.8, 92.0)]
const CRYPT := Vector3(71.5, 90.5, -3.2)      # from, to, its floor
const ROOF := 7.2
const DOOR_TOP := 2.6
## Ledges: from, to, height. Up to the loft, and the one over the hole.
const LEDGES := [Vector3(75.5, 77.5, 1.55), Vector3(72.5, 74.5, 3.1), Vector3(65.0, 71.5, 4.65),
	Vector3(80.0, 81.6, 1.6), Vector3(86.0, 88.8, -1.6)]
const LEVER := Vector2(66.0, 4.65)
## Spikes that come up out of the floor: from, to, and when in their round.
const SPIKES := [Vector3(69.4, 71.0, 0.0), Vector3(83.0, 84.6, 1.5)]
const SPIKES_DOWN := 1.7
const SPIKES_WARN := 0.4
const SPIKES_UP := 0.9
const CRYPT_BAT := [77.4, -2.8, 77.4, -0.9, 2.4]
## Boards one can drop through: from, to, height.
const BOARDS := [Vector3(7.8, 10.8, 1.8), Vector3(13.0, 15.0, 1.8), Vector3(16.0, 18.0, 3.6),
	Vector3(24.8, 27.2, 6.0), Vector3(32.4, 35.2, 4.6), Vector3(42.5, 44.5, 1.9),
	Vector3(44.0, 47.4, 3.7), Vector3(52.4, 57.5, 8.1)]
const SWING := {"kind": "swing", "anchor": {"x": 20.8, "y": 8.6}, "length": 4.2,
	"arc": 0.62, "period": 3.4, "phase": 0.0, "w": 1.8}
const SPRING := Vector2(31.3, 0.0)
const VINES := [[49.4, 10.3, 4.3, 0.0], [51.6, 11.5, 4.0, 0.0]]
const MONKEY := [39.4, 4.3, 37.0, 41.8]    # column and height of its hand, its reach
const CRABS := [[24.8, 29.8, 0.0, "red"]]    # room to land before it, over the water
const COINS := [Vector2(11.5, 0.5), Vector2(12.5, 0.5), Vector2(14.0, 2.4), Vector2(25.5, 0.5),
	Vector2(29.0, 0.5), Vector2(33.0, 6.2), Vector2(45.7, 4.3), Vector2(50.0, 0.5),
	Vector2(52.0, 0.5), Vector2(53.3, 8.7), Vector2(56.8, 8.7), Vector2(57.0, 0.5),
	Vector2(67.0, 0.5), Vector2(73.0, 0.5), Vector2(69.8, 5.1), Vector2(73.5, 3.55), Vector2(83.0, -2.7),
	Vector2(85.0, -2.7), Vector2(87.4, -1.1)]
const CHIEF_SIZE := 0.9

var monkey: IslesMonkey
var spring: CastleParts.Spring
var board: CastleParts.Mover    # the swinging one
var taken: Array[bool] = []
var _bananas: Array[Node2D] = []
var _banana_art: Texture2D
var _piece: Node2D
var _chief_said := 0.0    # seconds till it speaks again
var clock := 0.0           # of the spikes
var lever: CastleParts.Lever
var gate_open := false
var crypt_bat: QuestBat
var _gate_body: StaticBody2D
var _lifted := 0.0
var _facade: Node2D        # the front of the temple, gone while one is inside
var _inside: Node2D
var _flames: Node2D
var _spikes: Node2D
var _art := {}


func _ready() -> void:
	_banana_art = Art.tex("pirate/monkey/banana")
	_build_land()
	_build_village()
	_build_temple()
	# A great bough for the vines to hang from, and its tree.
	var fork := at(VINES[1][0], VINES[1][1])
	var top := Vector2(54.2, 10.8)
	for ends: Array in [[at(VINES[0][0] - 0.6, VINES[0][1] - 0.3), fork], [fork, at(top.x, top.y)]]:
		add_child(IslesTreetops.Bough.new(ends[0], ends[1]))
	_trunk(top.x, top.y)
	for data: Array in VINES:
		var vine := IslesLiana.new(at(data[0], data[1]), data[2] * T, data[3])
		vine.z_index = -6
		add_child(vine)
		rigging.lianas.append(vine)
	board = CastleParts.Mover.new(_in_world(SWING))
	add_child(board)
	spring = CastleParts.Spring.new({"x": origin + SPRING.x, "h": SPRING.y, "kind": "up"})
	add_child(spring)
	var hand := at(MONKEY[0], MONKEY[1])
	add_child(IslesTreetops.Bough.new(hand + Vector2(-1.2 * T, 0), hand + Vector2(1.2 * T, 0)))
	_trunk(MONKEY[0] + 1.3, MONKEY[1] + 0.4)
	monkey = IslesMonkey.new(hand, Vector2(origin + MONKEY[2], origin + MONKEY[3]) * T, "coconut",
		func(_x: float) -> float: return Art.GROUND_Y)
	monkey.z_index = -1
	add_child(monkey)
	for data: Array in CRABS:
		_add_crab(data[0], data[1], data[2], data[3])
	for spot: Vector2 in BANANAS:
		var banana := _treasure(spot)
		var picture := Sprite2D.new()
		picture.texture = _banana_art
		picture.scale = Vector2(0.55, 0.55)
		banana.add_child(picture)
		_bananas.append(banana)
		taken.append(false)
	_piece = _map_piece(Vector2(CHIEF, 2.4), PART)
	_piece.visible = false
	_build_coins()


# A tree trunk, from the ground up to `height`.
func _trunk(column: float, height: float) -> void:
	var trunk := Art.standing("jungle/trunk_2", at(column, -0.1), 1.0, -12)
	trunk.scale = Vector2(0.4, height * T / trunk.texture.get_height())
	trunk.position.y = Art.surface_y(0.0) - height * T / 2.0 + 8
	add_child(trunk)


func coins() -> Array:
	return COINS


func arrival() -> Vector2:
	return at(1.2, 0.0)


## How many bananas are in the bag.
func count() -> int:
	return taken.count(true)


# The same swing, its anchor counted from the start of the world.
func _in_world(swing: Dictionary) -> Dictionary:
	var there := swing.duplicate(true)
	there.anchor.x += origin
	return there


func _physics_process(delta: float) -> void:
	rigging.step(delta)
	_bob_temple(delta)
	for banana in _bananas:
		_bob(banana)


func step(delta: float) -> void:
	super(delta)
	spring.step(cat, delta)
	rigging.work(cat, delta)
	monkey.step(delta, cat, catchable() and rigging.hanging == null)
	for i in _bananas.size():
		if not taken[i] and _reaches(_bananas[i]):
			taken[i] = true
			_bananas[i].visible = false
			Sound.play("coin")
			if count() == BANANAS.size():
				told.emit("QUEST_BANANAS")
	_deal(delta)
	clock += delta
	lever.step(cat)
	crypt_bat.step(delta)
	_spikes.queue_redraw()


# The chief: eight bananas for his piece of the map.
func _deal(delta: float) -> void:
	_chief_said -= delta
	if found or not cat.is_on_floor() or absf(cat.position.y - Art.GROUND_Y) > 10 \
			or absf(cat.position.x - at(CHIEF, 0.0).x) > 70:
		return
	if count() == BANANAS.size():
		_take_piece(_piece)
		told.emit("QUEST_LENT")
	elif _chief_said <= 0:
		_chief_said = 4.0
		told.emit("QUEST_CHIEF")


func hurts(body: Rect2) -> bool:
	if monkey.hits(body):
		monkey.gloat()
		told.emit("ISLES_HIT")
		return true
	if crypt_bat.hits(body):
		told.emit("QUEST_BAT")
		return true
	for i in SPIKES.size():
		var trap: Vector3 = SPIKES[i]
		if spikes_at(i) == 2 and Rect2(at(trap.x, 0.45), Vector2((trap.y - trap.x) * T, 0.45 * T)).intersects(body):
			told.emit("QUEST_SPIKES")
			return true
	return super(body)


# Firm land or a board, away from the crab and the coconuts.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if cat.held or rigging.hanging != null or monkey.guards(spot):
		return current
	var column := spot.x / T - origin
	var height := (Art.GROUND_Y - spot.y) / T
	if column > TEMPLE.x - 0.5 and column < TEMPLE.y + 0.5:    # any floor clear of the traps
		var trapped := SPIKES.any(func(trap: Vector3) -> bool:
			return absf(height) < 0.6 and column > trap.x - 0.8 and column < trap.y + 0.8)
		var bitten := height < -1.0 and absf(column - CRYPT_BAT[0]) < 1.5
		return current if trapped or bitten else spot
	if absf(height) < 0.1:
		for land: Array in LANDS:
			if column > land[0] + 0.5 and column < land[1] - 0.5:
				return super(spot, current)
		return current
	for plank: Vector3 in BOARDS:
		if column > plank.x + 0.3 and column < plank.y - 0.3 and absf(height - plank.z) < 0.1:
			return super(spot, current)
	return current


func reset() -> void:
	super()
	monkey.reset()
	crypt_bat.reset()
	clock = 0.0


## What the spikes of a trap do, `later` seconds from now: 0 down, 1 about to,
## 2 up.
func spikes_at(index: int, later := 0.0) -> int:
	var t := fposmod(clock + later + SPIKES[index].z, SPIKES_DOWN + SPIKES_WARN + SPIKES_UP)
	return 0 if t < SPIKES_DOWN else (1 if t < SPIKES_DOWN + SPIKES_WARN else 2)


func inside() -> bool:
	var column := cat.position.x / T - origin
	return column > TEMPLE.x - 0.6 and column < TEMPLE.y + 0.3


# The crypt is below ground: there is a floor to fall on.
func fell(spot: Vector2) -> bool:
	var column := spot.x / T - origin
	if column > CRYPT.x and column < CRYPT.y:
		return spot.y > Art.surface_y(CRYPT.z) + 60
	return super(spot)


# Down in the crypt, the view goes down with the cat.
func lowest_view() -> float:
	var column := cat.position.x / T - origin
	if column < CRYPT.x or column > CRYPT.y:
		return 360.0
	var deep := clampf((cat.position.y - Art.GROUND_Y) / (-CRYPT.z * T), 0.0, 1.0)
	return lerpf(360.0, Art.surface_y(CRYPT.z) - 220.0, deep)


func draw_bag(bag: Control, x: float) -> void:
	_icon(bag, _banana_art, Vector2(x + 24, 27), 40.0)
	bag.draw_string(ThemeDB.fallback_font, Vector2(x + 54, 40), "%d / %d" % [count(), BANANAS.size()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)


func _build_land() -> void:
	var sand := IslesScenery.Sand.new(LANDS, WIDE)
	sand.position.x = origin * T
	add_child(sand)
	IslesScenery.pier(self, origin, origin + PIER)
	IslesScenery.jungle(self, (origin + 3.5) * T, (origin + 19.5) * T, 1201)
	IslesScenery.jungle(self, (origin + 22.0) * T, (origin + 33.5) * T, 1202)
	IslesScenery.jungle(self, (origin + 36.5) * T, (origin + 63.5) * T, 1203)
	IslesScenery.jungle(self, (origin + 92.0) * T, (origin + 103.0) * T, 1204)
	for plank: Vector3 in BOARDS:
		_floor(plank.x, plank.y, plank.z)


func _build_village() -> void:
	# The chief's house, on stilts, and the others behind.
	add_child(IslesTreetops.Hut.new(at(7.8, 1.8), 3.0 * T, Art.GROUND_Y, 150.0, "window_round"))
	var house := IslesTreetops.Hut.new(at(92.6, 1.8), 3.0 * T, Art.GROUND_Y, 150.0, "window_square")
	house.z_index = -8
	add_child(house)
	for spot: Vector2 in [Vector2(42.6, 1.9), Vector2(54.0, 8.1)]:
		var hut := IslesTreetops.Hut.new(at(spot.x, spot.y), 3.0 * T, Art.GROUND_Y, 150.0,
			"window_square" if spot.y > 4 else "window_round")
		hut.modulate = Color(0.85, 0.85, 0.9)
		hut.z_index = -7
		add_child(hut)
	for palm: Vector2 in [Vector2(4.6, 3.8), Vector2(12.0, 4.4), Vector2(23.0, 3.5), Vector2(47.0, 4.0),
			Vector2(58.5, 3.6), Vector2(62.0, 4.6), Vector2(93.8, 4.2), Vector2(102.6, 3.6)]:
		IslesScenery.palm(self, at(palm.x, 0.0), palm.y)
	for thing: Array in [["jungle/bush", 4.4, 0.4], ["jungle/bush_2", 15.5, 0.4], ["jungle/flower_1", 18.8, 0.5],
			["pirate/rum", 29.8, 0.4], ["jungle/bush", 45.0, 0.45], ["jungle/rock_head", 58.0, 0.35],
			["jungle/stone_face", 61.6, 0.5], ["jungle/rock_head", 99.0, 0.3]]:
		add_child(Art.standing(thing[0], at(thing[1], 0.0) + Vector2(0, 6), thing[2], -4))
	# Posts holding the boards up.
	var posts := Node2D.new()
	posts.z_index = -7
	posts.draw.connect(func() -> void:
		for plank: Vector3 in BOARDS:
			for column: float in [plank.x + 0.25, plank.y - 0.25]:
				var top := at(column, plank.z)
				var high := Art.GROUND_Y - top.y - 10
				posts.draw_rect(Rect2(top.x - 8, top.y + 10, 16, high), Color("241407"))
				posts.draw_rect(Rect2(top.x - 4, top.y + 10, 8, high), Color("7a4f26")))
	add_child(posts)
	# The chief, sitting.
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "sit", "quest/chief_", 20, 12, true)
	var chief := AnimatedSprite2D.new()
	chief.sprite_frames = frames
	chief.scale = Vector2.ONE * CHIEF_SIZE
	chief.position = at(CHIEF, 0.0) + Vector2(31, -71) * CHIEF_SIZE
	chief.z_index = -2
	add_child(chief)
	chief.play("sit")


# The temple: floors, walls and gate, what is seen inside, and its stone front.
func _build_temple() -> void:
	for name: String in ["temple_wall", "temple_floor", "temple_door", "temple_door_up",
			"temple_gate", "temple_window", "temple_beam", "temple_lintel_01", "temple_lintel_02",
			"temple_lintel_03", "temple_idol", "temple_pillar", "temple_broken", "temple_web_01",
			"temple_web_02", "temple_spike", "pot_brown", "pot_green", "pot_yellow", "pot_grey", "torch_1", "torch_2",
			"torch_3", "torch_4", "torch_5"]:
		_art[name] = Art.tex("quest/" + name)
	_art["vine"] = Art.tex("jungle/vine_down")
	_art["leaves"] = Art.tex("jungle/ground_leaves")
	for span: Vector2 in HALL:
		add_child(CastleParts.box(Rect2(at(span.x, 0.0), Vector2((span.y - span.x) * T, 0.4 * T)), false))
	add_child(CastleParts.box(Rect2(at(CRYPT.x, CRYPT.z), Vector2((CRYPT.y - CRYPT.x) * T, T)), false))
	for side: float in [CRYPT.x - 0.4, CRYPT.y]:
		add_child(CastleParts.box(Rect2(at(side, -0.4), Vector2(0.4 * T, (-CRYPT.z - 0.4) * T)), false))
	for ledge: Vector3 in LEDGES:
		var body := CastleParts.box(Rect2(at(ledge.x, ledge.z), Vector2((ledge.y - ledge.x) * T, 20)), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)
	add_child(CastleParts.box(Rect2(at(TEMPLE.x, ROOF + 0.5), Vector2((TEMPLE.y - TEMPLE.x) * T, 0.5 * T)), false))
	for column: float in [TEMPLE.x, TEMPLE.y]:    # nothing gets over it
		add_child(CastleParts.box(Rect2((origin + column) * T - 16, -2400, 32,
			Art.surface_y(DOOR_TOP) + 2400), false))
	_gate_body = CastleParts.box(Rect2(at(TEMPLE.y - 0.2, DOOR_TOP), Vector2(0.4 * T, DOOR_TOP * T)), false)
	add_child(_gate_body)
	_inside = _layer(-8, _draw_inside)
	_flames = _layer(-7, _draw_flames)
	_layer(-2, _draw_stones)
	_spikes = _layer(1, _draw_spikes)
	_facade = _layer(6, _draw_facade)
	lever = CastleParts.Lever.new()
	lever.position = at(LEVER.x, LEVER.y)
	lever.pulled.connect(func() -> void:
		gate_open = true
		_gate_body.process_mode = Node.PROCESS_MODE_DISABLED
		Sound.play("gate")
		told.emit("QUEST_GATE_UP"))
	add_child(lever)
	crypt_bat = QuestBat.new(at(CRYPT_BAT[0], CRYPT_BAT[1]), at(CRYPT_BAT[2], CRYPT_BAT[3]), CRYPT_BAT[4], 0.0)
	add_child(crypt_bat)


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(func() -> void: painter.call(node))
	add_child(node)
	return node


func _bob_temple(delta: float) -> void:
	if cat == null:
		return
	var seen := 0.0 if inside() else 1.0
	_facade.modulate.a = move_toward(_facade.modulate.a, seen, delta * 3.5)
	_flames.queue_redraw()
	if gate_open and _lifted < 1.0:
		_lifted = move_toward(_lifted, 1.0, delta)
		_inside.queue_redraw()


func _span(from: float, to: float, top: float, bottom: float) -> Rect2:
	return Rect2(at(from, top), Vector2((to - from) * T, (top - bottom) * T))


# The carved wall of the pack over a rectangle, its stones at one size everywhere.
func _masonry(node: Node2D, rect: Rect2, tint: Color) -> void:
	var picture: Texture2D = _art["temple_wall"]
	var tile := Vector2(512, 384)
	var y := floorf(rect.position.y / tile.y) * tile.y
	while y < rect.end.y:
		var x := floorf(rect.position.x / tile.x) * tile.x
		while x < rect.end.x:
			var part := Rect2(Vector2(x, y), tile).intersection(rect)
			if part.has_area():
				node.draw_texture_rect_region(picture, part,
					Rect2((part.position - Vector2(x, y)) * picture.get_size() / tile,
					part.size * picture.get_size() / tile), tint)
			x += tile.x
		y += tile.y


# A picture standing at a spot of the temple, `high` tiles tall.
func _stand(node: Node2D, name: String, column: float, height: float, high: float, tint := Color.WHITE) -> void:
	var picture: Texture2D = _art[name]
	var size := picture.get_size() * (high * T / picture.get_height())
	node.draw_texture_rect(picture, Rect2(at(column, height) - Vector2(size.x / 2, size.y), size), false, tint)


# The same, hung from a spot.
func _hang(node: Node2D, name: String, column: float, height: float, high: float, tint := Color.WHITE) -> void:
	_stand(node, name, column, height - high, high, tint)


func _draw_inside(node: Node2D) -> void:
	var hall := _span(TEMPLE.x, TEMPLE.y, ROOF, 0.0)
	node.draw_rect(_span(TEMPLE.x - 0.5, TEMPLE.y + 2.0, -0.35, -9.0), Color("2a2013"))    # the earth under it
	_masonry(node, hall, Color(0.82, 0.76, 0.68))
	# The frieze along the foot of the wall.
	var frieze: Texture2D = _art["temple_floor"]
	var x := hall.position.x
	while x < hall.end.x:
		var wide := minf(384.0, hall.end.x - x)
		node.draw_texture_rect_region(frieze, Rect2(x, Art.GROUND_Y - 70, wide, 70),
			Rect2(0, 0, frieze.get_width() * wide / 384.0, frieze.get_height() * 0.19), Color(0.85, 0.8, 0.7))
		x += 384.0
	node.draw_rect(_span(CRYPT.x, CRYPT.y, 0.0, CRYPT.z), Color("16130c"))
	_masonry(node, _span(CRYPT.x, CRYPT.y, -0.4, CRYPT.z), Color(0.42, 0.4, 0.36))
	for column: float in [68.2, 77.6, 86.6]:
		_stand(node, "temple_window", column, 3.9, 2.0)
		_stand(node, "temple_beam", column + 0.1, 0.0, 4.6, Color(1, 1, 1, 0.7))
	for column: float in [66.0, 80.8, 88.4]:
		_stand(node, "temple_pillar", column, 0.0, ROOF, Color(0.78, 0.76, 0.7))
	_stand(node, "temple_door_up", 74.4, 0.0, 2.9, Color(0.9, 0.86, 0.8))
	_stand(node, "temple_broken", 79.0, 0.0, 2.4)
	for data: Array in [["pot_brown", 67.4], ["pot_green", 72.9], ["pot_yellow", 75.9], ["pot_grey", 85.6],
			["pot_brown", 89.2]]:
		_stand(node, data[0], data[1], 0.0, 0.85)
	for data: Array in [["temple_lintel_01", 67.6, 1.1], ["temple_lintel_02", 76.0, 1.0], ["temple_lintel_03", 83.0, 1.1]]:
		_hang(node, data[0], data[1], ROOF, data[2])
	for data: Array in [["temple_web_01", 65.1, 7.0], ["temple_web_02", 89.3, 7.0], ["temple_web_01", 72.2, -0.45],
			["temple_web_02", 89.9, -0.45]]:
		_hang(node, data[0], data[1], data[2], 1.1)
	# The idol of the crypt, and what lies about it.
	_stand(node, "temple_idol", 73.4, CRYPT.z, 2.2)
	_stand(node, "temple_broken", 89.0, CRYPT.z, 2.0, Color(0.8, 0.8, 0.75))
	for data: Array in [["pot_brown", 78.9], ["pot_grey", 79.6], ["pot_yellow", 83.6]]:
		_stand(node, data[0], data[1], CRYPT.z, 0.75)
	# The stone gate, sliding up into the wall.
	var picture: Texture2D = _art["temple_gate"]
	var part := 1.0 - _lifted * 0.9
	var gate := Rect2(at(TEMPLE.y - 0.65, DOOR_TOP), Vector2(1.3 * T, DOOR_TOP * T * part))
	node.draw_texture_rect_region(picture, gate, Rect2(0, picture.get_height() * (1.0 - part),
		picture.get_width(), picture.get_height() * part))


# Torches: by the door, along the hall, about the idol.
func _draw_flames(node: Node2D) -> void:
	for data: Array in [[70.6, 1.0], [83.8, 1.0], [70.0, 5.3], [72.0, -2.5], [75.0, -2.5], [84.6, -2.5]]:
		var frame := 1 + int(_time * 10.0 + data[0]) % 5
		_stand(node, "torch_%d" % frame, data[0], data[1], 1.8)


# Floors and ledges, seen whether one is in or out.
func _draw_stones(node: Node2D) -> void:
	# What fell before its doors stays behind the cat.
	_stand(node, "temple_idol", 62.6, 0.0, 2.3)
	_stand(node, "temple_broken", 92.2, 0.0, 2.6)
	var olive := Color(0.62, 0.66, 0.5)
	var slabs: Array[Rect2] = []
	for span: Vector2 in HALL:
		slabs.append(_span(span.x, span.y, 0.0, -0.4))
	for ledge: Vector3 in LEDGES:
		slabs.append(_span(ledge.x, ledge.y, ledge.z, ledge.z - 0.34))
	slabs.append(_span(CRYPT.x - 0.4, CRYPT.y + 0.4, CRYPT.z, CRYPT.z - 1.0))
	for slab: Rect2 in slabs:
		_masonry(node, slab, olive)
		node.draw_rect(Rect2(slab.position, Vector2(slab.size.x, 7)), Color("c9bd7e"))
		node.draw_rect(slab, Color("241f10"), false, 4.0)


func _draw_spikes(node: Node2D) -> void:
	var picture: Texture2D = _art["temple_spike"]
	var wide := 22.0
	for i in SPIKES.size():
		var trap: Vector3 = SPIKES[i]
		var state := spikes_at(i)
		var high: float = [9.0, 17.0, 50.0][state]
		var x := at(trap.x, 0.0).x
		while x < at(trap.y, 0.0).x - wide:
			var shake := sin(_time * 50.0 + x) * 2.5 if state == 1 else 0.0
			# The pack's points hang from a ceiling: these are turned about.
			node.draw_set_transform(Vector2(x + shake, Art.GROUND_Y), 0.0, Vector2(1, -1))
			node.draw_texture_rect_region(picture, Rect2(0, 0, wide, high), Rect2(0,
				picture.get_height() * (1.0 - high / 50.0), picture.get_width(), picture.get_height() * high / 50.0))
			x += 26.0
	node.draw_set_transform(Vector2.ZERO)


# The stepped front, over the whole of it, and the earth over the crypt.
func _draw_facade(node: Node2D) -> void:
	var stone := Color(0.8, 0.78, 0.6)
	_masonry(node, _span(CRYPT.x - 0.4, CRYPT.y + 0.4, -0.4, CRYPT.z), Color(0.36, 0.34, 0.26))
	# The tiers, each narrower than the one under it. Its doors stay open at the foot.
	var tiers := [[65.7, 89.0, DOOR_TOP, -0.0], [63.6, 91.0, 3.4, DOOR_TOP], [66.0, 88.6, 5.6, 3.4],
		[69.5, 85.0, 7.8, 5.6], [73.5, 81.0, 9.8, 7.8]]
	for i in tiers.size():
		var tier: Array = tiers[i]
		var rect := _span(tier[0], tier[1], tier[2], tier[3])
		_masonry(node, rect, stone.darkened(0.07 * (i % 2)))
		node.draw_rect(rect, Color("241f10"), false, 5.0)
	for i in range(1, tiers.size()):    # a carved ledge along the top of each
		var tier: Array = tiers[i]
		var lip := _span(tier[0] - 0.25, tier[1] + 0.25, tier[2], tier[2] - 0.3)
		_masonry(node, lip, Color(0.66, 0.68, 0.5))
		node.draw_rect(lip, Color("241f10"), false, 4.0)
		var x: float = tier[0] + 1.6
		while x < tier[1] - 1.6:
			_hang(node, "temple_lintel_0%d" % (1 + int(x) % 3), x, tier[2] - 0.28, 0.55, Color(1, 1, 1, 0.95))
			x += 4.3
	# The stair up to the shrine.
	for i in 9:
		var step := _span(75.2 - i * 0.2, 79.3 + i * 0.2, 7.8 - i * 0.6, 7.8 - i * 0.6 - 0.25)
		node.draw_rect(step, Color("8a7c4c"))
		node.draw_rect(step, Color("241f10"), false, 3.0)
	_stand(node, "temple_door_up", 77.25, 7.8, 2.0)
	_stand(node, "temple_door", 65.3, 0.0, 3.3)
	_stand(node, "temple_door", 89.5, 0.0, 3.3)
	for column: float in [68.4, 86.2]:
		_stand(node, "temple_window", column, 3.55, 1.75)
	for column: float in [71.8, 82.8]:
		_stand(node, "temple_idol", column, 5.6, 1.6)
	for data: Array in [[64.6, 3.4, 2.4], [70.0, 7.8, 1.7], [73.0, 5.6, 1.4], [80.6, 9.8, 2.4], [87.4, 5.6, 2.6],
			[90.6, 3.4, 1.8], [84.0, 3.4, 1.1]]:
		var vine: Texture2D = _art["vine"]
		var size := Vector2(T * 0.55, data[2] * T)
		node.draw_texture_rect(vine, Rect2(at(data[0], data[1]) - Vector2(size.x / 2, 8), size), false)
	for spot: Vector2 in [Vector2(67.0, 5.6), Vector2(74.4, 9.8), Vector2(83.5, 7.8), Vector2(88.0, 5.6)]:
		_stand(node, "leaves", spot.x, spot.y - 0.08, 0.6)
