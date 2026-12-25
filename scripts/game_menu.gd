class_name GameMenu
extends CanvasLayer
## Everything that stops the game: the start screen, the Esc menu and the short
## freeze when the cat dies.

signal cat_changed
signal difficulty_changed
signal abandoned    # back to the main menu

# Survives level reloads, so the start screen only shows at launch.
static var _started := false

var _title: Label
var _play: Button
var _difficulty: Button
var _quit: Button
var _preview: TextureRect
var _cat: Button
var _music: Button
var _language: Button
var _main_menu: Button
var _paused := false    # which of the menus is showing
var _over := false      # no lives left: only the way out remains
var _freeze_left := 0.0
var _during_freeze: Callable
var _after_freeze: Callable
var _web := OS.has_feature("web")    # a browser tab cannot be closed by the game


func _ready() -> void:
	layer = 10                                   # above the game and its HUD
	process_mode = Node.PROCESS_MODE_ALWAYS      # keeps working while paused
	visible = false

	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.05, 0.15, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 56)
	column.add_child(_title)

	_preview = TextureRect.new()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.custom_minimum_size = Vector2(320, 120)
	_preview.flip_h = true
	column.add_child(_preview)

	_play = _add_button(column)
	_play.pressed.connect(_on_play)
	_difficulty = _add_choice(column, func(step: int) -> void:
		Settings.step_difficulty(step)
		_show_texts()
		difficulty_changed.emit())
	_cat = _add_choice(column, func(step: int) -> void:
		Settings.step_cat(step)
		_show_texts()
		cat_changed.emit())
	_music = _add_choice(column, func(step: int) -> void:
		Settings.step_music(step)
		_show_texts()
		Sound.music_level_changed())
	_language = _add_choice(column, func(step: int) -> void:
		Settings.step_language(step)
		_show_texts())
	_main_menu = _add_button(column)
	_main_menu.pressed.connect(func() -> void:
		_started = false    # the next level opens on the start screen
		abandoned.emit())
	_quit = _add_button(column)
	_quit.pressed.connect(func() -> void: get_tree().quit())

	if not _started:
		_open()


## Stops the game for a moment. `during` gets the time left on every frame,
## `then` runs at the end.
func freeze(seconds: float, during: Callable, then: Callable) -> void:
	_freeze_left = seconds
	_during_freeze = during
	_after_freeze = then
	get_tree().paused = true


## The last life is gone: the game cannot go on.
func show_game_over() -> void:
	_over = true
	_open()


func _process(delta: float) -> void:
	# The freeze waits while the Esc menu is open.
	if _freeze_left <= 0 or visible:
		return
	_freeze_left -= delta
	_during_freeze.call(_freeze_left)
	if _freeze_left > 0:
		return
	get_tree().paused = false
	_after_freeze.call()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause") or not _started or _over:
		return
	if visible:
		_close()
	else:
		_open()
	get_viewport().set_input_as_handled()


# The start screen at launch, the pause menu afterwards, or game over.
func _open() -> void:
	_paused = _started
	# The choices belong to the start screen only.
	for choice: Control in [_preview, _difficulty, _cat, _music, _language]:
		choice.visible = not _paused
	_play.visible = not _over
	_main_menu.visible = _paused
	_quit.visible = not _web
	_show_texts()
	visible = true
	get_tree().paused = true
	# So arrows and Enter work without a mouse.
	(_main_menu if _over else _play).grab_focus()


func _on_play() -> void:
	# Browsers only allow full screen in answer to a click or a key press.
	if _web:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_close()


func _close() -> void:
	_started = true
	visible = false
	get_tree().paused = _freeze_left > 0


func _show_texts() -> void:
	_title.text = tr("PAUSED") if _paused else "Cat Quest"    # the name is not translated
	if _over:
		_title.text = tr("GAME_OVER")
	_play.text = tr("CONTINUE" if _paused else "START")
	_main_menu.text = tr("MAIN_MENU")
	_quit.text = tr("EXIT")

	var music := tr("OFF") if Settings.music_percent() == 0 \
		else tr("PERCENT").format([Settings.music_percent()])
	_difficulty.text = "<  %s  >" % tr("DIFFICULTY").format([tr(Settings.difficulty_key())])
	_cat.text = "<  %s  >" % tr("CAT").format([tr(Settings.cat_name_key())])
	_music.text = "<  %s  >" % tr("MUSIC").format([music])
	_language.text = "<  %s  >" % tr("LANGUAGE")

	var atlas := AtlasTexture.new()
	atlas.atlas = Art.tex("cat/%s/idle_000" % Settings.cat_folder())
	atlas.region = Rect2(90, 140, 480, 395)    # the cat without the empty margin
	_preview.texture = atlas


# Left and right pick a value. Enter or a click goes to the next one.
func _add_choice(parent: Container, step: Callable) -> Button:
	var button := _add_button(parent)
	button.pressed.connect(func() -> void: step.call(1))
	button.gui_input.connect(func(event: InputEvent) -> void:
		var direction := 0
		if event.is_action_pressed("ui_left", true):
			direction = -1
		elif event.is_action_pressed("ui_right", true):
			direction = 1
		if direction == 0:
			return
		step.call(direction)
		button.accept_event())
	return button


func _add_button(parent: Container) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(480, 60)
	button.add_theme_font_size_override("font_size", 30)
	parent.add_child(button)
	return button
