extends "res://tools/rooms.gd"
## Verifies the maze of level 7.
##
##   godot --headless --path . -s tools/maze.gd -- check [mazes]
##       with CaveCheck: every passage of many mazes, both ways, and every key
##       and chest from the way into its room
##   godot --headless --fixed-fps 60 --path . -s tools/maze.gd -- play [mazes]
##       in the game, with its own controls: a death in every dangerous room and
##       the return to the side the cat came in by, then from the start to both
##       keys and the chest
##
## Both are "make check-maze". Icicles are switched off while playing.

# The jump button let go halfway: the way up needs it under a hatch.
const HOPS := [[0, 0, 0, 10], [-1, 0, 0, 10], [1, 0, 0, 10], [-1, 14, 0, 10], [1, 14, 0, 10]]

var _known := {}    # journeys already checked -> possible or not


func _initialize() -> void:
	Check = load("res://scripts/cave_check.gd")
	var arguments := OS.get_cmdline_user_args()
	var count := int(arguments[1]) if arguments.size() > 1 else 0
	if arguments.size() > 0 and arguments[0] == "check":
		_check_mazes(count if count > 0 else 100)
	elif arguments.size() > 0 and arguments[0] == "play":
		_play_mazes(count if count > 0 else 4)
	else:
		printerr("Say what to do: -- check, or -- play")
		quit(1)


# ---------------------------------------------------------------------- check

func _check_mazes(count: int) -> void:
	var generator: GDScript = load("res://scripts/level_generator.gd")
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var failed := 0
	var journeys := 0
	for seed_value in range(1, count + 1):
		var plan: RefCounted = generator.generate(seed_value, generator.MAZE_LEVEL)
		var links: Array = plan.maze.links
		var wrong: Array[String] = []
		for index in links.size():
			var cell: Vector2i = maze.cell_of_index(index)
			for way: int in [maze.RIGHT, maze.UP]:
				if links[index] & way == 0:
					continue
				var other: Vector2i = cell + maze.STEPS[way]
				# Sideways: from the far side of one room to the far side of the
				# next. Up: from floor to floor.
				var a: Vector2 = maze.safe_spot(cell, true)
				var b: Vector2 = maze.safe_spot(other, way == maze.UP)
				var low := Vector2i(mini(cell.x, other.x), mini(cell.y, other.y))
				var size := Vector2i(2, 1) if way == maze.RIGHT else Vector2i(1, 2)
				for trip: Array in [[a, b], [b, a]]:
					journeys += 1
					if not _possible(plan, low, size, trip[0], trip[1], false):
						wrong.append("%s -> %s" % [maze.cell_of(trip[0]), maze.cell_of(trip[1])])

		# What is in a room: from the side one comes in by (either floor side
		# when the way is up or down).
		var goals: Array = [[plan.maze.chest, "C"]]
		for key: String in plan.maze.keys:
			goals.append([plan.maze.keys[key], key])
		for goal: Array in goals:
			var cell: Vector2i = goal[0]
			var ways: int = links[maze.index_of(cell)]
			if goal[1] == "C" and ways != maze.LEFT:    # it opens on its left only
				wrong.append("chest entered from the wrong side in %s" % cell)
			var target := _find(plan, goal[1])
			journeys += 1
			if not _possible(plan, cell, Vector2i(1, 1),
					maze.safe_spot(cell, ways != maze.RIGHT), target, true):
				wrong.append("%s in %s" % [goal[1], cell])
		if not wrong.is_empty():
			failed += 1
			print("FAILED maze %d: %s" % [seed_value, ", ".join(wrong)])
		if seed_value % 20 == 0:
			print("... %d of %d mazes" % [seed_value, count])
	print("CHECKED %d mazes, %d journeys, %d mazes failed" % [count, journeys, failed])
	quit(1 if failed else 0)


func _find(plan: RefCounted, letter: String) -> Vector2:
	for row in plan.cave.size():
		var column: int = plan.cave[row].find(letter)
		if column >= 0:
			return Vector2((column + 0.5) * T, (row + 1) * T)
	return Vector2.INF


# Can the cat go from `from` to `to` within these rooms? `item`: to a key or the
# chest at `to`, not to a place.
func _possible(plan: RefCounted, low: Vector2i, size: Vector2i, from: Vector2, to: Vector2,
		item: bool) -> bool:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var origin := Vector2i(low.x * maze.WIDE, maze.TOP + low.y * maze.HIGH)
	var rows := PackedStringArray()
	for row in size.y * maze.HIGH:
		rows.append(plan.cave[origin.y + row].substr(origin.x, size.x * maze.WIDE))
	var shift := Vector2(origin) * T
	var start := from - shift
	var goal := to - shift
	var key := "%s %s %s %s" % ["\n".join(rows), start, goal, item]
	if not _known.has(key):
		var reached := func(p: Vector2, _near: bool) -> bool:
			return p.y == goal.y and absf(p.x - goal.x) < (60.0 if item else 30.0)
		_known[key] = _checker(rows)._trip("way", start, goal, false, reached).path != null
	return _known[key]


func _checker(rows: PackedStringArray) -> RefCounted:
	var check: RefCounted = Check.of(rows)
	check.more_jumps = HOPS
	# A journey may cross several bridges, and crumbled ice is back in 3 seconds.
	check.ice_returns = true
	return check


