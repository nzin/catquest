extends "res://tools/maze.gd"
## Plays level 9 by pressing its keys, map after map, to show that each can be
## finished:  godot --headless --fixed-fps 60 --path . -s tools/jungle.gd -- 6
## It follows the route JungleGenerator wrote down along the floor and through the
## groves, to the tube that goes into the mine. There, as tools/maze.gd does in
## level 8: a death in every dangerous room and the return to the side the cat
## came in by, then the three numbered levers, those of the lamps, the golden
## fish, the key and the ride. Then the two doors and the chest. A death starts
## the piece or lever again.
##
## With a window, `-- shots FOLDER` takes pictures of one map instead.

const TILE := 96.0
const ATTEMPTS := 8      # of one piece or lever, before giving up on a map

var level: Node
var data: Dictionary
var deaths := 0
var _way := -1.0       # the way the cat last walked
var _shots := ""
var _killed := false   # have the dangerous rooms of the mine been tried?
var _why := ""         # what went wrong in the mine


func _initialize() -> void:
	Check = load("res://scripts/cave_check.gd")
	_run()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var count := 6
	var first := 1
	if arguments.size() > 0 and arguments[0] == "shots":
		_shots = arguments[1]
		count = 1
		first = int(arguments[2]) if arguments.size() > 2 else 1
	else:
		if arguments.size() > 0:
			count = int(arguments[0])
		if arguments.size() > 1:
			first = int(arguments[1])
	await process_frame
	var failed := 0
	for seed_value in range(first, first + count):
		if not await _play_map(seed_value):
			failed += 1
	print("PLAYED %d maps, %d failures" % [count, failed])
	quit(1 if failed > 0 else 0)


func _play_map(seed_value: int) -> bool:
	load("res://scripts/settings.gd").difficulty = 0    # easy; nothing is saved
	load("res://scripts/main.gd")._next_seed = seed_value
	load("res://scripts/main.gd")._level = 9
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 3:
		await physics_frame
	main._menu.visible = false
	paused = false
	cat = main._cat
	level = main._story
	data = main._plan.jungle
	cave = level._mine
	origin = cave.position
	grid = load("res://scripts/level_plan.gd").new()
	grid.cave = data.mine.cave
	grid.maze = data.mine.maze
	deaths = 0
	_killed = false
	_release()
	await _frames(2)
	await _press_once("jump")    # wake up
	while cat.state != cat.Mood.PLAYING:
		await physics_frame

	var frames := Engine.get_physics_frames()
	var ok := true
	var trail := PackedStringArray()
	for segment: Dictionary in _route():
		var tries := 0
		while ok:
			var done := await _segment(segment)
			_release()
			while paused:
				await physics_frame
			if done:
				break
			tries += 1
			var at: Vector2 = cat.position / TILE
			trail.append("%s (%.1f, %.1f)" % [segment.name, at.x, at.y])
			if tries >= ATTEMPTS:
				ok = false
			await _frames(30 + tries * 17)    # another moment of the beat
		if not ok:
			break
		if not _shots.is_empty():
			await _picture(segment.name)
	await _frames(30)
	ok = ok and main._finished
	var seconds := (Engine.get_physics_frames() - frames) / 60.0
	print("map %d: %s in %.0f s, %d deaths, %d/%d coins, %d fish %s" % [seed_value,
		"finished" if ok else "FAILED", seconds,
		deaths, main._coins, main._plan.coins.size(), level.fish,
		"" if trail.is_empty() else str(trail)])
	paused = false
	main.queue_free()
	await process_frame
	return ok


# ---------------------------------------------------------------------- the way

func _route() -> Array:
	var gate: float = data.gate
	var generator: Script = load("res://scripts/jungle_generator.gd")
	var route: Array = [data.route.islands]
	route.append_array(data.route.floor)
	route.append(data.route.giant)
	for grove in 3:
		route.append_array(data.route["grove_%d" % grove])
	route.append_array(_mine_route())
	route.append({"name": "chest", "ops": [["travel", gate + generator.CHEST]]})
	return route


# Where the tube ends: the levers, the fish, the key, the ride.
func _mine_route() -> Array:
	var maze: GDScript = load("res://scripts/mine_maze.gd")
	var route: Array = [{"name": "the way in", "ops": [["wait_area", "mine"], ["deaths"]]}]
	for i in maze.LEVERS:
		route.append({"name": "lever %d" % (i + 1), "ops": [["lever", i]]})
	for i in 2:
		route.append({"name": "lamp %d" % (i + 1), "ops": [["lamp", i]]})
	route.append({"name": "golden fish", "ops": [["fish"]]})
	route.append({"name": "vault", "ops": [["board"], ["ride"]]})
	route.append({"name": "daylight", "ops": [["wait_area", "above"]]})
	return route


