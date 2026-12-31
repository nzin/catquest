class_name QuestGrotto
extends QuestPlace
## The second island of level 12: a dark sea cave, lit only around the cat. The
## tide floods its floor every ten seconds: one gets over it from rock to rock
## while it is low, past the bats. The piece of the map is on a ledge too high to
## jump to: a log in the deep end floats up with the tide, and from it one can.
## A crack at the end of the ledge leads out to the boat.

const WIDE := 56
const PART := 1
const ROCK_TOP := 1.7
const ROCKS := [Vector2(0.0, 5.0), Vector2(12.0, 15.0), Vector2(23.0, 26.0), Vector2(35.0, 38.0)]
const LEDGE := Vector3(43.6, 56.0, 3.1)    # from, to, height
const CRACK := 53.0                        # right of this, on the ledge, the way out
## The log: where it floats, its width, and how high its top lies with the tide out.
const LOG_AT := 40.0
const LOG_WIDE := 2.6
const LOG_REST := 0.4
const PIECE := Vector2(50.3, 3.9)
## The tide: seconds low, rising, high and falling; and how high it goes.
const LOW_FOR := 4.5
const RISE_FOR := 1.5
const HIGH_FOR := 2.5
const FALL_FOR := 1.5
const ROUND := LOW_FOR + RISE_FOR + HIGH_FOR + FALL_FOR
const EBB := -0.25
const FLOOD := 1.3
const DEEP := 40.0       # pixels of water over its paws, and the cat is lost
## The bats: from and to (column and height), seconds there and back, and when.
const BATS := [[9.0, 0.5, 9.0, 3.4, 2.6, 0.0], [19.0, 0.5, 19.0, 3.4, 2.4, 0.3],
	[29.0, 0.5, 29.0, 3.4, 2.6, 0.0], [32.5, 0.5, 32.5, 3.4, 2.2, 0.5],
	[46.2, 3.65, 48.8, 3.65, 3.2, 0.0]]
const COINS := [Vector2(7.0, 0.5), Vector2(11.0, 0.5), Vector2(13.5, 2.3), Vector2(17.0, 0.5),
	Vector2(21.0, 0.5), Vector2(24.5, 2.3), Vector2(27.5, 0.5), Vector2(34.0, 0.5),
	Vector2(36.5, 2.3), Vector2(41.3, 2.6), Vector2(45.5, 3.6), Vector2(51.8, 3.6)]
const TEXTURE := 256.0

var bats: Array[QuestBat] = []
var tide := 0.0          # seconds into its round
var raft: AnimatableBody2D
var _piece: Node2D
var _water: Node2D
var _dark: Sprite2D
var _art := {}


func _ready() -> void:
	_moor(Vector2(1.8, ROCK_TOP))
	for name: String in ["top-edge-square", "flat-color-square", "left-edge-2", "platform-short",
			"platform-left-edge", "platform-right-edge"]:
		_art[name] = Art.tex("cave/" + name)
	_build_cave()
	_build_floor()
	_build_raft()
	for data: Array in BATS:
		var bat := QuestBat.new(at(data[0], data[1]), at(data[2], data[3]), data[4], data[5])
		add_child(bat)
		bats.append(bat)
	_piece = _map_piece(PIECE, PART)
	_piece.z_index = 21
	_build_coins()
	_water = Node2D.new()
	_water.z_index = 3
	_water.draw.connect(_draw_tide)
	add_child(_water)
	_build_dark()


func coins() -> Array:
	return COINS


func arrival() -> Vector2:
	return at(2.6, ROCK_TOP)


func arrive() -> void:
	tide = 0.0
	_follow()


## How high the water stands, `later` seconds from now, in tiles.
func water_at(later := 0.0) -> float:
	var t := fposmod(tide + later, ROUND)
	if t < LOW_FOR:
		return EBB
	t -= LOW_FOR
	if t < RISE_FOR:
		return lerpf(EBB, FLOOD, t / RISE_FOR)
	t -= RISE_FOR
	if t < HIGH_FOR:
		return FLOOD
	return lerpf(FLOOD, EBB, (t - HIGH_FOR) / FALL_FOR)


func fell(spot: Vector2) -> bool:
	return super(spot) or spot.y > Art.surface_y(water_at()) + DEEP


func step(delta: float) -> void:
	super(delta)
	var before := fposmod(tide, ROUND)
	tide += delta
	if before < LOW_FOR and fposmod(tide, ROUND) >= LOW_FOR:
		Sound.play("splash", -8.0)
	raft.position.y = Art.surface_y(maxf(LOG_REST, water_at() + 0.1))
	for bat in bats:
		bat.step(delta)
	_bob(_piece)
	if _reaches(_piece):
		_take_piece(_piece)
		told.emit("QUEST_PIECE")
	if at_crack() and catchable() and Input.is_action_just_pressed("use"):
		aboard.emit()
	_follow()
	_water.queue_redraw()


