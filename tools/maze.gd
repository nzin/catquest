extends "res://tools/rooms.gd"
## Verifies the mazes of levels 7 and 8, and that of the mine of level 9.
##
##   godot --headless --path . -s tools/maze.gd -- check [mazes] [level]
##       with CaveCheck: every passage of many mazes, both ways, and every key
##       and chest from the way into its room. In level 8 the levers too, and
##       that they can be pulled in turn, each opening the way to the next. In
##       level 9, the levers of the lamps, the key and the golden fish
##   godot --headless --fixed-fps 60 --path . -s tools/maze.gd -- play [mazes] [level]
##       in the game, with its own controls: a death in every dangerous room and
##       the return to the side the cat came in by, then from the start to both
##       keys and the chest. In level 8 every lever first, and across the gates
##       of the plates. The mine of level 9 is played by tools/jungle.gd
##
## Both are "make check-maze". Icicles are switched off while playing.

# The jump button let go halfway: the way up needs it under a hatch.
const HOPS := [[0, 0, 0, 10], [-1, 0, 0, 10], [1, 0, 0, 10], [-1, 14, 0, 10], [1, 14, 0, 10]]

var _known := {}    # journeys already checked -> possible or not
var _level := 7
# Where the maze is, and its grid and design: the mine of level 9 is not at the
# origin (tools/jungle.gd).
var origin := Vector2.ZERO
var grid: LevelPlan


func _initialize() -> void:
	Check = load("res://scripts/cave_check.gd")
	var arguments := OS.get_cmdline_user_args()
	var count := int(arguments[1]) if arguments.size() > 1 else 0
	if arguments.size() > 2:
		_level = int(arguments[2])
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
		var plan: RefCounted = generator.generate(seed_value, _level)
		var mine: Dictionary = plan.jungle.get("mine", {})
		if not mine.is_empty():    # the grid under the grass, as tools/jungle.gd reads it
			plan = load("res://scripts/level_plan.gd").new()
			plan.cave = mine.cave
			plan.maze = mine.maze
		var links: Array = plan.maze.links
		var columns: int = plan.maze.size.x
		var wrong: Array[String] = []
		for index in links.size():
			var cell: Vector2i = maze.cell_of_index(index, columns)
			for way: int in [maze.RIGHT, maze.UP]:
				if links[index] & way == 0:
					continue
				var other: Vector2i = cell + maze.STEPS[way]
				# Sideways: from the far side of one room to the far side of the
				# next. Up: from floor to floor.
				var a: Vector2 = maze.safe_spot(cell, true)
				var b: Vector2 = maze.safe_spot(other, way == maze.UP)
				var area := _rooms_around(plan, [cell, other])
				for trip: Array in [[a, b], [b, a]]:
					journeys += 1
					if not _possible(plan, area, trip[0], trip[1], false):
						wrong.append("%s -> %s" % [cell, other])

		# What is in a room: from the side one comes in by (either floor side
		# when the way is up or down).
		var goals: Array = []
		if mine.is_empty():
			goals.append([plan.maze.chest, "C", _find(plan, "C")])
			for key: String in plan.maze.keys:
				goals.append([plan.maze.keys[key], key, _find(plan, key)])
		else:
			var rooms: GDScript = load("res://scripts/mine_maze.gd")
			# Where the cat stands to get the key, and to jump to the fish.
			goals.append([rooms.VAULT, "key", Vector2(mine.key.x, mine.cart.y) * T])
			var hoard: Vector2i = maze.cell_of_index(plan.maze.fish_room, columns)
			goals.append([hoard, "fish", Vector2(mine.fish.x, rooms.floor_of(hoard.y)) * T])
			for i in 2:
				goals.append([maze.cell_of_index(plan.maze.lamps[i], columns), "L",
					_lever(plan, rooms.LAMP_WIRES[i])])
		for i in plan.maze.get("levers", []).size():
			var lever: Vector2i = maze.cell_of_index(plan.maze.levers[i], columns)
			goals.append([lever, "L", _lever(plan, i)])
		for goal: Array in goals:
			var cell: Vector2i = goal[0]
			var ways: int = links[maze.index_of(cell, columns)]
			if goal[1] == "C" and ways != maze.LEFT:    # it opens on its left only
				wrong.append("chest entered from the wrong side in %s" % cell)
			journeys += 1
			if not _possible(plan, _rooms_around(plan, [cell]),
					maze.safe_spot(cell, ways & (maze.LEFT | maze.RIGHT) != maze.RIGHT),
					goal[2], true):
				wrong.append("%s in %s" % [goal[1], cell])
		if plan.maze.has("levers"):
			var locked := _order(plan)
			if locked != "":
				wrong.append(locked)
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