# On to the lever of this wire, in the room `cell`, and pulls it.
func _pull(wire: int, index: int) -> bool:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	if cave.pulled(wire):    # done before a death
		return true
	_why = await _travel(grid, maze.cell_of_index(index, grid.maze.size.x), _lever(grid, wire))
	if _why != "":
		return false
	_release()
	await _press_once("use")
	await _frames(45)    # the scratching
	if not cave.pulled(wire):
		_why = "the lever did nothing, cat at %s" % (cat.position - origin)
	return _why == ""


func _segment(segment: Dictionary) -> bool:
	for op: Array in segment.ops:
		if not await _do(op):
			if OS.get_environment("TRACE") != "":
				print("  ", segment.name, " ", op, " at ", (cat.position / TILE).snapped(
					Vector2(0.01, 0.01)), " area ", level.area, " floor ", cat.is_on_floor(),
					" held ", cat.held, " deaths ", deaths, " ", _why)
			_why = ""
			return false
	return true


func _do(op: Array) -> bool:
	died = false
	var done: bool = await _try_op(op)
	if died and op[0] != "deaths":    # in the mine, moving as tools/maze.gd does
		deaths += 1
		return false
	return done


func _try_op(op: Array) -> bool:
	# Left hanging by a try that failed: let go first.
	if level._floor.rig.hanging != null and op[0] != "swing":
		await _press_once("move_down")
		await _frames(90)
	match op[0]:
		"catch":    # from the floor at op[2], onto vine op[1]
			return await _catch(level._floor.rig.lianas[op[1]], op[2] * TILE)
		"swing":    # off the vine held, on to vine op[1] or down
			return await _swing(level._floor.rig.lianas[op[1]] if op[1] >= 0 else null)
		"jump_up":    # straight up, for what hangs overhead
			_release()
			await _frames(2)    # let go of Space first, or the jump is cut short
			Input.action_press("jump")
			return await _land(cat.position.x, true)
		"gate_open":    # the button has raised it
			_release()
			return await _wait(func() -> bool: return level._floor.gate.lowered > 0.9, 90)
		"gate_shut":    # no jumping over the temple's gate
			if level._floor.gate.stays:    # been through already
				return true
			for i in 3:
				if not await _stroll((op[1] - 1.0) * TILE, true):
					return false
				Input.action_press("jump")
				if not await _land(op[1] * TILE + 300.0, true):
					return false
				if cat.position.x > op[1] * TILE:
					_why = "the gate was jumped"
					return false
			return true
		"run":
			return await _stroll(op[1] * TILE, false)
		"travel":
			return await _stroll(op[1] * TILE, true)
		"hop":
			return await _hop(op[1] * TILE, op[2] * TILE)
		"drop":
			await _press_once("move_down")
			return await _land()
		"wait_spider":
			_release()
			var spider: Node = level._spiders[op[1]]
			return await _wait(func() -> bool: return spider.position.x <= op[2] * TILE)
		"bounce":
			if not await _stroll(op[1] * TILE, false):
				return false
			await physics_frame    # let go of Space first, or the jump is cut short
			Input.action_press("jump")
			for i in 120:
				_steer(op[2] * TILE, 4.0)
				if not await _tick():
					return false
				if cat.velocity.y < -1200:
					return await _land(op[3] * TILE)
			return false
		"cannon":
			var loaded := func() -> Node:
				for cannon: Node in level._cannons:
					if cannon.loaded != null:
						return cannon
				return null
			for i in 600:
				if loaded.call() != null:
					break
				_steer(cat.position.x + _way * 200.0)
				if not await _tick():
					return false
			_release()
			var cannon: Node = loaded.call()
			if cannon == null:
				return false
			if not await _wait(func() -> bool: return cannon._time > 0.2 \
					and cannon.angle >= op[1] and cannon._time < 1.2):
				return false
			await _press_once("jump")
			return await _land(cat.position.x + _way * 2000.0)
		"ferry":
			return await _ferry(level._ferries[op[1]])
		"pipe":
			var tube: Node = level._tube
			for i in 600:
				if tube.riding:
					break
				_steer(tube.mouth_at().x, 2.0)
				if not await _tick():
					return false
			_release()
			if not tube.riding:
				return false
			await _picture("tube", 40)
			return await _wait(func() -> bool:
				return not tube.riding and cat.is_on_floor() and level.area == "mine")
		"deaths":    # every dangerous room of the mine, once
			if _killed:
				return true
			_why = await _check_deaths()
			_killed = _why == ""
			return _killed
		"lever":
			return await _pull(op[1], grid.maze.levers[op[1]])
		"lamp":
			var maze: GDScript = load("res://scripts/mine_maze.gd")
			return await _pull(maze.LAMP_WIRES[op[1]], grid.maze.lamps[op[1]])
		"fish":
			var fish: Node2D = level._fish_below
			if not fish.visible:
				return true
			var maze: GDScript = load("res://scripts/cave_maze.gd")
			var rooms: GDScript = load("res://scripts/mine_maze.gd")
			var cell: Vector2i = maze.cell_of_index(grid.maze.fish_room, grid.maze.size.x)
			var under := Vector2(fish.position.x, rooms.floor_of(cell.y) * TILE)
			_why = await _travel(grid, cell, under)
			if _why != "":
				return false
			for i in 3:
				Input.action_press("jump")
				if not await _land(cat.position.x):
					return false
				if not fish.visible:
					return true
				await _frames(5)
			_why = "the fish is out of reach, cat at %s" % (cat.position - origin)
			return false
		"board":    # the key on the way, then into the cart
			var rooms: GDScript = load("res://scripts/mine_maze.gd")
			var mine: Dictionary = data.mine
			if level.area == "ride":
				return true
			if not level.keys.blue:
				_why = await _travel(grid, rooms.VAULT,
					Vector2(mine.key.x, mine.cart.y) * TILE)
				if _why != "":
					return false
			return await _stroll(origin.x + mine.cart.x * TILE, false) \
				and await _wait(func() -> bool: return level.area == "ride")
		"wait_area":
			_release()
			return await _wait(func() -> bool: return level.area == op[1] and cat.is_on_floor())
		"pause":
			_release()
			await _frames(op[1])
			return true
		"ride":
			return await _ride()
		"warp":    # back to where the way through goes on from, after a side route
			_release()
			cat.respawn(Vector2(op[1], 6.5 - op[2]) * TILE, false)
			return await _wait(func() -> bool: return cat.is_on_floor())
	return false


