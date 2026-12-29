extends SceneTree
## Plays level 10 by pressing its keys, map after map, to show that it can be
## finished:  godot --headless --fixed-fps 60 --path . -s tools/escape.gd -- 4
## From the hollow tree down the lift into the great hall and its pipes: the lever
## of the lift, the first rail, the lever of the key, the key, the pipe to the raft
## and the pipe home; then up the tree to the tree tops and the second rail, the
## logs and chutes to the dock, the log, the lever of the tunnel, down the hatch,
## both holes of the line, and the cart to the chest. A death is a failure: the
## route knows the way.
##
## With a window, `-- shots FOLDER` takes pictures of one map on the way.

const TILE := 96.0
const PATIENCE := 1200    # frames for one move

var main: Node
var level: Node
var cat: Node
var _shots := ""
var _why := ""
var _taken := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var count := 4
	if arguments.size() > 0 and arguments[0] == "shots":
		_shots = arguments[1]
		count = 1
	elif arguments.size() > 0:
		count = int(arguments[0])
	await process_frame
	var failed := 0
	for seed_value in range(1, count + 1):
		if not await _play_map(seed_value):
			failed += 1
	print("PLAYED %d maps, %d failures" % [count, failed])
	quit(1 if failed > 0 else 0)


func _play_map(seed_value: int) -> bool:
	load("res://scripts/settings.gd").difficulty = 0    # easy; nothing is saved
	load("res://scripts/main.gd")._next_seed = seed_value
	load("res://scripts/main.gd")._level = 10
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(3)
	main._menu.visible = false
	paused = false
	cat = main._cat
	level = main._story
	var lays: Array = []    # what was said about the line as its holes were filled
	level.told.connect(func(key: String) -> void:
		if key in ["RAIL_LAID", "LINE_READY"]:
			lays.append(key))
	_release()
	await _frames(2)
	await _press("jump")    # wake up
	while cat.state != cat.Mood.PLAYING:
		await physics_frame

	var frames := Engine.get_physics_frames()
	var ok := true
	var where := ""
	var there := _coins_there()
	if there != main._plan.coins.size():
		ok = false
		where = "%d coins to take, %d counted" % [there, main._plan.coins.size()]
	for segment: Array in _route():
		for op: Array in segment.slice(1):
			ok = await _do(op)
			if OS.get_environment("TRACE") != "":
				print("  ", segment[0], " ", op, " -> ", (cat.position / TILE).snapped(Vector2(0.01, 0.01)),
					" floor ", cat.is_on_floor())
			if not ok:
				var at: Vector2 = cat.position / TILE
				where = "%s %s at (%.2f, %.2f) area %s %s" % [segment[0], op, at.x, at.y,
					level.area, _why]
				break
		_release()
		if not ok:
			break
	await _frames(40)
	ok = ok and main._finished
	if ok and lays.size() != EscapeGenerator.BROKEN.size():    # once a hole, and its sound
		ok = false
		where = "a rail said laid %d times" % lays.size()
	print("map %d: %s in %.0f s, %d/%d coins, %d fish %s" % [seed_value,
		"finished" if ok else "FAILED", (Engine.get_physics_frames() - frames) / 60.0,
		main._coins, main._plan.coins.size(), level.fish, where])
	await _picture("end")
	paused = false
	main.queue_free()
	await process_frame
	return ok


