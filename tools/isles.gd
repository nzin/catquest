extends SceneTree
## Plays level 11, the Pirate Isles, in the game, by its keys: the one way to each
## thing and on to the ship, the cannon at weak and strong aims, the monkeys, the
## crabs, the log on the open sea, the treetops; that no spot leaves the cat stuck, and that
## there is no other way round.
##
##   godot --headless --fixed-fps 60 --path . -s tools/isles.gd
##   godot --fixed-fps 60 --path . -s tools/isles.gd -- shots FOLDER
##
## With pictures, the search for other ways and the treetops are left out.

const T := 96.0

var _failures := 0
var _shots := ""
var _main: Node
var _room: Node      # the level
var _thrown := {}    # what the careful cat saw coming
var _level_played := 11
var _map_seed := 1


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() > 1 and arguments[0] == "shots":
		_shots = arguments[1]

	await _the_game()
	await _the_way()
	await _the_lianas()
	await _the_monkeys()
	await _the_crabs()
	await _the_cannon()
	await _the_cart()
	await _the_log()
	await _with_nothing()
	if _shots.is_empty():    # thousands of jumps: too slow with a window to draw
		await _no_other_way()
		await _the_treetops()
	print("ISLES: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)


# It follows level 10, it has all its coins, and a death costs a life and gives
# the cat back where it stood, whatever killed it.
func _the_game() -> void:
	await _start(1)    # medium
	_check("level 11 of the twelve", load("res://scripts/level_generator.gd").LEVEL_COUNT == 12 and _main._plan.level == 11)
	var there := _room.get_children().filter(func(node: Node) -> bool:
		return node.get_script() != null and node.get_script().resource_path.ends_with("coin.gd")).size()
	var spots := {}
	for way: float in [1.0, -1.0]:
		_room.call("_park", way)
		for i in _room.ride.track.coins().size():
			if not _room.ride.counted.has(i):
				spots[Vector2i(_room.ride.coin_at(i))] = true
	_room.call("_park", 1.0)
	_check("%d coins to take, %d counted" % [there + spots.size(), _main._plan.coins.size()],
		there + spots.size() == _main._plan.coins.size())
	var time: float = _main._time_left
	_put(59.0, 0.0)
	await _wait(0.5)
	_check("the clock runs", _main._time_left < time)
	var lives: int = _main._lives
	await _into_the_sea()
	_check("drowning costs a life", _main._lives == lives - 1 and _column() > 56.0)
	_room.sailing = 0.001
	_room.cat.ride()
	time = _main._time_left
	await _wait(0.5)
	_check("the clock stops once the ship casts off", _main._time_left == time)

	# The clock runs out in the tunnel: the coins carried are kept.
	await _start(1)
	await _run_to(_room.MOUTH)
	await _tap("use")
	await _tap("jump")
	for i in 600:
		await physics_frame
		if _room.riding_coins() > 0:
			break
	var carried: int = _main._coins + _room.riding_coins()
	_main._time_left = 0.0
	await _wait(2.0)
	_check("time up in the tunnel: back up, the coins kept (%d)" % carried,
		not _room.riding and not _room.cat.riding and _main._coins >= carried and carried > 0
		and _room.cat.is_on_floor() and _height() > -0.1)


# The cutlass in the crow's nest (the way up there is tried leg by leg in
# _the_treetops: here only its end); the jetty, the lianas, the hut's cannon and the
# wheel; back down the cliff, the cart and the hook; the spyglass up in the trees;
# the log, the anchor, the ship.
func _the_way() -> void:
	await _start()
	await _picture("01_start")
	_put(13.0, 4.0)
	await _wait(0.5)
	await _jump_to(9.6)
	_check("on the board west of the treetops", _floor_name() == "board 8")
	await _picture("02_towards_the_nest")
	await _run_to(9.2)
	await _jump_to(5.6)
	await _run_to(5.1)
	_check("the cutlass, in the crow's nest", "cutlass" in _room.found and _floor_name() == "board 4")
	await _picture("02_the_cutlass")
	await _tap("move_down")
	await _wait(1.0)

	await _run_to(39.9)
	Input.action_press("move_right")    # just walking: no hop to catch a liana
	await _wait(2.0)
	_release()
	_check("the second island is a cliff from the jetty (at %.1f, %.1f up)" % [_column(), _height()],
		_column() < 45.0 and absf(_height()) < 0.1)
	await _picture("03_the_cliff")
	await _run_to(39.5)    # to take off from the west: from the cliff it overshoots
	await _to_the_hut()
	await _picture("04_the_hut")
	await _run_to(_room.cannons[0].position.x / T)
	_check("in the hut's cannon", _room.cannons[0].loaded != null)
	await _picture("04_in_the_cannon")
	await _fire(0, 47.0, "05_flying")
	_check("up on the second island (at %.1f, %.1f up)" % [_column(), _height()],
		_column() > 45.0 and _column() < 52.0 and _height() > 3.9)
	await _get_past(0, 60.0)
	_check("the wheel, past the monkey", "wheel" in _room.found)
	await _picture("06_past_the_monkey")

	# Home: down the cliff onto the jetty, and to the cart.
	await _get_past_west(0, 46.0)
	await _down_the_cliff()
	_check("down the cliff, onto the jetty", absf(_height()) < 0.1)
	await _run_to(_room.MOUTH)
	await _picture("07_the_station")
	await _tap("use")
	_check("in the cart", _room.riding)
	await _ride("08")
	await _wait(1.2)
	_check("out on the third island", not _room.riding
		and absf(_room.cat.position.x - _room.EXIT * T) < 10)

	await _get_past_west(1, 70.2)
	_check("the hook, past the monkey", "hook" in _room.found)
	await _get_past(1, 85.6)
	await _jump_up()
	_check("up on the east ledge", absf(_height() - 3.5) < 0.1)
	await _catch(2, -1.0, 84.8)
	await _swing_on(-1.0, 3)
	await _picture("09_up_to_the_second_hut")
	await _swing_on(-1.0)
	_check("in the second hut (at %.1f, %.1f up)" % [_column(), _height()], absf(_height() - 6.0) < 0.1)
	await _run_to(_room.TREASURES[2][1].x)
	_check("the spyglass, in that hut", "spyglass" in _room.found)
	await _picture("09_the_second_hut")
	await _run_to(79.0)    # off the deck
	await _wait(0.8)
	if _room.hanging != null:    # caught on the way down
		await _tap("move_down")
		await _wait(1.0)

	await _cross_the_sea()
	await _run_to(108.0)
	await _jump_up()
	_check("the anchor, by the port", "anchor" in _room.found)
	_check("all five", _room.found.size() == _room.TREASURES.size())
	await _picture("10_all_five")
	await _get_past(2, _room.PORT.y - 0.3)
	await _wait(1.0)
	_check("aboard", _room.sailing > 0.0)
	await _picture("11_aboard")
	await _wait(3.0)
	_check("the ship sails: done", _room.done and _main._finished)
	_check("nothing drowned, nothing caught", _room.deaths == 0)
	await _picture("11_sailing")


# From the jetty up the two lianas into the first hut.
func _to_the_hut() -> void:
	await _catch(0, 1.0, 40.4)
	await _picture("03_on_a_liana")
	await _swing_on(-1.0, 1)
	await _picture("03_the_next_liana")
	await _swing_on(-1.0)
	_check("in the first hut (at %.1f, %.1f up)" % [_column(), _height()], absf(_height() - 4.4) < 0.1)


# Hanging as long as one likes, letting go, and coming back after a fall.
func _the_lianas() -> void:
	await _start()
	_put(39.0, 0.0)
	await _wait(0.5)
	await _catch(0, 1.0, 40.4)
	await _wait(1.0)
	_check("one hangs on as long as one likes", _room.hanging == _room.lianas[0])
	await _tap("move_down")
	await _wait(2.0)
	_check("letting go over the jetty: no harm", _room.deaths == 0 and _height() < 0.1
		and _room.cat.is_on_floor())

	await _start()
	_put(85.0, 3.5)
	await _wait(0.5)
	await _catch(2, -1.0, 84.8)
	await _tap("move_down")
	await _wait(2.0)
	_check("letting go by the ledge: down on the island", _room.deaths == 0 and _height() < 3.6
		and _room.cat.is_on_floor())

	# Drowned off the second island: back on it, and the way home still there.
	await _start()
	_put(59.0, 0.0)
	await _wait(0.5)
	await _into_the_sea()
	_check("drowned beyond the second island: back there",
		_room.deaths == 1 and _column() > 56.0 and _column() < 61.0)
	await _get_past_west(0, 46.0)
	await _down_the_cliff()
	_check("and the way home is still there", _room.deaths == 1 and _height() < 0.1
		and _column() < 45.0)


# Up in its tree each throws: standing about gets one hit, and so does running on
# blindly; a careful cat gets past, both ways. From either side of each, where to
# set out from: column, and height of the floor.
func _the_monkeys() -> void:
	var sides := [[Vector2(49.5, 5), Vector2(60.2, 0)], [Vector2(69.0, 0), Vector2(79.8, 0)],
		[Vector2(108.5, 2), Vector2(119.5, 0)]]
	for index in 3:
		var west: Vector2 = sides[index][0]
		var east: Vector2 = sides[index][1]
		await _start()
		var monkey: Node2D = _room.monkeys[index]
		var data: Array = _room.MONKEYS[index]

		# On easy what it throws comes down under it, not on the cat.
		_put(west.x, west.y)
		await _wait(0.5)
		await _run_to(data[2] - 0.3 if index != 0 else 52.6)
		var aims := {}
		for i in 360:
			await physics_frame
			monkey = _room.monkeys[index]
			if is_instance_valid(monkey.ammo):
				aims[monkey.ammo.target.x] = true
		_check("monkey %d: on easy, thrown under it and not at the cat" % index,
			aims.keys() == [monkey.position.x] and _room.deaths == 0)

		# From medium on, it is aimed at the cat.
		await _start(1)
		monkey = _room.monkeys[index]
		_put(west.x, west.y)
		await _wait(0.5)
		await _run_to(data[2] - 0.3 if index != 0 else 52.6)
		var stages := {}
		for i in 600:
			await physics_frame
			if _room.deaths > 0:
				break
			if is_instance_valid(monkey.ammo) and not stages.has(monkey.ammo.run):
				stages[monkey.ammo.run] = true
				await _wait(0.45 if monkey.ammo.run == monkey.ammo.Run.FLYING else 0.1)
				await _picture("13_throw_%d_%d" % [index, stages.size()])
		_check("monkey %d: standing about, one is hit (%s)" % [index, data[4]], _room.deaths == 1)
		await _picture("13_hit_%d" % index)
		await _wait(1.6)
		var back := _column()
		await _wait(3.0)
		_check("monkey %d: and back out of its reach (%.1f), left alone" % [index, back],
			_room.cat.is_on_floor() and back < data[2] - 1.0 and _room.deaths == 1)

		await _start(1)
		_put(west.x, west.y)
		Input.action_press("move_right")
		for i in 420:
			await physics_frame
			if _room.deaths > 0 or _column() > east.x:
				break
		_release()
		_check("monkey %d: running on blindly, one is hit" % index, _room.deaths == 1)

		for side: float in [1.0, -1.0]:
			var from := west if side > 0 else east
			var to := east if side > 0 else west
			await _start()
			_put(from.x, from.y)
			await _wait(0.3)
			_thrown.clear()
			await _past(index, to.x, side)
			_check("monkey %d: a careful cat gets past it going %s (%d thrown, at %.1f)"
				% [index, "east" if side > 0 else "west", _thrown.size(), _column()],
				_room.deaths == 0 and (to.x - _column()) * side < 0.3 and not _thrown.is_empty())

	# Stepping out of the cart, one is left in peace till one moves.
	await _start_east()
	await _wait(6.0)
	_check("by the cart's station, left alone", _room.deaths == 0)

	# Above or out of the way, nothing is thrown.
	await _start()
	for spot: Array in [[1, 75.5, 6.0], [2, 108.0, 3.5]]:
		_put(spot[1], spot[2])
		await _wait(4.0)
		_check("monkey %d: none at a cat up at %.1f, %.1f" % spot,
			not is_instance_valid(_room.monkeys[spot[0]].ammo) and _room.deaths == 0)


# On their sand the crabs walk: running into one loses, a careful cat jumps over
# it both ways, and one that comes down on it leaves it seeing stars.
func _the_crabs() -> void:
	# Either side of each: column, and height of the floor.
	var sides := [[Vector2(5.0, 0), Vector2(14.5, 0)], [Vector2(88.0, 1), Vector2(92.7, 0)]]
	for index in 2:
		var west: Vector2 = sides[index][0]
		var east: Vector2 = sides[index][1]
		await _start()
		var crab: Node2D = _room.crabs[index]
		_put(west.x, west.y)    # where to come back to
		await _wait(0.5)
		var way := 1.0
		if index == 1:    # from the hill one comes down on it: walk in from the shore
			_put(east.x, east.y)
			way = -1.0
		Input.action_press("move_right" if way > 0 else "move_left")
		for i in 420:
			await physics_frame
			if _room.deaths > 0:
				break
		_release()
		_check("crab %d: walking into it, one is pinched" % index, _room.deaths == 1)
		await _picture("17_pinched_%d" % index)
		await _wait(6.0)
		_check("crab %d: and back out of its way (%.1f), left alone" % [index, _column()],
			_room.cat.is_on_floor() and not crab.guards(_room.cat.position)
			and _column() < west.x + 0.8 and _room.deaths == 1)

		for side: float in [1.0, -1.0]:
			var from := west if side > 0 else east
			var to := east if side > 0 else west
			await _start()
			_put(from.x, from.y)
			await _wait(0.3)
			await _run_to(to.x)
			_check("crab %d: a careful cat jumps over it going %s (at %.1f)"
				% [index, "east" if side > 0 else "west", _column()],
				_room.deaths == 0 and absf(to.x - _column()) < 0.8)

		await _start()
		crab = _room.crabs[index]
		_put(crab.position.x / T, 1.6)
		await _wait(0.4)
		_check("crab %d: come down on, it sees stars" % index, crab.stunned() and _room.deaths == 0)
		await _picture("18_stunned_%d" % index)
		await _wait(4.0)
		_check("crab %d: and does not come to under the cat's paws" % index,
			crab.stunned() and _room.deaths == 0)
		var away: Vector2 = [Vector2(2.5, 0), Vector2(85.0, 2)][index]    # out of its notice
		_put(away.x, away.y)
		await _wait(2.5)
		var was: float = crab.position.x
		await _wait(0.3)
		_check("crab %d: it is not killed, and walks again" % index,
			not crab.stunned() and absf(crab.position.x - was) > 5.0)


# Weak, middle and strong: the hut's cannon always clears the cliff.
func _the_cannon() -> void:
	await _start()
	var landings: PackedStringArray = []
	var reached := 0
	var aims := [40.5, 44.0, 47.0, 51.0, 54.5]
	for aim: float in aims:
		var cannon: Node2D = _room.cannons[0]
		cannon.reset()
		for monkey: Node2D in _room.monkeys:
			monkey.reset()
		_put(cannon.position.x / T, 4.4)
		await _wait(0.3)
		await _fire(0, aim, "")
		landings.append("%d deg: %.1f, %.1f up" % [aim, _column(), _height()])
		reached += int(_column() > 45.0 and _column() < 57.0 and _height() > 1.9)
	print("       cannon: %s" % "; ".join(landings))
	_check("the cannon gets there with every aim (%d of %d)" % [reached, aims.size()],
		reached == aims.size())
	_check("no shot drowns", _room.deaths == 0)


# Down under the sea to the third island, and home again.
func _the_cart() -> void:
	await _start()
	await _run_to(_room.MOUTH)
	await _tap("use")
	_check("in the cart", _room.riding)
	await _ride("14")
	await _wait(1.2)
	_check("out on the other side", not _room.riding
		and absf(_room.cat.position.x - _room.EXIT * T) < 10)
	await _picture("14_z_east")
	await _tap("use")
	_check("in the cart again", _room.riding)
	await _ride("15")
	await _wait(1.2)
	_check("home on the first island", not _room.riding
		and absf(_room.cat.position.x - _room.MOUTH * T) < 10 and absf(_height()) < 0.1)
	await _tap("use")
	_check("and the cart can go again", _room.riding)


# The log goes from near one shore to near the other and back, carrying the cat;
# off it, the sea.
func _the_log() -> void:
	await _start_east()
	var low := INF
	var high := -INF
	for i in 600:
		await physics_frame
		low = minf(low, _room.raft.position.x / T)
		high = maxf(high, _room.raft.position.x / T)
	_check("the log drifts from shore to shore (%.1f to %.1f)" % [low, high],
		absf(low - _room.SEA.x - _room.RAFT_EDGE) < 0.05
		and absf(high + _room.RAFT_WIDE + _room.RAFT_EDGE - _room.SEA.y) < 0.05)
	await _onto_the_log(true)
	var at: float = _room.cat.position.x - _room.raft.position.x
	await _wait(6.0)
	_check("it carries the cat", _on_raft()
		and absf(_room.cat.position.x - _room.raft.position.x - at) < 4)
	await _picture("15_on_the_log")
	await _into_the_sea()
	_check("off it, the sea: back on the shore", _room.deaths == 1 and _height() > -0.1
		and (_column() < _room.SEA.x or _column() > _room.SEA.y))


# Over there with nothing, and home again for it: nothing is shut for good.
func _with_nothing() -> void:
	await _start_east()
	await _cross_the_sea()
	await _run_to(108.0)
	await _get_past(2, _room.PORT.y - 0.3)
	await _wait(0.6)
	_check("the ship stays for a cat with nothing", _room.sailing == 0.0
		and tr("ISLES_NOT_YET").get_slice("\n", 0) in _room._message.text)
	await _picture("16_not_yet")
	await _get_past_west(2, 106.0)
	await _run_to(_room.SEA.y + 0.5)
	await _onto_the_log(false)
	await _log_at(true)
	await _jump_to(_room.SEA.x - 1.5)
	_check("back on the island", _room.deaths == 0 and _height() > -0.1
		and _column() < _room.SEA.x)



# Every way round that could be thought of: none may get there.
func _no_other_way() -> void:
	await _start()
	_room.monkeys.clear()    # nothing thrown to cut a try short
	_room.crabs.clear()
	var on_second := func() -> bool:
		return _room.cat.is_on_floor() and _column() >= 45.0 and _column() < 61.0
	var in_first_hut := func() -> bool:
		return _room.cat.is_on_floor() and absf(_height() - 4.4) < 0.1 and _column() > 35.0 \
			and _column() < 41.0
	var up_in_the_trees := func() -> bool:
		return _floor_name().begins_with("board") or _floor_name() == "swing"

	# The first island: from none of its floors, the hut or the treetops.
	var floors := []
	for i in 54:
		var column := 0.3 + i * 0.7
		floors.append([column, maxi(0, _room.height_at(floori(column)))])
	var hits := 0
	for floor_at: Array in floors:
		for side: int in [-1, 1]:
			for wait: float in [0.0, 0.9, 1.8]:
				var got := await _attempt(floor_at[0], floor_at[1], wait, side, -1,
					func() -> bool: return in_first_hut.call() or up_in_the_trees.call())
				if got > 0:
					print("       from %.1f, %.1f up, going %d" % [floor_at[0], floor_at[1], side])
				hits += got
	_check("the hut and the treetops are out of reach from the first island (%d ways in)" % hits,
		hits == 0)
	hits = 0
	var nest: Vector2 = _room.TREASURES[0][1]
	for column: float in [3.6, 4.4, 5.1, 6.0, 7.0]:
		for side: int in [-1, 1]:
			hits += await _attempt(column, 0.0, 0.0, side, -1,
				func() -> bool: return _room.cat.position.distance_to(_room._at(nest.x, nest.y)
					+ Vector2(0, 40)) <= 75)
	_check("the cutlass is not had from the ground (%d ways in)" % hits, hits == 0)
	hits = 0
	for wait in 6:
		hits += await _attempt(45.2, 6.0, wait * 0.5, -1.0, -1, up_in_the_trees)
	_check("nor the treetops from the cliff (%d ways in)" % hits, hits == 0)

	# From the jetty: the cliff is too high.
	hits = 0
	for takeoff: float in [42.0, 43.5, 44.2, 44.6]:
		for wait in 6:
			hits += await _attempt(takeoff, 0.0, wait * 0.5, 1.0, -1, on_second)
	_check("from the jetty, the cliff is not climbed (%d ways in)" % hits, hits == 0)

	# Off the lianas, off the hut and off its springboard: not onto the cliff
	# without the cannon.
	hits = 0
	for index in 2:
		for part: float in [0.86, 1.0]:
			for step in 30:
				var got := await _let_go_at(index, part, step * 0.1, on_second)
				if got > 0:
					print("       liana %d, %.2f down, after %.1f s" % [index, part, step * 0.1])
				hits += got
	_check("no jump off a liana clears the cliff (%d ways in)" % hits, hits == 0)
	hits = 0
	for takeoff: float in [36.4, 37.0, 38.4, 39.9]:
		for wait in 10:
			# Straight off the deck, or by a liana and off again at once or later.
			for again: int in [-1, 1, 6, 14, 30]:
				var got := await _attempt(takeoff, 4.4, wait * 0.3, 1.0, again, on_second)
				if got > 0:
					print("       deck %.1f, after %.1f s, again %d" % [takeoff, wait * 0.3, again])
				hits += got
	_check("nor from the hut's deck (%d ways in)" % hits, hits == 0)

	# The third island only by the cart, its hut only by the lianas, the port only
	# by the log.
	hits = 0
	for takeoff: float in [50.0, 55.9, 60.7]:
		hits += await _attempt(takeoff, _room.height_at(floori(takeoff)), 0.0, 1.0, -1,
			func() -> bool: return _room.cat.is_on_floor() and _column() >= 68.0)
	_check("the strait is not crossed (%d ways in)" % hits, hits == 0)
	hits = 0
	for spot: Array in [[72.0, 0.0], [78.5, 0.0], [83.5, 1.0], [84.6, 3.5], [86.4, 3.5]]:
		for side: int in [-1, 1]:
			hits += await _attempt(spot[0], spot[1], 0.0, side, -1,
				func() -> bool: return _room.cat.is_on_floor() and absf(_height() - 6.0) < 0.1)
	_check("the second hut is not jumped to (%d ways in)" % hits, hits == 0)
	hits = 0
	for takeoff: float in [86.4, 92.8]:
		for wait in 6:
			# With the log out of the way: the jump is tried on the sea alone.
			_room.raft.set_physics_process(false)
			_room.raft.position.y = 3000.0
			hits += await _attempt(takeoff, 3.5 if takeoff < 87.0 else 0.0, wait * 0.5, 1.0, -1,
				func() -> bool: return _room.cat.is_on_floor() and _column() >= 100.0)
	_check("nor the sea without the log (%d ways in)" % hits, hits == 0)


# The treetops: from the hut's springboard up, then west, board by board, to the
# crow's nest; and every coin up there can be had.
func _the_treetops() -> void:
	await _start()
	var coins: Array = _room.get_children().filter(func(node: Node) -> bool:
		return node.get_script() != null and node.get_script().resource_path.ends_with("coin.gd") \
			and _room.TREE_COINS.any(func(spot: Vector2) -> bool:
				return node.position.distance_to(_room._at(spot.x, spot.y)) < 2))

	var seen := {}
	for start: float in [37.2, 38.8]:
		for keep: int in [40, 60, 80, 100, 130, 500]:
			_put(start, 4.4, true)
			await _wait(0.05)
			seen[await _go(-1, keep)] = true
	_check("the hut's springboard leads up", seen.has("board 29"))
	for floor_at: Array in [["the high board", [30.0, 30.6, 31.4], 7.2, "liana"],
			["the springboard's board", [21.1, 21.9, 22.8], 6.0, "swing"],
			["the swinging platform", [], 0.0, "board 12"],
			["the low board", [12.8, 13.4, 14.2], 4.0, "board 8"],
			["the last board", [9.2, 9.6, 10.0], 4.0, "board 4"]]:
		seen = {}
		for wait in 8:
			for way: int in [-1, 0, 1]:
				for keep: int in [14, 40, 500]:
					for spot: float in floor_at[1]:
						_put(spot, floor_at[2], true)
						await _wait(0.05 + wait * 0.43)
						seen[await _go(way, keep)] = true
					if (floor_at[1] as Array).is_empty():    # riding the swing
						_put(1.0, 0.0, true)
						await _wait(0.05 + wait * 0.45)
						_room.cat.respawn(_room.swinging.position
							+ Vector2(_room.swinging.width / 2, -4), false)
						await _wait(0.2)
						seen[await _go(way, keep)] = true
		_check("%s leads on" % floor_at[0], seen.has(floor_at[3]))
	for way: int in [-1, 0, 1]:    # the low boards, the coins over them
		for spot: float in [9.2, 10.0, 12.8, 13.4, 14.2]:
			_put(spot, 4.0, true)
			await _wait(0.05)
			await _go(way, 500)
	seen = {}
	for step in 30:
		for keep: int in [10, 40, 500]:
			_put(1.0, 0.0, true)
			await _wait(0.05)
			_room.hanging = _room.lianas[4]
			_room._grip = _room.hanging.length
			_room.call("_cling", false)
			await _wait(step * 0.1 + 0.02)
			seen[await _go(-1, keep)] = true
	_check("the liana leads on", seen.has("board 20"))
	var left := coins.filter(func(coin: Variant) -> bool:
		return is_instance_valid(coin) and not coin._taken)
	var missing := ", ".join(left.map(func(coin: Node2D) -> String:
		return "(%.1f, %.1f)" % [coin.position.x / T, (Art.GROUND_Y - coin.position.y) / T]))
	_check("every coin of the treetops can be had (%d of %d) %s" % [coins.size() - left.size(),
		coins.size(), missing], coins.size() == _room.TREE_COINS.size() and left.is_empty())


# Runs `way` and jumps, letting go of the arrow after `keep` frames: where that
# ends, on a floor or a liana. A springboard is not an end.
func _go(way: int, keep: int) -> String:
	var from: Node = _room.hanging
	var key := "move_right" if way > 0 else "move_left"
	if way != 0:
		Input.action_press(key)
	Input.action_press("jump")
	var at := "air"
	for i in 300:
		await physics_frame
		if i == keep:
			Input.action_release(key)
		if _room.hanging != null and _room.hanging != from:
			at = "liana"
			break
		var on_spring: bool = absf(_height() - 4.4) < 0.1 and absf(_column() - _room.HUT_SPRING.x) < 0.5
		if _room.hanging == null and i > 12 and _room.cat.is_on_floor() and not on_spring \
				and _room.cat.velocity.y >= 0:
			at = _floor_name()
			break
	_release()
	return at


func _floor_name() -> String:
	if not _room.cat.is_on_floor():
		return "air"
	var swing: Node2D = _room.swinging
	var cat: Vector2 = _room.cat.position
	if absf(cat.y - swing.position.y) < 6 and cat.x > swing.position.x - 30 \
			and cat.x < swing.position.x + swing.width + 30:
		return "swing"
	for data: Vector3 in _room.HUNG:
		if absf(_height() - data.z) < 0.05 and _column() > data.x - 0.4 and _column() < data.y + 0.4:
			return "board %d" % floori(data.x)
	return "hut" if absf(_height() - 4.4) < 0.1 and _column() > 35.0 else "below"


# Puts the cat there, waits, runs `side`ways and jumps. With `again`, jumps off
# whatever liana it catches, that many frames later. 1 if `there` ever holds.
func _attempt(column: float, height: float, wait: float, side: float, again: int,
		there: Callable) -> int:
	_put(column, height, true)
	await _wait(wait + 0.05)
	var key := "move_right" if side > 0 else "move_left"
	Input.action_press(key)
	Input.action_press("jump")
	var hung := 0
	var hit := 0
	for i in 150:
		await physics_frame
		if there.call():
			hit = 1
			break
		if _room.hanging != null:
			hung += 1
			if hung == 1:
				Input.action_release("jump")
			if again >= 0 and hung == again + 1:
				Input.action_press("jump")
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	return hit


# Hanging on liana `index`, that far down it, jumps east after `wait`.
func _let_go_at(index: int, part: float, wait: float, there: Callable) -> int:
	_put(30.0, 3.0, true)
	await _wait(0.05)
	var liana: Node2D = _room.lianas[index]
	_room.hanging = liana
	_room._grip = liana.length * part
	_room.call("_cling", true)
	await _wait(wait + 0.02)
	Input.action_press("move_right")
	Input.action_press("jump")
	var hit := 0
	for i in 150:
		await physics_frame
		if there.call():
			hit = 1
			break
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	return hit


# The cat set down there, everything else as at rest.
func _put(column: float, height: float, shut := false) -> void:
	_release()
	for cannon: Node2D in _room.cannons:
		cannon.reset()
		if shut:    # the right way is not tried
			cannon.set("_rest", 1000000.0)
	# A death under way is called off.
	_main._menu.set("_freeze_left", 0.0)
	paused = false
	_room.cat.unride()
	_room.hanging = null
	_room.set("_shot", false)
	_room.cat.respawn(_room._at(column, height), false)


# Helpers. Level 12's test builds on them (tools/quest.gd): what differs there is
# behind these.

# Who holds the lianas: `lianas`, `hanging`, HANG and LEAP.
func _rig() -> Variant:
	return _room


func _cannons() -> Array:
	return _room.cannons


func _crabs() -> Array:
	return _room.crabs


func _monkey(index: int) -> Node2D:
	return _room.monkeys[index]

# Onto the log from the near shore, across with it, and off onto the far rock.
func _cross_the_sea() -> void:
	await _run_to(_room.SEA.x - 0.5)
	await _onto_the_log(true)
	await _picture("07_drifting")
	await _log_at(false)
	_check("still on the log, across", _on_raft())
	await _jump_to(_room.SEA.y + 1.5)
	_check("on the far rock", _height() > -0.1 and _room.cat.position.x > _room.SEA.y * T - 10)


# Waits for the log to come to the near end of its way, or else the far one.
func _log_at(near: bool) -> void:
	var end: float = (_room.SEA.x + _room.RAFT_EDGE) * T if near \
		else (_room.SEA.y - _room.RAFT_EDGE - _room.RAFT_WIDE) * T
	var was := true    # not one already waiting there, about to leave
	for i in 1200:
		var there: bool = absf(_room.raft.position.x - end) < 1.0
		if there and not was:
			return
		was = there
		await physics_frame
	_check("the log comes by", false)


func _onto_the_log(near: bool) -> void:
	if absf(_column() - (_room.SEA.x if near else _room.SEA.y)) > 0.6:
		await _run_to(_room.SEA.x - 0.5 if near else _room.SEA.y + 0.5)
	await _log_at(near)
	await _jump_to(_room.raft.position.x / T + _room.RAFT_WIDE / 2)
	_check("on the log (at %.1f)" % (_room.raft.position.x / T), _on_raft())


# Walk off the shore into the water.
func _into_the_sea() -> void:
	var before: int = _room.deaths
	Input.action_press("move_right")
	for i in 600:
		await physics_frame
		if _room.deaths > before:
			break
	_release()
	await _wait(1.5)


# Sets off, hops the gaps and ducks. The view must follow without a jump.
func _ride(pictures: String) -> void:
	await _wait(0.3)
	var camera: Camera2D = _main._camera
	var seen := camera.position
	await _tap("jump")
	var held := 0
	var pictured := {}
	var furthest := 0.0    # the view's biggest move in one frame
	var deepest := 0.0
	var bumps := -1
	for i in 1800:
		if not _room.riding:
			break
		var cart: RefCounted = _room.ride.cart
		var track: RefCounted = _room.ride.track
		bumps = _room.ride.bumps
		var down := false
		for hanging: Vector2 in track.beams + track.ropes:
			down = down or (cart.x + 110 > hanging.x and cart.x - 60 < hanging.y)
		if down:
			Input.action_press("move_down")
		else:
			Input.action_release("move_down")
		held -= 1
		if held == 0:
			Input.action_release("jump")
		for gap: Vector2 in track.gaps:
			if cart.grounded and held < 0 and cart.x + 45 > gap.x and cart.x < gap.x:
				Input.action_press("jump")
				held = 24
		await physics_frame
		furthest = maxf(furthest, camera.position.distance_to(seen))
		seen = camera.position
		deepest = minf(deepest, _height())
		for moment: Array in [["a_going_down", 6.0], ["b_under_the_sea", 24.0], ["c_coming_up", 50.0]]:
			if cart.x > moment[1] * T and not pictured.has(moment[0]):
				pictured[moment[0]] = true
				await _picture("%s%s" % [pictures, moment[0]])
	_release()
	# And while it eases back to the walking view.
	for i in 60:
		await physics_frame
		furthest = maxf(furthest, camera.position.distance_to(seen))
		seen = camera.position
	_check("the ride, without a miss", bumps == 0)
	_check("down under the sea (%.1f tiles)" % deepest, deepest < -5.0)
	_check("the view never jumps (%d px at most in a frame)" % furthest, furthest < 30.0)


# A new game at level 11, on easy unless told: nothing is saved.
func _start(difficulty := 0) -> void:
	_release()
	paused = false
	if _main != null:
		_main.queue_free()
		await process_frame
	var main_script: GDScript = load("res://scripts/main.gd")
	load("res://scripts/settings.gd").difficulty = difficulty
	main_script._next_seed = _map_seed
	main_script._level = _level_played
	main_script._lives = 3
	_main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	await _wait(0.1)
	_main._menu.visible = false
	paused = false
	_room = _main._story
	await _tap("jump")    # wake up
	for i in 600:
		if _room.cat.state == _room.cat.Mood.PLAYING:
			break
		await physics_frame
	await _wait(0.5)


func _start_east() -> void:
	await _start()
	_room.start_east()
	await _wait(0.5)


func _column() -> float:
	return _room.cat.position.x / T


# Would a jump now, going `speed`, take the hands within reach of the liana?
func _would_catch(liana: Node2D, speed: Vector2) -> bool:
	var from: Vector2 = _room.cat.position + Vector2(0, -_rig().HANG)
	for i in range(4, 60):
		var t := i / 60.0
		var hands := from + speed * t + Vector2(0, 1200.0 * t * t)
		var angle: float = liana.SWING * sin((liana._time + t) * liana.PACE + liana._phase)
		var rope: Vector2 = Vector2(sin(angle), cos(angle)) * liana.length
		var near := Geometry2D.get_closest_point_to_segment(hands,
			liana.position + rope * liana.END_PART, liana.position + rope)
		if near.distance_to(hands) < liana.GRIP - 12.0:
			return true
	return false


# From `takeoff`, waits for the right moment of the swing and jumps for the liana.
# `side` is the way one goes, 1 east.
func _catch(index: int, side: float, takeoff: float) -> void:
	var liana: Node2D = _rig().lianas[index]
	if absf(_column() - takeoff) > 0.15:
		await _run_to(takeoff)
	for i in 900:
		if _would_catch(liana, Vector2(380.0 * side, -950.0)):
			break
		await physics_frame
	var key := "move_right" if side > 0 else "move_left"
	Input.action_press("jump")
	Input.action_press(key)
	for i in 90:
		await physics_frame
		if _rig().hanging == liana or (i > 10 and _room.cat.is_on_floor()):
			break
	_release()
	_check("caught liana %d" % index, _rig().hanging == liana)
	await _wait(0.4)


# Waits for the swing and jumps off it: on to liana `next`, or else forward onto
# a floor.
func _swing_on(side: float, next := -1) -> void:
	var liana: Node2D = _rig().hanging
	if liana == null:
		_check("hanging, to swing on", false)
		return
	for i in 900:
		var swing: Vector2 = liana.velocity()
		var off := Vector2(side * _rig().LEAP.x + swing.x * 0.6,
			_rig().LEAP.y + minf(swing.y, 0.0) * 0.3)
		var forward: bool = liana.angle() * side > 0.12 and swing.x * side > 0
		if forward and (next < 0 or _would_catch(_rig().lianas[next], off)):
			break
		await physics_frame
	var key := "move_right" if side > 0 else "move_left"
	var deaths: int = _room.deaths
	Input.action_press(key)
	Input.action_press("jump")
	for i in 150:
		await physics_frame
		if (next >= 0 and _rig().hanging == _rig().lianas[next]) or _room.deaths > deaths \
				or (i > 10 and _room.cat.is_on_floor()):
			break
	_release()
	if next >= 0:
		_check("on to liana %d" % next, _rig().hanging == _rig().lianas[next])
	await _wait(0.3)


# West off the cliff, onto the jetty: a liana may catch the cat on the way down.
func _down_the_cliff() -> void:
	await _run_to(42.0)
	if _room.hanging != null:
		await _tap("move_down")
	await _wait(0.8)
	await _run_to(42.0)


# East to `to`, past the monkey on the way.
func _get_past(index: int, to: float) -> void:
	await _past(index, to, 1.0)


func _get_past_west(index: int, to: float) -> void:
	await _past(index, to, -1.0)


# Walks to `to` as a careful cat would, up the steps on the way: it stops short of
# where something is coming down, gets out of a blast, and jumps a rolling nut.
func _past(index: int, to: float, side: float) -> void:
	var monkey: Node2D = _monkey(index)
	var deaths: int = _room.deaths
	var held := 0
	for i in 1800:
		if (to * T - _room.cat.position.x) * side <= 0 or _room.deaths > deaths:
			break
		var way := side
		var hop: bool = _room.cat.is_on_wall()
		var ammo: Node2D = monkey.ammo if is_instance_valid(monkey.ammo) else null
		if ammo != null and not ammo.spent:
			_thrown[ammo.get_instance_id()] = true
			var ahead: float = (ammo.target.x - _room.cat.position.x) * side
			if ammo.what == "banana":
				if absf(ahead) < ammo.BLAST + 50:
					way = side if ahead < 0 else -side
				elif ahead > 0 and ahead < ammo.BLAST + 130:
					way = 0.0
			elif ammo.run == ammo.Run.FLYING:
				if ahead > -60 and ahead < 200:
					way = 0.0 if ahead > 70 else -side
			else:
				var near: float = (ammo.position.x - _room.cat.position.x) * side
				hop = hop or (near > 0 and near < 130)
		for key: Array in [["move_right", 1.0], ["move_left", -1.0]]:
			if way == key[1]:
				Input.action_press(key[0])
			else:
				Input.action_release(key[0])
		held -= 1
		if held == 0:
			Input.action_release("jump")
		if hop and held < -10 and _room.cat.is_on_floor():
			Input.action_press("jump")
			held = 20
		await physics_frame
	_release()
	await _wait(0.4)


func _height() -> float:
	return (Art.GROUND_Y - _room.cat.position.y) / T


func _on_raft() -> bool:
	var at: float = _room.cat.position.x
	return _room.cat.is_on_floor() and at > _room.raft.position.x - 30 \
		and at < _room.raft.position.x + _room.RAFT_WIDE * T + 30 \
		and absf(_height() - _room.RAFT_TOP) < 0.1


# Walks to `column`, jumping up the steps of the land on the way, and over a crab.
# Stops short in a cannon.
func _run_to(column: float) -> void:
	var key := "move_right" if column * T > _room.cat.position.x else "move_left"
	var side := signf(column * T - _room.cat.position.x)
	Input.action_press(key)
	var held := 0
	for i in 1500:
		await physics_frame
		if signf(column * T - _room.cat.position.x) != side or _room.cat.held:
			break
		held -= 1
		if held == 0:
			Input.action_release("jump")
		var crab_ahead: bool = _crabs().any(func(crab: Node2D) -> bool:
			var ahead: float = (crab.position.x - _room.cat.position.x) * side
			return not crab.stunned() and ahead > 0 and ahead < 170 \
				and absf(crab.position.y - _room.cat.position.y) < 100)
		if _room.cat.is_on_floor() and ((held < -10 and _room.cat.is_on_wall())
				or (held <= 0 and crab_ahead)):    # at once: it may be right there
			Input.action_press("jump")
			held = 20 if crab_ahead else 15
	_release()
	await _wait(0.4)


# Waits for the barrel to come by `aim`, fires, and lands.
func _fire(index: int, aim: float, picture: String) -> void:
	var cannon: Node2D = _cannons()[index]
	await _wait(0.3)
	for i in 600:
		if cannon.loaded != null and absf(cannon.angle - aim) < 1.0:
			break
		await physics_frame
	if cannon.loaded == null:
		_check("loaded in cannon %d" % index, false)
		return
	await _tap("jump")
	for i in 600:
		await physics_frame
		if i == 30 and not picture.is_empty():
			await _picture(picture)
		if i > 10 and _room.cat.is_on_floor():
			break
	await _wait(0.6)


# A full jump from here, steering to `column` and stopping over it.
func _jump_to(column: float) -> void:
	var key := "move_right" if column * T > _room.cat.position.x else "move_left"
	var side := signf(column * T - _room.cat.position.x)
	Input.action_press("jump")
	Input.action_press(key)
	for i in 90:
		await physics_frame
		if signf(column * T - _room.cat.position.x) != side:
			Input.action_release(key)
		if i > 10 and _room.cat.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release(key)
	await _wait(0.3)


# Straight up, onto a floor overhead.
func _jump_up() -> void:
	Input.action_press("jump")
	for i in 90:
		await physics_frame
		if i > 10 and _room.cat.is_on_floor():
			break
	Input.action_release("jump")
	await _wait(0.3)


func _tap(action: String) -> void:
	Input.action_press(action)
	for i in 3:
		await physics_frame
	Input.action_release(action)


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _release() -> void:
	for action in ["move_left", "move_right", "move_down", "jump", "use"]:
		Input.action_release(action)


func _check(what: String, ok: bool) -> void:
	print("%s %s%s" % ["ok    " if ok else "FAILED", what,
		"" if ok else "  (cat at %.2f, %.2f)" % [_room.cat.position.x / T, _height()]])
	if not ok:
		_failures += 1


func _picture(name: String) -> void:
	if _shots.is_empty():
		return
	# The game holds still: drawing can lag, and nothing must move meanwhile.
	var held := paused    # a death holds it still already
	paused = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, name])
	paused = held
