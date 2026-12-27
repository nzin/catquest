class_name Castle
extends Node2D
## Level 9, the Sky Castle: builds what CastleGenerator laid out, and keeps its
## rules. The cat finds its way from island to island; falling into the lava, or
## far below, is deadly.

signal told(key: String)    # something happened out of sight

const FINALE := -2    # in `island`: past the drawbridge

# This far below the checkpoint there is no way back. More than the height of the
# tower, which the cat can drop down.
const FELL := 10.0 * Art.TILE

var cat: Cat
var spawn: Vector2
var lava_y: float
var movers: Array[CastleParts.Mover] = []
var springs: Array[CastleParts.Spring] = []
var stones: Array[CastleParts.Stone] = []
var saws: Array[CastleParts.Saw] = []
var balls: Array[CastleParts.FireBall] = []
var cannon: CastleParts.Cannon
var levers: Array[CastleParts.Lever] = []
var bridge: CastleParts.Drawbridge
var button: CastleParts.PushButton
var gate: CastleParts.Portcullis         # the short cut, opened by the button
var keep_gate: CastleParts.Portcullis    # opened by a lever
var islands: Array
var island := 0             # the last one stood on, or FINALE
var visited := {0: true}    # islands, and FINALE
var _data: Dictionary
var _lava_time := 0.0
var _waves: Array[Sprite2D] = []


