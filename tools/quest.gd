extends "res://tools/isles.gd"
## Plays level 12, the Captain's Treasure, in the game, by its keys, from the
## first turn of the wheel to the chest aboard: the three pieces of the map on
## their islands, then the volcano and the run from the dragon. Then what can go
## wrong on each island, and that there is no other way round.
##
##   godot --headless --fixed-fps 60 --path . -s tools/quest.gd
##   godot --fixed-fps 60 --path . -s tools/quest.gd -- shots FOLDER

# The first column of each island (QuestLevel).
const WRECK := 40.0
const GROTTO := 130.0
const VILLAGE := 220.0
const VOLCANO := 310.0


func _run() -> void:
	await process_frame
	_level_played = 12
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() > 1 and arguments[0] == "shots":
		_shots = arguments[1]

	await _the_start()
	await _the_quest()
	await _the_tide()
	await _the_bananas()
	await _the_dangers_of_the_volcano()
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


# It is the last level, its coins are all there, the cat wakes aboard its ship,
# and drowning costs a life.
func _the_start() -> void:
	await _start(1)    # medium
	_check("level 12 of twelve", load("res://scripts/level_generator.gd").LEVEL_COUNT == 12
		and _main._plan.level == 12)
	var there := 0
	for place: Node in _room.places:
		there += place.get_children().filter(func(node: Node) -> bool:
			return node.get_script() != null and node.get_script().resource_path.ends_with("coin.gd")).size()
	_check("%d coins to take, %d counted" % [there, _main._plan.coins.size()], there == _main._plan.coins.size())
	_check("aboard the ship", _room.here == _room.ship and _room.cat.is_on_floor()
		and absf(_height() - 1.2) < 0.1)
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


# All four islands, one after the other, without a death.
func _the_quest() -> void:
	await _start()
	_trace()
	await _picture("01_aboard")
	await _run_to(13.3)
	_check("at the wheel", _room.ship.at_helm())
	await _tap("use")
	await _wait(0.3)
	_check("the sea chart opens", _room.chart.visible and _room.cat.held)
	await _picture("02_the_chart")
	for i in 3:
		await _tap("move_right")
		await _wait(0.1)
	await _tap("use")
	await _wait(0.3)
	_check("no volcano without the whole map", _room.chart.visible and _room.here == _room.ship)
	await _picture("02_the_chart_volcano")
	await _tap("move_down")
	await _wait(0.5)
	_check("one may stay", not _room.chart.visible and not _room.cat.held)
	await _sail(0)
	_check("sailed to the wreck", _room.here == _room.wreck and _room.cat.is_on_floor()
		and _local() < 3.0)
	await _picture("03_the_beach")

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

	await _run_to(WRECK + 43.9)
	_check("in the ship's cannon", _room.wreck.cannon.loaded != null)
	await _picture("11_in_the_cannon")
	await _fire(0, 45.0, "11_flying")
	_check("back over the break (at %.1f, %.1f up)" % [_local(), _height()], _local() < 36.5 and _local() > 26.0)
	if _height() > 3.0:    # came down on the yard
		await _tap("move_down")
		await _wait(1.0)
	await _run_to(WRECK + 15.4)
	await _jump_to(WRECK + 12.4)
	await _run_to(WRECK + 11.5)
	await _jump_to(WRECK + 8.4)
	await _run_to(WRECK + 1.6)
	_check("at the boat", _room.wreck.at_boat() and _room.here.hint() == "QUEST_ROW")
	await _tap("use")
	await _wait(1.5)
	_check("back aboard", _room.here == _room.ship and not _room.done)

	await _sail(1)
	await _through_the_grotto()
	await _sail(2)
	await _round_the_village()
	_check("the map is whole", _room.map_whole())
	await _sail(3)
	await _up_the_volcano()
	await _wait(2.0)
	_check("with the chest: done", _room.done and _main._finished)
	_check("nothing drowned, nothing caught (%d)" % _room.deaths, _room.deaths == 0)
	await _picture("40_done")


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


# From the deck of the ship: the wheel, the island on the chart, and there.
func _sail(index: int) -> void:
	await _run_to(13.3)
	await _tap("use")
	await _wait(0.2)
	for i in 4:
		if _room.chart.selected == index:
			break
		await _tap("move_right")
		await _wait(0.1)
	await _picture("02_chart_to_%d" % index)
	await _tap("use")
	await _wait(1.5)
	_check("sailed to island %d" % index, _room.here == _room.places[index + 1]
		and _room.cat.is_on_floor())


