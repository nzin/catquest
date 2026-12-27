class_name Castle
extends Node2D
## Level 10, the Sky Castle: builds what CastleGenerator laid out, and keeps its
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
	for support in _data.supports:
		_build_support(support)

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
	CastleBlocks.rock(self, piece.x, piece.h, int(piece.w), true)
	add_child(CastleParts.box(Rect2(CastleParts.px(piece.x, piece.h),
		Vector2(piece.w * Art.TILE, 3 * Art.TILE)), false))


# Black rocks: those of the bottom row stand in the sea, the others float. They
# can be jumped onto from below.
func _build_rock(rock: Dictionary) -> void:
	CastleBlocks.rock(self, rock.x, rock.h, rock.w, rock.h == 0.0)
	_floor_body(Rect2(CastleParts.px(rock.x, rock.h), Vector2(rock.w * Art.TILE, 20)),
		rock.get("drop", false))


# Jumped onto from below; with `drop`, the Down key goes through.
func _floor_body(rect: Rect2, drop: bool) -> void:
	var body := CastleParts.box(rect, true)
	if drop:
		body.add_to_group(Cat.DROPPABLE_GROUP)
	add_child(body)


# A stretch of castle in the air.
func _build_floor(piece: Dictionary) -> void:
	if not piece.get("bare", false):
		CastleBlocks.castle(self, piece.x, piece.h, piece.w)
	_floor_body(Rect2(CastleParts.px(piece.x, piece.h), Vector2(piece.w * Art.TILE, 20)),
		piece.get("drop", false))


# Behind the cat.
func _build_decor(decor: Dictionary) -> void:
	var x: float = decor.x
	var h: float = decor.h
	match decor.kind:
		"tower":
			CastleBlocks.tower(self, x, h, decor.rise)
		"hall":
			CastleBlocks.hall(self, x, h, decor.w, decor.tall)
			if decor.w > 8:    # the long wall of the courtyard
				for i in decor.w:
					if i % 4 == 1:
						CastleBlocks.window(self, x + i + 0.2, h + 2.5)
					elif i % 4 == 3:
						CastleBlocks.banner(self, x + i + 0.15, h + 2.7)
			else:
				for spot in [0.7, decor.w - 1.25]:
					CastleBlocks.window(self, x + spot, h + 1.7)
				CastleBlocks.banner(self, x + decor.w / 2.0 - 0.35, h + 2.0)
		"keep":    # the last tower, with its flag: where the chest is
			CastleBlocks.hall(self, x, h, 9, 4)
			CastleBlocks.window(self, x + 1.7, h + 3.0)
			CastleBlocks.banner(self, x + 3.4, h + 3.4)
			var pole := CastleParts.px(x + 4.5, h + 5.0)
			_tile("flag_pole", pole + Vector2(-17, -200), Vector2(34, 130), -23)
			_tile("flag", pole + Vector2(3, -190), Vector2(120, 52), -23)
		"door":
			CastleBlocks.door(self, x, h)


# Posts, ropes and rails: what the platforms and bridges hang from or are tied to.
func _build_support(support: Dictionary) -> void:
	match support.kind:
		"gantry":
			CastleBlocks.gantry(self, support.x0, support.x1, support.h, support.tall)
		"handrail":
			CastleBlocks.handrail(self, support.x0, support.x1, support.h)
		"arm":
			CastleBlocks.post(self, support.x, support.h, 2.35)
			CastleBlocks.beam(self, support.x, support.to, support.h + 2.2)
		"ropes":
			CastleBlocks.hangers(self, support.x, support.h, support.w, support.from)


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
