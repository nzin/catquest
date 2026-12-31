class_name QuestVolcano
extends QuestPlace
## The last island of level 12, there once the map is whole: up the volcano, over
## pools where geysers go off, through a fall of lava, to the rim where a dragon
## sleeps on the captain's treasure. Take the chest and it wakes: run all the way
## back to the boat, its fire behind. Caught, the chest is back and it sleeps
## again; one starts over from before the treasure.

const WIDE := 62
const LAVA := 30.0            # how far below the first floor it lies, in pixels
## The rocks: from, to, height of the top. Between some, lava.
const ROCKS := [Vector3(0, 6, 0), Vector3(8, 12, 0), Vector3(14, 18, 0), Vector3(20, 24, 0),
	Vector3(24, 29, 1.5), Vector3(29, 34, 3.0), Vector3(34, 38, 4.5), Vector3(40, 46, 4.5),
	Vector3(46, 50, 6.0), Vector3(50, 62, 6.5)]
## The geysers: column, how high it throws, and when in its round.
const GEYSERS := [[7.0, 3.4, 0.0], [13.0, 3.4, 0.35], [19.0, 3.4, 0.7], [39.0, 8.0, 0.2]]
const QUIET := 1.7            # seconds of a geyser's round
const WARNING := 0.6
const ERUPTION := 1.0
const ROUND := QUIET + WARNING + ERUPTION
## The fall: column, the floor under it, where it comes from, and seconds running
## and dry.
const FALL := 43.0
const FALL_FLOOR := 4.5
const FALL_TOP := 10.5
const FALL_ON := 1.3
const FALL_OFF := 2.0
const RIM := 6.5
const CHEST := 55.0
const DRAGON := 58.4
const WAKING := 1.1           # seconds before its fire sets off
const FIRE_SPEED := 230.0     # pixels a second; the cat runs at 380
const FIRE_LAG := 5.5         # columns it is never much further behind: it is seen
const COINS := [Vector2(10.0, 0.5), Vector2(16.0, 0.5), Vector2(22.0, 0.5), Vector2(26.5, 2.0),
	Vector2(31.5, 3.5), Vector2(36.0, 5.0), Vector2(39.0, 6.3), Vector2(41.5, 5.0),
	Vector2(45.0, 5.0), Vector2(48.0, 6.5), Vector2(51.5, 7.0), Vector2(52.5, 7.0)]
const DRAGON_SIZE := 0.75

var clock := 0.0              # of the geysers and the fall
var carrying := false         # the chest is taken
var front := 0.0              # of the dragon's fire, in pixels, once it chases
var woken := 0.0              # seconds since the chest was taken
var _chest: Node2D
var _chest_art: Texture2D
var _dragon := AnimatedSprite2D.new()
var _lava: Node2D
var _fire: Node2D
var _spouts: Node2D
var _art := {}


func _ready() -> void:
	_moor(Vector2(2.2, 0.0))
	for name: String in ["rock_top_01", "rock_top_02", "rock_top_03", "rock_fill_01",
			"rock_fill_02", "rock_fill_03"]:
		_art[name] = Art.tex("quest/" + name)
	for part: Array in [["geyser_head", 5], ["geyser_body", 7], ["lava_fall", 10], ["bubble", 9],
			["fireball", 4]]:
		var frames: Array[Texture2D] = []
		for i in part[1]:
			frames.append(Art.tex("quest/%s_%03d" % [part[0], i]))
		_art[part[0]] = frames
	_build_sky()
	_build_rocks()
	_build_hoard()
	_spouts = _drawing(2, _draw_spouts)
	_lava = _drawing(4, _draw_lava)
	_fire = _drawing(6, _draw_fire)
	_build_coins()


func coins() -> Array:
	return COINS


func arrival() -> Vector2:
	return at(1.6, 0.0)


func arrive() -> void:
	clock = 0.0


func fell(spot: Vector2) -> bool:
	return spot.y > Art.GROUND_Y + LAVA + 12


func chasing() -> bool:
	return carrying and woken >= WAKING


