extends SceneTree
## A sample screen of level 9's blocks: one of each kind, and each kind of link
## between them. It is a picture, not a level.
##
##   godot --path . -s tools/blocks.gd              look around with the arrows
##   godot --path . -s tools/blocks.gd -- FOLDER    save FOLDER/blocks.png

const UP := 4.5      # from a row to the next, as in the level
const HALF := 40     # tiles in each of the two pictures saved

var _world: Node2D
var _camera: Camera2D
var _blocks: GDScript    # loaded late: it needs the classes of the game
var _parts: GDScript


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_blocks = load("res://scripts/castle_blocks.gd")
	_parts = load("res://scripts/castle_parts.gd")
	var folder: String = "" if OS.get_cmdline_user_args().is_empty() \
		else OS.get_cmdline_user_args()[0]

	if folder.is_empty():
		_build(root)
		_camera.zoom = Vector2(0.5, 0.5)
		_camera.position = _px(10.0, UP)
		while true:
			await process_frame
			var move := Input.get_axis("ui_left", "ui_right")
			_camera.position.x = clampf(_camera.position.x + move * 14.0, 10 * 96.0, 60 * 96.0)

	# Two pictures, the left of the sample over its right.
	var view := SubViewport.new()
	view.size = Vector2i(HALF * 48, 16 * 48)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	_build(view)
	_camera.zoom = Vector2(0.5, 0.5)
	var whole := Image.create(view.size.x, view.size.y * 2 + 8, false, Image.FORMAT_RGBA8)
	whole.fill(Color.WHITE)
	for half in 2:
		var from: float = [-6.5, 33.0][half]
		_camera.position = Vector2((from + HALF / 2.0) * 96.0, 624 - 4.5 * 96.0)
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		whole.blit_rect(picture, Rect2i(Vector2i.ZERO, view.size), Vector2i(0, half * (view.size.y + 8)))
	whole.save_png(folder + "/blocks.png")
	quit()


func _build(parent: Node) -> void:
	_world = Node2D.new()
	parent.add_child(_world)
	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_world.add_child(_camera)
	_camera.make_current()

	load("res://scripts/background.gd").build_volcano(_world)
	for layer in _world.get_children():
		if layer is Parallax2D:
			layer.modulate.a = 0.45    # far behind: not something to walk into

	_build_sea()
	_build_rocks()
	_build_tower()
	_build_castle()

	var cat: Node2D = load("res://scenes/Cat.tscn").instantiate()
	cat.position = _px(5.0, 0.0)
	cat.process_mode = Node.PROCESS_MODE_DISABLED
	_world.add_child(cat)
	cat.get_node("Sprite").play("idle")


func _px(x: float, h: float) -> Vector2:
	return Vector2(x * 96.0, 624.0 - h * 96.0)


# A board that stays put, its left end on its floor.
func _board(x: float, h: float, w: float) -> void:
	var board: Sprite2D = _parts.picture("plank", _px(x + w / 2.0, h) + Vector2(0, 14), 1.0, -5)
	board.scale = Vector2(w * 96.0, 36.0) / board.texture.get_size()
	_world.add_child(board)


# A moving part, held still.
func _still(part: Node2D) -> Node2D:
	part.process_mode = Node.PROCESS_MODE_DISABLED
	_world.add_child(part)
	return part


# The level's own lava and gate wall.
func _build_sea() -> void:
	var kit: Node2D = load("res://scripts/castle.gd").new()
	kit.lava_y = _px(0, load("res://scripts/castle_generator.gd").LAVA).y
	_world.add_child(kit)
	kit.set_physics_process(false)
	var plan: RefCounted = load("res://scripts/level_plan.gd").new()
	plan.left_wall_column = -2
	plan.right_wall_column = 74
	kit._build_lava(plan)
	kit._build_gatehouse({x = 57.0, h = 0.0, over = 1, roofed = true})


