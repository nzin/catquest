extends Node2D
## The mine cart ride on its own, to tune it before the level around it exists:
## make cart (SPEED=600). Left and Right change the speed, R starts again.

const SPEED := 550.0
const SLOWEST := 350.0
const FASTEST := 800.0
const STEP := 50.0

static var cruise := 0.0    # kept when starting again

var ride: CartRide
var _camera: Camera2D
var _status: Label
var _message: Label
var _help: Label
var _done: ColorRect    # the progress along the ride


func _ready() -> void:
	process_physics_priority = 10    # after the ride has moved
	if cruise == 0:
		cruise = _starting_speed()
	ride = CartRide.new(CartTrack.ride(), cruise)
	add_child(ride)
	var cat: Cat = load("res://scenes/Cat.tscn").instantiate()
	add_child(cat)
	ride.board(cat)

	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(_camera)
	_follow()
	_camera.reset_physics_interpolation()

	_build_hud()
	ride.changed.connect(_show_texts)
	ride.finished.connect(func() -> void:
		Sound.victory())
	Sound.start_music("cave_music")


func _physics_process(_delta: float) -> void:
	_follow()
	_done.size.x = 300.0 * ride.progress()
	_show_texts()

	if Input.is_action_just_pressed("new_level") \
			or (ride.state == CartRide.Run.DONE and Input.is_action_just_pressed("next_level")):
		get_tree().reload_current_scene()
	elif Input.is_action_just_pressed("pause"):
		get_tree().quit()

	var faster := int(Input.is_action_just_pressed("move_right")) \
		- int(Input.is_action_just_pressed("move_left"))
	if faster != 0:
		cruise = clampf(cruise + faster * STEP, SLOWEST, FASTEST)
		ride.cart.cruise = cruise


func _follow() -> void:
	_camera.position = ride.view(get_viewport_rect().size / 2.0)
	_camera.force_update_scroll()


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)

	_status = _label(24)
	_status.position = Vector2(24, 16)
	hud.add_child(_status)

	var bar := ColorRect.new()
	bar.color = Color(1, 1, 1, 0.25)
	bar.position = Vector2(24, 58)
	bar.size = Vector2(300, 10)
	hud.add_child(bar)
	_done = ColorRect.new()
	_done.color = CartRide.WARNING
	_done.size = Vector2(0, 10)
	bar.add_child(_done)

	_message = _label(36)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.anchor_right = 1.0
	_message.offset_top = 90
	_message.offset_bottom = 290
	hud.add_child(_message)

	_help = _label(18)
	_help.anchor_top = 1.0
	_help.anchor_bottom = 1.0
	_help.offset_left = 20
	_help.offset_top = -34
	hud.add_child(_help)
	_show_texts()


func _show_texts() -> void:
	_status.text = tr("CART_STATUS").format([ride.coins_taken, ride.coins_total, ride.bumps,
		int(cruise)])
	_help.text = tr("CART_HELP")
	_message.text = ""
	if ride.state == CartRide.Run.WAITING:
		_message.text = tr("CART_GO")
	elif ride.state == CartRide.Run.DONE:
		_message.text = tr("CART_DONE").format([ride.coins_taken, ride.coins_total,
			ride.bumps])


static func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", CartRide.OUTLINE)
	label.add_theme_constant_override("outline_size", size / 4)
	return label


static func _starting_speed() -> float:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--speed="):
			return clampf(argument.trim_prefix("--speed=").to_float(), SLOWEST, FASTEST)
	return SPEED
