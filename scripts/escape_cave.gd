class_name EscapeCave
extends MineCave
## The grid of level 10: the traps and switches of the Ice Caverns, in the rock of
## the mine below and the earth of the jungle on the surface.


static func create_escape(plan: LevelPlan, on_coin: Callable) -> EscapeCave:
	var cave := EscapeCave.new()
	cave._plan = plan
	cave.height = plan.cave.size() * T
	cave.gate_bars = "mine/stilt"
	cave.process_physics_priority = 5    # after the cat has moved, before Main
	cave._build_background()
	cave._build_rock()
	cave._build_things(on_coin, Callable())
	return cave


# Dark rock behind all that is underground, with pillars, crystals and lamps.
func _build_background() -> void:
	backdrop = Node2D.new()
	add_child(backdrop)
	var width: float = _plan.cave[0].length() * T
	var top := (EscapeGenerator.GROUND + 1) * T
	var dark := ColorRect.new()
	dark.color = Color("1b1612")
	dark.position = Vector2(-10 * T, top)
	dark.size = Vector2(width + 10 * T, height - top + 12 * T)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.z_index = -22
	backdrop.add_child(dark)

	for x in range(0, int(width), 1024):
		for y in range(int(top), int(height), 768):
			_picture_at("mine/wall", Vector2(x, y), 1.0, -21, Color(0.6, 0.55, 0.52))

	var random := RandomNumberGenerator.new()
	random.seed = _plan.seed_value ^ 0x91e
	for floor_row: int in [EscapeGenerator.HALL_FLOOR, EscapeGenerator.UPPER,
			EscapeGenerator.LOWER]:
		var x := 4.0 * T
		while x < width - 4 * T:
			var feet := Vector2(x, floor_row * T)
			# Only where there is room over a floor, not in the rock.
			if _rock(int(x / T), floor_row - 1) or not _rock(int(x / T), floor_row):
				x += T
				continue
			match random.randi_range(0, 3):
				0:
					_picture_at("mine/pillar_%d" % random.randi_range(1, 3),
						feet - Vector2(0, 4 * T), 4.0 * T / 1024.0, -19, Color(0.55, 0.5, 0.48))
				1:
					var colour: String = ["blue", "orange", "purple"][random.randi_range(0, 2)]
					var crystal := Art.standing("mine/crystal_" + colour, feet + Vector2(0, 6), 0.7, -18)
					crystal.modulate = Color(0.85, 0.82, 0.9, 0.85)
					backdrop.add_child(crystal)
				2:
					_picture_at("mine/chain", feet - Vector2(7, 4.0 * T), 0.5, -17, Color.WHITE)
					_picture_at("mine/lamp", feet - Vector2(48, 2.6 * T), 0.5, -16, Color.WHITE)
				3:
					var boulder := Art.standing("mine/boulder_%d" % random.randi_range(2, 4),
						feet + Vector2(0, 6), 0.55, -17)
					boulder.modulate = Color(0.45, 0.4, 0.38)
					backdrop.add_child(boulder)
			x += random.randf_range(3.5, 5.5) * T


# Soil with grass near the surface, the rock of the mine below.
func _draw_rock(column: int, row: int) -> void:
	if row >= EscapeGenerator.EARTH:
		super(column, row)
		return
	var sprite := Sprite2D.new()
	var grass := not _rock(column, row - 1)
	sprite.texture = Art.tex("jungle/ground_top_%d" % (1 + (column / 2) % 2) if grass
		else "jungle/ground_fill")
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2((column % 2) * 256.0, 0, 256, 256)
	sprite.position = Vector2(column * T, row * T - 10)
	sprite.scale = Vector2(Art.TILE_SCALE, Art.TILE_SCALE)
	sprite.z_index = -10
	add_child(sprite)