## Is the geyser going off, `later` seconds from now? 0 quiet, 1 bubbling, 2 up.
func geyser_at(index: int, later := 0.0) -> int:
	var t := fposmod(clock + later + GEYSERS[index][2] * ROUND, ROUND)
	return 0 if t < QUIET else (1 if t < QUIET + WARNING else 2)


## Is the lava falling?
func falling(later := 0.0) -> bool:
	return not carrying and fposmod(clock + later, FALL_OFF + FALL_ON) >= FALL_OFF


func step(delta: float) -> void:
	super(delta)
	clock += delta
	if not carrying:
		if _reaches(_chest):
			_wake()
	else:
		woken += delta
		if woken >= WAKING:
			_chase(delta)
		# The chest goes straight into the boat.
		if at_boat() and cat.state == Cat.Mood.PLAYING:
			aboard.emit()
	_spouts.queue_redraw()
	_lava.queue_redraw()
	_fire.queue_redraw()


func _wake() -> void:
	carrying = true
	woken = 0.0
	front = at(WIDE + 1.0, 0.0).x
	_chest.visible = false
	_dragon.z_index = 7    # out of its own fire
	_dragon.play("wake")
	told.emit("QUEST_CHEST")
	Sound.play("chest")
	Sound.play("boom", -4.0)


func _chase(delta: float) -> void:
	front -= FIRE_SPEED * delta
	var near := cat.position.x + FIRE_LAG * T
	if front > near:
		front = move_toward(front, near, 800.0 * delta)
	if _dragon.animation != &"fly":
		_dragon.play("fly")
		Sound.play("boom", -2.0)
	# Its head out of its fire, at the height of the cat.
	var goal := Vector2(front + 70, cat.position.y - 90)
	_dragon.position = _dragon.position.lerp(goal, 1.0 - exp(-5.0 * delta))


func hurts(body: Rect2) -> bool:
	for i in GEYSERS.size():
		var data: Array = GEYSERS[i]
		if geyser_at(i) == 2 and Rect2(at(data[0] - 0.45, data[1]), Vector2(0.9 * T,
				data[1] * T + LAVA)).intersects(body):
			told.emit("QUEST_GEYSER")
			return true
	if falling() and Rect2(at(FALL - 0.4, FALL_TOP), Vector2(0.8 * T,
			(FALL_TOP - FALL_FLOOR) * T)).intersects(body):
		told.emit("QUEST_LAVAFALL")
		return true
	if chasing() and body.end.x > front:
		told.emit("QUEST_DRAGON")
		return true
	return super(body)


func hint() -> String:
	if carrying:
		return "QUEST_RUN"
	return super()


# Well on a rock, clear of the fall of lava; and before the treasure, not at it.
# While it chases, the last place before stays the one to come back to.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if carrying:
		return current
	var column := spot.x / T - origin
	var height := (Art.GROUND_Y - spot.y) / T
	if column > 53.0 or absf(column - FALL) < 1.2:
		return current
	for rock: Vector3 in ROCKS:
		if column > rock.x + 0.5 and column < rock.y - 0.5 and absf(height - rock.z) < 0.1:
			return spot
	return current


func reset() -> void:
	super()
	clock = 0.0
	if carrying:
		carrying = false
		_chest.visible = true
		_sleep()


func draw_bag(bag: Control, x: float) -> void:
	if carrying:
		_icon(bag, _chest_art, Vector2(x + 34, 27), 50.0)


func _physics_process(_delta: float) -> void:
	_bob(_chest)


