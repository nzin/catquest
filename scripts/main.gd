extends Node2D
## Creates a level, keeps the cat centred and shows the score.

const DEATH_FREEZE_SECONDS := 1.0

const VIEW_Y := 360.0         # camera height on the ground
const HIGH_FLOOR := 288.0     # floors above this screen Y lift the view
const VIEW_LIFT := 1.4        # pixels of view per pixel of climbing
const LOWEST_CAT := 300.0     # under the middle of the screen, when falling

# Kept across scene reloads. -1 and 0: nothing chosen yet.
static var _next_seed := -1
static var _level := 0

var _plan: LevelPlan
var _cat: Cat
var _camera: Camera2D
var _coin_label: Label
var _level_label: Label
var _message: Label
var _help: Label
var _menu: GameMenu
var _checkpoint: Vector2
var _spiders: Array[Spider] = []
var _biter: Spider
var _view_target := VIEW_Y
var _view_y := VIEW_Y
var _coins := 0
var _finished := false


func _ready() -> void:
	# Run after the cat has moved, so the camera is never one frame late.
	process_physics_priority = 10

	var level_seed := _next_seed
	if level_seed < 0:
		level_seed = _seed_from_command_line()
	if level_seed < 0:
		level_seed = _new_seed()
	if _level == 0:
		_level = _starting_level()
	_plan = LevelGenerator.generate(level_seed, _level)

	Background.build(self, not _plan.sky_islands.is_empty())
	_spiders = LevelBuilder.build(self, _plan, _on_coin, _on_chest)

	_cat = load("res://scenes/Cat.tscn").instantiate()
	_checkpoint = Vector2((_plan.spawn_column + 0.5) * Art.TILE,
		Art.surface_y(_plan.elevation_at(_plan.spawn_column)))
	_cat.position = _checkpoint
	add_child(_cat)

	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(_camera)
	_follow_cat()
	_camera.reset_physics_interpolation()
	# Coming from the pause menu, nothing moves until Start: place the view now.
	_camera.force_update_scroll()

	_build_hud()
	_menu = GameMenu.new()
	_menu.cat_changed.connect(_cat.load_color)
	_menu.abandoned.connect(_back_to_start)
	add_child(_menu)
	Sound.start_music()


func _physics_process(delta: float) -> void:
	# Below ground level there is only water: freeze, then come back.
	if _cat.position.y > Art.GROUND_Y + 60:
		Sound.play("splash")
		_menu.freeze(DEATH_FREEZE_SECONDS, _cat.show_blink, _respawn)
		return

	var body := Rect2(_cat.position - Vector2(28, 72), Vector2(56, 72))    # as in Cat.tscn
	for spider in _spiders:
		if spider.touches(body):
			Sound.play("bite")
			spider.bite(_cat.position.x)
			_biter = spider
			_menu.freeze(DEATH_FREEZE_SECONDS, _cat.show_blink, _respawn)
			return

	_remember_safe_spot()
	_move_view(delta)
	_follow_cat()

	if Input.is_action_just_pressed("new_level"):
		_new_map()
	elif _finished and Input.is_action_just_pressed("next_level"):
		# The last level goes on with new maps.
		_level = mini(_level + 1, LevelGenerator.LEVEL_COUNT)
		_new_map()


# Godot sends this to every node when the language changes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _message != null:
		_show_texts()


func _new_map() -> void:
	_next_seed = _new_seed()
	get_tree().reload_current_scene()


# A game started from the main menu begins at the first level again.
func _back_to_start() -> void:
	_level = 0
	_new_map()


# On the last safe spot; collected coins are kept.
func _respawn() -> void:
	_cat.respawn(_checkpoint)    # on the ground, where no spider goes (see below)
	if _biter != null:
		_biter.calm()
		_biter = null
	_view_target = VIEW_Y    # checkpoints are all on the ground
	_view_y = VIEW_Y
	_follow_cat()
	_camera.reset_physics_interpolation()


