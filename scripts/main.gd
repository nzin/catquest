extends Node2D
## Creates a level, keeps the cat centred and shows the score.

const DEATH_FREEZE_SECONDS := 1.0

# Medium difficulty only.
const START_LIVES := 3
const MAX_LIVES := 6
const COINS_PER_LIFE := 100    # counted over all the levels
const TIME_LIMITS := {1: 90, 2: 120, 3: 150, 4: 180, 5: 240, 6: 300, 7: 480, 8: 900, 9: 900, 10: 420}    # seconds, for each level
const LAST_SECONDS := 15       # the timer turns red
const NEWS_SECONDS := 3.0      # how long a piece of news stays up

const VIEW_Y := 360.0         # camera height on the ground
const HIGH_FLOOR := 288.0     # floors above this screen Y lift the view
const VIEW_LIFT := 1.4        # pixels of view per pixel of climbing
const LOWEST_CAT := 300.0     # under the middle of the screen, when falling

# Kept across scene reloads. -1 and 0: nothing chosen yet.
static var _next_seed := -1
static var _level := 0
static var _lives := START_LIVES
static var _life_coins := 0    # towards the next life

var _plan: LevelPlan
var _cave: Cave              # the Ice Caverns, or null outdoors
var _castle: Castle          # the Sky Castle, or null elsewhere
var _jungle: JungleLevel     # the Jungle and the Mine, or null elsewhere
var _cat: Cat
var _camera: Camera2D
var _coin_label: Label
var _level_label: Label
var _medium_hud: Control      # lives and timer
var _lives_icon: Sprite2D
var _lives_label: Label
var _next_life_label: Label
var _time_label: Label
var _time_left := 0.0
var _time_up := false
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
var _news := ""              # something that happened out of sight, to tell
var _news_left := 0.0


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
	_time_left = TIME_LIMITS[_plan.level]

	if not _plan.jungle.is_empty():
		_jungle = JungleLevel.create(_plan, _on_coin, _on_chest)
		add_child(_jungle)
		_jungle.told.connect(_tell)
		_jungle.coins_changed.connect(_update_coin_label)
		_jungle.extra_life.connect(_on_extra_life)
		_jungle.moved.connect(_on_moved)
	elif not _plan.castle.is_empty():
		Background.build_volcano(self)
		_castle = Castle.create(_plan, _on_coin, _on_chest)
		add_child(_castle)
		_castle.told.connect(_tell)
	elif _plan.cave.is_empty():
		Background.build(self, not _plan.sky_islands.is_empty())
		_spiders = LevelBuilder.build(self, _plan, _on_coin, _on_chest)
	else:
		_cave = Cave.create(_plan, _on_coin, _on_chest)
		add_child(_cave)
		_spiders = _cave.spiders

	_cat = load("res://scenes/Cat.tscn").instantiate()
	if _jungle != null:
		_checkpoint = _jungle.spawn
		_jungle.cat = _cat
	elif _castle != null:
		_checkpoint = _castle.spawn
		_castle.cat = _cat
	elif _cave == null:
		_checkpoint = Vector2((_plan.spawn_column + 0.5) * Art.TILE,
			Art.surface_y(_plan.elevation_at(_plan.spawn_column)))
	else:
		_checkpoint = _cave.spawn
		_cave.cat = _cat
	_cat.position = _checkpoint
	add_child(_cat)
	_reset_view()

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
	_menu.cat_changed.connect(_update_medium_hud)
	_menu.difficulty_changed.connect(_update_medium_hud)
	_menu.difficulty_changed.connect(_show_texts)
	_menu.abandoned.connect(_back_to_start)
	add_child(_menu)
	Sound.start_music("music" if _cave == null else "cave_music")    # the caverns have theirs


