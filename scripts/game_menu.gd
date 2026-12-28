class_name GameMenu
extends CanvasLayer
## Everything that stops the game: the start screen, the Esc menu, their
## instructions and the short freeze when the cat dies.

signal pet_changed    # cat or dog, or the cat's color
signal difficulty_changed
signal abandoned    # back to the main menu
signal level_chosen(level: int)    # Start, with another level than the one shown

# The six keys of the instructions, with the text key of what each one does.
const KEYS := [
	[KeyIcon.Picture.UP, "KEY_UP"],
	[KeyIcon.Picture.DOWN, "KEY_DOWN"],
	[KeyIcon.Picture.LEFT, "KEY_LEFT"],
	[KeyIcon.Picture.RIGHT, "KEY_RIGHT"],
	[KeyIcon.Picture.SPACE, "KEY_SPACE"],
	[KeyIcon.Picture.ENTER, "KEY_ENTER"],
]

# Survives level reloads, so the start screen only shows at launch.
static var _started := false

var level := 1    # the one behind the menu, set before it is added

var _title: Label
var _play: Button
var _level: Button    # hidden: J on the start screen shows it
var _level_wanted := 1
var _difficulty: Button
var _quit: Button
var _preview: TextureRect
var _pet: Button
var _cat: Button
var _music: Button
var _language: Button
var _main_menu: Button
var _how: Button
var _column: VBoxContainer     # the menu itself
var _help: PanelContainer      # the instructions, shown in its place
var _help_title: Label
var _goal: Label
var _key_texts: Array[Label] = []
var _other_keys: Label
var _back: Button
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
	column.add_theme_constant_override("separation", 8)
	center.add_child(column)
	_column = column
	_build_help(center)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 56)
	column.add_child(_title)

	_preview = TextureRect.new()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.custom_minimum_size = Vector2(320, 100)
	_preview.flip_h = true
	column.add_child(_preview)

	_play = _add_button(column)
	_play.pressed.connect(_on_play)
	_level = _add_choice(column, func(step: int) -> void:
		_level_wanted = posmod(_level_wanted - 1 + step, LevelGenerator.LEVEL_COUNT) + 1
		_show_texts())
	_how = _add_button(column)
	_how.pressed.connect(_show_help.bind(true))
	_difficulty = _add_choice(column, func(step: int) -> void:
		Settings.step_difficulty(step)
		_show_texts()
		difficulty_changed.emit())
	_pet = _add_choice(column, func(step: int) -> void:
		Settings.step_pet(step)
		_cat.visible = not Settings.is_dog()
		_show_texts()
		pet_changed.emit())
	_cat = _add_choice(column, func(step: int) -> void:
		Settings.step_cat(step)
		_show_texts()
		pet_changed.emit())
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
	# A key that is not told: J on the start screen to choose where to start.
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_J \
			and visible and _column.visible and not _paused and not _over:
		_show_level_choice(not _level.visible)
		get_viewport().set_input_as_handled()
		return
	# Esc leaves the instructions first, from the start screen too.
	if _help.visible and visible and event.is_action_pressed("pause"):
		_show_help(false)
		get_viewport().set_input_as_handled()
		return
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
	for choice: Control in [_preview, _difficulty, _pet, _cat, _music, _language]:
		choice.visible = not _paused
	_cat.visible = not _paused and not Settings.is_dog()    # there is only one dog
	_play.visible = not _over
	_how.visible = not _over
	_help.visible = false
	_column.visible = true
	_main_menu.visible = _paused
	_quit.visible = not _web
	_show_level_choice(false)
	_show_texts()
	_wrap_focus()
	visible = true
	get_tree().paused = true
	# So arrows and Enter work without a mouse.
	(_main_menu if _over else _play).grab_focus()


func _show_level_choice(shown: bool) -> void:
	_level.visible = shown
	_level_wanted = level
	# A smaller picture, so that one more entry still fits on the screen.
	_preview.custom_minimum_size.y = 60 if shown else 100
	_show_texts()
	_wrap_focus()
	if visible:
		(_level if shown else _play).grab_focus()


func _on_play() -> void:
	# Browsers only allow full screen in answer to a click or a key press.
	if _web:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_close()
	if _level.visible and _level_wanted != level:
		level_chosen.emit(_level_wanted)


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
	_how.text = tr("HOW_TO_PLAY")
	_level.text = "<  %s  >" % tr("LEVEL").format([_level_wanted])
	_help_title.text = tr("HOW_TO_PLAY")
	_goal.text = tr("GOAL_DOG" if Settings.is_dog() else "GOAL")
	for i in KEYS.size():
		_key_texts[i].text = tr(KEYS[i][1])
	_other_keys.text = tr("OTHER_KEYS")
	_back.text = tr("BACK")
	_quit.text = tr("EXIT")

	var music := tr("OFF") if Settings.music_percent() == 0 \
		else tr("PERCENT").format([Settings.music_percent()])
	_difficulty.text = "<  %s  >" % tr("DIFFICULTY").format([tr(Settings.difficulty_key())])
	_pet.text = "<  %s  >" % tr("PET").format([tr(Settings.pet_name_key())])
	_cat.text = "<  %s  >" % tr("CAT").format([tr(Settings.cat_name_key())])
	_music.text = "<  %s  >" % tr("MUSIC").format([music])
	_language.text = "<  %s  >" % tr("LANGUAGE")

	_preview.texture = Art.portrait()


# Up on the top entry goes to the bottom one, and Down on the bottom one to the
# top. Which entries those are depends on the menu showing.
func _wrap_focus() -> void:
	var shown: Array[Button] = []
	for child in _column.get_children():
		var button := child as Button
		if button != null:
			button.focus_neighbor_top = NodePath()
			button.focus_neighbor_bottom = NodePath()
			if button.visible:
				shown.append(button)
	shown[0].focus_neighbor_top = shown[0].get_path_to(shown[-1])
	shown[-1].focus_neighbor_bottom = shown[-1].get_path_to(shown[0])


# The goal of the game, then a line for each key: its picture and what it does.
func _build_help(parent: Container) -> void:
	_help = PanelContainer.new()
	var back_panel := StyleBoxFlat.new()    # dark enough to read over any level
	back_panel.bg_color = Color(0.1, 0.05, 0.15, 0.88)
	back_panel.set_corner_radius_all(18)
	back_panel.set_content_margin_all(24)
	_help.add_theme_stylebox_override("panel", back_panel)
	_help.visible = false
	parent.add_child(_help)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_help.add_child(column)

	_help_title = _add_text(column, 44)
	_goal = _add_text(column, 22)
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.custom_minimum_size = Vector2(720, 0)

	var table := GridContainer.new()
	table.columns = 2
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	table.add_theme_constant_override("h_separation", 24)
	table.add_theme_constant_override("v_separation", 8)
	column.add_child(table)
	for line: Array in KEYS:
		table.add_child(KeyIcon.new(line[0]))
		var text := _add_text(table, 24)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_key_texts.append(text)

	_other_keys = _add_text(column, 18)
	_back = _add_button(column)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(_show_help.bind(false))


func _show_help(shown: bool) -> void:
	_help.visible = shown
	_column.visible = not shown
	(_back if shown else _how).grab_focus()


func _add_text(parent: Container, size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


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
	button.custom_minimum_size = Vector2(480, 52)    # eight fit on the screen
	button.add_theme_font_size_override("font_size", 30)
	parent.add_child(button)
	return button
