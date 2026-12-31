class_name QuestWreck
extends QuestPlace
## The first island of level 12: a navy ship run aground and broken in two. Its
## captain's piece of the map is in the cabin, at the stern, which is locked. The
## key is up in a crow's nest: from the fore deck to a yard, over the break by two
## ropes of the rigging, and up. The cabin is by the stern's deck; through it, one
## drops to the sand where the mine cart waits. The only way back over the break is
## the ship's cannon. Crabs walk the beach and the stern.

const WIDE := 58
const PART := 0
## The sand and the rocks, from, to and height of the top; between them, water.
const LANDS := [[3, 9, 0], [11, 13, 0], [15, 24, 0], [24, 28, 1], [57, 65, 0]]
const PIER := 3.2                  # planks from the left end
const CART := 61.0                 # where the cart waits
const DECK := 2.0
const DECKS := [Vector2(28.0, 36.0), Vector2(43.0, 57.4)]    # fore, and stern
const END := 57.4
## Boards up in the masts: from, to, height.
const YARDS := [Vector3(29.8, 33.2, 3.7), Vector3(38.2, 44.2, 8.1), Vector3(45.0, 47.0, 9.6)]
## The ropes over the break: column and height they are tied at, length, and when
## in the swing.
const ROPES := [[35.2, 10.3, 4.3, 0.0], [37.4, 11.5, 4.0, 0.0]]
## How far the broken edge of the hull strays, down its height, of its width.
const TORN := [0.004, 0.015, -0.006, 0.002, -0.013, -0.003, 0.012, 0.007, -0.01, 0.005, -0.004]
const CANNON := 43.9               # it fires west, to the fore deck
const DOOR := 51.0
const ROOF := 5.0                  # of the cabin
const KEY := Vector2(46.1, 10.4)
const PIECE := Vector2(54.6, 2.8)
const CRABS := [[16.5, 21.0, 0.0, "red"], [47.4, 49.2, DECK, "blue"]]
const COINS := [Vector2(5.0, 0.5), Vector2(6.0, 0.5), Vector2(7.0, 0.5), Vector2(10.0, 1.4),
	Vector2(14.0, 1.4), Vector2(18.5, 0.5), Vector2(20.0, 0.5), Vector2(25.0, 1.5),
	Vector2(26.5, 1.5), Vector2(29.0, 2.5), Vector2(34.5, 2.5), Vector2(31.0, 4.2),
	Vector2(39.5, 8.6), Vector2(41.0, 8.6), Vector2(42.5, 8.6), Vector2(47.3, 2.5),
	Vector2(52.5, 2.5), Vector2(53.5, 2.5), Vector2(56.2, 2.5)]

var cannon: CastleParts.Cannon
var has_key := false
var open := false        # the cabin
var _key: Node2D
var _key_art: Texture2D
var _piece: Node2D
var _door: StaticBody2D
var _door_art: Sprite2D
var _locked_said := 0.0  # seconds till it is said again


func _ready() -> void:
	_build_shore()
	_build_wreck()
	_build_cabin()
	for data: Array in ROPES:
		var rope := IslesLiana.new(at(data[0], data[1]), data[2] * T, data[3])
		rope.z_index = -6
		rope.rigging = true
		add_child(rope)
		rigging.lianas.append(rope)
	cannon = CastleParts.Cannon.new()
	cannon.folder = "jungle"
	cannon.position = at(CANNON, DECK)
	cannon.dir = -1.0
	cannon.speed = 1650.0
	cannon.low = 35.0
	cannon.high = 55.0
	add_child(cannon)
	for data: Array in CRABS:
		_add_crab(data[0], data[1], data[2], data[3])
	_key = _treasure(KEY)
	_key_art = Art.tex("jungle/key_gold")
	var key := Sprite2D.new()
	key.texture = _key_art
	key.scale = Vector2.ONE * (70.0 / maxf(key.texture.get_width(), key.texture.get_height()))
	_key.add_child(key)
	_piece = _map_piece(PIECE, PART)
	_build_coins()


func coins() -> Array:
	return COINS


func arrival() -> Vector2:
	return at(5.0, 0.0)