# Columns and rows are those of EscapeGenerator. ["pipe", column, room] jumps
# into the mouth at that column and waits to land in that room ("river": the raft).
func _route() -> Array:
	return [
		["start", ["picture", "start"]],
		["the lift down", ["walk", 9.5], ["picture", "house"], ["lift", "move_down", 24],
			["picture", "station"]],
		["down to the hub", ["walk", 29.5], ["down"], ["floor", 35],
			["down"], ["down"], ["down"], ["down"], ["floor", 43], ["picture", "hub"]],
		["to the lever", ["pipe", 24, "A"], ["picture", "room_a"]],
		["lever of the lift", ["walk", 54.5], ["use"], ["pulled", 2]],
		["to the rail", ["pipe", 57, "D"], ["picture", "room_d"]],
		["first rail", ["walk", 49.0], ["hop", 49.2, 50.8], ["hop", 51.0, 53.6],
			["walk", 54.5], ["carried", 1], ["walk", 56.55], ["floor", 68]],
		["to the hub", ["pipe", 57, "H"]],
		["to the other lever", ["pipe", 33, "B"], ["picture", "room_b"]],
		["lever of the key", ["leap", 29.4, 33.5], ["use"], ["pulled", 1]],
		["round", ["pipe", 36, "E"], ["picture", "room_e"]],
		["out of the fish room", ["pipe", 67, "H"]],
		["to the spider", ["pipe", 39, "C"], ["picture", "room_c"]],
		["to the key", ["pipe", 79, "F"], ["picture", "room_f"]],
		["the key", ["walk", 7.6], ["key"]],
		["the river pipe", ["pipe", 5, "river"], ["picture", "raft"]],
		["the black river", ["ride", "raft"], ["area", "mine"], ["picture", "docked"]],
		["ashore", ["hop", 85.2, 87.4], ["floor", 54], ["picture", "ashore"]],
		["the pipe home", ["pipe", 90, "home"], ["picture", "arrived"]],
		["up the tree", ["walk", 9.5], ["lift", "use", 12], ["lift", "use", -10],
			["picture", "canopy"]],
		["the planks", ["leap", 13.7, 17.0], ["leap", 18.7, 22.0], ["picture", "crumble"],
			["hop", 22.0, 23.2], ["hop", 23.2, 25.8], ["leap", 26.6, 30.0]],
		["the rope", ["walk", 33.5], ["ferry"], ["picture", "rope"], ["walk", 42.5]],
		["the springboard", ["spring", 47.6, -14]],
		["the spider", ["hop", 47.8, 49.8], ["picture", "tree_spider"], ["walk", 55.0],
			["hop", 55.2, 58.2], ["leap", 58.9, 62.3]],
		["the cannon", ["cannon", 30.0], ["picture", "far_tree"]],
		["second rail", ["walk", 73.0], ["carried", 2]],
		["the way down", ["slide"], ["floor", 9]],
		["the log", ["picture", "dock"], ["walk", 36.9], ["area", "log"], ["ride", "log"],
			["area", "surface"]],
		["lever of the tunnel", ["walk", 84.5], ["picture", "winch"], ["use"], ["pulled", 0]],
		["the hatch", ["walk", 87.5], ["down"], ["floor", 24]],
		["the line", ["walk", 67.0], ["picture", "hole"], ["use"], ["laid", 1],
			["walk", 45.0], ["use"], ["laid", 2]],
		["the cart", ["walk", 26.5], ["area", "cart"], ["picture", "board"],
			["ride", "cart"], ["area", "far"]],
		["the chest", ["chest"]],
	]


# ---------------------------------------------------------------------- moves

func _do(op: Array) -> bool:
	match op[0]:
		"walk":
			return await _walk(op[1])
		"leap":
			return await _leap(op[1], op[2])
		"hop":
			return await _hop(op[1], op[2])
		"down":
			await _press("move_down")
			await _frames(5)
			return await _until(func() -> bool: return cat.is_on_floor())
		"use":
			await _frames(5)
			await _press("use")
			await _frames(45)    # the scratching
			return true
		"floor":
			return await _until(func() -> bool:
				return cat.is_on_floor() and absf(cat.position.y - op[1] * TILE) < 6)
		"pulled":
			return level._world.pulled(op[1])
		"carried":
			return level.carried + level.laid == op[1]
		"laid":
			return level.laid == op[1]
		"key":
			return level.has_key
		"area":
			return await _until(func() -> bool: return level.area == op[1])
		"ride":
			return await _ride(op[1])
		"chest":    # it stops the cat by itself
			_hold("move_right", true)
			return await _until(func() -> bool: return main._finished)
		"lift":
			return await _lift(op[1], op[2])
		"ferry":
			return await _until(func() -> bool: return level._canopy._ferry.along >= 1.0)
		"spring":
			return await _spring(op[1], op[2])
		"cannon":
			return await _cannon(op[1])
		"slide":
			return await _slide()
		"pipe":
			return await _pipe(op[1], op[2])
		"picture":
			await _picture(op[1])
			return true
	_why = "unknown move"
	return false


