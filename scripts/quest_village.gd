class_name QuestVillage
extends QuestPlace
## The third island of level 12: the monkeys' village. Their chief has a piece of
## the map and will give it for eight bananas. They are all about: on a roof, up
## the boughs, over the water, by a crab, up where a springboard throws, under a
## monkey that pelts the path with coconuts, beyond two vines, and past a swinging
## board. Bananas taken stay taken.

const WIDE := 60
const PART := 2
const LANDS := [[3, 20, 0], [22, 34, 0], [36, 60, 0]]    # between them, water
const PIER := 3.2
const CHIEF := 6.4
const BANANAS := [Vector2(9.2, 2.45), Vector2(17.0, 4.2), Vector2(21.0, 2.2), Vector2(27.0, 0.45),
	Vector2(33.8, 5.25), Vector2(37.6, 0.45), Vector2(55.0, 8.75), Vector2(26.0, 6.65)]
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
	Vector2(52.0, 0.5), Vector2(53.3, 8.7), Vector2(56.8, 8.7), Vector2(57.0, 0.5)]
const CHIEF_SIZE := 0.9

var monkey: IslesMonkey
var spring: CastleParts.Spring
var board: CastleParts.Mover    # the swinging one
var taken: Array[bool] = []
var _bananas: Array[Node2D] = []
var _banana_art: Texture2D
var _piece: Node2D
var _chief_said := 0.0    # seconds till it speaks again


func _ready() -> void:
	_moor(Vector2(2.2, 0.0))
	_banana_art = Art.tex("pirate/monkey/banana")
	_build_land()
	_build_village()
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
	var trunk := Art.standing("jungle/trunk_2", at(MONKEY[0] + 1.3, -0.1), 1.0, -12)
	trunk.scale = Vector2(0.4, (MONKEY[1] + 0.4) * T / trunk.texture.get_height())
	trunk.position.y = Art.surface_y(0.0) - trunk.scale.y * trunk.texture.get_height() / 2.0 + 8
	add_child(trunk)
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


# The chief: eight bananas for his piece of the map.
func _deal(delta: float) -> void:
	_chief_said -= delta
	if found or not cat.is_on_floor() or absf(cat.position.y - Art.GROUND_Y) > 10 \
			or absf(cat.position.x - at(CHIEF, 0.0).x) > 70:
		return
	if count() == BANANAS.size():
		_take_piece(_piece)
		told.emit("QUEST_PIECE")
	elif _chief_said <= 0:
		_chief_said = 4.0
		told.emit("QUEST_CHIEF")


func hurts(body: Rect2) -> bool:
	if monkey.hits(body):
		monkey.gloat()
		told.emit("ISLES_HIT")
		return true
	return super(body)


# Firm land or a board, away from the crab and the coconuts.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if cat.held or rigging.hanging != null or monkey.guards(spot):
		return current
	var column := spot.x / T - origin
	var height := (Art.GROUND_Y - spot.y) / T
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


func draw_bag(bag: Control, x: float) -> void:
	_icon(bag, _banana_art, Vector2(x + 24, 27), 40.0)
	bag.draw_string(ThemeDB.fallback_font, Vector2(x + 54, 40), "%d / %d" % [count(), BANANAS.size()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)


func _build_land() -> void:
	var sand := IslesScenery.Sand.new(LANDS, WIDE)
	sand.position.x = origin * T
	add_child(sand)
	IslesScenery.pier(self, origin, origin + PIER)
	_wall(0.0)
	_wall(WIDE)
	for plank: Vector3 in BOARDS:
		_floor(plank.x, plank.y, plank.z)


func _build_village() -> void:
	# The chief's house, on stilts, and the others behind.
	add_child(IslesTreetops.Hut.new(at(7.8, 1.8), 3.0 * T, Art.GROUND_Y, 150.0, "window_round"))
	for spot: Vector2 in [Vector2(42.6, 1.9), Vector2(54.0, 8.1)]:
		var house := IslesTreetops.Hut.new(at(spot.x, spot.y), 3.0 * T, Art.GROUND_Y, 150.0,
			"window_square" if spot.y > 4 else "window_round")
		house.modulate = Color(0.85, 0.85, 0.9)
		house.z_index = -9
		add_child(house)
	for palm: Vector2 in [Vector2(4.6, 3.8), Vector2(12.0, 4.4), Vector2(23.0, 3.5), Vector2(47.0, 4.0),
			Vector2(58.5, 3.6)]:
		IslesScenery.palm(self, at(palm.x, 0.0), palm.y)
	for thing: Array in [["jungle/bush", 4.4, 0.4], ["jungle/bush_2", 15.5, 0.4], ["jungle/flower_1", 18.8, 0.5],
			["pirate/rum", 29.8, 0.4], ["jungle/bush", 45.0, 0.45], ["jungle/rock_head", 58.0, 0.35]]:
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
