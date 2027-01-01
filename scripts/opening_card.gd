class_name OpeningCard
extends CanvasLayer
## The studio card that opens the intro, in the manner of the old films, made of
## the game's own art: the pet meows twice in a round window wreathed with
## bushes, where a studio would have its lion, and around it are places of the
## adventure. Its first picture, the window still empty, is the splash screen.

signal done

const PICTURE := Vector2(1280, 720)
const MIDDLE := Vector2(640, 270)    # of the round window
const RADIUS := 160.0
const SKY := Color("7feaff")         # the splash screen's too (project.godot)
const OUTLINE := Color("2a1638")

const PET_AT := 0.3
const SIGN_AT := 0.5
const MEOWS := [[0.9, 1.35], [1.75, 2.45]]    # mouth open from, to
const FADE_AT := 3.1
const FADE_SECONDS := 0.4

# Mouth shut, then open: the picture, and where the paws are in it. Small enough
# to stay sharp on a large screen.
const CAT_POSES := [["sitting_000", Vector2(340, 522)], ["hang_000", Vector2(385, 520)]]
const DOG_POSES := [["idle_000", Vector2(365, 507)], ["scratch_004", Vector2(365, 507)]]
const CAT_SIZE := 0.48
const DOG_SIZE := 0.44
const FLOOR := 92.0    # under the paws, from the middle of the window

## Set before adding it: no pet, no subtitle and nothing moving.
var still := false

var _card := Node2D.new()      # everything, to fade it out at once
var _emblem := Node2D.new()    # the window and its wreath, to make it hop
var _pet := Sprite2D.new()
var _sign := Node2D.new()
var _floating: Array = []      # [node, where it rests, its phase]
var _time := 0.0
var _open := false


func _ready() -> void:
	layer = 5
	add_child(_card)
	_build_sky()
	_build_places()
	_build_emblem()
	_build_words()
	get_viewport().size_changed.connect(_centre)
	_centre()
	set_process(not still)


func _process(delta: float) -> void:
	_time += delta

	for item: Array in _floating:
		item[0].position = item[1] + Vector2(0, 7.0 * sin(_time * 2.2 + item[2]))

	# The pet pops up in the window, and the sign with it.
	_pet.visible = _time >= PET_AT
	_pet.scale = Vector2.ONE * _pet_size() * _pop((_time - PET_AT) / 0.35)
	_sign.visible = _time >= SIGN_AT
	_sign.scale = Vector2.ONE * _pop((_time - SIGN_AT) / 0.35)

	var open := MEOWS.any(func(meow: Array) -> bool:
		return _time >= meow[0] and _time < meow[1])
	if open != _open:
		_open = open
		_show_pose()
		if open:
			Sound.cry(3.0)
	_emblem.scale = Vector2.ONE * move_toward(_emblem.scale.x, 1.07 if open else 1.0, delta * 0.8)

	_card.modulate.a = 1.0 - clampf((_time - FADE_AT) / FADE_SECONDS, 0.0, 1.0)
	if _time >= FADE_AT + FADE_SECONDS:
		set_process(false)
		done.emit()
		queue_free()


# In the middle of screens of other shapes, the same sky all round.
func _centre() -> void:
	offset = (get_viewport().get_visible_rect().size - PICTURE) / 2.0


# From nothing to full size, going a little past it on the way.
static func _pop(t: float) -> float:
	return Tween.interpolate_value(0.0, 1.0, clampf(t, 0.0, 1.0), 1.0,
		Tween.TRANS_BACK, Tween.EASE_OUT)


# A plain sky with rays of light behind the window. They die out before the edges,
# so that the picture has none on a screen of another shape.
func _build_sky() -> void:
	var back := ColorRect.new()
	back.color = SKY
	back.position = -PICTURE * 2
	back.size = PICTURE * 5
	_card.add_child(back)

	var rays := Node2D.new()
	rays.position = MIDDLE
	rays.draw.connect(func() -> void:
		var light := Color(1, 1, 1, 0.45)
		var gone := Color(1, 1, 1, 0.0)
		for i in 18:
			var from := TAU * i / 18
			rays.draw_polygon(PackedVector2Array([Vector2.ZERO,
					Vector2.from_angle(from) * 500, Vector2.from_angle(from + TAU / 36) * 500]),
				PackedColorArray([light, gone, gone])))
	_card.add_child(rays)

	for cloud: Array in [["cloud_1", Vector2(150, 260), 0.45], ["cloud_2", Vector2(1150, 330), 0.4],
			["cloud_3", Vector2(420, 70), 0.3], ["cloud_1", Vector2(900, 90), 0.3]]:
		_add_picture(_card, "sky/%s" % cloud[0], cloud[1], cloud[2])


# The adventure around the window: the jungle and the treasure on one floating
# island, the caves and the mine on another, and the ships of the sky.
func _build_places() -> void:
	var ship := _add_picture(_card, "quest/ship", Vector2(215, 160), 0.13)
	var airship := _add_picture(_card, "quest/airship", Vector2(1065, 155), 0.23)

	var left := _add_island(Vector2(230, 470), 1)
	_add_standing(left, "jungle/palm_1", Vector2(-55, 8), 0.34)
	_add_standing(left, "quest/chest", Vector2(40, 6), 0.65)

	var right := _add_island(Vector2(1050, 470), 2)
	_add_standing(right, "cave/crystal_1", Vector2(-75, 8), 0.5)
	_add_standing(right, "mine/crystal_purple", Vector2(-20, 10), 0.5)
	_add_standing(right, "mine/lamp", Vector2(68, 8), 0.5)

	var phase := 0.0
	for node: Node2D in [ship, airship, left, right]:
		_floating.append([node, node.position, phase])
		phase += 1.7


