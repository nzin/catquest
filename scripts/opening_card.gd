class_name OpeningCard
extends CanvasLayer
## The studio card that opens the intro, in the manner of the old films: the head
## of the pet (lion_head.gd), in a golden wreath, roars once where a studio would
## have its lion, leaning out over it, and around are places of the adventure. Its first picture, the
## wreath still empty, is the splash screen.

signal done

const PICTURE := Vector2(1280, 720)
const MIDDLE := Vector2(640, 270)    # of the round window
const RADIUS := 160.0
const INSIDE := RADIUS - 13.0    # within the ring
const LEDGE := 110.0    # under this, the window holds the head in: over it, it may lean out
const SKY := Color("7feaff")         # the splash screen's too (project.godot)
const OUTLINE := Color("2a1638")
const GOLD := Color("ffd35a")
const GILDING := preload("res://scripts/gold.gdshader")

const PET_AT := 0.3
const SIGN_AT := 0.5
const FADE_AT := 6.0
const FADE_SECONDS := 0.4
const HEAD_SIZE := 0.74    # of the window: room for the head to move about
const HEAD_AT := Vector2(0, 2)

## Set before adding it: no pet, no subtitle and nothing moving.
var still := false

var _card := Node2D.new()      # everything, to fade it out at once
var _emblem := Node2D.new()    # the window and its wreath, to make it hop
var _pet: LionHead
var _dark: Sprite2D            # over the pet until it comes out
var _sign := Node2D.new()
var _floating: Array = []      # [node, where it rests, its phase]
var _time := 0.0
var _roared := false
var _gilding := ShaderMaterial.new()


func _ready() -> void:
	layer = 5
	_gilding.shader = GILDING
	# Moved every frame from here: nothing to interpolate between physics ticks.
	_card.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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

	# The wreath stays still: only the head moves.
	if _time >= LionHead.ROAR_AT and not _roared:
		_roared = true
		Sound.play("growl" if Settings.is_dog() else "roar")
	# Out of the dark: fading the parts themselves would show them through each other.
	_pet.visible = _time >= PET_AT
	_dark.modulate.a = 1.0 - clampf((_time - PET_AT) / 0.5, 0.0, 1.0)
	_pet.pose(_time, HEAD_AT, _head_size())
	_sign.visible = _time >= SIGN_AT
	_sign.scale = Vector2.ONE * _pop((_time - SIGN_AT) / 0.35)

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


# A round light, from `heart` in the middle to `rim` at `radius`.
func _add_glow(parent: Node, at: Vector2, radius: float, heart: Color, rim: Color) -> Sprite2D:
	var colors := Gradient.new()
	colors.set_color(0, heart)
	colors.set_color(1, rim)
	var texture := GradientTexture2D.new()
	texture.gradient = colors
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 512
	texture.height = 512
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = Vector2.ONE * radius / 256.0
	parent.add_child(sprite)
	return sprite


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
		var fern := _add_gold(_emblem, "env/fiddle_head_large_green_01",
			Vector2(side * 190, 105), 0.3)
		fern.rotation = side * 0.75
		fern.flip_h = side < 0

	# Bushes all round, their flat side to the middle, the outer ones darker.
	for ring: Array in [[18, 0.0, "bush_01_dark_green", 0.15, 26.0, 0.78],
			[18, 0.5, "bush_03_light_green", 0.23, 12.0, 1.0]]:
		for i in int(ring[0]):
			var angle: float = TAU * (i + ring[1]) / ring[0]
			var bush := _add_gold(_emblem, "env/%s" % ring[2],
				Vector2.from_angle(angle) * (RADIUS + ring[4]), ring[3])
			bush.rotation = angle + PI / 2
			bush.self_modulate = Color(ring[5], ring[5], ring[5])

	_build_window()

	var rim := Node2D.new()
	rim.draw.connect(func() -> void:
		rim.draw_circle(Vector2.ZERO, RADIUS + 3, OUTLINE, false, 5.0, true)
		rim.draw_circle(Vector2.ZERO, RADIUS - 5, Color("b9811c"), false, 13.0, true)
		rim.draw_circle(Vector2.ZERO, RADIUS - 3, GOLD, false, 6.0, true)
		rim.draw_circle(Vector2.ZERO, RADIUS - 12, OUTLINE, false, 3.0, true)
		for i in 44:    # beads
			rim.draw_circle(Vector2.from_angle(TAU * i / 44) * (RADIUS - 8), 2.2,
				Color("fff0a8"), true, -1.0, true))
	_emblem.add_child(rim)

	for degrees: float in [50.0, 70.0, 90.0, 110.0, 130.0]:    # coins on the lower wreath
		_add_picture(_emblem, "props/gold_coin_01",
			Vector2.from_angle(deg_to_rad(degrees)) * (RADIUS + 24), 0.17)

	_build_pet()    # last: its head passes in front of the wreath


# What is seen through the window: a warm dark, and the neck of the pet.
func _build_window() -> void:
	var window := Node2D.new()
	window.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	window.draw.connect(func() -> void:
		window.draw_circle(Vector2.ZERO, RADIUS - 6, Color("2b0b16")))
	_emblem.add_child(window)
	_add_glow(window, Vector2.ZERO, RADIUS * 1.15, Color("b4552f"), Color("2b0b16"))
	_pet = LionHead.new("alsatian" if Settings.is_dog() else Settings.cat_folder())
	window.add_child(_pet.body)


# The head of the pet, cut at the foot of the window and free above, and the dark
# it comes out of.
func _build_pet() -> void:
	var stage := _add_mask(_stage())
	stage.add_child(_pet)
	_pet.visible = false

	var ring := PackedVector2Array()
	for i in 64:
		ring.append(Vector2.from_angle(TAU * i / 64) * INSIDE)
	_dark = _add_glow(_add_mask(ring), Vector2.ZERO, RADIUS * 1.15, Color("b4552f"),
		Color("2b0b16"))
	_dark.visible = not still


# A node that shows of its children only what is inside a shape.
func _add_mask(shape: PackedVector2Array) -> Node2D:
	var mask := Node2D.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.draw.connect(func() -> void: mask.draw_colored_polygon(shape, Color.WHITE))
	_emblem.add_child(mask)
	return mask


# All the room above the ledge, and the foot of the window under it.
static func _stage() -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(-400, -400), Vector2(400, -400),
		Vector2(400, LEDGE)])
	var from := asin(LEDGE / INSIDE)
	for i in 25:
		points.append(Vector2.from_angle(lerpf(from, PI - from, i / 24.0)) * INSIDE)
	points.append(Vector2(-400, LEDGE))
	return points


# "Cat Quest", and under it a plank that says what the game is about.
func _build_words() -> void:
	var title := _add_text(_card, "Cat Quest", 100, GOLD)    # not translated
	title.add_theme_color_override("font_outline_color", Color("7a4a0c"))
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


# The square of the parts, in the window.
static func _head_size() -> float:
	return HEAD_SIZE * RADIUS * 2 / 720.0


func _add_picture(parent: Node, path: String, at: Vector2, size: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex(path)
	sprite.position = at
	sprite.scale = Vector2(size, size)
	parent.add_child(sprite)
	return sprite


func _add_gold(parent: Node, path: String, at: Vector2, size: float) -> Sprite2D:
	var sprite := _add_picture(parent, path, at, size)
	sprite.material = _gilding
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