func _physics_process(delta: float) -> void:
	# Below ground level there is only water, or lava: freeze, then come back.
	var fell := _cave == null and _cat.position.y > Art.GROUND_Y + 60
	if _jungle != null:
		fell = not _cat.held and _jungle.fell(_cat.position)
	if _castle != null:
		fell = not _cat.held and _castle.fell(_cat.position, _checkpoint)
	if fell:
		Sound.play("splash" if _castle == null else "meow")
		_die()
		return

	var body := Rect2(_cat.position - Vector2(28, 72), Vector2(56, 72))    # as in Cat.tscn
	for spider in _spiders if _jungle == null else _jungle.spiders():
		if spider.touches(body):
			Sound.play("bite")
			spider.bite(_cat.position.x)
			_biter = spider
			_die()
			return

	if (_cave != null and _cave.hurts(body)) \
			or (_castle != null and not _cat.held and _castle.hurts(body)) \
			or (_jungle != null and not _cat.held and _jungle.hurts(body)):
		Sound.play("meow")
		_die()
		return

	# The clock runs from the moment the cat is awake until the chest.
	if Settings.is_medium() and _cat.state == Cat.Mood.PLAYING and not _finished:
		_time_left -= delta
		_update_time_label()
		if _time_left <= 0:
			_time_up = true
			_show_texts()
			Sound.play("meow")
			_die()
			return

	if _news_left > 0:
		_news_left -= delta
		if _news_left <= 0:
			_news = ""
			_show_texts()

	_remember_safe_spot()
	_move_view(delta)
	_follow_cat()

	# A new map at will would refill the timer and the coins: easy only.
	if Input.is_action_just_pressed("new_level") and not Settings.is_medium():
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
	_lives = START_LIVES
	_life_coins = 0
	_new_map()


# Water, a spider or the clock. In medium it costs a life, and the last one ends
# the game.
func _die() -> void:
	if Settings.is_medium():
		_lives -= 1
		_update_medium_hud()
	var then := _respawn
	if _lives <= 0:
		then = _menu.show_game_over
	_menu.freeze(DEATH_FREEZE_SECONDS, _cat.show_blink, then)


# On the last safe spot; collected coins are kept.
func _respawn() -> void:
	_cat.respawn(_checkpoint)    # on the ground, where no spider goes (see below)
	if _cave != null:
		_cave.reset()
	if _castle != null:
		_castle.reset()
	if _jungle != null:
		_jungle.reset()
	if _biter != null:
		_biter.calm()
		_biter = null
	if _time_up:
		_time_up = false
		_time_left = TIME_LIMITS[_plan.level]    # a full clock for the next try
		_update_time_label()
		_show_texts()
	_reset_view()
	_follow_cat()
	_camera.reset_physics_interpolation()


# Checkpoints are all on a ground floor.
func _reset_view() -> void:
	if _jungle != null:
		_jungle.reset_view()
		return
	_view_target = VIEW_Y if _cave == null else _cave_view(_checkpoint.y - 100)
	if _castle != null:
		_view_target = _castle_view(_checkpoint.y - 100)
	_view_y = _view_target


# In the caverns the view follows up and down, and stays inside the map.
func _cave_view(y: float) -> float:
	var half := get_viewport_rect().size.y / 2.0
	return clampf(y, half, _cave.height - half)


# Over the lava the view goes as high as the cat climbs, but not under the sea.
func _castle_view(y: float) -> float:
	return minf(y, _castle.lava_y + 130 - get_viewport_rect().size.y / 2.0)


# Up in the sky, the view rises with the floor the cat lands on. It does not move
# during a jump.
func _move_view(delta: float) -> void:
	if _jungle != null:
		_jungle.move_view(delta)
		return
	if _castle != null:
		if _cat.is_on_floor() or _cat.held:
			_view_target = _cat.position.y - 100
		_view_y = lerpf(_view_y, _castle_view(_view_target), 1.0 - exp(-6.0 * delta))
		# A long fall or a high flight must not leave the screen.
		_view_y = clampf(_view_y, _castle_view(_cat.position.y - 240),
			_castle_view(_cat.position.y + 200))
		return

	if _cave != null:
		if _cat.is_on_floor():
			_view_target = _cat.position.y - 100
		_view_y = lerpf(_view_y, _cave_view(_view_target), 1.0 - exp(-6.0 * delta))
		# A long fall or a high jump must not leave the screen.
		_view_y = clampf(_view_y, _cat.position.y - 260, _cat.position.y + 220)
		return

	if _cat.is_on_floor():
		_view_target = minf(VIEW_Y, VIEW_Y - (HIGH_FLOOR - _cat.position.y) * VIEW_LIFT)
	_view_y = lerpf(_view_y, _view_target, 1.0 - exp(-6.0 * delta))
	# A long fall must not leave the screen.
	_view_y = maxf(_view_y, minf(VIEW_Y, _cat.position.y - LOWEST_CAT))


# Sideways the cat is always in the middle of the screen: the world scrolls.
func _follow_cat() -> void:
	_camera.position = Vector2(_cat.position.x, _view_y) if _jungle == null \
		else _jungle.view_at()
	_camera.force_update_scroll()


