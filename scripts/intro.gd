extends Node2D
## The short scene before the game: after the studio card (opening_card.gd), the
## pet runs in, picks up the coins and sits down under the title. Any key, click
## or tap skips it all. Its first picture, with nothing moving yet, is also the
## splash screen (tools/make_splash.gd).

const GAME := "res://scenes/Main.tscn"
const CENTER := Vector2(640, 360)    # of the 1280 x 720 picture
const WAIT := 0.2                    # after the card, before the pet comes in
const SPEED := 430.0
const SIT_AT := 640.0
const SITTING_SECONDS := 1.5         # then the game starts
const FADE_SECONDS := 0.4
const COINS_AT := [190.0, 290.0, 390.0, 490.0]
const OUTLINE := Color("2a1638")

## Set before adding the scene: nothing moves, and there is no pet.
var still := false

var _cat: Cat
var _pet: AnimatedSprite2D
var _title: Label
var _card: OpeningCard    # null once it has gone
var _time := 0.0
var _sat_for := -1.0    # since the pet stopped, -1 while it is on its way
var _leaving := false


func _ready() -> void:
	if not still and _asked_for_a_level():
		set_physics_process(false)
		set_process_input(false)
		get_tree().change_scene_to_file.call_deferred(GAME)
		return

	Background.build(self)
	_build_ground()
	_decorate()

	var camera := Camera2D.new()    # keeps the picture centred on any screen
	camera.position = CENTER
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)

	_title = _add_label(self, "Cat Quest", 130, 110)    # the name is not translated
	_title.add_theme_color_override("font_color", Color("ffd35a"))

	for x in COINS_AT:
		var coin := Coin.new()
		coin.position = Vector2(x, Art.GROUND_Y - 34)
		add_child(coin)
		if still:    # face on, not caught edge on in mid spin
			var spin: AnimatedSprite2D = coin.get_child(0)
			spin.stop()

	_card = OpeningCard.new()
	_card.still = still
	add_child(_card)
	if still:
		set_physics_process(false)
		set_process_input(false)
		return
	_card.done.connect(_start_scene)
	_add_hint()

	# The pet of the settings, moved from here instead of by the keys.
	_cat = load("res://scenes/Cat.tscn").instantiate()
	var left_edge := CENTER.x - get_viewport_rect().size.x / 2.0
	_cat.position = Vector2(left_edge - 150, Art.GROUND_Y)
	add_child(_cat)
	_cat.set_physics_process(false)
	_pet = _cat.get_node("Sprite")
	_pet.play("idle")


func _physics_process(delta: float) -> void:
	if _card != null:
		return
	if _sat_for >= 0:
		_sat_for += delta
		if _sat_for >= SITTING_SECONDS:
			_leave()
		return

	_time += delta
	if _time < WAIT:
		return
	_pet.play("run")
	_cat.position.x = minf(_cat.position.x + SPEED * delta, SIT_AT)
	if _cat.position.x >= SIT_AT:
		_arrive()


func _input(event: InputEvent) -> void:
	if event.is_action("toggle_music"):    # that key is for the music
		return
	var button := event is InputEventMouseButton or event is InputEventJoypadButton \
		or event is InputEventScreenTouch or (event is InputEventKey and not event.is_echo())
	if button and event.is_pressed():
		get_viewport().set_input_as_handled()
		_leave()


func _start_scene() -> void:
	_card = null
	Sound.start_music()    # it goes on in the game


# The pet sits down, and the title hops.
func _arrive() -> void:
	_sat_for = 0.0
	_pet.play("sit_down")    # quietly: the card has done the roaring
	var tween := create_tween()
	tween.tween_property(_title, "scale", Vector2.ONE * 1.15, 0.12)
	tween.tween_property(_title, "scale", Vector2.ONE, 0.45) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _leave() -> void:
	if _leaving:
		return
	_leaving = true

	var over := CanvasLayer.new()
	over.layer = 10
	add_child(over)
	var shade := ColorRect.new()
	shade.color = Color(OUTLINE, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(shade)

	var tween := create_tween()
	tween.tween_property(shade, "color:a", 1.0, FADE_SECONDS)
	tween.tween_callback(get_tree().change_scene_to_file.bind(GAME))


# START_LEVEL=2 or --seed=1234 are for trying a level: no waiting then.
static func _asked_for_a_level() -> bool:
	return not OS.get_environment("START_LEVEL").strip_edges().is_empty() \
		or Array(OS.get_cmdline_user_args()).any(
			func(argument: String) -> bool: return argument.begins_with("--seed="))


# Wider than the picture, and deeper, for the screens of other shapes.
func _build_ground() -> void:
	for column in range(-12, 26):
		for row in 4:
			var tile := Sprite2D.new()
			tile.texture = Art.tex("tiles/purple/%s" % ("fill-texture" if row > 0
				else "block-top-with-platform-horizontal-repeating"))
			tile.centered = false
			tile.position = Vector2(column * Art.TILE, Art.GROUND_Y - 4 + row * Art.TILE)
			tile.scale = Vector2(Art.TILE_SCALE, Art.TILE_SCALE)
			tile.z_index = -10
			add_child(tile)


func _decorate() -> void:
	var ground := Art.GROUND_Y + 4
	for tree: Array in [[110.0, "pink", 1], [1150.0, "light_green", 2]]:
		var feet := Vector2(tree[0], ground)
		add_child(Art.standing("env/tree_trunk_01", feet, 0.3, -13))
		add_child(Art.standing("env/tree_top_0%d_%s" % [tree[2], tree[1]],
			feet - Vector2(0, 260), 0.26, -12))
	for plant: Array in [["bush_02_light_green", 235.0, 0.2], ["tulip_red", 780.0, 0.18],
			["tulip_yellow", 830.0, 0.18], ["grass_green_01", 940.0, 0.25],
			["bush_01_pink", 1050.0, 0.2]]:
		add_child(Art.standing("env/%s" % plant[0], Vector2(plant[1], ground), plant[2], -3))


# How to skip, at the bottom of any screen, over the card too.
func _add_hint() -> void:
	var front := CanvasLayer.new()
	front.layer = 8
	add_child(front)
	var hint := _add_label(front, tr("SKIP_INTRO"), 20, 0)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -34


# A line of text across the middle of the picture, in front of the scenery.
func _add_label(parent: Node, text: String, size: int, top: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", size / 4)
	label.position = Vector2(0, top)
	label.size = Vector2(CENTER.x * 2, 0)
	label.z_index = 5
	parent.add_child(label)
	label.pivot_offset = label.size / 2.0    # it grows from its middle
	return label