# An island to stand things on: its grass is at the node itself.
func _add_island(at: Vector2, art: int) -> Node2D:
	var island := Node2D.new()
	island.position = at
	_card.add_child(island)
	var size := 0.27
	var picture := _add_picture(island, "sky/island_%d" % art, Vector2.ZERO, size)
	picture.position.y = (picture.texture.get_height() / 2.0
		- LevelBuilder.ISLAND_SURFACE[art - 1]) * size
	return island


func _build_emblem() -> void:
	_emblem.position = MIDDLE
	_card.add_child(_emblem)

	for side: float in [-1.0, 1.0]:    # curls of fern behind the foot of the wreath
		var fern := _add_picture(_emblem, "env/fiddle_head_large_green_01",
			Vector2(side * 190, 105), 0.3)
		fern.rotation = side * 0.75
		fern.flip_h = side < 0

	# Bushes all round, their flat side to the middle.
	for ring: Array in [[18, 0.0, "bush_01_dark_green", 0.15, 26.0],
			[18, 0.5, "bush_03_light_green", 0.23, 12.0]]:
		for i in int(ring[0]):
			var angle: float = TAU * (i + ring[1]) / ring[0]
			var bush := _add_picture(_emblem, "env/%s" % ring[2],
				Vector2.from_angle(angle) * (RADIUS + ring[4]), ring[3])
			bush.rotation = angle + PI / 2

	_build_window()

	var rim := Node2D.new()
	rim.draw.connect(func() -> void:
		rim.draw_circle(Vector2.ZERO, RADIUS, OUTLINE, false, 9.0, true)
		rim.draw_circle(Vector2.ZERO, RADIUS - 7, Color("ffd35a"), false, 6.0, true))
	_emblem.add_child(rim)

	# The heads of the tulips, and two other flowers, on the lower wreath.
	var flowers := [["tulip_red", 62.0], ["tulip_white", 78.0], ["tulip_yellow", 102.0],
		["tulip_red", 118.0]]
	for flower: Array in flowers:
		var angle := deg_to_rad(flower[1])
		var head := _add_picture(_emblem, "env/%s" % flower[0],
			Vector2.from_angle(angle) * (RADIUS + 22), 0.31)
		head.region_enabled = true
		head.region_rect = Rect2(0, 0, 118, 145)
		head.rotation = (angle - PI / 2) * 0.6
	_add_picture(_emblem, "env/snowdrop_pink", Vector2.from_angle(deg_to_rad(38)) * 190, 0.25)
	var bell := _add_picture(_emblem, "env/snowdrop_pink",
		Vector2.from_angle(deg_to_rad(142)) * 190, 0.25)
	bell.flip_h = true


# What is seen through the window: sky, a hill, grass, and the pet on it.
func _build_window() -> void:
	var window := Node2D.new()
	window.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	window.draw.connect(func() -> void:
		window.draw_circle(Vector2.ZERO, RADIUS - 4, Color.WHITE))
	_emblem.add_child(window)

	var sky := _add_picture(window, "bg/sky_stripe", Vector2.ZERO, 1.0)
	sky.scale = Vector2.ONE * RADIUS * 2 / sky.texture.get_size()
	_add_picture(window, "bg/foreground_hill_03_light_pink", Vector2(20, 210), 0.25)
	for column in range(-2, 2):
		_add_picture(window, "tiles/purple/block-top-with-platform-horizontal-repeating",
			Vector2((column + 0.5) * Art.TILE, FLOOR - 4 + Art.TILE / 2), Art.TILE_SCALE)

	_pet.centered = false
	_pet.position = Vector2(0, FLOOR)
	_pet.visible = false
	_show_pose()
	window.add_child(_pet)


# "Cat Quest", and under it a plank that says what the game is about.
func _build_words() -> void:
	var title := _add_text(_card, "Cat Quest", 100, Color("ffd35a"))    # not translated
	title.position = Vector2(0, 468)

	_sign.position = Vector2(PICTURE.x / 2, 646)
	_sign.visible = false
	_card.add_child(_sign)
	if still:    # the splash is one picture for every language
		return
	var plank := _add_picture(_sign, "jungle/plank", Vector2.ZERO, 1.0)
	plank.scale = Vector2(1.0, 0.8)
	var subtitle := _add_text(_sign, tr("SUBTITLE"), 32, Color.WHITE)
	subtitle.position = Vector2(-PICTURE.x / 2, -subtitle.size.y / 2.0)


func _show_pose() -> void:
	var pose: Array = (DOG_POSES if Settings.is_dog() else CAT_POSES)[int(_open)]
	_pet.texture = Art.tex("%s/%s" % [Settings.pet_folder(), pose[0]])
	_pet.offset = -pose[1]    # so that it stands on its paws


static func _pet_size() -> float:
	return DOG_SIZE if Settings.is_dog() else CAT_SIZE


func _add_picture(parent: Node, path: String, at: Vector2, size: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex(path)
	sprite.position = at
	sprite.scale = Vector2(size, size)
	parent.add_child(sprite)
	return sprite


func _add_standing(parent: Node, path: String, feet: Vector2, size: float) -> void:
	parent.add_child(Art.standing(path, feet, size, 0))


# A line of outlined letters as wide as the picture.
func _add_text(parent: Node, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", size / 4)
	label.size = Vector2(PICTURE.x, 0)
	parent.add_child(label)
	return label
