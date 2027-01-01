class_name MineCave
extends Cave
## The mine of level 9: the grid, traps and switches of the Ice Caverns, in grey
## rock and wood (the Mega Mine pack).

const ROCK_TINT := Color(0.66, 0.55, 0.43)    # the grey rock of the pack, warmed up
const WOOD_TOP := 14.0     # pixels of the plank art above where the paws go

var backdrop: Node2D    # all that is behind, to fade away as the cart leaves
var back: Vector2       # where the cat comes back to after a death, from here
var cliff := false      # its top stands over the grass: nothing shows past its face
var guard_beasts: Array[Spider] = []    # of the medium difficulty, as the bats
var _guard_bats: Array[Bat] = []
var _moles: Array[MineMole] = []


static func create_mine(plan: LevelPlan, on_coin: Callable, in_cliff := false) -> MineCave:
	var mine := MineCave.new()
	mine.cliff = in_cliff
	mine._plan = plan
	mine.height = plan.cave.size() * T
	mine.gate_bars = "mine/stilt"
	mine.process_physics_priority = 5    # after the cat has moved, before Main
	mine._build_background()
	mine._build_rock()
	mine._build_things(on_coin, Callable())
	mine.back = CaveMaze.safe_spot(MineMaze.ENTRANCE, false)
	return mine


## Puts the guards of MineMaze._guards in their rooms, away until `set_guarded`.
func post_guards(guards: Array) -> void:
	for guard: Dictionary in guards:
		var left: float = guard.from * T
		var right: float = guard.to * T
		var ground: float = guard.floor * T
		if guard.kind == "bat":
			var bat := Bat.new(left, right, ground - 1.5 * T, guard.start)
			bat.swoop = T    # low enough to jump over, then high enough to walk under
			_add_piece(bat, Vector2(left, ground - 1.5 * T), guard.from)
			_guard_bats.append(bat)
			continue
		var beast: Spider
		match guard.kind:
			"rat":
				beast = MineRat.create_rat(left, right, ground, guard.start, guard.way)
			"mole":    # it stays put, and its mud goes as far as its room
				var room := floori(guard.from / float(MineMaze.WIDE)) * MineMaze.WIDE
				var mole := MineMole.create_mole(lerpf(left + T, right - T, guard.start), ground,
					Vector2(room + MineMaze.GUARD_FROM, room + MineMaze.GUARD_TO) * T)
				_moles.append(mole)
				beast = mole
		add_child(beast)
		guard_beasts.append(beast)
	set_guarded(false)


## On duty or not. A bat that is not seen does not kill: Main does not ask after
## beasts that JungleLevel does not give it.
func set_guarded(on: bool) -> void:
	for guard: Node2D in guard_beasts:
		guard.visible = on
	for bat: Bat in _guard_bats:
		bat.visible = on


func _physics_process(delta: float) -> void:
	super(delta)
	if cat != null:
		for mole in _moles:
			mole.cat_at = cat.position - position


func reset() -> void:
	super()
	for mole in _moles:
		mole.reset()


# Down the mine the rats have the place of the spiders.
func _new_spider(left: float, right: float, surface: float, start: float,
		direction: float) -> Spider:
	return MineRat.create_rat(left, right, surface, start, direction)


## Notes the room the cat is in, its feet at `at` from here, and the side it came
## in by, as the maze of level 8 does.
func follow(at: Vector2) -> void:
	var now := CaveMaze.cell_of(at, _plan.maze.size)
	if now == cell:
		return
	if cell != Vector2i(-1, -1):
		back = CaveMaze.safe_spot(now, at.x < (now.x + 0.5) * CaveMaze.WIDE * T)
	cell = now
	_visit(now)


## Has the lever of this wire been pulled?
func pulled(wire: int) -> bool:
	return _pieces.any(func(piece: Piece) -> bool:
		return piece is Lever and piece.room == wire and piece._on)


## East of the face of the cliff and under the grass, `grass` down from here, the
## rock goes on for `wide`: the cart leaves that way, and the daylight of the jungle
## would show there. Part of the backdrop, so it fades with it.
func build_beyond(grass: float, wide: float) -> Node2D:
	var beyond := Node2D.new()
	backdrop.add_child(beyond)
	var east: float = _plan.cave[0].length() * T
	var dark := ColorRect.new()
	dark.color = Color("1b1612")
	dark.position = Vector2(east, grass)
	dark.size = Vector2(wide, height + 12 * T - grass)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.z_index = -22
	beyond.add_child(dark)
	# The walls of the mine, carried on in step.
	for x in range(floori(east / 1024) * 1024, int(east + wide), 1024):
		for y in range(floori(grass / 768) * 768, int(height), 768):
			var wall := _picture_at("mine/wall", Vector2(x, y), 1.0, -21, Color(0.6, 0.55, 0.52))
			var cut := Vector2(maxf(0.0, east - x), maxf(0.0, grass - y))
			wall.position += cut
			wall.region_enabled = true
			wall.region_rect = Rect2(cut, wall.texture.get_size() - cut)
			wall.reparent(beyond, false)
	return beyond