# The pier, the sand, the rocks and what grows there.
func _build_shore() -> void:
	var sand := IslesScenery.Sand.new(LANDS, LANDS.back()[1] + 1)
	sand.position.x = origin * T
	add_child(sand)
	IslesScenery.pier(self, origin, origin + PIER)
	for palm: Vector2 in [Vector2(4.0, 3.6), Vector2(16.0, 4.2), Vector2(23.0, 3.4)]:
		IslesScenery.palm(self, at(palm.x, 0.0), palm.y)
	IslesScenery.flag(self, at(8.0, 0.0))
	for thing: Array in [["jungle/bush", 5.5, 0.4], ["jungle/rock_3", 12.0, 0.4],
			["pirate/anchor_old", 19.5, 0.45], ["jungle/bush_2", 21.0, 0.4],
			["jungle/rock_head", 23.0, 0.35], ["jungle/rock_4", 26.8, 0.5]]:
		var height := IslesScenery.Sand.height(LANDS, floori(thing[1]))
		add_child(Art.standing(thing[0], at(thing[1], height) + Vector2(0, 6), thing[2], -4))


# The hull in pieces, its masts, what is left of the sails, and the boards to
# climb.
func _build_wreck() -> void:
	# From and to of the hull's picture, the column it starts at, how it leans.
	_hull_piece(0.0, 0.5, 26.2, -0.03)
	_hull_piece(0.3, 1.0, 43.0, 0.01)
	for deck: Vector2 in DECKS:
		var rect := Rect2(at(deck.x, DECK), Vector2((deck.y - deck.x) * T, 5 * T))
		add_child(CastleParts.box(rect, false))
		var boards := JungleParts.planks(rect.size.x)
		boards.position = rect.position
		boards.z_index = -3
		add_child(boards)
	# The cabin is open at its far end: but not the air above it.
	add_child(CastleParts.box(Rect2((origin + END) * T - 10, -2400, 20, Art.surface_y(ROOF) + 2400),
		false))
	_sea_in_front(28.0, END)

	_mast("quest/mast_left", 31.5, 9.9)
	_mast("quest/mast_right", 43.4, 12.1)
	for sail: Array in [["quest/sail_big", 30.4, 6.4, 0.75, 0.12], ["quest/sail_small", 44.2, 6.2, 0.9, -0.2],
			["quest/sail_front", 36.4, 2.0, 0.8, 0.5]]:
		var cloth := _sprite(sail[0], at(sail[1], sail[2]), sail[3], -8)
		cloth.rotation = sail[4]
		cloth.self_modulate = Color(0.86, 0.84, 0.76)
	# The stay the ropes hang from, from one masthead to the other.
	var stay := Node2D.new()
	stay.z_index = -7
	var points := PackedVector2Array([at(31.5, 9.7)])
	for data: Array in ROPES:
		points.append(at(data[0], data[1]))
	points.append(at(43.4, 11.9))
	stay.draw.connect(func() -> void:
		stay.draw_polyline(points, CastleParts.DARK, 14, true)
		stay.draw_polyline(points, CastleParts.ROPE, 7, true))
	add_child(stay)
	var nest: Vector3 = YARDS.back()
	var lines := Node2D.new()
	lines.z_index = -5
	lines.draw.connect(func() -> void:
		for column: float in [nest.x + 0.15, nest.y - 0.15]:
			lines.draw_line(at(column, nest.z), at(43.4, 11.9), CastleParts.DARK, 8, true)
			lines.draw_line(at(column, nest.z), at(43.4, 11.9), CastleParts.ROPE, 3, true))
	add_child(lines)
	for yard: Vector3 in YARDS:
		_floor(yard.x, yard.y, yard.z)


# A piece of the hull: that part of its picture, broken off along a jagged line,
# its rail at the height of the decks.
func _hull_piece(from: float, to: float, column: float, lean: float) -> void:
	var picture := Art.tex("quest/hull")
	var whole := picture.get_size()
	var size := 20.0 * T / whole.x    # as long as the cat's own ship
	var outline := PackedVector2Array()
	# Down its right side and up its left one: torn where the ship broke.
	for side: Array in [[to, range(0, 11)], [from, range(10, -1, -1)]]:
		for i: int in side[1]:
			var torn: float = 0.0 if side[0] <= 0.0 or side[0] >= 1.0 else TORN[i]
			outline.append(Vector2((side[0] + torn) * whole.x, i / 10.0 * whole.y))
	var piece := Polygon2D.new()
	piece.texture = picture
	piece.uv = outline
	var moved := PackedVector2Array()
	for point in outline:
		moved.append(point - Vector2(from * whole.x, 0))
	piece.polygon = moved
	piece.scale = Vector2(size, size)
	piece.position = at(column, DECK) - Vector2(0, 0.49 * whole.y * size)
	piece.rotation = lean
	piece.z_index = -6
	add_child(piece)


