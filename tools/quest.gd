extends "res://tools/isles.gd"
## Plays level 12, the Captain's Treasure, in the game, by its keys, from the
## cannon on the cat's ship to the chest brought home: the cannon to the wreck, the
## mine cart to the cenote, the boat through its grottoes, the flying taxi to the
## village, through the temple to the chief, the airship to the professor's island,
## his notes, his buttons and his bunker, and the airship back. Then what can go
## wrong on each island, and that there is no other way round.
##
##   godot --headless --fixed-fps 60 --path . -s tools/quest.gd
##   godot --fixed-fps 60 --path . -s tools/quest.gd -- shots FOLDER

# The first column of each island (QuestLevel).
const WRECK := 24.0
const CENOTE := 131.0
const VILLAGE := 233.0
const LAB := 360.0


func _run() -> void:
	await process_frame
	_level_played = 12
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() > 1 and arguments[0] == "shots":
		_shots = arguments[1]

	await _the_start()
	await _the_quest()
	await _the_dangers_of_the_cenote()
	await _the_bananas()
	await _the_dangers_of_the_temple()
	await _the_dangers_of_the_professor()
	await _the_lock()
	await _the_ropes()
	await _the_ship_cannon()
	await _your_cannon()
	await _the_crabs_there()
	if _shots.is_empty():    # many jumps: too slow with a window to draw
		await _no_way_round()
	print("QUEST: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)


func _rig() -> Variant:
	return _room.here.rigging


func _cannons() -> Array:
	return [_room.wreck.cannon, _room.port.cannon]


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
	var coin := func(node: Node) -> bool:
		return node.get_script() != null and node.get_script().resource_path.ends_with("coin.gd")
	var there: int = _room.get_children().filter(coin).size()    # the taxi's
	for place: Node in _room.places:
		there += place.get_children().filter(coin).size()
	for i in _room.cart.track.coins().size():
		there += int(not _room.cart.counted.has(i))
	_check("%d coins to take, %d counted" % [there, _main._plan.coins.size()], there == _main._plan.coins.size())
	_check("aboard the ship", _room.here == _room.port and _room.cat.is_on_floor()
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


# The whole journey, one island after the other, without a death.
func _the_quest() -> void:
	await _start()
	_trace()
	await _picture("01_aboard")
	await _run_to(14.0)
	_check("in the cannon of the ship", _room.port.cannon.loaded != null)
	await _fire(1, 45.0, "02_shot_to_the_wreck")
	_check("on the beach of the wreck (at %.1f)" % _local(), _room.here == _room.wreck
		and _room.cat.is_on_floor() and _local() > 2.0 and _local() < 9.0)
	await _picture("03_the_beach")
	await _through_the_wreck()
	await _ride_the_cart()
	await _through_the_cenote()
	await _fly_the_taxi()
	await _round_the_village()
	await _through_the_temple()
	_check("the map is whole", _room.map_whole())
	await _fly("the airship", _room.airship, VILLAGE + _room.village.DOCK, "29_the_airship")
	_check("on the professor's island", _room.here == _room.lab and _room.cat.is_on_floor())
	await _the_professors_island()
	await _into_the_bunker()
	_check("home with the chest: done", _room.done and _main._finished)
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
	await _run_to(WRECK + 61.0)
	_check("through the cabin and down to the cart", _room.at_cart())
	await _picture("11_the_cart")


# Space to set off, a jump at each gap, down under what hangs.
func _ride_the_cart() -> void:
	await _tap("use")
	await _wait(0.3)
	_check("in the cart", _room.riding)
	await _tap("jump")
	var held := 0
	var bumps := -1
	var pictured := false
	for i in 1800:
		if not _room.riding:
			break
		var cart: RefCounted = _room.cart.cart
		var track: RefCounted = _room.cart.track
		bumps = _room.cart.bumps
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
		if cart.x > 26.0 * T and not pictured:
			pictured = true
			await _picture("12_under_the_sea")
		await physics_frame
	_release()
	await _wait(1.0)
	_check("the ride under the sea, without a miss", bumps == 0 and not _room.riding)
	_check("at the bottom of the cenote", _room.here == _room.cenote and _room.cat.is_on_floor()
		and absf(_deep() - 1.7) < 0.1)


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


# The boat through the grottoes, the gate's lever, the bats, the vines.
func _through_the_cenote() -> void:
	var cenote: Node = _room.cenote
	await _picture("20_the_cenote")
	await _jump_to(CENOTE + _boat())
	_check("in the boat", cenote.boat.aboard)
	for index in 3:
		await _row_to(cenote.STALACTITES[index] - 1.2)
		await _stalactite_over(index)
		if index == 1:
			await _picture("21_the_stalactites")
	await _row_to(31.9)
	_check("past the stalactites", cenote.boat.aboard and _room.deaths == 0)
	await _jump_to(CENOTE + 33.2)
	await _jump_to(CENOTE + 36.2)
	await _jump_to(CENOTE + 39.6)
	await _stand_at(CENOTE + 39.8)
	_check("up by the lever (%.1f up)" % _deep(), absf(_deep() - 5.9) < 0.1)
	await _picture("22_the_lever")
	await _tap("use")
	await _wait(1.5)
	_check("the gate goes up", cenote.gate_open)
	await _jump_to(CENOTE + 36.2)
	await _jump_to(CENOTE + 33.2)
	await _stand_at(CENOTE + maxf(_boat(), 32.2))    # the boat lies under the ledge
	await _tap("move_down")
	await _wait(1.0)
	_check("dropped back into the boat", cenote.boat.aboard)
	await _row_to(41.0)
	await _picture("23_through_the_gate")
	await _row_to(cenote.MOORINGS[2] + 0.5, true)
	_check("ducked under the bats", cenote.boat.aboard and _room.deaths == 0)
	await _jump_to(CENOTE + 62.0)
	_check("up on the ledge", absf(_deep() - 3.1) < 0.1)
	await _picture("24_the_last_well")
	await _catch(0, 1.0, CENOTE + 63.5)
	await _swing_on(1.0, 1)
	await _picture("24_on_the_vines")
	await _swing_on(1.0)
	_check("on the high ledge (%.1f up)" % _deep(), absf(_deep() - 7.5) < 0.1)
	await _run_to(CENOTE + 70.4)
	_check("the piece of the cenote", cenote.found)
	await _run_to(CENOTE + cenote.TAXI)
	_check("at the taxi", _room.taxi.within_reach(_room.cat))
	await _picture("25_the_taxi")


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
	_check("set down at the village", _room.here == _room.village and _room.cat.is_on_floor())
	_check("%d coins on the way, of %d" % [got, _room.TAXI_COINS.size()], got >= _room.TAXI_COINS.size() - 1)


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
	_took(7)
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
	_took(4)
	await _run_to(VILLAGE + 37.4)
	await _past(0, VILLAGE + 42.0, 1.0)
	await _jump_to(VILLAGE + 43.4)
	await _jump_to(VILLAGE + 45.4)
	_check("on the yard of the vines", absf(_height() - 3.7) < 0.1)
	await _catch(0, 1.0, VILLAGE + 46.5)
	await _swing_on(1.0, 1)
	await _swing_on(1.0)
	await _run_to(VILLAGE + 55.0)
	_took(6)
	await _tap("move_down")
	await _wait(1.5)


# Waits till the bat of the crypt stays high for a moment.
func _crypt_bat_up() -> void:
	var village: Node = _room.village
	for i in 600:
		var high := true
		for frame in 45:
			high = high and village.crypt_bat.spot_at(frame / 60.0).y < village.at(0.0, -2.2).y
		if high:
			return
		await physics_frame


# The loft and its lever, the ledge over the hole, the crypt, the gate, the chief.
func _through_the_temple() -> void:
	var village: Node = _room.village
	await _stand_at(VILLAGE + 61.5)
	await _picture("27_the_temple")
	await _run_to(VILLAGE + 68.5)
	await _jump_to(VILLAGE + 72.0)
	_check("in the temple, over the spikes", _room.deaths == 0 and absf(_height()) < 0.1 and _column() > VILLAGE + 71.3)
	await _stand_at(VILLAGE + 74.2)
	await _jump_to(VILLAGE + 76.5)
	await _stand_at(VILLAGE + 75.8)
	await _jump_to(VILLAGE + 73.5)
	await _stand_at(VILLAGE + 72.8)
	await _jump_to(VILLAGE + 70.5)
	_check("up in the loft", absf(_height() - 4.65) < 0.1)
	await _stand_at(VILLAGE + 68.4)
	_took(2)
	await _stand_at(VILLAGE + 66.0)
	await _picture("27_the_loft")
	await _tap("use")
	await _wait(1.0)
	_check("the lever lifts the stone gate", village.gate_open)
	await _tap("move_down")
	await _wait(1.2)
	await _run_to(VILLAGE + 68.5)
	await _jump_to(VILLAGE + 72.0)
	await _stand_at(VILLAGE + 78.6)
	await _jump_to(VILLAGE + 80.8)
	_took(5)
	await _picture("28_over_the_hole")
	await _tap("move_down")
	await _wait(1.0)
	_check("down in the crypt (%.1f)" % _height(), absf(_height() + 3.2) < 0.1)
	await _picture("28_the_crypt")
	await _stand_at(VILLAGE + 79.0)
	await _crypt_bat_up()
	await _stand_at(VILLAGE + 74.6)
	_took(3)
	_check("all eight", village.count() == 8)
	await _stand_at(VILLAGE + 75.8)
	await _crypt_bat_up()
	await _stand_at(VILLAGE + 85.0)
	await _jump_to(VILLAGE + 87.4)
	await _jump_to(VILLAGE + 89.4)
	_check("out of the crypt", absf(_height()) < 0.1 and _column() > VILLAGE + 88.8)
	await _run_to(VILLAGE + village.CHIEF)
	_check("the chief pays", village.found)
	await _picture("28_the_chief")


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


# The buttons in the order of the notes, the den below, the chest, the way home.
func _into_the_bunker() -> void:
	var lab: Node = _room.lab
	await _push(lab.code[0])
	await _push(lab.code[1])
	await _picture("35_the_buttons")
	await _push(lab.code[2])
	_check("the buttons open the bunker (%s)" % str(lab.code), lab.open)
	await _wait(1.0)
	await _stand_at(LAB + 92.9)
	await _stand_at(LAB + 94.8)
	_check("down in the den (%.1f)" % _height(), absf(_height() + 3.5) < 0.1)
	await _picture("36_the_den")
	await _stand_at(LAB + 95.6)
	await _saw_at(1, 97.5, -1.0)
	await _jump_to(LAB + 98.9)
	await _jet_over(2)
	await _run_to(LAB + lab.CHEST)
	_check("the chest", lab.carrying and _room.deaths == 0)
	await _wait(1.0)
	_check("the airship has come for one", _room.home.state == _room.home.Run.WAITING)
	await _picture("37_the_chest")
	await _take_lift(1, 104.8, 108.8)
	_check("up out of the den", absf(_height()) < 0.1)
	await _run_to(LAB + 110.2)
	_check("at the airship home", _room.home.within_reach(_room.cat))
	await _picture("38_the_airship_home")
	await _tap("use")
	await _wait(0.1)
	_check("aboard, with the chest", _room.home.state == _room.home.Run.FLYING)
	await _wait(_room.home.seconds * 0.3)
	await _picture("39_flying_home")
	await _wait(_room.home.seconds * 0.7 + 3.0)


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


# The water, the stalactites, the gate, the bats.
func _the_dangers_of_the_cenote() -> void:
	await _start()
	_set_down(_room.cenote, 14.0, 1.6)    # no boat under
	await _wait(1.5)
	_check("out of the boat, the water takes one", _room.deaths == 1)
	await _start()
	await _in_boat(16.0)
	await _wait(5.0)
	_check("a stalactite, waited under, falls on one", _room.deaths == 1)
	await _wait(2.0)
	_check("after it the boat waits at the last landing (at %.1f)" % _boat(), absf(_boat() - 5.9) < 0.2
		and _room.cat.is_on_floor())
	await _start()
	await _in_boat(40.0)
	Input.action_press("move_right")
	await _wait(3.0)
	_release()
	_check("the gate stops the boat (at %.1f)" % _boat(), _boat() < 42.7 and _room.deaths == 0)
	for duck: bool in [false, true]:
		await _start()
		_set_down(_room.cenote, 2.0, 1.7)
		_room.cenote._open_gate()
		await _wait(1.5)
		await _in_boat(44.6)
		await _row_to(56.0, duck)
		if duck:
			_check("ducked, one passes under them", _room.deaths == 0 and _boat() > 54.0)
		else:
			_check("sat up, the bats get one", _room.deaths == 1)


# Seven bananas buy nothing, and what is picked up is kept.
func _the_bananas() -> void:
	await _start()
	var village: Node = _room.village
	for i in 7:
		village.taken[i] = true
	_set_down(village, 93.5, 0.0)
	await _wait(0.3)
	await _run_to(VILLAGE + village.CHIEF)
	_check("seven bananas buy nothing", not village.found)
	_set_down(village, 21.0, -1.5)    # into the water
	await _wait(2.5)
	_check("drowned, the bananas are kept", _room.deaths == 1 and village.count() == 7)


# The spikes, the bat of the crypt, the gate that only the lever lifts.
func _the_dangers_of_the_temple() -> void:
	await _start()
	_set_down(_room.village, 70.2, 0.0)
	await _wait(3.5)
	_check("the spikes prick", _room.deaths == 1)
	await _start()
	_set_down(_room.village, 77.4, -3.2)
	await _wait(2.6)
	_check("the bat of the crypt bites", _room.deaths == 1)
	await _start()
	_set_down(_room.village, 88.9, 0.0)
	Input.action_press("move_right")
	await _wait(1.5)
	Input.action_press("jump")
	await _wait(1.0)
	_release()
	_check("the stone gate is shut without its lever (at %.1f)" % (_column() - VILLAGE),
		_column() < VILLAGE + 90.0)


# Steam, saw, ravine; the lock; and the chest, once had, is kept.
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

	_set_down(lab, 102.0, -3.5)
	await _wait(0.2)
	await _stand_at(LAB + lab.CHEST)
	_set_down(lab, 101.0, -3.5)
	await _wait(3.5)
	_check("scalded on the way out, the chest is kept", _room.deaths >= 1 and lab.carrying
		and _room.home.state == _room.home.Run.WAITING)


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
	_check("no way to the cart but through the cabin (%d ways round)" % hits, hits == 0)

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