# ----------------------------------------------------------------------- play

func _play_mazes(count: int) -> void:
	var failed := 0
	for seed_value in range(1, count + 1):
		var problem: String = await _play_maze(seed_value)
		if problem == "":
			print("maze %d: finished" % seed_value)
		else:
			failed += 1
			print("FAILED maze %d: %s" % [seed_value, problem])
		main.queue_free()
		await process_frame
	print("PLAYED %d mazes, %d failed" % [count, failed])
	quit(1 if failed else 0)


# Kills the cat in every dangerous room, coming from each side: it must be back
# at that side of that room.
func _check_deaths() -> String:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var design: Dictionary = main._plan.maze
	var start: Vector2 = cat.position
	for index: int in design.dangers:
		var cell: Vector2i = maze.cell_of_index(index)
		for left: bool in [true, false]:
			if design.links[index] & (maze.LEFT if left else maze.RIGHT) == 0:
				continue
			if _danger_in(cell) == Vector2.INF:
				continue    # icicles only
			await _put_cat(start)    # elsewhere, so that the room is entered anew
			var side: Vector2 = maze.safe_spot(cell, left)
			await _put_cat(side)
			died = false
			cat.position = _danger_in(cell)    # a bat or a spider has moved since
			cat.velocity = Vector2.ZERO
			for i in 300:
				await _frame()
				if died:
					break
			var where := "%s from the %s" % [cell, "left" if left else "right"]
			if not died:
				return "nothing killed the cat in room " + where
			for i in 10:
				await _frame()
			if cat.position.distance_to(side) > 4:
				return "after a death in room %s the cat is at %s, not %s" % [where, cat.position, side]
	await _put_cat(start)
	cave.visited.clear()
	cave.visited[cave.cell] = true
	return ""


func _put_cat(at: Vector2) -> void:
	cat.respawn(at)
	for i in 10:
		await _frame()


# A place in this room where the cat gets hurt.
func _danger_in(cell: Vector2i) -> Vector2:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var room := Rect2(Vector2(cell.x * maze.WIDE, maze.TOP + cell.y * maze.HIGH) * T,
		Vector2(maze.WIDE, maze.HIGH) * T)
	for spider: Node2D in main._spiders:
		if room.has_point(spider.position - Vector2(0, 8)):
			return spider.position
	var pieces: Dictionary = cave.get_script().get_script_constant_map()
	for piece: Node2D in cave._pieces:
		if piece.get_script() == pieces.Bat and room.has_point(piece.position):
			return piece.position + Vector2(0, 36)
	# Over spikes, at floor level: a pit, or spikes that come and go.
	var floor_row: int = maze.TOP + cell.y * maze.HIGH + maze.FLOOR
	for row in [floor_row - 1, floor_row + 1]:
		for column in range(cell.x * maze.WIDE, (cell.x + 1) * maze.WIDE):
			if main._plan.cave[row][column] in "^~":
				return Vector2((column + 0.5) * T, floor_row * T)
	return Vector2.INF


func _play_maze(seed_value: int) -> String:
	load("res://scripts/main.gd")._next_seed = seed_value
	load("res://scripts/main.gd")._level = 7
	load("res://scripts/settings.gd").difficulty = 0    # no lives or clock to lose
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 5:
		await physics_frame
	load("res://scripts/settings.gd").difficulty = 0
	main._menu._close()
	cat = main._cat
	cave = main._cave
	_press("jump", true)    # wake up
	await _frame()
	_release()
	while cat.state != PLAYING:
		await _frame()
	for i in 40:
		await _frame()
	var wrong: String = await _check_deaths()
	if wrong != "":
		return wrong
	# Only now: a death puts back the icicles that fell.
	for piece: Node in cave._pieces:
		if piece.get_script() == cave.get_script().get_script_constant_map().Icicle:
			piece._state = 3    # gone, for good
			piece._time = -1.0e9
	var plan: RefCounted = main._plan
	var keys := ["K", "J"]
	if seed_value % 2 == 0:    # the keys in either order
		keys.reverse()
	died = false
	var at: Vector2 = cat.position
	var moves := 0
	for letter: String in keys + ["C"]:
		var target := _find(plan, letter)
		var check := _checker(plan.cave)
		var reached := func(p: Vector2, _near: bool) -> bool:
			return p.y == target.y and absf(p.x - target.x) < 60.0
		var trip: Dictionary = check._trip("to " + letter, at, target, false, reached)
		if trip.path == null:
			return "no way to " + letter
		for k in trip.path.size():
			if main._finished:    # the chest opens as the cat gets to it
				break
			if not await _move(trip.path[k], Vector2.ZERO) and not main._finished:
				return "to %s, move %d of %d %s, cat at %s%s" % [letter, k, trip.path.size(),
					trip.path[k], cat.position, " died" if died else ""]
		moves += trip.path.size()
		at = trip.end
		for i in 30:
			await _frame()
		if letter != "C" and not cave.keys.has(letter):
			return "the key %s was not picked up" % letter
	for i in 60:
		if main._finished:
			break
		_arrows(int(signf(_find(plan, "C").x - cat.position.x)))
		await _frame()
	_release()
	if not main._finished:
		return "the chest did not open, cat at %s" % cat.position
	print("  %d moves, %d of %d rooms seen" % [moves, cave.visited.size(), 24])
	return ""
