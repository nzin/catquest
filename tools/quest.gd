extends "res://tools/isles.gd"
## Plays level 12, the Captain's Treasure, in the game, by its keys, from the
## beach of the wreck to the chest: on foot to the cenote, the boat through its
## grottoes, the flying taxi to the professor's island, his notes, his buttons,
## the two wings of his bunker and the travel pipes between them and back, the
## airship to the monkeys' village, the maze under the temple with its mirrors
## and on to the chief. Then what can go wrong on each island, and that there is
## no other way round. The mazes change with the map: `seed N` plays another.
##
##   godot --headless --fixed-fps 60 --path . -s tools/quest.gd
##   godot --headless --fixed-fps 60 --path . -s tools/quest.gd -- seed 7
##   godot --fixed-fps 60 --path . -s tools/quest.gd -- shots FOLDER

# The first column of each island (QuestLevel).
const WRECK := 24.0
const CENOTE := 81.0
const LAB := 183.0
const VILLAGE := 350.0


func _run() -> void:
	await process_frame
	_level_played = 12
	var arguments := OS.get_cmdline_user_args()
	for i in range(0, arguments.size() - 1, 2):
		if arguments[i] == "shots":
			_shots = arguments[i + 1]
		elif arguments[i] == "seed":
			_map_seed = int(arguments[i + 1])

	await _the_start()
	_the_mirrors_of_many_maps()
	await _the_quest()
	await _the_dangers_of_the_cenote()
	await _the_bananas()
	await _the_mirrors()
	await _the_dangers_of_the_temple()
	await _the_dangers_of_the_professor()
	await _the_lock()
	await _the_ropes()
	await _the_ship_cannon()
	await _the_crabs_there()
	if _shots.is_empty():    # many jumps: too slow with a window to draw
		await _no_way_round()
	print("QUEST: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)


func _rig() -> Variant:
	return _room.here.rigging


func _cannons() -> Array:
	return [_room.wreck.cannon]


func _crabs() -> Array:
	return _room.here.crabs


func _monkey(_index: int) -> Node2D:
	return _room.village.monkey


# It is the last level, its coins are all there, the cat wakes on the beach of
# the wreck, and drowning costs a life.
func _the_start() -> void:
	await _start(1)    # medium
	_check("level 12 of twelve", load("res://scripts/level_generator.gd").LEVEL_COUNT == 12
		and _main._plan.level == 12)
	var coin := func(node: Node) -> bool:
		return node.get_script() != null and node.get_script().resource_path.ends_with("coin.gd")
	var there: int = _room.get_children().filter(coin).size()    # the taxi's
	for place: Node in _room.places:
		there += place.get_children().filter(coin).size()
	_check("%d coins to take, %d counted" % [there, _main._plan.coins.size()], there == _main._plan.coins.size())
	_check("on the beach of the wreck", _room.here == _room.wreck and _room.cat.is_on_floor()
		and absf(_height()) < 0.1 and _local() > 2.0 and _local() < 9.0)
	var time: float = _main._time_left
	await _wait(0.5)
	_check("the clock runs", _main._time_left < time)
	var lives: int = _main._lives
	_put_on(29.0, 2.0)
	await _wait(0.3)
	_put_on(38.0, 2.0)    # over the break
	await _wait(2.5)
	_check("drowning costs a life, and one is back where one stood",
		_main._lives == lives - 1 and absf(_local() - 29.0) < 0.5 and absf(_height() - 2.0) < 0.1)


# The whole journey, one island after the other, without a death.
func _the_quest() -> void:
	await _start()
	_trace()
	await _picture("01_the_beach")
	await _through_the_wreck()
	await _walk_to_the_well()
	await _through_the_cenote()
	await _fly_the_taxi()
	await _without_the_whole_map()
	await _the_professors_island()
	await _into_the_bunker()
	_check("the map is whole", _room.map_whole())
	await _fly("the airship", _room.airship, LAB + _room.lab.MOORING, "29_the_airship")
	_check("on the monkeys' island", _room.here == _room.village and _room.cat.is_on_floor())
	await _round_the_village()
	await _through_the_temple()
	await _wait(2.0)
	_check("the chest: done", _room.done and _main._finished)
	_check("nothing drowned, nothing caught (%d)" % _room.deaths, _room.deaths == 0)
	await _picture("40_done")


func _through_the_wreck() -> void:
	await _leap(8.7, 11.5)
	await _leap(12.6, 15.6)
	_check("over the rocks", absf(_height()) < 0.1 and _local() > 15.0)
	await _picture("04_the_crab")
	await _run_to(WRECK + 29.0)
	_check("up on the fore deck", absf(_height() - 2.0) < 0.1)
	await _picture("05_the_fore_deck")
	await _run_to(WRECK + 30.4)
	await _jump_up()
	_check("up on the first yard", absf(_height() - 3.7) < 0.1)
	await _run_to(WRECK + 32.3)
	await _catch(0, 1.0, _column())
	await _picture("06_on_a_rope")
	await _swing_on(1.0, 1)
	await _swing_on(1.0)
	_check("over the break, on the far yard (at %.1f, %.1f up)" % [_local(), _height()],
		absf(_height() - 8.1) < 0.1)
	await _picture("07_the_far_yard")
	await _run_to(WRECK + 43.5)
	await _jump_to(WRECK + 46.1)
	await _wait(0.3)
	_check("the key, in the crow's nest", _room.wreck.has_key and absf(_height() - 9.6) < 0.1)
	await _picture("08_the_key")
	await _tap("move_down")
	await _wait(2.0)
	_check("down to the stern", absf(_height() - 2.0) < 0.1 and _local() > 43.0)
	await _picture("09_the_stern")
	await _run_to(WRECK + 54.6)
	await _wait(0.3)
	_check("the cabin opens, and the piece of the map is in it", _room.wreck.open and _room.wreck.found)
	await _picture("10_the_piece")


# Out of the back of the cabin and east along the sand, over a crab, to the well.
func _walk_to_the_well() -> void:
	var had: int = _main._coins
	await _run_to(CENOTE + 3.0)
	_check("through the cabin and onto the sand of the cenote", _room.here == _room.cenote
		and _room.cat.is_on_floor() and absf(_height()) < 0.1)
	await _picture("11_off_the_wreck")
	await _run_to(CENOTE + 24.0)
	_check("on to the well, past the crab (%d coins)" % (_main._coins - had), _room.deaths == 0
		and absf(_column() - CENOTE - 24.0) < 0.8 and absf(_deep() - 9.7) < 0.1
		and _main._coins - had >= 8)
	await _picture("12_to_the_well")


# The height of the cat over the floor of the cenote.
func _deep() -> float:
	return _height() - _room.cenote.BASE


func _boat() -> float:
	return _room.cenote.boat.position.x / T - CENOTE


# Rows till the boat is there, letting it glide the last of it; ducked if asked.
func _row_to(column: float, duck := false) -> void:
	var side := signf(column - _boat())
	var key := "move_right" if side > 0 else "move_left"
	if duck:
		Input.action_press("move_down")
	Input.action_press(key)
	for i in 1200:
		if (column - _boat()) * side <= 0.8 or not _room.cenote.boat.aboard:
			break
		await physics_frame
	Input.action_release(key)
	await _wait(0.6)
	Input.action_release("move_down")


# Waits till stalactite `index` will not be falling for `seconds`.
func _stalactite_over(index: int, seconds := 1.4) -> void:
	for i in 600:
		var clear := true
		for frame in int(seconds * 60):
			clear = clear and _room.cenote.stalactite(index, frame / 60.0) != 2
		if clear:
			return
		await physics_frame


# Down the ledges, the two grottoes by boat, the lever, the piece, and the lift up.
func _through_the_cenote() -> void:
	var cenote: Node = _room.cenote
	await _picture("20_the_cenote")
	_check("no taxi yet", _room.taxi.state == _room.taxi.Run.HIDDEN)
	await _stand_at(CENOTE + 25.5)
	await _picture("20_the_rim")
	await _jump_to(CENOTE + 27.9)
	_check("on the first ledge (%.1f up)" % _deep(), absf(_deep() - 8.1) < 0.1)
	for column: float in [31.1, 27.9, 31.1]:    # off one ledge onto the next below
		await _stand_at(CENOTE + column)
	await _picture("20_the_descent")
	await _stand_at(CENOTE + 32.8)
	await _tap("move_down")
	await _wait(0.9)
	_check("on the jetty (%.1f up)" % _deep(), absf(_deep() - 1.7) < 0.1)
	await _jump_to(CENOTE + _boat())
	_check("in the boat", cenote.boat.aboard)
	await _picture("21_the_boat")

	for index in 3:    # west, under the stalactites
		await _row_to(cenote.STALACTITES[index] + 1.2)
		await _stalactite_over(index)
		if index == 1:
			await _picture("21_the_stalactites")
	await _row_to(7.2)
	_check("past the stalactites", cenote.boat.aboard and _room.deaths == 0)
	await _jump_to(CENOTE + 4.6)
	await _stand_at(CENOTE + 5.6)
	await _jump_to(CENOTE + 7.6)
	await _stand_at(CENOTE + 6.6)
	await _jump_to(CENOTE + 4.0)
	await _stand_at(CENOTE + 4.8)
	await _jump_to(CENOTE + 7.0)
	await _stand_at(CENOTE + cenote.LEVER)
	_check("up by the lever (%.1f up)" % _deep(), absf(_deep() - 5.9) < 0.1)
	await _picture("22_the_lever")
	await _tap("use")
	await _wait(1.5)
	_check("the gate goes up", cenote.gate_open)

	await _down_to_the_boat()
	for index in [2, 1, 0]:    # back east, under them again
		await _row_to(cenote.STALACTITES[index] - 1.2)
		await _stalactite_over(index)
	await _row_to(43.0)
	await _picture("23_through_the_gate")
	await _row_to(cenote.EAST_END, true)
	_check("ducked under the bats", cenote.boat.aboard and _room.deaths == 0)
	await _jump_to(CENOTE + 71.0)
	await _stand_at(CENOTE + 70.4)
	await _jump_to(CENOTE + 68.6)
	await _stand_at(CENOTE + 69.0)
	await _jump_to(CENOTE + 72.0)
	await _stand_at(CENOTE + 71.4)
	await _jump_to(CENOTE + 68.6)
	await _picture("24_the_piece")
	await _stand_at(CENOTE + cenote.PIECE.x)
	_check("the piece of the cenote", cenote.found)

	await _down_to_the_boat()
	await _row_to(41.0, true)
	await _jump_to(CENOTE + 42.8)
	_check("on the jetty by the lift (%.1f up)" % _deep(), absf(_deep() - 1.7) < 0.1)
	await _picture("24_the_lift")
	await _ride_the_lift()
	await _picture("24_up_again")
	await _run_to(CENOTE + cenote.TAXI)
	for i in 180:
		if _room.taxi.within_reach(_room.cat):
			break
		await physics_frame
	_check("at the taxi", _room.taxi.within_reach(_room.cat))
	await _picture("25_the_taxi")


# Drops from ledge to ledge until the cat is back in the boat.
func _down_to_the_boat() -> void:
	var cenote: Node = _room.cenote
	for i in 5:
		if cenote.boat.aboard:
			break
		await _stand_at(CENOTE + _boat())
		await _tap("move_down")
		await _wait(0.9)
	_check("dropped back into the boat", cenote.boat.aboard)


# Onto the rope lift as it waits at the foot, and off at the rim.
func _ride_the_lift() -> void:
	var cenote: Node = _room.cenote
	var lift: Node2D = cenote.lift
	for i in 900:
		var t := fposmod(lift.time, cenote.LIFT_ROUND)
		if t > cenote.LIFT_ROUND - 0.3 or t < 0.1:
			break
		await physics_frame
	await _stand_at(CENOTE + cenote.LIFT + 1.0)
	for i in 900:
		if absf(lift.position.y - cenote.at(0.0, cenote.RIM).y) < 2:
			break
		await physics_frame
	await _stand_at(CENOTE + 48.0)
	_check("up on the east rim (%.1f)" % _height(), absf(_height()) < 0.1 and _column() > CENOTE + 46.0)


# Up and away, steering for each coin in turn.
func _fly_the_taxi() -> void:
	var coins: int = _main._coins
	await _tap("use")
	await _wait(0.1)
	_check("aboard the taxi", _room.taxi.state == _room.taxi.Run.FLYING)
	var taxi: Node = _room.taxi
	var pictured := false
	for i in 1200:
		if taxi.state != taxi.Run.FLYING:
			break
		var aim := 0.0
		for data: Vector2 in _room.TAXI_COINS:
			if taxi.flown < data.x + 0.015:
				aim = data.y
				break
		for key: Array in [["move_down", taxi.offset < aim - 0.08], ["use", taxi.offset > aim + 0.08]]:
			if key[1]:
				Input.action_press(key[0])
			else:
				Input.action_release(key[0])
		if taxi.flown > 0.4 and not pictured:
			pictured = true
			await _picture("23_in_the_taxi")
		await physics_frame
	_release()
	await _wait(1.0)
	var got: int = _main._coins - coins
	_check("set down on the professor's island", _room.here == _room.lab and _room.cat.is_on_floor())
	_check("%d coins on the way, of %d" % [got, _room.TAXI_COINS.size()], got >= _room.TAXI_COINS.size() - 1)


# The airship waits by where the taxi sets one down, and takes no one without
# the whole map.
func _without_the_whole_map() -> void:
	var airship: Node = _room.airship
	await _run_to(LAB + _room.lab.MOORING)
	await _wait(0.2)
	await _picture("29_the_airship_refuses")
	_check("at the airship, with two pieces", airship.within_reach(_room.cat) and not _room.map_whole())
	await _tap("use")
	await _wait(0.3)
	_check("it does not take them", airship.state == airship.Run.WAITING and not _room.flying())


# To the airship at `column`, aboard, and till it lands.
func _fly(what: String, flight: Node, column: float, picture: String) -> void:
	await _run_to(column)
	for i in 120:
		if flight.within_reach(_room.cat):
			break
		await physics_frame
	_check("at %s" % what, flight.within_reach(_room.cat))
	await _picture(picture)
	await _tap("use")
	await _wait(0.1)
	_check("aboard %s" % what, flight.state == flight.Run.FLYING)
	var seconds: float = flight.seconds
	await _wait(seconds / 2.0)
	await _picture(picture + "_in_the_air")
	await _wait(seconds / 2.0 + 1.0)


# Walks till the cat stands at `column`, no further.
func _stand_at(column: float) -> void:
	for i in 900:
		var off: float = column * T - _room.cat.position.x
		var glide: float = _room.cat.velocity.x * 0.06
		for key: Array in [["move_right", off - glide > 14], ["move_left", off - glide < -14]]:
			if key[1]:
				Input.action_press(key[0])
			else:
				Input.action_release(key[0])
		if absf(off) <= 20 and absf(_room.cat.velocity.x) < 40 and _room.cat.is_on_floor():
			break
		await physics_frame
	_release()
	await _wait(0.25)


# The bananas out in the jungle: the roof, the boughs, the swing, the spring, the vines.
func _round_the_village() -> void:
	await _picture("26_the_village")
	await _run_to(VILLAGE + 6.4)
	await _jump_to(VILLAGE + 9.3)
	_took(0)
	await _run_to(VILLAGE + 11.6)
	await _jump_to(VILLAGE + 14.0)
	await _jump_to(VILLAGE + 17.0)
	_took(1)
	await _run_to(VILLAGE + 17.5)    # the board comes by over the end of the bough
	await _board_at(true)
	await _jump_onto_board()
	await _board_at(false)
	await _jump_to(VILLAGE + 25.8)
	_took(4)
	await _picture("26_the_high_nest")
	await _tap("move_down")
	await _wait(0.75)    # no standing about: the crab is below
	await _run_to(VILLAGE + 30.2)
	Input.action_press("move_right")
	for i in 120:
		await physics_frame
		if _column() > VILLAGE + 33.6:
			break
	_release()
	await _wait(0.8)
	_check("thrown up by the spring (%.1f up)" % _height(), absf(_height() - 4.6) < 0.1)
	_took(2)
	await _run_to(VILLAGE + 37.4)
	await _past(0, VILLAGE + 42.0, 1.0)
	await _jump_to(VILLAGE + 43.4)
	await _jump_to(VILLAGE + 45.4)
	_check("on the yard of the vines", absf(_height() - 3.7) < 0.1)
	await _catch(0, 1.0, VILLAGE + 46.5)
	await _swing_on(1.0, 1)
	await _swing_on(1.0)
	await _run_to(VILLAGE + 55.0)
	_took(3)
	await _tap("move_down")
	await _wait(1.5)


# Waits till the trap of a room of a maze leaves `seconds` to cross it.
func _trap_over(maze: Node2D, room: int, seconds := 1.2) -> void:
	for i in 900:
		var clear := true
		for frame in int(seconds * 60):
			if maze.data.traps[room] == "bat":
				clear = clear and maze.bats[room].spot_at(frame / 60.0).y < maze.point(room, 3.0, 1.45).y
			else:
				clear = clear and maze.trap_state(room, frame / 60.0) != 2
		if clear:
			return
		await physics_frame
	_check("the trap of room %d lets one by" % room, false)


# Off the ledges of a room, down to its floor.
func _to_the_floor(maze: Node2D) -> void:
	for again in 4:
		var room: int = maze.room_of(_room.cat.position)
		if room >= 0 and _room.cat.is_on_floor() and _room.cat.position.y < maze.point(room, 0.0).y - 6:
			await _tap("move_down")
			await _wait(0.9)


# Walks a maze, room by room, from where the cat is to `target`.
func _walk(maze: Node2D, target: int) -> void:
	await _to_the_floor(maze)
	var from: int = maze.room_of(_room.cat.position)
	if from < 0:
		_check("in the %s maze" % maze.theme, false)
		return
	var way: Array = maze.path(from, target)
	var across: int = maze.data.columns
	for i in way.size() - 1:
		var here: int = way[i]
		var next: int = way[i + 1]
		var west: float = maze.point(here, 0.0).x / T
		if next == here + across:    # down, through the hatch
			await _stand_at(west + 2.0)
			for again in 4:
				if maze.room_of(_room.cat.position) == next and _room.cat.is_on_floor() \
						and absf(_room.cat.position.y - maze.point(next, 0.0).y) < 6:
					break
				await _tap("move_down")
				await _wait(0.9)
		elif next == here - across:    # up: two ledges and the hatch
			await _stand_at(west + 1.7)
			await _jump_up()
			await _stand_at(west + 2.0)
			await _jump_to(west + 3.2)
			await _jump_up()
		else:
			var side := 1.0 if next == here + 1 else -1.0
			var near: float = maze.point(next, 3.0 - side * 2.0).x / T
			var far: float = maze.point(next, 3.0 + side * 2.0).x / T
			var kind: String = maze.data.traps.get(next, "")
			if kind.is_empty():
				await _stand_at(maze.point(next, 3.0).x / T)
			elif kind == "saw":    # over it, as it sets off towards this side
				await _stand_at(near)
				var saw: Node2D = maze.saws[next]
				var end: float = saw.data.x1 if side > 0 else saw.data.x0
				for again in 600:
					if absf(saw.position.x / T - end) < 0.1:
						break
					await physics_frame
				await _jump_to(far)
			else:
				await _stand_at(near)
				await _trap_over(maze, next)
				await _run_to(far)
		if maze.room_of(_room.cat.position) != next or _room.deaths > 0:
			_check("from room %d to room %d of the %s" % [here, next, maze.theme], false)
			return


# Down into the maze, the three bananas, the mirrors set one after the other,
# up again east of the wall and to the chief.
func _through_the_temple() -> void:
	var village: Node = _room.village
	var maze: Node2D = village.maze
	var mirrors: Node2D = village.mirrors
	var puzzle: Dictionary = maze.data.puzzle
	await _stand_at(VILLAGE + 61.5)
	await _picture("27_the_temple")
	await _stand_at(VILLAGE + 67.5)
	await _wait(0.8)
	await _to_the_floor(maze)
	_check("fallen into the maze (%.1f)" % _height(), maze.room_of(_room.cat.position) == 0
		and absf(_height() + 4.0) < 0.1)
	_check("on easy, only the %d mirrors it needs" % puzzle.order.size(),
		mirrors.turned.size() == puzzle.order.size())
	_check("as they stand, the light does not get to the gate", not mirrors.done and not village.gate_open)
	await _picture("27_the_maze")
	for i in village.TEMPLE_BANANAS:
		var reward: int = maze.data.rewards[i]
		await _walk(maze, reward)
		await _stand_at(maze.point(reward, maze.far_side(reward)).x / T)
		_took(5 + i)
		await _picture("28_banana_%d" % (1 + i))
	for i in puzzle.order.size():
		var room: int = puzzle.order[i]
		if mirrors.done:    # the light found another way: the mirrors hold
			break
		await _walk(maze, room)
		await _stand_at(maze.point(room, mirrors.BEAM_X).x / T)
		await _picture("28_mirror_%d_before" % (1 + i))
		for again in 3:
			if mirrors.turned[room] == puzzle.solution[room]:
				break
			await _tap("use")
			await _wait(0.5)
		_check("mirror %d, in room %d, turned right" % [1 + i, room], mirrors.turned[room] == puzzle.solution[room])
		var through: bool = mirrors.arrives(puzzle, mirrors.turned, maze.data.columns, maze.data.rows)
		_check("the gate %s" % ("is open, the light on it" if through else "is still shut"),
			village.gate_open == through)
		await _picture("28_mirror_%d" % (1 + i))
	_check("the sunlight is on the crystal, and the gate open", mirrors.done and village.gate_open)
	var held: Dictionary = mirrors.turned.duplicate()
	await _tap("use")
	await _wait(0.2)
	_check("lit, the mirrors hold", mirrors.turned == held)
	_check("all eight", village.count() == 8)
	var last: int = maze.data.columns - 1
	await _walk(maze, last)
	var west: float = maze.point(last, 0.0).x / T
	await _stand_at(west + 1.7)
	await _jump_up()
	await _stand_at(west + 2.0)
	await _jump_to(west + 3.2)
	await _jump_up()
	_check("up past the wall (%.1f)" % _height(), absf(_height()) < 0.1 and _column() > VILLAGE + village.MIDDLE.y)
	await _picture("28_past_the_wall")
	await _run_to(VILLAGE + village.CHIEF)
	_check("the chief gives the chest", village.carrying)
	await _picture("39_the_chest")


# On every map the light can be brought to the gate, is not there to begin with,
# and no mirror is where a trap is.
func _the_mirrors_of_many_maps() -> void:
	var village: GDScript = load("res://scripts/quest_village.gd")
	var mirrors: GDScript = load("res://scripts/quest_mirrors.gd")
	var random := RandomNumberGenerator.new()
	random.seed = 12
	var across: int = village.MAZE.x
	var down: int = village.MAZE.y
	var wrong: Array[int] = []
	var lengths := {}
	var traps := {}
	var more := {}
	for i in 3000:
		var map_seed := i if i < 1500 else int(random.randi())
		var plan: Dictionary = village.maze_plan(map_seed)
		var puzzle: Dictionary = plan.puzzle
		var solved: Dictionary = puzzle.start.duplicate()
		solved.merge(puzzle.solution, true)
		var easy := {}
		for room: int in puzzle.order:
			easy[room] = puzzle.start[room]
		var rooms: Array = puzzle.solution.keys() + puzzle.decoys.keys()
		var askew: int = puzzle.order.filter(func(room: int) -> bool:
			return puzzle.start[room] != puzzle.solution[room]).size()
		if not (puzzle.order.size() >= mirrors.FEWEST and puzzle.order.size() <= mirrors.MOST
				and askew >= mirrors.ASKEW and puzzle.decoys.size() > 0
				and mirrors.arrives(puzzle, puzzle.solution, across, down)
				and mirrors.arrives(puzzle, solved, across, down)
				and not mirrors.arrives(puzzle, easy, across, down)
				and not mirrors.arrives(puzzle, puzzle.start, across, down)
				and not rooms.any(func(room: int) -> bool: return plan.traps.has(room))):
			wrong.append(map_seed)
		lengths[puzzle.order.size()] = lengths.get(puzzle.order.size(), 0) + 1
		traps[plan.traps.size()] = traps.get(plan.traps.size(), 0) + 1
		more[puzzle.decoys.size()] = more.get(puzzle.decoys.size(), 0) + 1
	print("       3000 maps: mirrors needed %s, more on medium %s, traps in the maze %s" % [lengths, more, traps])
	_check("on every map the light can be brought to the gate (%d wrong: %s)" % [wrong.size(), wrong.slice(0, 5)],
		wrong.is_empty())


# Medium has mirrors more, and a mirror stays as it was turned.
func _the_mirrors() -> void:
	await _start(1)
	var village: Node = _room.village
	var puzzle: Dictionary = village.maze.data.puzzle
	_check("on medium, %d mirrors more than the %d it needs" % [puzzle.decoys.size(), puzzle.order.size()],
		puzzle.decoys.size() > 0
		and village.mirrors.turned.size() == puzzle.order.size() + puzzle.decoys.size())
	var room: int = puzzle.order[0]
	var before: int = village.mirrors.turned[room]
	village.mirrors.turn(room)
	_set_down(village, 21.0, -1.5)    # into the water
	await _wait(2.5)
	_check("drowned, the mirror is as it was turned",
		_room.deaths == 1 and village.mirrors.turned[room] == (before + 1) % 4)


# Waits till a leak blows no steam for `seconds`.
func _jet_over(index: int, seconds := 1.0) -> void:
	for i in 600:
		var clear := true
		for frame in int(seconds * 60):
			clear = clear and _room.lab.jet_at(index, frame / 60.0) != 2
		if clear:
			return
		await physics_frame


# Waits till saw `index` is at `column` or past it, going `way`.
func _saw_at(index: int, column: float, way: float) -> void:
	var saw: Node2D = _room.lab.saws[index]
	var last := saw.position.x
	for i in 600:
		await physics_frame
		var going := signf(saw.position.x - last)
		last = saw.position.x
		if going == way and (saw.position.x / T - LAB - column) * way >= 0:
			return


# Onto a lift as it waits at one end, and off when it gets to the other.
func _take_lift(index: int, from: float, to: float) -> void:
	var lab: Node = _room.lab
	var lift: Node2D = lab.lifts[index]
	var data: Array = lab.LIFTS[index]
	await _stand_at(LAB + from)
	for i in 600:
		var t := fposmod(lift.time, lab.LIFT_ROUND)
		if t > 5.65 or t < 0.05:
			break
		await physics_frame
	await _stand_at(LAB + data[0] + 1.0)
	for i in 600:
		if absf(lift.position.y - lab.at(0.0, data[2]).y) < 2:
			break
		await physics_frame
	await _stand_at(LAB + to)


# His three notes: in the cave, in the hut up the tree, on the tower.
func _the_professors_island() -> void:
	var lab: Node = _room.lab
	await _picture("30_the_island")
	await _run_to(LAB + 10.7)
	await _jet_over(0)
	await _run_to(LAB + 13.0)
	await _run_to(LAB + 14.8)
	await _jet_over(1)
	await _run_to(LAB + 17.4)
	_check("up past the leaks", _room.deaths == 0 and absf(_height() - 2.5) < 0.1)
	await _run_to(LAB + 27.0)
	Input.action_press("move_right")
	for i in 120:
		await physics_frame
		if _column() > LAB + 28.3:
			break
	_release()
	await _wait(1.2)
	_check("down the hole into the cave", absf(_height()) < 0.1)
	await _stand_at(LAB + 25.4)
	_check("the first note", lab.known[0])
	await _picture("31_the_cave")
	await _stand_at(LAB + 30.2)
	await _saw_at(0, 32.4, 1.0)
	Input.action_press("move_right")
	for i in 120:
		await physics_frame
		if _column() >= LAB + 30.9:
			break
	await _jump_to(LAB + 34.0)
	_check("over the saw", _room.deaths == 0)
	await _stand_at(LAB + 33.7)
	await _jump_to(LAB + 35.2)
	_check("on the first ledge", absf(_height() - 1.35) < 0.1)
	await _stand_at(LAB + 35.8)
	await _jump_to(LAB + 37.6)
	_check("on the second", absf(_height() - 2.65) < 0.1)
	await _jump_to(LAB + 39.8)
	_check("out of the cave", absf(_height() - 4.0) < 0.1)
	await _catch(0, 1.0, LAB + 43.4)
	await _swing_on(1.0, 1)
	await _picture("32_over_the_ravine")
	await _swing_on(1.0)
	_check("over the ravine (%.1f up)" % _height(), absf(_height() - 5.5) < 0.1)
	await _run_to(LAB + 53.5)
	Input.action_press("move_right")
	for i in 120:
		await physics_frame
		if _column() > LAB + 57.6:
			break
	_release()
	await _wait(1.0)
	_check("thrown up to the hut (%.1f up)" % _height(), absf(_height() - 10.0) < 0.1)
	await _stand_at(LAB + 60.0)
	_check("the second note", lab.known[1])
	await _picture("33_the_hut")
	await _tap("move_down")
	await _wait(1.2)
	await _run_to(LAB + 72.0)
	await _take_lift(0, 73.4, 79.4)
	_check("the third note, up the tower", lab.known[2] and absf(_height() - 6.0) < 0.1)
	await _picture("34_the_tower")
	await _tap("move_down")
	await _wait(1.0)


func _push(button: int) -> void:
	await _stand_at(LAB + _room.lab.BUTTONS[button])
	await _tap("use")
	await _wait(0.7)


# Jumps onto a mouth from beside it, and waits to be let out of the pipe.
func _take_pipe(id: String, picture: String) -> void:
	var pipes: Node2D = _room.lab.pipes
	var mouth: Vector2 = pipes.mouth_of(id)
	var side := 1.0 if _column() > mouth.x / T else -1.0
	await _stand_at(mouth.x / T + side * 1.6)
	await _jump_to(mouth.x / T)
	_check("into the pipe \"%s\"" % id, pipes.riding() or pipes.reached == id)
	await _wait(0.6)
	await _picture(picture)
	for i in 900:
		if not pipes.riding() and _room.cat.is_on_floor():
			break
		await physics_frame
	await _wait(0.5)
	_check("out of it", pipes.reached == id and not pipes.riding() and _room.cat.is_on_floor())


# The buttons in the order of the notes, the first wing, the pipes through the
# lookouts, the second wing and its chest.
func _into_the_bunker() -> void:
	var lab: Node = _room.lab
	await _push(lab.code[0])
	await _push(lab.code[1])
	await _picture("35_the_buttons")
	await _push(lab.code[2])
	_check("the buttons open the bunker (%s)" % str(lab.code), lab.open)
	await _picture("35_the_door")
	await _wait(1.0)
	await _stand_at(LAB + 91.0)
	await _picture("36_the_hall")
	await _stand_at(LAB + 93.5)
	await _wait(0.8)
	var first: Node2D = lab.wings[0]
	await _to_the_floor(first)
	_check("down in the first wing (%.1f)" % _height(), first.room_of(_room.cat.position) == 0
		and absf(_height() + 4.0) < 0.1)
	await _picture("36_the_first_wing")
	await _walk(first, first.data.rewards[0])
	await _picture("36_the_pipe")
	await _take_pipe("out", "37_in_the_pipe")
	_check("in the western lookout", absf(_height() - lab.LOOKOUTS[0].z) < 0.1)
	await _picture("37_the_west_lookout")
	await _take_pipe("across", "37_across")
	_check("in the eastern lookout", absf(_height() - lab.LOOKOUTS[1].z) < 0.1)
	await _picture("37_the_east_lookout")
	await _take_pipe("vault", "38_down_again")
	var second: Node2D = lab.wings[1]
	_check("down in the second wing", second.room_of(_room.cat.position) >= 0)
	await _picture("38_the_second_wing")
	var room: int = second.data.rewards[0]
	await _walk(second, room)
	await _stand_at(second.point(room, 3.0).x / T)
	_check("the last piece of the map", lab.found and _room.deaths == 0)
	await _picture("38_the_piece")
	await _take_pipe("home", "38_the_way_back")
	_check("back by the airship (at %.1f, %.1f up)" % [_column() - LAB, _height()], absf(_height()) < 0.1
		and _column() > LAB + 1.0 and _column() < LAB + lab.MOORING)


# The cat set down on an island, all there as at rest.
func _set_down(place: Node2D, column: float, height: float) -> void:
	_release()
	_main._menu.set("_freeze_left", 0.0)
	paused = false
	_room.here = place
	place.arrive()
	_room.cat.respawn(place.at(column, height), false)


# The cat in the boat, put there.
func _in_boat(column: float) -> void:
	var cenote: Node = _room.cenote
	cenote.boat.leave(_room.cat)
	cenote.boat.moor(cenote.at(column, 0.0).x)
	_set_down(cenote, column, 1.6)
	await _wait(0.4)
	_check("sat in the boat at %.1f" % column, cenote.boat.aboard)


# The water, the stalactites, the gate, the bats, the well.
func _the_dangers_of_the_cenote() -> void:
	await _start()
	_set_down(_room.cenote, 11.0, 9.7)
	await _wait(0.3)
	Input.action_press("move_right")
	for i in 420:
		await physics_frame
		if _room.deaths > 0:
			break
	_release()
	_check("on the way to the well, walking into the crab, one is pinched", _room.deaths == 1)
	await _start()
	_set_down(_room.cenote, 38.0, 1.6)    # no boat under
	await _wait(1.5)
	_check("out of the boat, the water takes one", _room.deaths == 1)
	await _start()
	_set_down(_room.cenote, 24.0, 9.7)
	await _wait(0.3)
	Input.action_press("move_right")
	await _wait(3.0)
	_release()
	_check("walking off the rim ends on a ledge or in the water (%.1f up)" % _deep(), _deep() < 8.5)
	await _start()
	await _in_boat(22.0)
	await _wait(5.0)
	_check("a stalactite, waited under, falls on one", _room.deaths == 1)
	await _start()
	await _in_boat(40.0)
	Input.action_press("move_right")
	await _wait(3.0)
	_release()
	_check("the gate stops the boat (at %.1f)" % _boat(), _boat() < 45.6 and _room.deaths == 0)
	for duck: bool in [false, true]:
		await _start()
		_set_down(_room.cenote, 2.0, 1.7)
		_room.cenote._open_gate()
		await _wait(1.5)
		await _in_boat(47.6)
		await _row_to(58.0, duck)
		if duck:
			_check("ducked, one passes under them", _room.deaths == 0 and _boat() > 57.0)
		else:
			_check("sat up, the bats get one", _room.deaths == 1)


# Seven bananas buy nothing, and what is picked up is kept.
func _the_bananas() -> void:
	await _start()
	var village: Node = _room.village
	for i in 7:
		village.taken[i] = true
	_set_down(village, 93.8, 0.0)
	await _wait(0.3)
	await _run_to(VILLAGE + village.CHIEF)
	await _wait(0.5)
	await _picture("14_seven_bananas")
	_check("seven bananas buy nothing", not village.carrying)
	_set_down(village, 21.0, -1.5)    # into the water
	await _wait(2.5)
	_check("drowned, the bananas are kept", _room.deaths == 1 and village.count() == 7)


# Each kind of trap of a maze, stood in.
func _traps_of(maze: Node2D) -> void:
	var theme: String = maze.theme
	var traps: Dictionary = maze.data.traps.duplicate()    # the maze goes with each new game
	var done := {}
	for room: int in traps:
		var kind: String = traps[room]
		if done.has(kind):
			continue
		done[kind] = true
		await _start()
		var here: Node2D = _room.village if theme == "temple" else _room.lab
		var fresh: Node2D = here.maze if theme == "temple" else here.wings[0]
		var column: float = fresh.point(room, 3.0).x / T - here.origin
		_set_down(here, column, fresh.floor_of(fresh.cell(room).y))
		await _wait(5.0)
		_check("%s of the %s get one" % [kind, theme], _room.deaths >= 1)


# The traps of the maze, the wall, the gate that only the sunlight lifts.
func _the_dangers_of_the_temple() -> void:
	await _start()
	await _traps_of(_room.village.maze)
	await _start()
	_set_down(_room.village, 71.0, 0.0)
	Input.action_press("move_right")
	await _wait(1.5)
	Input.action_press("jump")
	await _wait(1.0)
	_release()
	_check("the wall cuts the hall in two (at %.1f)" % (_column() - VILLAGE),
		_column() < VILLAGE + _room.village.MIDDLE.x)
	await _start()
	_set_down(_room.village, 90.0, 0.0)
	Input.action_press("move_right")
	await _wait(1.5)
	Input.action_press("jump")
	await _wait(1.0)
	_release()
	await _picture("13_gate_shut")
	_check("the stone gate is shut without the sunlight (at %.1f)" % (_column() - VILLAGE),
		_column() < VILLAGE + _room.village.TEMPLE.y)


# Steam, saw, ravine; the traps of the bunker; the lock.
func _the_dangers_of_the_professor() -> void:
	await _start()
	_set_down(_room.lab, 12.0, 1.0)
	await _wait(3.5)
	_check("steam scalds", _room.deaths == 1)
	await _start()
	_set_down(_room.lab, 32.5, 0.0)
	await _wait(2.5)
	_check("the saw cuts", _room.deaths == 1)
	await _start()
	_set_down(_room.lab, 47.0, 4.0)
	await _wait(2.0)
	_check("the ravine kills", _room.deaths == 1)
	await _start()
	await _traps_of(_room.lab.wings[0])

	await _start()
	var lab: Node = _room.lab
	_set_down(lab, 80.0, 0.0)
	await _wait(0.3)
	await _push(lab.code[0])
	_check("without the notes the buttons do nothing", lab.pushed == 0 and not lab.open)
	Input.action_press("move_right")
	await _wait(1.5)
	Input.action_press("jump")
	await _wait(1.0)
	_release()
	_check("the door holds (at %.1f)" % (_column() - LAB), _column() < LAB + 90.0)
	for i in 3:
		lab.known[i] = true
	await _push(lab.code[0])
	await _push(lab.code[2])
	_check("a wrong button, and it all comes up again", lab.pushed == 0 and not lab.open)

	# The pipe back takes no one without the piece.
	await _start()
	lab = _room.lab
	var home: Vector2 = lab.pipes.mouth_of("home")
	_release()
	_room.here = lab
	_room.cat.respawn(home, false)
	await _wait(0.5)
	_check("without the piece, the pipe back takes no one", not lab.found and not lab.pipes.riding())

	# The lookouts are walled in.
	for deck: Vector3 in lab.LOOKOUTS:
		for side: int in [-1, 1]:
			await _start()
			_set_down(_room.lab, (deck.x + deck.y) / 2.0, deck.z)
			await _wait(0.3)
			await _jump_and_see(side, func() -> bool: return false)
			Input.action_press("move_right" if side > 0 else "move_left")
			await _wait(1.5)
			await _jump_and_see(side, func() -> bool: return false)
			_check("no way out of the lookout but its pipe (at %.1f, %.1f up)" % [_column() - LAB, _height()],
				_room.lab.pipes.riding() or (_column() - LAB > deck.x - 0.2 and _column() - LAB < deck.y + 0.2
				and _height() > deck.z - 0.1))


# Without the key the cabin stays shut; what was picked up is kept after a death.
func _the_lock() -> void:
	await _start()
	_put_on(45.0, 2.0)
	await _wait(0.3)
	await _run_to(WRECK + 54.6)
	_check("no key: the cabin stays shut (at %.1f)" % _local(), not _room.wreck.open
		and _local() < 51.0 and not _room.wreck.found)
	await _picture("13_locked")
	_put_on(46.1, 9.6)
	await _wait(0.5)
	_check("the key", _room.wreck.has_key)
	_put_on(29.0, 2.0)
	await _wait(0.3)
	_put_on(38.0, 2.0)
	await _wait(2.5)
	_check("drowned, the key is kept", _room.deaths == 1 and _room.wreck.has_key)


# One hangs on a rope as long as one likes; letting go over the deck is no harm,
# over the break the sea.
func _the_ropes() -> void:
	await _start()
	_put_on(31.0, 3.7)
	await _wait(0.5)
	await _run_to(WRECK + 32.3)
	await _catch(0, 1.0, _column())
	await _wait(1.0)
	_check("one hangs on as long as one likes", _rig().hanging == _rig().lianas[0])
	for i in 300:    # out over the fore deck
		if _local() < 35.0:
			break
		await physics_frame
	await _tap("move_down")
	await _wait(2.0)
	_check("letting go over the deck: no harm", _room.deaths == 0 and _room.cat.is_on_floor())


# Weak, middle and strong: the ship's cannon always gets back over the break.
func _the_ship_cannon() -> void:
	await _start()
	var landings: PackedStringArray = []
	var reached := 0
	var aims := [35.5, 40.0, 45.0, 50.0, 54.5]
	for aim: float in aims:
		_put_on(45.0, 2.0)
		await _wait(0.3)
		await _run_to(WRECK + 43.9)
		await _fire(0, aim, "")
		landings.append("%d deg: %.1f, %.1f up" % [aim, _local(), _height()])
		reached += int(_local() < 36.5 and _local() > 24.0 and _height() > 0.9)
	print("       cannon: %s" % "; ".join(landings))
	_check("the cannon gets back with every aim (%d of %d)" % [reached, aims.size()], reached == aims.size())
	_check("no shot drowns", _room.deaths == 0)


# Weak, middle and strong: your own cannon always lands on the wreck's island.
func _your_cannon() -> void:
	var landings: PackedStringArray = []
	var reached := 0
	var aims := [35.5, 40.0, 45.0, 50.0, 54.5]
	for aim: float in aims:
		await _start()
		await _run_to(14.0)
		await _fire(1, aim, "")
		landings.append("%d deg: %.1f" % [aim, _local()])
		reached += int(_room.deaths == 0 and _room.here == _room.wreck and _room.cat.is_on_floor())
	print("       your cannon: %s" % "; ".join(landings))
	_check("your cannon reaches the wreck with every aim (%d of %d)" % [reached, aims.size()],
		reached == aims.size())


# Running into a crab loses; a careful cat jumps over it, both ways.
func _the_crabs_there() -> void:
	# Either side of each, and the height of the floor.
	var sides := [[15.5, 23.0, 0.0], [44.8, 50.6, 2.0]]
	for index in 2:
		var west: float = sides[index][0]
		var east: float = sides[index][1]
		await _start()
		_put_on(west, sides[index][2])
		await _wait(0.3)
		Input.action_press("move_right")
		for i in 420:
			await physics_frame
			if _room.deaths > 0:
				break
		_release()
		_check("crab %d: walking into it, one is pinched" % index, _room.deaths == 1)
		for side: float in [1.0, -1.0]:
			await _start()
			var to := east if side > 0 else west
			_put_on(west if side > 0 else east, sides[index][2])
			await _wait(0.3)
			await _run_to(WRECK + to)
			_check("crab %d: a careful cat jumps over it going %s (at %.1f)"
				% [index, "east" if side > 0 else "west", _local()],
				_room.deaths == 0 and absf(to - _local()) < 0.8)


# Every way round that could be thought of: none may get there.
func _no_way_round() -> void:
	await _start()
	var wreck: Node = _room.wreck
	wreck.crabs.clear()
	var ropes: Array = wreck.rigging.lianas.duplicate()
	wreck.rigging.lianas.clear()    # without the ropes
	var astern := func() -> bool: return _room.cat.is_on_floor() and _local() >= 42.9
	var hits := 0
	for spot: Array in [[35.0, 2.0], [35.9, 2.0], [32.5, 3.7], [33.0, 3.7]]:
		for side: int in [-1, 1]:
			hits += await _try(spot[0], spot[1], side, astern)
	_check("without the ropes the break is not crossed (%d ways over)" % hits, hits == 0)
	wreck.rigging.lianas.append_array(ropes)

	var inside := func() -> bool: return _local() > 51.5 and _height() < 4.5 and _height() > 1.0
	hits = 0
	for spot: Array in [[50.0, 2.0], [50.6, 2.0], [46.0, 9.6], [46.8, 9.6], [43.9, 8.1], [57.0, 5.0]]:
		for side: int in [-1, 1]:
			hits += await _try(spot[0], spot[1], side, inside)
	_check("the cabin has no way in but its door (%d ways in)" % hits, hits == 0 and not wreck.open)
	var stuck := 0
	for side: int in [-1, 1]:    # off the roof, one can get down again
		_put_on(54.0, 5.0)
		await _wait(0.2)
		Input.action_press("move_right" if side > 0 else "move_left")
		await _wait(2.0)
		_release()
		stuck += int(side < 0 and _height() > 2.1)
	_check("off the roof to the west and down", stuck == 0)

	var past := func() -> bool: return _local() > 57.6
	hits = 0
	for spot: Array in [[54.0, 5.0], [56.8, 5.0], [46.0, 9.6], [43.9, 8.1]]:
		hits += await _try(spot[0], spot[1], 1, past)
	_check("no way east but through the cabin (%d ways round)" % hits, hits == 0)

	var nest := func() -> bool: return _room.cat.is_on_floor() and _height() > 8.0
	hits = 0
	for spot: Array in [[31.0, 3.7], [32.8, 3.7], [30.0, 2.0], [44.0, 2.0], [46.0, 2.0]]:
		for side: int in [-1, 1]:
			hits += await _try(spot[0], spot[1], side, nest)
	_check("the far yard and the nest are not jumped to (%d ways up)" % hits, hits == 0)


# Puts the cat there, runs `side`ways and jumps. 1 if `there` ever holds.
func _try(column: float, height: float, side: float, there: Callable) -> int:
	_put_on(column, height, true)
	await _wait(0.1)
	Input.action_press("move_right" if side > 0 else "move_left")
	Input.action_press("jump")
	var hit := 0
	for i in 150:
		await physics_frame
		_room.wreck.has_key = false    # or a try from the nest would open the door
		if there.call():
			hit = 1
			break
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	return hit


# The cat set down there on the wreck, everything else as at rest.
func _put_on(column: float, height: float, shut := false) -> void:
	_release()
	_room.wreck.cannon.reset()
	if shut:
		_room.wreck.cannon.set("_rest", 1000000.0)
	# A death under way is called off.
	_main._menu.set("_freeze_left", 0.0)
	paused = false
	_room.here = _room.wreck
	_room.wreck.rigging.reset()
	_room.cat.respawn(_room.wreck.at(column, height), false)


# The column of the cat on the wreck.
func _local() -> float:
	return _column() - WRECK


# Runs up to `takeoff` and jumps the water to `land`, going east.
func _leap(takeoff: float, land: float) -> void:
	await _run_to(WRECK + takeoff - 0.3)
	await _jump_to(WRECK + land)


func _took(index: int) -> void:
	_check("banana %d (%d in the bag)" % [index + 1, _room.village.count()], _room.village.taken[index])


# Waits till the swinging board is at that end of its way.
func _board_at(west: bool) -> void:
	var board: Node2D = _room.village.board
	var last: float = board.position.x
	var going := 0.0
	for i in 600:
		await physics_frame
		var now := signf(board.position.x - last)
		last = board.position.x
		if (west and going < 0 and now > 0) or (not west and going > 0 and now < 0):
			return
		if now != 0:
			going = now


# A jump steered onto the swinging board, wherever it has got to.
func _jump_onto_board() -> void:
	var board: Node2D = _room.village.board
	Input.action_press("jump")
	for i in 90:
		var off: float = board.position.x + 0.9 * T - _room.cat.position.x
		for key: Array in [["move_right", off > 12], ["move_left", off < -12]]:
			if key[1]:
				Input.action_press(key[0])
			else:
				Input.action_release(key[0])
		await physics_frame
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	await _wait(0.2)
	_check("on the swinging board (%.1f up)" % _height(), _height() > 3.9)


func _jump_and_see(side: float, there: Callable) -> int:
	Input.action_press("move_right" if side > 0 else "move_left")
	Input.action_press("jump")
	var hit := 0
	for i in 100:
		await physics_frame
		if there.call():
			hit = 1
			break
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	return hit


func _trace() -> void:
	var room := _room
	var seen := 0
	while is_instance_valid(room) and room == _room and not room.done:
		if room.deaths > seen:
			seen = room.deaths
			var spot: Vector2 = room.cat.position
			print("       DEATH %d on %s at %.2f, %.2f v %s" % [seen, room.here.get_script().get_global_name(),
				spot.x / T - room.here.origin, (624 - spot.y) / T, room.cat.velocity])
		await physics_frame


# A key pressed between two physics frames is lost: one is waited for.
func _picture(name: String) -> void:
	if _shots.is_empty():
		return
	await super(name)
	await physics_frame