# To x, in pixels; `over` jumps water, steps and crates too. Spiders always.
func _stroll(x: float, over: bool) -> bool:
	var way := signf(x - cat.position.x)
	if way == 0:
		return true
	_way = way
	var stuck := 0
	var jumping := 0
	for i in 60 * 120:
		if (x - cat.position.x) * way <= 4.0 or level.area == "ride":
			_release()
			return true
		if main._finished:
			return true
		_steer(x, 2.0)
		jumping -= 1
		if jumping == 0:
			Input.action_release("jump")
		if cat.is_on_floor() and jumping < -1 and (_spider_ahead(way) or _coconut_ahead(way) \
				or (over and _obstacle_ahead(way))):
			Input.action_press("jump")
			jumping = 24
		stuck = stuck + 1 if absf(cat.velocity.x) < 5 and cat.is_on_floor() else 0
		if stuck > 90:
			return false
		if not await _tick():
			return false
	return false


func _spider_ahead(way: float) -> bool:
	return level.spiders().any(func(s: Node) -> bool:
		var ahead: float = (s.position.x - cat.position.x) * way
		return absf(s.position.y - cat.position.y) < 30 and ahead > 0 and ahead < 165)


func _coconut_ahead(way: float) -> bool:
	return level._floor.monkeys.any(func(m: Node) -> bool:
		if not is_instance_valid(m.ammo) or m.ammo.spent:
			return false
		var ahead: float = (m.ammo.position.x - cat.position.x) * way
		return absf(m.ammo.position.y - cat.position.y) < 90 and ahead > 0 and ahead < 150)


# Would a jump now, going `speed`, take the hands within reach of the vine?
func _would_catch(vine: Node2D, speed: Vector2) -> bool:
	var from: Vector2 = cat.position + Vector2(0, -level._floor.rig.HANG)
	for i in range(4, 60):
		var t := i / 60.0
		var hands := from + speed * t + Vector2(0, 1200.0 * t * t)
		var angle: float = vine.SWING * sin((vine._time + t) * vine.PACE + vine._phase)
		var rope: Vector2 = Vector2(sin(angle), cos(angle)) * vine.length
		var near := Geometry2D.get_closest_point_to_segment(hands,
			vine.position + rope * vine.END_PART, vine.position + rope)
		if near.distance_to(hands) < vine.GRIP - 12.0:
			return true
	return false


func _catch(vine: Node2D, from: float) -> bool:
	var rig: RefCounted = level._floor.rig
	if not await _stroll(from, false):
		return false
	_release()
	if not await _wait(func() -> bool:
			return cat.is_on_floor() and _would_catch(vine, Vector2(380, -950))):
		return false
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 90:
		if not await _tick():
			return false
		if rig.hanging == vine or (i > 10 and cat.is_on_floor()):
			break
	_release()
	await _frames(24)
	return rig.hanging == vine