# Waits for the tide to be freshly out.
func _low_tide() -> void:
	var grotto: Node = _room.grotto
	for i in 1200:
		if fposmod(grotto.tide, grotto.ROUND) < 0.5:
			return
		await physics_frame


# Waits till a run along the floor, to `column` of the grotto, meets no bat.
func _no_bat(column: float) -> void:
	var from: float = _room.cat.position.x
	var way := signf((GROTTO + column) * T - from)
	var long := absf((GROTTO + column) * T - from)
	for i in 600:
		var clear := true
		var t := 0.0
		while clear and t < long / 380.0 + 0.25:
			var gone := 1300.0 * t * t if t < 0.146 else 27.7 + 380.0 * (t - 0.146)
			var body := Rect2(from + way * minf(gone, long) - 34, _room.cat.position.y - 80, 68, 80)
			for bat: Node2D in _room.grotto.bats:
				var spot: Vector2 = bat.spot_at(t)
				clear = clear and not Rect2(spot + bat.BODY.position, bat.BODY.size).intersects(body)
			t += 1.0 / 60.0
		if clear:
			break
		await physics_frame
	await _run_to(GROTTO + column)


# Waits till a full jump from here, going east, meets no bat.
func _jump_past_bats(column: float) -> void:
	for i in 600:
		var clear := true
		for frame in 48:
			var t := frame / 60.0
			var feet: Vector2 = _room.cat.position + Vector2(380.0 * maxf(t - 0.07, 0.0),
				minf(-950.0 * t + 1200.0 * t * t, 0.0))
			var body := Rect2(feet + Vector2(-34, -80), Vector2(68, 80))
			for bat: Node2D in _room.grotto.bats:
				var spot: Vector2 = bat.spot_at(t)
				clear = clear and not Rect2(spot + bat.BODY.position, bat.BODY.size).intersects(body)
		if clear:
			break
		await physics_frame
	await _jump_to(GROTTO + column)


# Rock to rock at low tide, the log up to the ledge, the piece, the crack.
func _through_the_grotto() -> void:
	await _picture("20_the_grotto")
	await _low_tide()
	await _run_to(GROTTO + 7.4)
	await _no_bat(11.2)
	await _jump_to(GROTTO + 13.5)
	_check("on the first rock", absf(_height() - 1.7) < 0.1)
	await _low_tide()
	await _run_to(GROTTO + 17.4)
	await _no_bat(22.2)
	await _jump_to(GROTTO + 24.5)
	_check("on the second rock", absf(_height() - 1.7) < 0.1)
	await _low_tide()
	await _run_to(GROTTO + 27.5)
	await _no_bat(30.7)
	await _no_bat(34.2)
	await _jump_to(GROTTO + 36.5)
	_check("on the third rock", absf(_height() - 1.7) < 0.1)
	await _low_tide()
	await _run_to(GROTTO + 39.0)
	await _jump_to(GROTTO + 41.3)
	_check("on the log", absf(_height() - 0.4) < 0.15)
	await _run_to(GROTTO + 42.2)
	for i in 900:
		if _room.grotto.water_at() >= _room.grotto.FLOOD:
			break
		await physics_frame
	await _wait(0.2)
	_check("the tide lifts the log (%.2f)" % _height(), absf(_height() - 1.4) < 0.15)
	await _picture("21_on_the_tide")
	await _jump_to(GROTTO + 44.8)
	_check("up on the ledge", absf(_height() - 3.1) < 0.1)
	await _jump_past_bats(49.4)
	await _run_to(GROTTO + 50.3)
	_check("the piece of the grotto", _room.grotto.found)
	await _picture("22_the_ledge")
	await _run_to(GROTTO + 53.8)
	_check("at the crack", _room.grotto.at_crack())
	await _tap("use")
	await _wait(1.5)
	_check("out of the grotto, aboard", _room.here == _room.ship)


func _took(index: int) -> void:
	_check("banana %d (%d in the bag)" % [index + 1, _room.village.count()], _room.village.taken[index])


# Walking over the crab's sand till the banana is had.
func _fetch_by_the_crab() -> void:
	for i in 8:
		if _room.village.taken[3]:
			return
		await _run_to(VILLAGE + (23.0 if _column() > VILLAGE + 27.0 else 30.0))    # short of the spring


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