# The first two columns: black rock, fire and stones that crumble.
func _build_rocks() -> void:
	for x: float in [0.0, 17.0]:
		_blocks.rock(_world, x, 0.0, 8, true)
		_blocks.rock(_world, x, UP, 8)

	# Below: fire between two rocks that stand in the sea.
	for x: float in [9.75, 13.25]:
		_blocks.rock(_world, x, 0.0, 2, true)
	for ball: Array in [[12.5, 0.2], [16.1, 0.08]]:
		_still(_parts.FireBall.new({x = ball[0], bottom = -4.0, top = 2.6, phase = ball[1]}))
	# Above: stones that give way.
	for x: float in [9.25, 11.75, 14.25]:
		_still(_parts.Stone.new({x = x, h = UP, w = 1.5}))

	# A lift, its pulley on an arm of the block above.
	_blocks.post(_world, 0.15, UP, 2.35)
	_blocks.beam(_world, 0.15, 2.6, UP + 2.2)
	_still(_parts.Mover.new({kind = "slide", a = Vector2(1.0, 0.3), b = Vector2(1.0, UP),
		period = 5.0, phase = 0.17, w = 2.5}))
	# Boards to climb by, hung from the block above.
	for i in 2:
		var x: float = 17.0 + [0.8, 2.6][i]
		var h := 1.5 * (i + 1)
		_blocks.hangers(_world, x, h, 1.8, UP)
		_board(x, h, 1.8)

	var cannon: Node2D = _still(_parts.Cannon.new())
	cannon.position = _px(23.8, UP)
	cannon._label.visible = false


# The third column: the tower, and what leads to it.
func _build_tower() -> void:
	_blocks.tower(_world, 34.0, 0.0, UP)
	for i in 3:    # the climb inside
		var x: float = 34.0 + [1.4, 3.9, 1.4][i]
		var h := 1.125 * (i + 1)
		_blocks.hangers(_world, x, h, 1.8, UP)
		_board(x, h, 1.8)

	# From the rocks: a platform under a pulley, and a swing above.
	_blocks.gantry(_world, 24.8, 34.2, 0.0, 2.2)
	_still(_parts.Mover.new({kind = "slide", a = Vector2(25.25, 0.0), b = Vector2(30.75, 0.0),
		period = 5.0, phase = 0.3, w = 2.5}))
	_blocks.gantry(_world, 24.8, 34.2, UP, 4.2)
	_still(_parts.Mover.new({kind = "swing", anchor = Vector2(29.5, UP + 4.2), length = 4.0,
		arc = PI / 4, period = 3.2, phase = 0.06, w = 2.5}))


# The last column: castle stone, the finale and its gate.
func _build_castle() -> void:
	_blocks.castle(_world, 51.0, 0.0, 8)
	_blocks.castle(_world, 51.0, UP, 8)
	_blocks.hall(_world, 52.0, UP, 6, 2)
	for x: float in [52.7, 56.7]:
		_blocks.window(_world, x, UP + 1.7)
	_blocks.banner(_world, 54.5, UP + 2.0)

	# Above: a wooden bridge from the tower.
	_blocks.handrail(_world, 41.8, 51.2, UP)
	for x: float in [42.0, 49.5]:
		_board(x, UP, 1.5)
	for i in 4:
		_still(_parts.Stone.new({x = 43.5 + 1.5 * i, h = UP, w = 1.5, wood = true}))

	_still(_parts.Spring.new({x = 51.8, h = 0.0, kind = "up"}))
	var button: Node2D = _still(_parts.PushButton.new())
	button.position = _px(53.1, 0.0)
	_still(_parts.Saw.new({x0 = 54.2, x1 = 55.0, h = 0.0, period = 2.4, phase = 0.3}))
	var gate: Node2D = _still(_parts.Portcullis.new(2.2))
	gate.position = _px(57.0, 0.0)
	var lever: Node2D = _still(_parts.Lever.new())
	lever.position = _px(56.5, UP)
	lever._label.visible = false

	# The keep, past the drawbridge.
	_blocks.castle(_world, 66.0, 0.0, 6)
	# Tall enough to hold the chain of the drawbridge.
	_blocks.hall(_world, 66.0, 0.0, 5, 7)
	_blocks.door(_world, 69.0, 0.0)
	_blocks.window(_world, 68.7, 4.2)
	_blocks.banner(_world, 68.6, 6.2)
	var bridge: Node2D = _still(_parts.Drawbridge.new({x = 59.0, h = 0.0, w = 7.0}))
	bridge._open = 1.0
	bridge._place()