func _drawing(z: int, how: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(how)
	add_child(node)
	return node


# A red dusk, and the mountain smoking behind.
func _build_sky() -> void:
	var back := Node2D.new()
	back.z_index = -11
	var left := (origin - 9) * T
	var right := (origin + WIDE + 9) * T
	back.draw.connect(func() -> void:
		var high := Color("3a1420")
		var low := Color("d9632c")
		back.draw_polygon([Vector2(left, -1600), Vector2(right, -1600), Vector2(right, 200),
			Vector2(left, 200)], [high, high, high.lerp(low, 0.35), high.lerp(low, 0.35)])
		back.draw_polygon([Vector2(left, 200), Vector2(right, 200), Vector2(right, 2000),
			Vector2(left, 2000)], [high.lerp(low, 0.35), high.lerp(low, 0.35), low, low]))
	add_child(back)
	var mountain := Art.standing("quest/volcano", at(50.0, -0.6), 1.45, -11)
	mountain.modulate = Color(0.62, 0.5, 0.55)
	add_child(mountain)
	for spot: Array in [[3.0, "04", 0.8], [17.0, "07", 0.9], [27.0, "11", 0.75]]:
		var rock := Art.standing("quest/lava_rock_" + spot[1], at(spot[0], -0.6), spot[2], -11)
		rock.modulate = Color(0.55, 0.4, 0.45)
		add_child(rock)


func _build_rocks() -> void:
	for rock: Vector3 in ROCKS:
		add_child(CastleParts.box(Rect2(at(rock.x, rock.z),
			Vector2((rock.y - rock.x) * T, (rock.z + 3) * T)), false))
	_wall(0.0)
	_wall(WIDE)
	var art := Node2D.new()
	art.z_index = -6
	art.draw.connect(func() -> void: _draw_rocks(art))
	add_child(art)


func _draw_rocks(art: Node2D) -> void:
	for rock: Vector3 in ROCKS:
		var from := at(rock.x, rock.z)
		var wide := rock.y - rock.x
		for i in int(wide):
			var x := from.x + i * T
			var kind := 1 + (int(rock.x) + i) % 3
			for row in range(1, int(rock.z) + 4):
				art.draw_texture_rect(_art["rock_fill_0%d" % kind], Rect2(x, from.y + row * T, T, T), false)
			art.draw_texture_rect(_art["rock_top_0%d" % kind], Rect2(x, from.y, T, T), false)
		# Its sides, in the glow of the lava.
		var high := (rock.z + 4) * T
		art.draw_rect(Rect2(from.x, from.y, 5, high), Color(0.07, 0.03, 0.03))
		art.draw_rect(Rect2(from.x + wide * T - 5, from.y, 5, high), Color(0.07, 0.03, 0.03))


# The chest on its heap of gold, and the dragon asleep on it.
func _build_hoard() -> void:
	var gold := Node2D.new()
	gold.z_index = -3
	gold.draw.connect(func() -> void:
		var random := RandomNumberGenerator.new()
		random.seed = 12
		for i in 260:
			var column := random.randf_range(53.8, 61.8)
			var rise := 0.55 * (1.0 - absf(column - 57.8) / 4.0) * random.randf()
			var spot := at(column, RIM + rise) + Vector2(0, -3)
			gold.draw_set_transform(spot, random.randf_range(-0.4, 0.4), Vector2(1, 0.55))
			gold.draw_circle(Vector2.ZERO, 11, Color("8a5a10"))
			gold.draw_circle(Vector2.ZERO, 8, Color("f2c230") if i % 4 else Color("ffe483"))
		gold.draw_set_transform(Vector2.ZERO))
	add_child(gold)
	_chest_art = Art.tex("quest/chest")
	_chest = _treasure(Vector2(CHEST, RIM + 0.62))
	var chest := Sprite2D.new()
	chest.texture = _chest_art
	chest.scale = Vector2(0.62, 0.62)
	_chest.add_child(chest)
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "sleep", "quest/dragon_sleep_", 1, 1, true)
	Art.add_animation(frames, "wake", "quest/dragon_wake_", 12, 11, false)
	Art.add_animation(frames, "fly", "quest/dragon_fly_", 12, 14, true)
	_dragon.sprite_frames = frames
	_dragon.scale = Vector2.ONE * DRAGON_SIZE
	_dragon.z_index = 5
	add_child(_dragon)
	_sleep()


func _sleep() -> void:
	_dragon.z_index = 5
	_dragon.play("sleep")
	# Its belly on the gold: the pictures have much empty sky above.
	_dragon.position = at(DRAGON, RIM) + Vector2(-100, -188) * DRAGON_SIZE