# The cells, as a rectangle of the grid, that hold the whole rooms of these.
func _rooms_around(plan: RefCounted, cells: Array) -> Rect2i:
	var tall: Dictionary = plan.maze.get("tall", {})
	var columns: int = plan.maze.size.x
	var area := Rect2i(cells[0], Vector2i.ONE)
	for cell: Vector2i in cells:
		var index := cell.y * columns + cell.x
		area = area.merge(Rect2i(cell, Vector2i.ONE))
		if tall.has(index):
			area = area.merge(Rect2i(cell + Vector2i(0, 1), Vector2i.ONE))
		elif tall.has(index - columns):
			area = area.merge(Rect2i(cell - Vector2i(0, 1), Vector2i.ONE))
	return area


# The floor position of the lever of this number.
func _lever(plan: RefCounted, number: int) -> Vector2:
	for tile: Vector2i in plan.maze.wires:
		if plan.maze.wires[tile] == number and plan.cave[tile.y][tile.x] == "L":
			return Vector2((tile.x + 0.5) * T, (tile.y + 1) * T)
	return Vector2.INF


# Can the levers be pulled in turn from the start, and is one needed at all?
func _order(plan: RefCounted) -> String:
	var big: GDScript = load("res://scripts/cave_big_maze.gd")
	var columns: int = plan.maze.size.x
	var start: int = plan.maze.start.y * columns + plan.maze.start.x
	var goals: Array = plan.maze.get("lamps", []).duplicate()    # the mine of level 9
	if goals.is_empty():
		goals = [plan.maze.chest, plan.maze.keys.K, plan.maze.keys.J].map(
			func(cell: Vector2i) -> int: return cell.y * columns + cell.x)
	else:
		var vault: Vector2i = load("res://scripts/mine_maze.gd").VAULT
		goals.append(vault.y * columns + vault.x)
	var closed: Array = plan.maze.gates.duplicate()
	var open: Dictionary = big.reachable(plan.maze.links, start, closed, columns)
	if goals.all(func(goal: int) -> bool: return open.has(goal)):
		return "no lever is needed"
	for i in plan.maze.levers.size():
		var region: Dictionary = big.reachable(plan.maze.links, start, closed, columns)
		if not region.has(plan.maze.levers[i]):
			return "lever %d is behind a closed gate" % (i + 1)
		closed.erase(plan.maze.gates[i])
	var last: Dictionary = big.reachable(plan.maze.links, start, closed, columns)
	if not goals.all(func(goal: int) -> bool: return last.has(goal)):
		return "a key or the chest stays out of reach"
	return ""


# Can the cat go from `from` to `to` within these cells? `item`: to a key, a
# lever or the chest at `to`, not to a place.
func _possible(plan: RefCounted, area: Rect2i, from: Vector2, to: Vector2, item: bool) -> bool:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var origin := Vector2i(area.position.x * maze.WIDE, maze.TOP + area.position.y * maze.HIGH)
	var rows := PackedStringArray()
	for row in area.size.y * maze.HIGH:
		rows.append(plan.cave[origin.y + row].substr(origin.x, area.size.x * maze.WIDE))
	var shift := Vector2(origin) * T
	var start := from - shift
	var goal := to - shift
	var key := "%s %s %s %s" % ["\n".join(rows), start, goal, item]
	if not _known.has(key):
		var reached := func(p: Vector2, _near: bool) -> bool:
			return p.y == goal.y and absf(p.x - goal.x) < (50.0 if item else 30.0)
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