# The last place with floor on both sides, on whichever floor the cat is, and out
# of the spiders' reach.
func _remember_safe_spot() -> void:
	if not _cat.is_on_floor():
		return
	if _jungle != null:
		_checkpoint = _jungle.checkpoint(_cat.position, _checkpoint)
		return
	if _castle != null:
		_checkpoint = _castle.checkpoint(_cat.position, _checkpoint)
		return
	if _cave != null:
		_checkpoint = _cave.entrance(_cat.position)    # of the room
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
	if not Settings.is_medium():
		return

	_life_coins += 1
	if _life_coins >= COINS_PER_LIFE:
		_life_coins = 0
		if _lives < MAX_LIVES:
			_lives += 1
			Sound.play("life")
	_update_medium_hud()


# A key of the jungle and mine level, or all its golden fish.
func _on_extra_life() -> void:
	if Settings.is_medium() and _lives < MAX_LIVES:
		_lives += 1
		_update_medium_hud()


# The jungle level took the cat somewhere else: come back there, and look there.
func _on_moved() -> void:
	if _jungle.area != "ride":    # a death on the rails comes back to the vault
		_checkpoint = _cat.position
	_reset_view()
	_follow_cat()
	_camera.reset_physics_interpolation()


func _on_chest() -> void:
	_finished = true
	_cat.celebrate()
	Sound.victory()
	_show_texts()


func _tell(key: String) -> void:
	_news = key
	_news_left = NEWS_SECONDS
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

	_level_label = _make_top_right_label(20)
	hud.add_child(_level_label)
	_build_medium_hud(hud)
	if _castle != null:
		hud.add_child(SkyMap.create(_castle, _plan))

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


func _build_medium_hud(hud: CanvasLayer) -> void:
	_medium_hud = Control.new()
	_medium_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_medium_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_medium_hud)

	_lives_icon = Sprite2D.new()
	_lives_icon.scale = Vector2(0.11, 0.11)
	_lives_icon.flip_h = true
	_lives_icon.position = Vector2(44, 96)
	_medium_hud.add_child(_lives_icon)

	_lives_label = _make_label(32)
	_lives_label.position = Vector2(74, 74)
	_medium_hud.add_child(_lives_label)

	_next_life_label = _make_label(18)
	_next_life_label.position = Vector2(24, 124)
	_medium_hud.add_child(_next_life_label)

	_time_label = _make_top_right_label(64)    # under the level
	_medium_hud.add_child(_time_label)


static func _make_top_right_label(top: int) -> Label:
	var label := _make_label(32)
	label.anchor_left = 1.0    # top right of any screen
	label.anchor_right = 1.0
	label.offset_left = -24
	label.offset_right = -24
	label.offset_top = top
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return label


func _update_medium_hud() -> void:
	_medium_hud.visible = Settings.is_medium()

	var head := AtlasTexture.new()
	head.atlas = Art.tex("cat/%s/idle_000" % Settings.cat_folder())
	head.region = Rect2(90, 140, 480, 395)    # the cat without the empty margin
	_lives_icon.texture = head

	_lives_label.text = "× %d" % _lives
	_next_life_label.text = tr("NEXT_LIFE").format([_life_coins, COINS_PER_LIFE])
	if _lives >= MAX_LIVES:
		_next_life_label.text = tr("MAX_LIVES")
	_update_time_label()


func _update_time_label() -> void:
	var seconds := maxi(0, ceili(_time_left))
	_time_label.text = "%d:%02d" % [seconds / 60, seconds % 60]
	_time_label.modulate = Color("ff6b6b") if seconds <= LAST_SECONDS else Color.WHITE


func _show_texts() -> void:
	_level_label.text = tr("LEVEL").format([_plan.level])
	var help := tr("HELP_MEDIUM" if Settings.is_medium() else "HELP")
	# The maze of level 7 has no lever.
	if _cave != null and (_plan.maze.is_empty() or _plan.maze.has("levers")):
		help += "   " + tr("HELP_CAVE")
	if _castle != null:
		help += "   " + tr("HELP_CASTLE")
	if _jungle != null:
		help += "   " + tr("HELP_JUNGLE")
	_help.text = "%s      %s" % [help, tr("MAP").format([_plan.seed_value])]
	_update_medium_hud()
	_message.text = tr("TIME_UP") if _time_up else ("" if _news.is_empty() else tr(_news))
	if _finished:
		var key := "WIN_NEXT" if _plan.level < LevelGenerator.LEVEL_COUNT else "WIN"
		_message.text = tr(key).format([_coins, _plan.coins.size(), _plan.level + 1])


func _update_coin_label() -> void:
	var riding := _jungle.riding_coins() if _jungle != null else 0
	_coin_label.text = "%d / %d" % [_coins + riding, _plan.coins.size()]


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