# The geysers and the fall of lava.
func _draw_spouts() -> void:
	var frame := int(_time * 12.0)
	for i in GEYSERS.size():
		var data: Array = GEYSERS[i]
		var state := geyser_at(i)
		var mouth := Vector2(at(data[0], 0.0).x, Art.GROUND_Y + LAVA)
		if state == 1:    # bubbling: it is about to
			var bubbles: Array = _art["bubble"]
			for side: float in [-28.0, 24.0, -2.0]:
				var bubble: Texture2D = bubbles[(frame + int(side)) % 5]
				_spouts.draw_texture_rect(bubble, Rect2(mouth + Vector2(side - 40, -52), Vector2(80, 50)), false)
		elif state == 2:
			var body: Texture2D = _art["geyser_body"][frame % 7]
			var head: Texture2D = _art["geyser_head"][frame % 5]
			var top := Art.surface_y(data[1])
			var y := top + 50
			while y < mouth.y:
				var high := minf(160.0, mouth.y - y)
				_spouts.draw_texture_rect_region(body, Rect2(mouth.x - 44, y, 88, high),
					Rect2(0, 0, body.get_width(), high * body.get_height() / 160.0))
				y += 160.0
			_spouts.draw_texture_rect(head, Rect2(mouth.x - 80, top - 20, 160, 121), false)
	if falling():
		var sheet: Texture2D = _art["lava_fall"][frame % 10]
		var x := at(FALL, 0.0).x
		var y := Art.surface_y(FALL_TOP)
		var floor_y := Art.surface_y(FALL_FLOOR)
		while y < floor_y:
			var high := minf(200.0, floor_y - y)
			_spouts.draw_texture_rect_region(sheet, Rect2(x - 46, y, 92, high),
				Rect2(12, 0, sheet.get_width() - 36, high * sheet.get_height() / 200.0))
			y += 200.0
	# Where the fall comes from, and a drip just before it runs again.
	var spot := at(FALL, FALL_TOP)
	for row in range(1, 16):    # a tongue of rock from high above
		_spouts.draw_texture_rect(_art["rock_fill_0%d" % (1 + row % 3)],
			Rect2(spot.x - T * 0.75, spot.y - row * T, T * 1.5, T), false)
	for side: float in [-0.75, 0.75]:
		_spouts.draw_rect(Rect2(spot.x + side * T - 3, spot.y - 15 * T, 6, 15 * T), Color(0.07, 0.03, 0.03))
	_spouts.draw_rect(Rect2(spot.x - T * 0.75 - 3, spot.y - 6, T * 1.5 + 6, 14), Color(0.07, 0.03, 0.03))
	if not carrying and not falling() and falling(0.6):
		var drop := fmod(_time * 2.5, 1.0)
		_spouts.draw_circle(spot + Vector2(0, 14 + drop * 200), 9, Color(1.0, 0.75, 0.1))


func _draw_lava() -> void:
	var left := (origin - 9) * T
	var right := (origin + WIDE + 9) * T
	var top := Art.GROUND_Y + LAVA
	var points := PackedVector2Array()
	var x := left
	while x <= right:
		points.append(Vector2(x, top + sin(x * 0.03 + _time * 2.0) * 5.0))
		x += 40.0
	var line := points.duplicate()
	points.append(Vector2(right, top + 900))
	points.append(Vector2(left, top + 900))
	_lava.draw_colored_polygon(points, Color("f2701a"))
	_lava.draw_polyline(line, Color("ffd21f"), 9.0, true)
	var bubbles: Array = _art["bubble"]
	for i in 30:
		var spot := Vector2(left + fposmod(i * 263.0, right - left), top + 24 + (i % 3) * 22)
		_lava.draw_texture_rect(bubbles[int(_time * 7.0 + i * 3) % 9], Rect2(spot, Vector2(60, 37)), false)


func _draw_fire() -> void:
	if not chasing():
		return
	var middle := cat.position.y
	var far := at(WIDE + 9.0, 0.0).x
	_fire.draw_rect(Rect2(front + 40, middle - 800, far - front, 1600), Color(1.0, 0.35, 0.05, 0.55))
	var balls: Array = _art["fireball"]
	for i in 15:
		var y := middle - 560 + i * 80.0
		var x := front + 14.0 * sin(_time * 9.0 + i * 1.7)
		_fire.draw_texture_rect(balls[(int(_time * 12.0) + i) % 4], Rect2(x - 8, y - 56, 128, 113), false)