func _swing(next: Node2D) -> bool:
	var rig: RefCounted = level._floor.rig
	var vine: Node2D = rig.hanging
	if vine == null:
		return false
	if not await _wait(func() -> bool:
			var swing: Vector2 = vine.velocity()
			var off := Vector2(rig.LEAP.x + swing.x * 0.6, rig.LEAP.y + minf(swing.y, 0.0) * 0.3)
			return vine.angle() > 0.12 and swing.x > 0 \
				and (next == null or _would_catch(next, off))):
		return false
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 150:
		if not await _tick():
			return false
		if (next != null and rig.hanging == next) or (i > 10 and cat.is_on_floor()):
			break
	_release()
	await _frames(20)
	return rig.hanging == next


func _obstacle_ahead(way: float) -> bool:
	if level.area != "above":
		return false
	var plan: RefCounted = main._plan
	var here := floori(cat.position.x / TILE)
	var next := floori((cat.position.x + way * 75.0) / TILE)
	if next == here:
		return false
	var h: int = plan.elevation_at(next)
	return h == -1 or h > roundi((624.0 - cat.position.y) / TILE) \
		or plan.crates.has(Vector2i(next, roundi((624.0 - cat.position.y) / TILE)))


# Walk to `from`, jump, and come down at `to`.
func _hop(from: float, to: float) -> bool:
	var way := signf(to - from)
	_way = way
	for i in 600:
		if (from - cat.position.x) * way <= 4.0:
			break
		_steer(from, 2.0)
		if not await _tick():
			return false
	if not await _wait(func() -> bool: return cat.is_on_floor(), 120):
		return false
	await physics_frame    # let go of Space first, or the jump is cut short
	Input.action_press("jump")
	return await _land(to, true)


# Holds the way to `to` until the cat is down again. From the floor, first waits
# for it to leave.
func _land(to := INF, jumping := false) -> bool:
	var left := false
	for i in 600:
		if to != INF:
			_steer(to, 26.0)
		if not await _tick():
			return false
		if not cat.is_on_floor():
			left = true
		elif left or i > 30:
			Input.action_release("jump")
			Input.action_release("move_left")
			Input.action_release("move_right")
			return true
		if jumping and i == 40:
			Input.action_release("jump")
	return false


func _ferry(ferry: Node) -> bool:
	var edge: float = ferry.from + ferry.width + 0.6 * TILE
	if not await _stroll(edge, false):
		return false
	_release()
	if not await _wait(func() -> bool: return ferry.along == 0.0 and cat.is_on_floor()):
		return false
	for i in 900:
		_steer(ferry.position.x + ferry.width / 2.0, 20.0)
		if not await _tick():
			return false
		if ferry.along >= 1.0:
			break
	_release()
	return ferry.along >= 1.0 and await _stroll(ferry.to - 1.5 * TILE, false)


# The ride, hopping and ducking in time.
func _ride() -> bool:
	if not await _wait(func() -> bool: return level.area == "ride"):
		return false
	var ride: Node = level._ride
	# The middle of the moments at which a hop clears each gap.
	var takeoffs: Array = ride.track.gaps.map(func(gap: Vector2) -> float: return gap.x - 120.0)
	await _press_once("jump")
	var held := 0
	var next := 0
	for i in 60 * 180:
		if level.area != "ride":
			_release()
			return true
		await physics_frame
		held += 1
		if held == 20:
			Input.action_release("jump")
		var track: RefCounted = ride.track
		var x: float = ride.cart.x
		if ride.state == ride.Run.ROLLING:
			if next < takeoffs.size() and x >= takeoffs[next]:
				Input.action_press("jump")
				held = 0
				next += 1
			if (track.beams + track.ropes).any(func(low: Vector2) -> bool:
					return x + 90.0 > low.x and x - 32.0 < low.y):
				Input.action_press("move_down")
			else:
				Input.action_release("move_down")
			if i % 400 == 200:
				await _picture("ride_%d" % i)
		elif ride.state == ride.Run.DONE and i % 30 == 0:
			await _picture("landed", 0)
	return false


# ------------------------------------------------------------------------- keys

func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _press_once(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await physics_frame


# One frame. False once the cat has died.
func _tick() -> bool:
	await physics_frame
	if paused:
		deaths += 1
		if OS.get_environment("TRACE") != "":
			print("  died at ", (cat.position / TILE).snapped(Vector2(0.01, 0.01)))
		return false
	return true


func _steer(to: float, slack := 8.0) -> void:
	var way: float = to - cat.position.x
	if way > slack:
		Input.action_press("move_right")
		Input.action_release("move_left")
	elif way < -slack:
		Input.action_press("move_left")
		Input.action_release("move_right")
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")


func _wait(ready: Callable, limit := 1200) -> bool:
	for i in limit:
		if ready.call():
			return true
		if not await _tick():
			return false
	return false


func _picture(name: String, after := 0) -> void:
	if _shots.is_empty():
		return
	await _frames(after)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, name.replace(" ", "_")])