## At the crack in the rock, at the end of the ledge.
func at_crack() -> bool:
	return cat.is_on_floor() and absf(cat.position.y - Art.surface_y(LEDGE.z)) < 8 \
		and cat.position.x > at(CRACK, 0.0).x


func hurts(body: Rect2) -> bool:
	for bat in bats:
		if bat.hits(body):
			told.emit("QUEST_BAT")
			return true
	return super(body)


func hint() -> String:
	if at_boat():
		return "QUEST_ROW"
	if at_crack():
		return "QUEST_CRACK"
	var t := fposmod(tide, ROUND)
	return "QUEST_TIDE" if t > LOW_FOR - 1.2 and t < LOW_FOR + RISE_FOR + HIGH_FOR else ""


# Only high and dry is a place to come back to.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	var column := spot.x / T - origin
	var height := (Art.GROUND_Y - spot.y) / T
	for rock: Vector2 in ROCKS:
		if column > rock.x + 0.3 and column < rock.y - 0.3 and absf(height - ROCK_TOP) < 0.1:
			return spot
	if absf(height - LEDGE.z) < 0.1 and (column < 45.4 or column > 50.0):    # clear of its bat
		return spot
	return current


func reset() -> void:
	super()
	tide = 0.0
	for bat in bats:
		bat.reset()
	raft.position.y = Art.surface_y(LOG_REST)


# The dark walls and roof of the cave, its pillars and crystals.
func _build_cave() -> void:
	var back := Node2D.new()
	back.z_index = -11
	var left := (origin - 9) * T
	var right := (origin + WIDE + 9) * T
	back.draw.connect(func() -> void:
		var high := Color(0.08, 0.07, 0.1)
		var low := Color(0.2, 0.18, 0.2)
		back.draw_polygon([Vector2(left, -1600), Vector2(right, -1600), Vector2(right, 2000),
			Vector2(left, 2000)], [high, high, low, low]))
	add_child(back)
	for i in 10:
		var pillar := Art.standing("cave/pillar_%d" % (1 + i % 5), at(3.0 + i * 5.9, -0.2),
			0.62 + 0.1 * (i % 3), -11)
		pillar.modulate = Color(0.5, 0.48, 0.55)
		add_child(pillar)
	var roof := Node2D.new()
	roof.z_index = -8
	roof.draw.connect(func() -> void:
		var bottom := Art.surface_y(6.0)
		for column in range(-2, WIDE + 2):
			var x := (origin + column) * T
			# Upside down: the edge of the floor is the edge of the roof.
			roof.draw_set_transform(Vector2(x, bottom), 0.0, Vector2(1, -1))
			roof.draw_texture_rect(_art["top-edge-square"], Rect2(0, 0, T, T), false)
			for row in range(1, 8):
				roof.draw_texture_rect(_art["flat-color-square"], Rect2(0, row * T, T, T), false)
		roof.draw_set_transform(Vector2.ZERO))
	add_child(roof)
	for spot: Vector2 in [Vector2(3.5, 5.6), Vector2(14.0, 5.4), Vector2(21.5, 5.7), Vector2(31.0, 5.5),
			Vector2(43.0, 5.6), Vector2(52.0, 5.4)]:
		var hanging := Sprite2D.new()
		hanging.texture = Art.tex("cave/rock_%d" % (1 + int(spot.x) % 3))
		hanging.flip_v = true
		hanging.scale = Vector2(0.4, 0.4)
		hanging.position = at(spot.x, spot.y)
		hanging.z_index = -7
		add_child(hanging)
	# Crystals, which light up their corner even in the dark.
	var glows := CanvasItemMaterial.new()
	glows.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for spot: Vector3 in [Vector3(4.3, 1.7, 1), Vector3(13.0, 1.7, 2), Vector3(24.0, 1.7, 3),
			Vector3(37.0, 1.7, 1), Vector3(52.6, 3.1, 2)]:
		add_child(Art.standing("cave/crystal_%d" % int(spot.z), at(spot.x, spot.y) + Vector2(0, 6), 0.5, -4))
		var glow := Sprite2D.new()
		glow.texture = Art.tex("cave/glow")
		glow.material = glows
		glow.modulate = Color(0.25, 0.7, 1.0, 0.45)
		glow.position = at(spot.x, spot.y + 0.5)
		glow.z_index = 21
		add_child(glow)
	# The boat left at the entrance, and the daylight through the crack.
	var crack := Node2D.new()
	crack.z_index = -6
	crack.draw.connect(func() -> void:
		var foot := at(54.6, LEDGE.z)
		crack.draw_polygon([foot + Vector2(-44, 0), foot + Vector2(-20, -130), foot + Vector2(6, -190),
			foot + Vector2(22, -100), foot + Vector2(52, 0)], [Color(0.75, 0.93, 1.0)]))
	add_child(crack)