# Level 8: every lever in turn, both keys, the chest, room by room.
func _play_levers(plan: RefCounted) -> String:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var columns: int = plan.maze.size.x
	var started := Engine.get_physics_frames()
	died = false
	for i in plan.maze.levers.size():
		var cell: Vector2i = maze.cell_of_index(plan.maze.levers[i], columns)
		var problem: String = await _travel(plan, cell, _lever(plan, i))
		if problem != "":
			return "to lever %d: %s" % [i + 1, problem]
		if cave.is_open(i):
			return "gate %d was open before its lever" % (i + 1)
		_press("use", true)
		await _frame()
		_press("use", false)
		for n in 40:
			await _frame()
		if not cave.is_open(i):
			return "lever %d did not open its gate, cat at %s" % [i + 1, cat.position]
	for key: String in ["K", "J"]:
		var problem: String = await _travel(plan, plan.maze.keys[key], _find(plan, key))
		if problem != "":
			return "to key %s: %s" % [key, problem]
		for n in 30:
			await _frame()
		if not cave.keys.has(key):
			return "the key %s was not picked up" % key
	var last: String = await _travel(plan, plan.maze.chest, _find(plan, "C"))
	for n in 60:
		if main._finished:
			break
		_arrows(int(signf(_find(plan, "C").x - cat.position.x)))
		await _frame()
	_release()
	if not main._finished:
		return "the chest did not open (%s), cat at %s" % [last, cat.position]
	print("  4 levers, %d seconds of play" % ((Engine.get_physics_frames() - started) / 60))
	return ""


# Goes from room to room to `goal`, then to `target` in it.
func _travel(plan: RefCounted, goal: Vector2i, target: Vector2) -> String:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var big: GDScript = load("res://scripts/cave_big_maze.gd")
	var columns: int = plan.maze.size.x
	var cells: Array = big.path(plan.maze.links, cave.cell.y * columns + cave.cell.x,
		goal.y * columns + goal.x, columns)
	await _wait_for_ice()
	for i in range(1, cells.size()):
		var next: Vector2i = maze.cell_of_index(cells[i], columns)
		var left: bool = cells[i] - cells[i - 1] != -1    # coming in from the left
		var problem: String = await _go(plan, maze.safe_spot(next, left))
		if problem != "":
			return "%s (room %s)" % [problem, next]
	return await _go(plan, target)


# Lets the crumbled ice come back, as a player would before crossing it again.
func _wait_for_ice() -> void:
	var crumble: GDScript = _cave_pieces().Crumble
	for i in 600:
		if cave._pieces.all(func(piece: Node) -> bool:
				return piece.get_script() != crumble or piece._state == 0):
			return
		await _frame()


# To a place in this room or the next one, by the plates if a gate of theirs is
# in the way.
func _go(plan: RefCounted, target: Vector2) -> String:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var cell: Vector2i = cave.cell
	if plan.maze.dangers.get(cell.y * plan.maze.size.x + cell.x, "") == "maze plate":
		var plates: Array[Vector2] = []
		var gate := 0.0
		for row in range(maze.TOP + cell.y * maze.HIGH, maze.TOP + (cell.y + 1) * maze.HIGH):
			for column in range(cell.x * maze.WIDE + 1, (cell.x + 1) * maze.WIDE - 1):
				if plan.cave[row][column] == "P":
					plates.append(Vector2((column + 0.5) * T, (row + 1) * T))
				elif plan.cave[row][column] == "G":
					gate = (column + 0.5) * T
		var at: float = cat.position.x - origin.x
		if signf(at - gate) != signf(target.x - gate):
			if signf(plates[0].x - gate) != signf(at - gate):
				plates.reverse()
			for plate in plates:    # this side's, then straight to the other
				var problem: String = await _drive(plan, plate)
				if problem != "":
					return "by the plates, " + problem
	return await _drive(plan, target)


