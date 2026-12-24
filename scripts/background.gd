class_name Background
## Sky, clouds and hills. Far layers scroll slower than the level.


static func build(parent: Node) -> void:
	# The sky never moves.
	var sky := CanvasLayer.new()
	sky.layer = -10
	var gradient := TextureRect.new()
	gradient.texture = Art.tex("bg/sky_stripe")
	gradient.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gradient.stretch_mode = TextureRect.STRETCH_SCALE
	gradient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.add_child(gradient)
	parent.add_child(sky)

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


static func _layer(parent: Node, speed: float, repeat_width: float, z: int) -> Parallax2D:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(speed, 1)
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
