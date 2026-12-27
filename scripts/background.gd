class_name Background
## Sky, clouds and hills. Far layers scroll slower than the level.


static func build(parent: Node, open_sky := false) -> void:
	# The sky never moves.
	var sky := CanvasLayer.new()
	sky.layer = -10
	var gradient := TextureRect.new()
	gradient.texture = Art.tex("sky/sky" if open_sky else "bg/sky_stripe")
	gradient.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gradient.stretch_mode = TextureRect.STRETCH_SCALE
	gradient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.add_child(gradient)
	parent.add_child(sky)

	if open_sky:
		_build_island_sky(parent)
	else:
		var clouds := _layer(parent, 0.1, 2000, -103)
		_place(clouds, "bg/cloud_03", Vector2(250, 130), 0.35)
		_place(clouds, "bg/cloud_04", Vector2(950, 230), 0.35)
		_place(clouds, "bg/cloud_02", Vector2(1600, 90), 0.4)

	var mountains := _layer(parent, 0.2, 1356, -102)
	_place(mountains, "bg/background_mountains", Vector2(678, Art.GROUND_Y - 78), 0.6)

	var hills := _layer(parent, 0.4, 2200, -101)
	_place(hills, "bg/foreground_hill_03_light_pink", Vector2(250, Art.GROUND_Y + 92), 0.3)
	_place(hills, "bg/foreground_hill_01_light_green", Vector2(820, Art.GROUND_Y + 192), 0.28)
	_place(hills, "bg/foreground_hill_02_light_purple", Vector2(1350, Art.GROUND_Y + 152), 0.27)
	_place(hills, "bg/foreground_hill_01_light_green", Vector2(1850, Art.GROUND_Y + 292), 0.33)


# A sky full of smoke and glow, with volcanoes far off.
static func build_volcano(parent: Node) -> void:
	var sky := CanvasLayer.new()
	sky.layer = -10
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	colors.colors = PackedColorArray([Color("1d0f2e"), Color("5e1c2c"), Color("c2541c")])
	var gradient := GradientTexture2D.new()
	gradient.gradient = colors
	gradient.fill_from = Vector2(0, 0)
	gradient.fill_to = Vector2(0, 1)
	var fill := TextureRect.new()
	fill.texture = gradient
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.add_child(fill)
	parent.add_child(sky)

	var far := _layer(parent, 0.1, 2400, -103, 0.04)
	_place(far, "castle/volcano_3", Vector2(500, 660), 0.8)
	_place(far, "castle/volcano_1", Vector2(1500, 620), 0.7)
	_place(far, "castle/volcano_4", Vector2(2150, 670), 0.6)
	far.modulate = Color(0.42, 0.26, 0.36, 0.45)    # faint: not a thing to walk into
	var near := _layer(parent, 0.22, 2000, -102, 0.1)
	_place(near, "castle/volcano_2", Vector2(200, 790), 0.65)
	_place(near, "castle/volcano_5", Vector2(1300, 810), 0.55)
	near.modulate = Color(0.6, 0.36, 0.38, 0.45)


# Big clouds and distant islands. They barely move when the view climbs, so the
# sky stays full up there.
static func _build_island_sky(parent: Node) -> void:
	var clouds := _layer(parent, 0.08, 2200, -105, 0.15)
	_place(clouds, "sky/cloud_1", Vector2(250, 120), 0.8)
	_place(clouds, "sky/cloud_3", Vector2(900, 360), 0.8)
	_place(clouds, "sky/cloud_2", Vector2(1450, 60), 0.6)
	_place(clouds, "sky/cloud_5", Vector2(1900, 280), 0.7)
	_place(clouds, "sky/cloud_4", Vector2(600, -80), 0.6)

	var islands := _layer(parent, 0.2, 2600, -104, 0.3)
	_place(islands, "sky/far_island_1", Vector2(560, 250), 0.6)
	_place(islands, "sky/far_island_2", Vector2(1500, 150), 0.55)
	_place(islands, "sky/far_island_1", Vector2(2150, 340), 0.4)


# `rise` is how much the layer follows the view up and down: 1 like the level.
static func _layer(parent: Node, speed: float, repeat_width: float, z: int,
		rise := 1.0) -> Parallax2D:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(speed, rise)
	layer.repeat_size = Vector2(repeat_width, 0)
	layer.repeat_times = 4
	layer.z_index = z
	parent.add_child(layer)
	return layer


static func _place(parent: Node, path: String, center: Vector2, size: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex(path)
	sprite.position = center
	sprite.scale = Vector2(size, size)
	parent.add_child(sprite)