func _drive(plan: RefCounted, target: Vector2) -> String:
	var check := _checker(plan.cave)
	var reached := func(p: Vector2, _near: bool) -> bool:
		return p.y == target.y and absf(p.x - target.x) < 30.0
	var trip: Dictionary = check._trip("way", cat.position - origin, target, false, reached)
	if trip.path == null:
		return "no way from %s to %s" % [cat.position - origin, target]
	for k in trip.path.size():
		var move: Dictionary = trip.path[k]
		if main._finished:
			break
		# Steps in a row are walked in one go.
		if move.has("walk") and k + 1 < trip.path.size() and trip.path[k + 1].has("walk") \
				and trip.path[k + 1].walk.y == move.walk.y \
				and signf(trip.path[k + 1].walk.x - move.walk.x) \
					== signf(move.walk.x + origin.x - cat.position.x):
			continue
		if not await _move(move, origin) and not main._finished:
			return "move %d of %d %s, cat at %s%s" % [k, trip.path.size(), move,
				cat.position - origin, " died" if died else ""]
	return ""


# Kills the cat in every dangerous room, coming from each side: it must be back
# at that side of that room.
func _check_deaths() -> String:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var design: Dictionary = grid.maze
	var start: Vector2 = cat.position
	for index: int in design.dangers:
		var cell: Vector2i = maze.cell_of_index(index, design.size.x)
		for left: bool in [true, false]:
			if design.links[index] & (maze.LEFT if left else maze.RIGHT) == 0:
				continue
			if _danger_in(cell) == Vector2.INF:
				continue    # icicles only
			await _put_cat(start)    # elsewhere, so that the room is entered anew
			var side: Vector2 = maze.safe_spot(cell, left)
			await _put_cat(side + origin)
			died = false
			cat.position = origin + _danger_in(cell)    # a bat or a spider has moved since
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
			if cat.position.distance_to(side + origin) > 4:
				return "after a death in room %s the cat is at %s, not %s" % [where,
					cat.position - origin, side]
	await _put_cat(start)
	cave.visited.clear()
	cave.visited[cave.cell] = true
	return ""


# The classes of what is in a cave. The mine of level 9 has them from Cave.
func _cave_pieces() -> Dictionary:
	return load("res://scripts/cave.gd").get_script_constant_map()


func _put_cat(at: Vector2) -> void:
	cat.respawn(at)
	for i in 10:
		await _frame()


# A place in this room where the cat gets hurt, from the maze's corner.
func _danger_in(cell: Vector2i) -> Vector2:
	var maze: GDScript = load("res://scripts/cave_maze.gd")
	var room := Rect2(Vector2(cell.x * maze.WIDE, maze.TOP + cell.y * maze.HIGH) * T,
		Vector2(maze.WIDE, maze.HIGH) * T)
	for spider: Node2D in cave.spiders:
		if room.has_point(spider.position - Vector2(0, 8)):
			return spider.position
	var pieces: Dictionary = _cave_pieces()
	for piece: Node2D in cave._pieces:
		if piece.get_script() == pieces.Bat and room.has_point(piece.position):
			return piece.position + Vector2(0, 36)
	# Over spikes, at floor level: a pit, or spikes that come and go.
	var floor_row: int = maze.TOP + cell.y * maze.HIGH + maze.FLOOR
	for row in [floor_row - 1, floor_row + 1]:
		for column in range(cell.x * maze.WIDE, (cell.x + 1) * maze.WIDE):
			if grid.cave[row][column] in "^~":
				return Vector2((column + 0.5) * T, floor_row * T)
	return Vector2.INF


func _play_maze(seed_value: int) -> String:
	load("res://scripts/main.gd")._next_seed = seed_value
	load("res://scripts/main.gd")._level = _level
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
	grid = main._plan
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
		if piece.get_script() == _cave_pieces().Icicle:
			piece._state = 3    # gone, for good
			piece._time = -1.0e9
	var plan: RefCounted = main._plan
	if plan.maze.has("levers"):
		return await _play_levers(plan)
	var keys := ["K", "J"]
	if seed_value % 2 == 0:    # the keys in either order
		keys.reverse()
	died = false
	var at: Vector2 = cat.position
	var moves := 0
	for letter: String in keys + ["C"]:
		var target := _find(plan, letter)
		await _wait_for_ice()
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
	print("  %d moves, %d of %d rooms seen" % [moves, cave.visited.size(),
		plan.maze.size.x * plan.maze.size.y])
	return ""