func _walk(column: float) -> bool:
	var goal := column * TILE
	for i in PATIENCE:
		var left: float = goal - cat.position.x
		if level.area in ["log", "cart", "falling", "raft"] or level._hop >= 0 \
				or (absf(left) < 12 and cat.is_on_floor()):
			_release()
			await _frames(8)
			return true
		_hold("move_right", left > 8)
		_hold("move_left", left < -8)
		await physics_frame
		if paused:
			_why = "died"
			return false
	_why = "never got there"
	return false


# From beside a mouth, jumps into it, and waits to stand in the room `to`.
func _pipe(column: int, to: String) -> bool:
	var places: Dictionary = load("res://scripts/escape_generator.gd").ROOMS
	var mouth := column + 0.5
	var way := 1.0 if cat.position.x < mouth * TILE else -1.0
	if not await _walk(mouth - 1.6 * way):
		return false
	Input.action_press("jump")
	for i in PATIENCE:
		var left: float = mouth * TILE - cat.position.x
		_hold("move_right", left > 10)
		_hold("move_left", left < -10)
		await physics_frame
		if i > 24:
			Input.action_release("jump")
		if level._pipes.riding():
			break
		if paused:
			_why = "died"
			return false
	_release()
	if not level._pipes.riding():
		_why = "did not go in"
		return false
	if to == "river":    # down onto the raft
		return await _until(func() -> bool: return level.area == "raft")
	var pictured := false
	for i in PATIENCE:
		if to == "home" and level.area == "station" and cat.is_on_floor():
			return true
		if to != "home" and not level._pipes.riding() and level._pipes._landing == 0.0 \
				and cat.is_on_floor():
			var room: Array = places[to]
			var there: Vector2 = cat.position / TILE
			_why = "came out elsewhere"
			return there.x > room[0] and there.x < room[0] + room[1] and absf(there.y - room[2]) < 0.1
		if not pictured and level._pipes.travelled() > (45.0 if to == "home" else 22.0) * TILE:
			pictured = true
			await _picture("in_pipe_%d_%s" % [column, to])
		await physics_frame
	_why = "still in the pipe"
	return false


# Runs, jumps at `from` without stopping, and goes on to `to`.
func _leap(from: float, to: float) -> bool:
	var way := signf(to - from)
	_hold("move_right", way > 0)
	_hold("move_left", way < 0)
	for i in PATIENCE:
		if (cat.position.x - from * TILE) * way >= 0:
			break
		await physics_frame
	Input.action_press("jump")
	await _frames(20)
	Input.action_release("jump")
	await _until(func() -> bool: return cat.is_on_floor())
	return await _walk(to)


# Stands at `from`, then jumps as high as it can, steering to `to`.
func _hop(from: float, to: float) -> bool:
	if absf(cat.position.x - from * TILE) > 20 and not await _walk(from):
		return false
	Input.action_press("jump")
	for i in PATIENCE:
		var left: float = to * TILE - cat.position.x
		_hold("move_right", left > 8)
		_hold("move_left", left < -8)
		await physics_frame
		if i > 24:
			Input.action_release("jump")
		if paused:
			_why = "died"
			return false
		if i > 6 and cat.is_on_floor():
			break
	_release()
	await _frames(3)
	return true


# Waits for the lift to be there, sends it with `key`, and waits for the floor.
func _lift(key: String, row: int) -> bool:
	var lift: Node = level._lift
	if not await _until(func() -> bool:
			return not lift._moving and absf(lift.height - cat.position.y) < 2):
		return false
	await _frames(5)
	await _press(key)
	if not lift.riding:
		_why = "the lift did not go"
		return false
	return await _until(func() -> bool:
		return not lift.riding and absf(cat.position.y - row * TILE) < 6)


# Walks right onto the springboard and steers on, to stand at `row`.
func _spring(to: float, row: int) -> bool:
	_hold("move_right", true)
	if not await _until(func() -> bool:
			return cat.position.x > to * TILE - 40 and cat.is_on_floor() \
					and absf(cat.position.y - row * TILE) < 6):
		return false
	return await _walk(to)