# A mast from below the deck up to `top`, in tiles.
func _mast(path: String, column: float, top: float) -> void:
	var picture := Art.tex(path)
	var high := (top - DECK + 1.0) * T
	var size := high / picture.get_height()
	_sprite(path, at(column, DECK - 1.0) - Vector2(0, high / 2.0), size, -9)


# The captain's cabin: a house on the stern's deck, its door to the west, locked.
func _build_cabin() -> void:
	var long := END - DOOR
	var walls := Node2D.new()
	walls.z_index = -4
	var plank := Art.tex("pirate/hut/wall")
	walls.draw.connect(func() -> void:
		var from := at(DOOR, ROOF)
		var high := (ROOF - DECK) * T
		for i in 6:
			walls.draw_texture_rect(plank, Rect2(from.x + i * long * T / 6.0, from.y, long * T / 6.0,
				high / 2.0), false)
			walls.draw_texture_rect(plank, Rect2(from.x + i * long * T / 6.0, from.y + high / 2.0,
				long * T / 6.0, high / 2.0), false)
		walls.draw_rect(Rect2(from, Vector2(long * T, high)), Color(0.14, 0.07, 0.02, 0.4)))
	add_child(walls)
	_sprite("pirate/hut/window_round", at(53.2, 4.0), 0.55, -3)
	_sprite("pirate/hut/window_round", at(56.0, 4.0), 0.55, -3)
	# Its roof, solid, and the door's wall.
	var roof := Rect2(at(DOOR, ROOF), Vector2(long * T, 0.4 * T))
	add_child(CastleParts.box(roof, false))
	var beam := Art.tex("pirate/hut/beam")
	var lintel := Sprite2D.new()
	lintel.texture = beam
	lintel.centered = false
	lintel.position = roof.position + Vector2(-20, -4)
	lintel.scale = Vector2(roof.size.x + 24, roof.size.y + 8) / beam.get_size()
	lintel.z_index = -2
	add_child(lintel)
	_door = CastleParts.box(Rect2(at(DOOR, ROOF), Vector2(0.35 * T, (ROOF - DECK) * T)), false)
	add_child(_door)
	var door := Art.tex("pirate/hut/door")
	var tall := (ROOF - DECK - 0.4) * T
	_door_art = _sprite("pirate/hut/door", at(DOOR, DECK) + Vector2(door.get_width() * tall
		/ door.get_height() / 2.0 - 8, -tall / 2.0), tall / door.get_height(), -2)


func _physics_process(delta: float) -> void:
	rigging.step(delta)
	_bob(_key)
	_bob(_piece)


func step(delta: float) -> void:
	super(delta)
	# The ropes before the cannon: a shot must not be taken for a cat on its paws.
	if cannon.loaded == null:
		rigging.work(cat, delta)
	var loaded := cannon.loaded
	# Only a cat on its paws gets in: a shot is not caught on the way.
	if loaded != null or cat.is_on_floor():
		cannon.step(cat, delta)
		if loaded != null and cannon.loaded == null:
			rigging.shot = true
	if cannon.loaded != null:
		return
	if _reaches(_key):
		_key.visible = false
		has_key = true
		told.emit("QUEST_KEY")
		Sound.play("key")
	if _reaches(_piece):
		_take_piece(_piece)
		told.emit("QUEST_PIECE")
	_work_door(delta)


func _work_door(delta: float) -> void:
	_locked_said -= delta
	if open or not cat.is_on_floor() or absf(cat.position.y - Art.surface_y(DECK)) > 10:
		return
	var near := at(DOOR, DECK).x - cat.position.x
	if near < 0 or near > 45:
		return
	if has_key:
		open = true
		_door.queue_free()
		# Swung open, seen edge on.
		_door_art.scale.x *= 0.22
		_door_art.position.x = at(DOOR, DECK).x + 4
		told.emit("QUEST_OPEN")
		Sound.play("gate")
	elif _locked_said <= 0:
		_locked_said = 3.0
		told.emit("QUEST_LOCKED")
		Sound.play("lever")


# The last firm floor away from the crabs: not the very edge of the sand, where
# the cat may hang half over the water.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if cat.held:
		return current
	var column := floori(spot.x / T) - origin
	if spot.y > Art.GROUND_Y - 40 and column >= PIER \
			and IslesScenery.Sand.height(LANDS, column) == LevelPlan.GAP:
		return current
	return super(spot, current)


func reset() -> void:
	super()
	cannon.reset()


func draw_bag(bag: Control, x: float) -> void:
	if has_key and not open:
		_icon(bag, _key_art, Vector2(x + 20, 27), 52.0)