# The floor, the rocks that stand out of the tide, and the high ledge.
func _build_floor() -> void:
	add_child(CastleParts.box(Rect2(at(0.0, 0.0), Vector2(WIDE * T, 4 * T)), false))
	_wall(0.0)
	_wall(WIDE)
	for rock: Vector2 in ROCKS:
		add_child(CastleParts.box(Rect2(at(rock.x, ROCK_TOP),
			Vector2((rock.y - rock.x) * T, ROCK_TOP * T)), false))
	var ledge := CastleParts.box(Rect2(at(LEDGE.x, LEDGE.z), Vector2((LEDGE.y - LEDGE.x) * T, 20)), true)
	ledge.add_to_group(Cat.DROPPABLE_GROUP)
	add_child(ledge)
	var floors := Node2D.new()
	floors.z_index = -5
	floors.draw.connect(func() -> void:
		for column in range(-2, WIDE + 2):
			var x := (origin + column) * T
			floors.draw_texture_rect(_art["top-edge-square"], Rect2(x, Art.GROUND_Y - 6, T, T), false)
			for row in range(1, 5):
				floors.draw_texture_rect(_art["flat-color-square"],
					Rect2(x, Art.GROUND_Y - 6 + row * T, T, T), false)
		for rock: Vector2 in ROCKS:
			var from := at(rock.x, ROCK_TOP) + Vector2(0, -6)
			var wide := (rock.y - rock.x) * T
			var high := ROCK_TOP * T + 12
			for i in int(rock.y - rock.x):
				var x := from.x + i * T
				floors.draw_texture_rect(_art["flat-color-square"], Rect2(x, from.y + 30, T, high - 30), false)
				floors.draw_texture_rect(_art["top-edge-square"], Rect2(x, from.y, T, T), false)
			# Its two sides.
			floors.draw_texture_rect(_art["left-edge-2"], Rect2(from.x, from.y + T - 4, T, high - T + 4), false)
			floors.draw_set_transform(Vector2(from.x + wide, from.y + T - 4), 0.0, Vector2(-1, 1))
			floors.draw_texture_rect(_art["left-edge-2"], Rect2(0, 0, T, high - T + 4), false)
			floors.draw_set_transform(Vector2.ZERO)
		var top := Art.surface_y(LEDGE.z) - 6
		var count := int(LEDGE.y - LEDGE.x)
		for i in count:
			var name := "platform-short"
			if i == 0:
				name = "platform-left-edge"
			floors.draw_texture_rect(_art[name], Rect2(at(LEDGE.x + i, 0.0).x, top, T, T * 0.6), false)
		floors.draw_texture_rect(_art["platform-right-edge"], Rect2(at(LEDGE.y - 1.0, 0.0).x, top,
			T, T * 0.6), false))
	add_child(floors)


func _build_raft() -> void:
	raft = AnimatableBody2D.new()
	raft.position = at(LOG_AT, LOG_REST)
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(LOG_WIDE * T, 20)
	shape.position = Vector2(LOG_WIDE * T / 2, 10)
	shape.one_way_collision = true
	raft.add_child(shape)
	var picture := Art.tex("jungle/log")
	var trunk := Sprite2D.new()
	trunk.texture = picture
	trunk.centered = false
	trunk.scale = Vector2.ONE * (LOG_WIDE * T / picture.get_width())
	trunk.position = Vector2(0, -8)
	raft.add_child(trunk)
	raft.z_index = -1
	add_child(raft)


func _draw_tide() -> void:
	var level := water_at()
	if level <= 0.0:
		return
	var left := origin * T
	var right := (origin + WIDE) * T
	var top := Art.surface_y(level)
	var points := PackedVector2Array()
	var x := left
	while x <= right:
		points.append(Vector2(x, top + sin(x * 0.045 + _time * 3.0) * 4.0))
		x += 32.0
	var line := points.duplicate()
	points.append(Vector2(right, Art.GROUND_Y + 600))
	points.append(Vector2(left, Art.GROUND_Y + 600))
	_water.draw_colored_polygon(points, Color(0.12, 0.5, 0.68, 0.5))
	_water.draw_polyline(line, Color(0.85, 0.98, 1.0, 0.85), 4.0, true)


# All dark, but for a circle around the cat.
func _build_dark() -> void:
	var shade := Gradient.new()
	shade.offsets = PackedFloat32Array([0.0, 0.11, 0.27, 1.0])
	shade.colors = PackedColorArray([Color(0, 0, 0.03, 0.0), Color(0, 0, 0.03, 0.0),
		Color(0, 0, 0.03, 0.84), Color(0, 0, 0.03, 0.88)])
	var picture := GradientTexture2D.new()
	picture.gradient = shade
	picture.width = 256
	picture.height = 256
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	_dark = Sprite2D.new()
	_dark.texture = picture
	_dark.scale = Vector2(16, 16)
	_dark.z_index = 20
	_dark.position = arrival()
	add_child(_dark)


func _follow() -> void:
	_dark.position = cat.position + Vector2(0, -50)