# Up in the sky, the view rises with the floor the cat lands on. It does not move
# during a jump.
func _move_view(delta: float) -> void:
	if _cat.is_on_floor():
		_view_target = minf(VIEW_Y, VIEW_Y - (HIGH_FLOOR - _cat.position.y) * VIEW_LIFT)
	_view_y = lerpf(_view_y, _view_target, 1.0 - exp(-6.0 * delta))
	# A long fall must not leave the screen.
	_view_y = maxf(_view_y, minf(VIEW_Y, _cat.position.y - LOWEST_CAT))


# Sideways the cat is always in the middle of the screen: the world scrolls.
func _follow_cat() -> void:
	_camera.position = Vector2(_cat.position.x, _view_y)
	_camera.force_update_scroll()


# The last place with floor on both sides, on whichever floor the cat is, and out
# of the spiders' reach.
func _remember_safe_spot() -> void:
	if not _cat.is_on_floor():
		return

	var column := floori(_cat.position.x / Art.TILE)
	var near_spider := _plan.spiders.any(func(s: Dictionary) -> bool:
		return column >= s.column - 1 and column <= s.column + s.width)
	for level in 3:
		if absf(_cat.position.y - Art.surface_y(level)) > 2:
			continue

		var wide := _plan.elevation_at(column - 1) >= level \
			and _plan.elevation_at(column) >= level \
			and _plan.elevation_at(column + 1) >= level
		var crate := _plan.crates.any(func(c: Vector2i) -> bool:
			return c.y == level and absi(c.x - column) <= 1)
		if wide and not crate and not (level == LevelGenerator.BASE and near_spider):
			_checkpoint = Vector2((column + 0.5) * Art.TILE, Art.surface_y(level))


func _on_coin() -> void:
	_coins += 1
	_update_coin_label()


func _on_chest() -> void:
	_finished = true
	_cat.celebrate()
	Sound.victory()
	_show_texts()


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)

	var icon := Sprite2D.new()
	icon.texture = Art.tex("props/gold_coin_01")
	icon.scale = Vector2(0.16, 0.16)
	icon.position = Vector2(44, 44)
	hud.add_child(icon)

	_coin_label = _make_label(32)
	_coin_label.position = Vector2(74, 20)
	hud.add_child(_coin_label)
	_update_coin_label()

	_level_label = _make_label(32)
	_level_label.anchor_left = 1.0    # top right of any screen
	_level_label.anchor_right = 1.0
	_level_label.offset_left = -24
	_level_label.offset_right = -24
	_level_label.offset_top = 20
	_level_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud.add_child(_level_label)

	_help = _make_label(18)
	_help.anchor_top = 1.0    # bottom of any screen
	_help.anchor_bottom = 1.0
	_help.offset_left = 20
	_help.offset_top = -34
	hud.add_child(_help)

	_message = _make_label(36)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.anchor_right = 1.0    # as wide as the screen
	_message.offset_top = 40
	_message.offset_bottom = 240
	hud.add_child(_message)
	_show_texts()


func _show_texts() -> void:
	_level_label.text = tr("LEVEL").format([_plan.level])
	_help.text = "%s      %s" % [tr("HELP"), tr("MAP").format([_plan.seed_value])]
	_message.text = ""
	if _finished:
		var key := "WIN_NEXT" if _plan.level < LevelGenerator.LEVEL_COUNT else "WIN"
		_message.text = tr(key).format([_coins, _plan.coins.size(), _plan.level + 1])


func _update_coin_label() -> void:
	_coin_label.text = "%d / %d" % [_coins, _plan.coins.size()]


static func _make_label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color("2a1638"))
	label.add_theme_constant_override("outline_size", size / 4)
	return label


static func _new_seed() -> int:
	return randi_range(1, 99999)


# Start at another level with:  START_LEVEL=2 make run
static func _starting_level() -> int:
	var text := OS.get_environment("START_LEVEL").strip_edges()
	if text.is_empty():
		return 1
	if text.is_valid_int() and text.to_int() >= 1 and text.to_int() <= LevelGenerator.LEVEL_COUNT:
		return text.to_int()
	push_warning("START_LEVEL=%s ignored: levels go from 1 to %d" % [text, LevelGenerator.LEVEL_COUNT])
	return 1


# Replay a given map with:  godot --path . -- --seed=1234
static func _seed_from_command_line() -> int:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			var text := argument.trim_prefix("--seed=")
			if text.is_valid_int():
				return text.to_int()
	return -1