# Dark brown rock behind, pillars, crystals and lamps: nothing touches the cat.
func _build_background() -> void:
	backdrop = Node2D.new()
	add_child(backdrop)
	var size := Vector2(_plan.cave[0].length() * T, height)
	var dark := ColorRect.new()
	dark.color = Color("1b1612")
	dark.position = Vector2(-20 * T, 0)    # nothing over the grass
	dark.size = size + Vector2(20 * T if cliff else 40 * T, 12 * T)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.z_index = -22
	backdrop.add_child(dark)

	for x in range(0, int(size.x), 1024):
		for y in range(0, int(size.y), 768):
			var wall := _picture_at("mine/wall", Vector2(x, y), 1.0, -21, Color(0.6, 0.55, 0.52))
			if cliff and x + wall.texture.get_width() > size.x:
				wall.region_enabled = true
				wall.region_rect = Rect2(0, 0, size.x - x, wall.texture.get_height())

	var random := RandomNumberGenerator.new()
	random.seed = _plan.seed_value ^ 0x91e
	for floor_row: int in _plan.floors:
		var x := 2.0 * T
		while x < size.x - 4 * T:
			var feet := Vector2(x, floor_row * T)
			match random.randi_range(0, 3):
				0:
					_picture_at("mine/pillar_%d" % random.randi_range(1, 3),
						feet - Vector2(0, 6 * T), 6.0 * T / 1024.0, -19, Color(0.55, 0.5, 0.48))
				1:
					var colour: String = ["blue", "orange", "purple"][random.randi_range(0, 2)]
					var crystal := Art.standing("mine/crystal_" + colour, feet + Vector2(0, 6),
						0.7, -18)
					crystal.modulate = Color(0.85, 0.82, 0.9, 0.85)
					backdrop.add_child(crystal)
				2:
					_picture_at("mine/chain", feet - Vector2(7, 5.0 * T), 0.5, -17, Color.WHITE)
					_picture_at("mine/lamp", feet - Vector2(48, 3.4 * T), 0.5, -16, Color.WHITE)
				3:
					var boulder := Art.standing("mine/boulder_%d" % random.randi_range(2, 4),
						feet + Vector2(0, 6), 0.55, -17)
					boulder.modulate = Color(0.45, 0.4, 0.38)
					backdrop.add_child(boulder)
			x += random.randf_range(3.5, 5.5) * T


func _picture_at(path: String, corner: Vector2, size: float, z: int, shade: Color) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex(path)
	sprite.centered = false
	sprite.position = corner
	sprite.scale = Vector2(size, size)
	sprite.z_index = z
	sprite.modulate = shade
	backdrop.add_child(sprite)
	return sprite


func _draw_rock(column: int, row: int) -> void:
	var left := not _rock(column - 1, row)
	var right := not _rock(column + 1, row)
	var up := not _rock(column, row - 1)
	var down := not _rock(column, row + 1)
	var side := "left" if left else ("right" if right else "")
	var name := "center_01" if (column + 2 * row) % 3 else "center_04"
	if up or down:
		var edge := "top" if up else "bottom"
		name = "%s_%s" % [edge, side] if side != "" else edge + "_edge"
	elif side != "":
		name = side + "_edge"
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("mine/rock_" + name)
	sprite.centered = false
	sprite.position = Vector2(column, row) * T
	sprite.scale = Vector2(Art.TILE_SCALE, Art.TILE_SCALE)
	sprite.modulate = ROCK_TINT
	sprite.z_index = -10
	add_child(sprite)


# Planks, with their stubs of beams below.
func _ledge_art(width: float, blues: Array) -> Node2D:
	var art := Node2D.new()
	var count := maxi(1, roundi(width / (2.0 * T)))
	var piece := width / count
	for i in count:
		var sprite := Sprite2D.new()
		sprite.texture = Art.tex("mine/wood_single_platform" if count == 1 else "mine/wood_center")
		sprite.centered = false
		sprite.position = Vector2(i * piece, -WOOD_TOP * 0.45)
		sprite.scale = Vector2(piece / sprite.texture.get_width(), 0.45)
		if blues == FRAGILE:    # pale and dry: not to be trusted
			sprite.modulate = Color(1.0, 0.72, 0.55, 0.9)
		art.add_child(sprite)
	return art