static func create(plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> Castle:
	var castle := Castle.new()
	castle._data = plan.castle
	castle.islands = plan.castle.islands
	castle.lava_y = Art.surface_y(CastleGenerator.LAVA)
	castle.spawn = Vector2((plan.spawn_column + 0.5) * Art.TILE, Art.surface_y(0))
	castle._build(plan, on_coin, on_chest)
	return castle


func _physics_process(delta: float) -> void:
	_lava_time += delta
	for i in _waves.size():
		_waves[i].position.y = lava_y + 6.0 * sin(_lava_time * 2.0 + i * 1.3)
	if cat == null:
		return

	for spring in springs:
		spring.step(cat, delta)
	for stone in stones:
		stone.step(cat, delta)
	cannon.step(cat, delta)
	for lever in levers:
		lever.step(cat)
	bridge.step(delta)
	button.step(cat)
	gate.step(cat, delta)
	keep_gate.step(cat, delta)
	_find_island()


# Which island the cat is on, for the small map.
func _find_island() -> void:
	if not cat.is_on_floor():
		return
	if cat.position.x > _data.finale.x * Art.TILE + 40:
		island = FINALE
	else:
		for i in islands.size():
			var piece: Dictionary = islands[i]
			if absf(cat.position.y - Art.surface_y(piece.h)) < 4 \
					and cat.position.x > piece.x * Art.TILE - 20 \
					and cat.position.x < (piece.x + CastleGenerator.WIDE) * Art.TILE + 20:
				island = i
	visited[island] = true


func hurts(body: Rect2) -> bool:
	return saws.any(func(s: CastleParts.Saw) -> bool: return s.hurts(body)) \
		or balls.any(func(b: CastleParts.FireBall) -> bool: return b.hurts(body))


## In the lava, or too far down to ever get back.
func fell(at: Vector2, checkpoint: Vector2) -> bool:
	return at.y > lava_y or at.y > checkpoint.y + FELL


## The place to come back to, if the cat stands somewhere safe; else `before`.
func checkpoint(at: Vector2, before: Vector2) -> Vector2:
	for zone in _data.safe:
		if absf(at.y - Art.surface_y(zone.h)) < 2 and at.x >= zone.x0 * Art.TILE \
				and at.x <= zone.x1 * Art.TILE:
			return Vector2(at.x, Art.surface_y(zone.h))
	return before


## After a death. A pulled lever stays pulled.
func reset() -> void:
	for stone in stones:
		stone.reset()
	cannon.reset()
	gate.shut()


func _build(plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> void:
	for piece in _data.ground:
		_build_ground(piece)
	for rock in _data.rocks:
		_build_rock(rock)
	for piece in _data.floors:
		_build_floor(piece)
	for decor in _data.decor:
		_build_decor(decor)
	for plank in _data.planks:
		_build_plank(plank)

	for data in _data.movers:
		var mover := CastleParts.Mover.new(data)
		movers.append(mover)
		add_child(mover)
	for data in _data.springs:
		var spring := CastleParts.Spring.new(data)
		springs.append(spring)
		add_child(spring)
	for data in _data.stones:
		var stone := CastleParts.Stone.new(data)
		stones.append(stone)
		add_child(stone)
	for data in _data.saws:
		var saw := CastleParts.Saw.new(data)
		saws.append(saw)
		add_child(saw)
	for data in _data.balls:
		var ball := CastleParts.FireBall.new(data)
		balls.append(ball)
		add_child(ball)

	cannon = CastleParts.Cannon.new()
	cannon.position = CastleParts.px(_data.cannon.x, _data.cannon.h)
	add_child(cannon)
	bridge = CastleParts.Drawbridge.new(_data.bridge)
	add_child(bridge)

	button = CastleParts.PushButton.new()
	button.position = CastleParts.px(_data.button.x, _data.button.h)
	add_child(button)
	gate = CastleParts.Portcullis.new(_data.button.seconds)
	gate.position = CastleParts.px(_data.gate.x, _data.gate.h)
	add_child(gate)
	button.pressed.connect(gate.open)
	_build_gatehouse(_data.gate)
	keep_gate = CastleParts.Portcullis.new(0.0)
	keep_gate.position = CastleParts.px(_data.keep_gate.x, _data.keep_gate.h)
	add_child(keep_gate)
	_build_gatehouse(_data.keep_gate)

	for data in _data.levers:
		var lever := CastleParts.Lever.new()
		lever.position = CastleParts.px(data.x, data.h)
		add_child(lever)
		levers.append(lever)
		if data.opens == "bridge":
			lever.pulled.connect(bridge.lower)
			lever.pulled.connect(func() -> void: told.emit("LEVER_BRIDGE_DOWN"))
		else:
			lever.pulled.connect(keep_gate.raise_for_good)
			lever.pulled.connect(func() -> void: told.emit("LEVER_GATE_UP"))

	for spot in plan.coins:
		var coin := Coin.new()
		coin.position = Vector2((spot.x + 0.5) * Art.TILE, Art.surface_y(spot.y))
		coin.collected.connect(on_coin)
		add_child(coin)
	var chest := Chest.new()
	chest.position = CastleParts.px(_data.chest.x, _data.chest.h)
	chest.opened.connect(on_chest)
	add_child(chest)

	# Invisible walls at both ends.
	for column in [plan.left_wall_column, plan.right_wall_column]:
		add_child(CastleParts.box(Rect2(column * Art.TILE - 10, -4000, 20, 5000), false))
	_build_lava(plan)


func _tile(name: String, at: Vector2, size: Vector2, z: int, shade := Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("castle/" + name)
	sprite.centered = false
	sprite.position = at
	sprite.scale = size / sprite.texture.get_size()
	sprite.z_index = z
	sprite.modulate = shade
	add_child(sprite)
	return sprite


# The slope the cat starts on: black rock with veins of lava, down into the sea.
func _build_ground(piece: Dictionary) -> void:
	var top := CastleParts.px(piece.x, piece.h)
	for i in int(piece.w):
		var at := top + Vector2(i * Art.TILE, -6)
		_tile("top_edge_0%d" % (1 + i % 2), at, Vector2(Art.TILE, Art.TILE), -8)
		_tile("fill_0%d" % (1 + i % 2), at + Vector2(0, Art.TILE), Vector2(Art.TILE, Art.TILE), -8)
	add_child(CastleParts.box(Rect2(top, Vector2(piece.w * Art.TILE, 3 * Art.TILE)), false))


# Floating rocks and walkways can be jumped onto from below.
func _build_rock(rock: Dictionary) -> void:
	var top := CastleParts.px(rock.x, rock.h)
	for i in rock.w:
		var name := "platform_repeating_center"
		if i == 0:
			name = "platform_left_end"
		elif i == rock.w - 1:
			name = "platform_right_end"
		_tile(name, top + Vector2(i * Art.TILE, -8), Vector2(Art.TILE, 76), -6)
	_floor_body(Rect2(top, Vector2(rock.w * Art.TILE, 20)), rock.get("drop", false))


# Jumped onto from below; with `drop`, the Down key goes through.
func _floor_body(rect: Rect2, drop: bool) -> void:
	var body := CastleParts.box(rect, true)
	if drop:
		body.add_to_group(Cat.DROPPABLE_GROUP)
	add_child(body)


# A stretch of castle in the air: a walkway with its corbels, a course of stone
# and the rock it was torn off with.
func _build_floor(piece: Dictionary) -> void:
	var top := CastleParts.px(piece.x, piece.h)
	for i in piece.w:
		var at := top + Vector2(i * Art.TILE, 0)
		_tile("wall_battlement_low", at + Vector2(0, -53), Vector2(Art.TILE, Art.TILE), -6)
		_tile("wall_fill_0%d" % (2 + i % 2), at + Vector2(0, 42), Vector2(Art.TILE, 48), -7)
	var width: float = piece.w * Art.TILE
	_tile("underside", top + Vector2(-10, 88), Vector2(width + 20, minf(60.0 + piece.w * 14.0, 200.0)), -8,
		Color(0.55, 0.4, 0.45))
	_floor_body(Rect2(top, Vector2(width, 20)), piece.get("drop", false))


# Behind the cat, and darker than what it can stand on.
func _build_decor(decor: Dictionary) -> void:
	var feet := CastleParts.px(decor.x, decor.h)
	var shade := Color(0.62, 0.55, 0.7)
	match decor.kind:
		"tower":
			var width := 2.6 * Art.TILE
			for row in 3:
				_tile("tower_body", feet + Vector2(-width / 2, -(row + 1) * 200), Vector2(width, 202), -20, shade)
			_tile("tower_top", feet + Vector2(-width * 0.65, -600 - 200), Vector2(width * 1.3, 204), -19, shade)
			_tile("window", feet + Vector2(-28, -430), Vector2(56, 94), -18, Color(0.95, 0.9, 0.9))
			_tile("banner", feet + Vector2(-34, -290), Vector2(68, 126), -18, Color(0.85, 0.8, 0.85))
			_tile("flag_pole", feet + Vector2(-10, -930), Vector2(34, 130), -21, shade)
			_tile("flag", feet + Vector2(10, -920), Vector2(120, 52), -21, Color(0.85, 0.8, 0.85))
		"windows":    # a long wall of the courtyard
			for i in 16:
				for row in 3:
					_tile("wall_fill_02", feet + Vector2(i * Art.TILE, -(row + 1) * Art.TILE),
						Vector2(Art.TILE, Art.TILE), -22, shade.darkened(0.15))
				_tile("wall_battlement_repeating", feet + Vector2(i * Art.TILE, -4 * Art.TILE),
					Vector2(Art.TILE, Art.TILE), -22, shade.darkened(0.15))
				if i % 4 == 1:
					_tile("window", feet + Vector2(i * Art.TILE + 20, -240), Vector2(56, 94), -21)
				elif i % 4 == 3:
					_tile("banner", feet + Vector2(i * Art.TILE + 14, -260), Vector2(68, 126), -21,
						Color(0.85, 0.8, 0.85))
		"door":
			_tile("door", feet + Vector2(-110, -212), Vector2(220, 212), -12)
		"inside":    # the back wall of a tower, and its battlements
			var width: float = decor.w * Art.TILE
			var tall: float = decor.tall * Art.TILE
			_stone(Rect2(feet.x, feet.y - tall, width, tall), -20, Color(0.38, 0.33, 0.48))
			_tile("tower_top", feet + Vector2(-70, -tall - 210), Vector2(width + 140, 214), -19,
				Color(0.75, 0.7, 0.82))
			for spot in [Vector2(1.4, -2.6), Vector2(3.6, -5.2), Vector2(1.4, -8.0)]:
				_tile("window", feet + spot * Art.TILE, Vector2(48, 80), -18, Color(0.95, 0.9, 0.9))


# Stone blocks, repeated over any size.
func _stone(rect: Rect2, z: int, shade := Color.WHITE) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("castle/wall_fill_02")
	sprite.centered = false
	sprite.position = rect.position
	sprite.scale = Vector2(Art.TILE_SCALE, Art.TILE_SCALE)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, rect.size / Art.TILE_SCALE)
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.z_index = z
	sprite.modulate = shade
	add_child(sprite)


# Boards to stand on: rungs, and the sound ends of a bridge.
func _build_plank(plank: Dictionary) -> void:
	var top := CastleParts.px(plank.x, plank.h)
	var width: float = plank.w * Art.TILE
	_tile("plank", top + Vector2(0, -4), Vector2(width, 36), -5)
	_floor_body(Rect2(top, Vector2(width, 20)), plank.get("drop", false))


# The wall a portcullis is set in, two tiles wide. Under an island it goes up
# into it; in the open it ends in battlements. There is no way but through.
func _build_gatehouse(at: Dictionary) -> void:
	var foot := CastleParts.px(at.x, at.h)
	var tile := Vector2(Art.TILE, Art.TILE)
	var rows := 3 + int(at.over)    # the opening, and what is over it
	var top: float = foot.y - rows * Art.TILE
	var high := top    # of the stones, drawn from the top down
	var courses := rows
	if at.get("roofed", false):    # up into the island above, and down into its own
		high = foot.y - (CastleGenerator.RISE - 0.05) * Art.TILE
		courses += 1
	else:
		_tile("wall_battlement_outer_top_left", Vector2(foot.x - Art.TILE, top - Art.TILE), tile, -7)
		_tile("wall_battlement_outer_top_right", Vector2(foot.x, top - Art.TILE), tile, -7)
	# No further down than the floor hides.
	var low := foot.y + 0.2 * Art.TILE
	for i in courses:
		var y: float = high + i * Art.TILE
		var share := minf((low - y) / Art.TILE, 1.0)
		for side: Array in [["left", foot.x - Art.TILE], ["right", foot.x]]:
			var stones := _tile("wall_outer_wall_end_%s" % side[0], Vector2(side[1], y), tile, -7)
			stones.region_enabled = true
			stones.region_rect = Rect2(Vector2.ZERO, stones.texture.get_size() * Vector2(1, share))
	add_child(CastleParts.box(Rect2(foot.x - 45, top, 90, at.over * Art.TILE), false))


# The sea of lava, under everything. It hides what falls into it.
func _build_lava(plan: LevelPlan) -> void:
	var from := (plan.left_wall_column - 8) * Art.TILE
	var to := (plan.right_wall_column + 12) * Art.TILE
	var fill := ColorRect.new()
	fill.color = Color("e8560c")
	fill.position = Vector2(from, lava_y + 100)
	fill.size = Vector2(to - from, 1200)
	fill.z_index = 4
	add_child(fill)
	var x := from
	while x < to:
		var wave := Sprite2D.new()
		wave.texture = Art.tex("castle/lava")
		wave.centered = false
		wave.scale = Vector2(0.5, 0.5)
		wave.position = Vector2(x, lava_y)
		wave.z_index = 5
		add_child(wave)
		_waves.append(wave)
		x += wave.texture.get_width() * 0.5 - 2