# Into the barrel, and fires when it points at `degrees`.
func _cannon(degrees: float) -> bool:
	var cannon: Node = level._canopy._cannon
	_hold("move_right", true)
	if not await _until(func() -> bool: return cannon.loaded != null):
		return false
	_release()
	await _frames(20)
	if not await _until(func() -> bool: return absf(cannon.angle - degrees) < 1.5):
		return false
	await _press("jump")
	await _frames(10)
	return await _until(func() -> bool:    # and has slid to a stop
		return cat.is_on_floor() and not cat.held and absf(cat.velocity.x) < 20)


# Into the first log, down to the dock, hopping now and then on the way.
func _slide() -> bool:
	var slide: Node = level._canopy.slide
	_hold("move_right", true)
	if not await _until(func() -> bool: return slide.riding):
		return false
	_release()
	var pictured := {}
	for i in PATIENCE:
		if not slide.riding:
			return await _until(func() -> bool: return cat.is_on_floor())
		if i % 30 == 0 and slide.on_chute():
			Input.action_press("jump")
		elif i % 30 == 5:
			Input.action_release("jump")
		for moment: Array in [["pipe", 3.0], ["chute", 12.0], ["second_chute", 33.0]]:
			if slide.travelled > moment[1] * TILE and not pictured.has(moment[0]):
				pictured[moment[0]] = true
				await _picture(moment[0])
		await physics_frame
	_why = "still sliding"
	return false


# The coins there are to take: those lying about and those of the two rides.
func _coins_there() -> int:
	var count := 0
	for node: Node in level.find_children("*", "Area2D", true, false):
		var script: Script = node.get_script()    # by path: Coin needs the autoloads
		if script != null and script.resource_path.ends_with("/coin.gd"):
			count += 1
	return count + level._log.track.coins().size() + level._cart.track.coins().size() \
		+ level._raft.track.coins().size()


# Sets off, hops every gap and ducks under all that hangs, to the end.
func _ride(which: String) -> bool:
	await _frames(20)
	await _press("jump")
	var ride: Node = {"log": level._log, "raft": level._raft, "cart": level._cart}[which]
	var pictured := {}
	var held := 0
	for i in 5400:
		if ride.state == 2:    # done
			_release()
			if ride.bumps > 0:
				_why = "%d bumps" % ride.bumps
			return ride.bumps == 0
		var cart: RefCounted = ride.cart
		var track: RefCounted = ride.track
		var down := false
		for hanging: Vector2 in track.beams + track.ropes:
			down = down or (cart.x + 110 > hanging.x and cart.x - 60 < hanging.y)
		_hold("move_down", down)
		held -= 1
		if held == 0:
			Input.action_release("jump")
		for gap: Vector2 in track.gaps:
			if cart.grounded and held < 0 and cart.x + 45 > gap.x and cart.x < gap.x:
				Input.action_press("jump")
				held = 24
		if which == "cart":
			for moment: Array in [["tunnel", 70.0], ["mouth", 113.0], ["bridge", 135.0]]:
				if cart.x > moment[1] * TILE and not pictured.has(moment[0]):
					pictured[moment[0]] = true
					await _picture(moment[0])
		elif which == "raft":
			var edge: float = track.falls[0].x
			for moment: Array in [["duck", 14.0 * TILE], ["rocks", 27.0 * TILE], ["fall", edge + 90.0],
					["low", edge + 20.0 * TILE]]:
				if cart.x > moment[1] and not pictured.has(moment[0]):
					pictured[moment[0]] = true
					await _picture(moment[0])
		elif cart.x > 14.0 * TILE and not pictured.has("river"):
			pictured.river = true
			await _picture("river")
		await physics_frame
	_why = "the ride never ended"
	return false


# ---------------------------------------------------------------------- keys

func _hold(action: String, on: bool) -> void:
	if on:
		if not Input.is_action_pressed(action):
			Input.action_press(action)
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _press(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await physics_frame


func _release() -> void:
	for action: String in ["move_left", "move_right", "move_down", "jump", "use"]:
		Input.action_release(action)


func _until(true_yet: Callable) -> bool:
	for i in PATIENCE:
		if true_yet.call():
			return true
		await physics_frame
		if paused:
			_why = "died"
			return false
	_why = "waited in vain"
	return false


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _picture(name: String) -> void:
	if _shots.is_empty():
		return
	await process_frame
	RenderingServer.force_draw()    # a covered window is not drawn by itself
	_taken += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [_shots, _taken, name])