# Every banana, the chief, and the boat.
func _round_the_village() -> void:
	await _picture("23_the_village")
	await _run_to(VILLAGE + 6.4)
	_check("the chief wants bananas first", not _room.village.found)
	await _jump_to(VILLAGE + 9.3)
	_took(0)
	await _run_to(VILLAGE + 11.6)
	await _jump_to(VILLAGE + 14.0)
	await _jump_to(VILLAGE + 17.0)
	_took(1)
	await _run_to(VILLAGE + 17.5)    # the board comes by over the end of the bough
	await _board_at(true)
	await _jump_onto_board()
	await _picture("24_on_the_swing")
	await _board_at(false)
	await _jump_to(VILLAGE + 25.8)
	_took(7)
	await _picture("25_the_high_nest")
	await _tap("move_down")
	await _wait(0.75)    # no standing about: the crab is below
	await _run_to(VILLAGE + 22.4)
	await _jump_to(VILLAGE + 19.0)
	await _run_to(VILLAGE + 19.6)
	await _jump_to(VILLAGE + 23.0)
	_took(2)
	await _fetch_by_the_crab()
	_took(3)
	await _run_to(VILLAGE + 30.2)
	Input.action_press("move_right")
	for i in 120:
		await physics_frame
		if _column() > VILLAGE + 33.6:
			break
	_release()
	await _wait(0.8)
	_check("thrown up by the spring (%.1f up)" % _height(), absf(_height() - 4.6) < 0.1)
	_took(4)
	await _picture("26_the_perch")
	await _run_to(VILLAGE + 37.4)
	await _run_to(VILLAGE + 37.6)
	_took(5)
	await _past(0, VILLAGE + 42.0, 1.0)
	await _jump_to(VILLAGE + 43.4)
	await _jump_to(VILLAGE + 45.4)
	_check("on the yard of the vines", absf(_height() - 3.7) < 0.1)
	await _catch(0, 1.0, VILLAGE + 46.5)
	await _swing_on(1.0, 1)
	await _swing_on(1.0)
	await _run_to(VILLAGE + 55.0)
	_took(6)
	_check("all eight", _room.village.count() == 8)
	await _picture("27_eight_bananas")
	await _tap("move_down")
	await _wait(1.5)
	await _past(0, VILLAGE + 36.4, -1.0)
	await _jump_to(VILLAGE + 33.0)
	await _run_to(VILLAGE + 22.4)
	await _jump_to(VILLAGE + 19.0)
	await _run_to(VILLAGE + 6.4)
	_check("the chief pays", _room.village.found)
	await _picture("28_the_chief")
	await _run_to(VILLAGE + 1.6)
	await _tap("use")
	await _wait(1.5)
	_check("out of the village, aboard", _room.here == _room.ship)


# Waits till a geyser stays down for `seconds`.
func _geyser_down(index: int, seconds := 0.75) -> void:
	for i in 600:
		var clear := true
		for frame in int(seconds * 60):
			clear = clear and _room.volcano.geyser_at(index, frame / 60.0) != 2
		if clear:
			return
		await physics_frame


# Up to the chest, and back to the boat with the dragon behind.
func _up_the_volcano() -> void:
	await _picture("30_the_volcano")
	for index in 3:
		await _run_to(VOLCANO + 5.55 + 6.0 * index)
		await _geyser_down(index)
		await _jump_to(VOLCANO + 9.0 + 6.0 * index)
	await _picture("31_over_the_geysers")
	await _run_to(VOLCANO + 37.5)
	_check("up the steps", absf(_height() - 4.5) < 0.1)
	await _geyser_down(3)
	await _jump_to(VOLCANO + 41.0)
	for i in 600:
		var dry := true
		for frame in 70:
			dry = dry and not _room.volcano.falling(frame / 60.0)
		if dry:
			break
		await physics_frame
	await _picture("32_the_fall")
	await _run_to(VOLCANO + 44.6)
	await _run_to(VOLCANO + 52.6)
	_check("on the rim", absf(_height() - 6.5) < 0.1 and not _room.volcano.carrying)
	await _picture("33_the_dragon_asleep")
	await _run_to(VOLCANO + 54.8)
	_check("the chest, and the dragon wakes", _room.volcano.carrying)
	await _picture("34_it_wakes")
	await _run_to(VOLCANO + 40.45)
	await _picture("35_the_chase")
	await _geyser_down(3)
	await _jump_to(VOLCANO + 37.0)
	for index in [2, 1, 0]:
		await _run_to(VOLCANO + 8.45 + 6.0 * index)
		await _geyser_down(index)
		await _jump_to(VOLCANO + 5.0 + 6.0 * index)
	await _picture("36_nearly_there")
	await _run_to(VOLCANO + 1.2)
	await _wait(1.5)
	_check("aboard with the chest", _room.here == _room.ship and _room.volcano.carrying)


# The cat set down on an island, all there as at rest.
func _set_down(place: Node2D, column: float, height: float) -> void:
	_release()
	_main._menu.set("_freeze_left", 0.0)
	paused = false
	_room.here = place
	place.arrive()
	_room.cat.respawn(place.at(column, height), false)


# The floor drowns, the rocks do not; a bat kills; the ledge takes the tide.
func _the_tide() -> void:
	await _start()
	_set_down(_room.grotto, 7.0, 0.0)
	await _wait(6.5)
	_check("on the floor, the tide drowns", _room.deaths == 1)
	await _start()
	_set_down(_room.grotto, 13.5, 1.7)
	await _wait(12.0)
	_check("on a rock, it does not", _room.deaths == 0)
	await _low_tide()
	_set_down(_room.grotto, 7.0, 0.0)
	Input.action_press("move_right")
	for i in 40:
		await physics_frame
	_release()
	for i in 180:    # under it, till it comes down
		await physics_frame
		if _room.deaths > 0:
			break
	_check("a bat kills (at %.1f)" % (_column() - GROTTO), _room.deaths == 1)
	await _start()
	var ledge := func() -> bool: return _room.cat.is_on_floor() and _height() > 3.0
	var hits := 0
	_room.grotto.bats.clear()
	for spot: Array in [[37.6, 1.7], [39.5, 0.0], [42.4, 0.4], [43.0, 0.0], [46.0, 0.0]]:
		for side: int in [-1, 1]:
			_set_down(_room.grotto, spot[0], spot[1])
			await _wait(0.1)
			hits += await _jump_and_see(side, ledge)
	_check("the ledge is out of reach with the tide out (%d ways up)" % hits, hits == 0)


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


# Seven bananas buy nothing, and what is picked up is kept.
func _the_bananas() -> void:
	await _start()
	var village: Node = _room.village
	for i in 7:
		village.taken[i] = true
	_set_down(village, 4.0, 0.0)
	await _wait(0.3)
	await _run_to(VILLAGE + 6.4)
	_check("seven bananas buy nothing", not village.found)
	_set_down(village, 21.0, -1.5)    # into the water
	await _wait(2.5)
	_check("drowned, the bananas are kept", _room.deaths == 1 and village.count() == 7)


# Geysers, the fall, the lava, the dragon: and after it, all is as before.
func _the_dangers_of_the_volcano() -> void:
	await _start()
	var volcano: Node = _room.volcano
	_set_down(volcano, 5.6, 0.0)
	for i in 600:
		if volcano.geyser_at(0) == 2:
			break
		await physics_frame
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		if _room.deaths > 0:
			break
	_release()
	_check("a geyser burns", _room.deaths == 1)
	await _start()
	_set_down(_room.volcano, 43.0, 4.5)
	await _wait(3.5)
	_check("the falling lava burns", _room.deaths == 1)
	await _start()
	_set_down(_room.volcano, 39.0, 3.0)
	await _wait(1.5)
	_check("the pool of lava kills", _room.deaths == 1)
	await _start()
	volcano = _room.volcano
	_set_down(volcano, 52.0, 6.5)
	await _wait(0.3)
	await _run_to(VOLCANO + 54.8)
	_check("the chest taken", volcano.carrying)
	for i in 600:
		await physics_frame
		if _room.deaths > 0:
			break
	_check("standing there, the dragon gets one", _room.deaths == 1)
	await _wait(2.5)
	_check("the chest is back, the dragon asleep, and one is before them (at %.1f)" % (_column() - VOLCANO),
		not volcano.carrying and _column() < VOLCANO + 53.5 and absf(_height() - 6.5) < 0.1)


func _trace() -> void:
	var room := _room
	var seen := 0
	while is_instance_valid(room) and room == _room and not room.done:
		if room.deaths > seen:
			seen = room.deaths
			var spot: Vector2 = room.cat.position
			print("       DEATH %d on %s at %.2f, %.2f v %s" % [seen, room.here.get_script().get_global_name(), spot.x / T - room.here.origin, (624 - spot.y) / T, room.cat.velocity])
		await physics_frame
