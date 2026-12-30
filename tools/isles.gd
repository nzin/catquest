extends SceneTree
## Plays the test of the Pirate Isles by its keys: the one way to each thing and
## on to the ship, the cannon at weak and strong aims, the monkeys, what goes
## wrong on the water; that no spot leaves the cat stuck, and that there is no
## other way round.
##
##   godot --headless --fixed-fps 60 --path . -s tools/isles.gd
##   godot --fixed-fps 60 --path . -s tools/isles.gd -- shots FOLDER

const T := 96.0
const SPRING := 0
const WINTER := 1

var _failures := 0
var _shots := ""
var _room: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() > 1 and arguments[0] == "shots":
		_shots = arguments[1]

	await _the_way()
	await _the_lianas()
	await _the_monkeys()
	await _the_cannon()
	await _the_cart()
	await _over_the_gate()
	await _the_gate()
	await _the_loose_raft()
	await _the_open_sea()
	await _with_nothing()
	await _no_other_way()
	await _the_treetops()
	print("ISLES: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)


# The cutlass; the ice, the lianas, the hut's cannon and the wheel; back through
# the gate for spring, the cart and the hook; the spyglass up in the trees; the
# snowflake, the raft, the anchor, the ship.
func _the_way() -> void:
	await _start()
	_check("the level starts in spring", _room.season == SPRING)
	await _picture("01_start")
	await _run_to(10.5)
	_check("through the gate: winter", _room.season == WINTER)
	await _run_to(_room.MOUTH)
	await _picture("02_snowed_in")
	await _tap("use")
	await _wait(1.0)
	_check("the tunnel is shut in winter", not _room.riding)

	await _run_to(30.0)
	await _jump_up()
	_check("the cutlass, up on the first island's hill", "cutlass" in _room.found)

	Input.action_press("move_right")    # just walking: no hop to catch a liana
	await _wait(2.0)
	_release()
	_check("the second island is a cliff from the ice (at %.1f, %.1f up)" % [_column(), _height()],
		_column() < 45.0 and _height() < 0.1)
	await _picture("03_the_cliff")
	await _catch(0, 1.0, 39.9)
	await _picture("03_on_a_liana")
	await _swing_on(-1.0, 1)
	await _picture("03_the_next_liana")
	await _swing_on(-1.0)
	_check("in the first hut (at %.1f, %.1f up)" % [_column(), _height()], absf(_height() - 4.4) < 0.1)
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

	# Home over the ice, and through the gate for spring.
	await _get_past_west(0, 46.0)
	await _down_the_cliff()
	_check("down the cliff, onto the ice", _height() < 0.1 and _room.season == WINTER)
	await _run_to(7.5)
	_check("back through the gate: spring", _room.season == SPRING)
	await _run_to(3.2)
	await _jump_to(5.0)
	await _jump_to(7.6)
	await _run_to(_room.MOUTH)
	_check("over the gate to the station, in spring", _room.season == SPRING)
	await _picture("07_tunnel_open")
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
	_check("the ship sails: done", _room.done)
	_check("nothing drowned, nothing caught", _room.deaths == 0)
	await _picture("11_sailing")


# Hanging as long as one likes, letting go, and coming back to the season it was.
func _the_lianas() -> void:
	await _start()
	_put(39.0, 0.0, WINTER)
	await _wait(0.5)
	await _catch(0, 1.0, 39.9)
	await _wait(1.0)
	_check("one hangs on as long as one likes", _room.hanging == _room.lianas[0])
	await _tap("move_down")
	await _wait(2.0)
	_check("letting go over the ice: no harm", _room.deaths == 0 and _height() < 0.1
		and _room.cat.is_on_floor())

	await _start()
	_put(85.0, 3.5, SPRING)
	await _wait(0.5)
	await _catch(2, -1.0, 84.8)
	await _tap("move_down")
	await _wait(2.0)
	_check("letting go by the ledge: down on the island", _room.deaths == 0 and _height() < 3.6
		and _room.cat.is_on_floor())

	# Drowned off the second island: back on it, the ice still there.
	await _start()
	_put(59.0, 0.0, WINTER)
	await _wait(0.5)
	await _into_the_sea()
	_check("drowned beyond the second island: back there, still winter",
		_room.deaths == 1 and _room.season == WINTER and _column() > 56.0 and _column() < 61.0)
	await _get_past_west(0, 46.0)
	await _down_the_cliff()
	_check("and the way home is still there", _room.deaths == 1 and _height() < 0.1
		and _column() < 45.0)


# A touch loses; a jump passes.
func _the_monkeys() -> void:
	for index in 3:
		await _start()
		var monkey: Node2D = _room.monkeys[index]
		var stretch: Vector3 = _room.MONKEYS[index]
		var near := stretch.x - 1.6
		_put(near, _room.height_at(floori(near)), SPRING)
		await _wait(0.5)
		Input.action_press("move_right")
		for i in 600:
			await physics_frame
			if _room.deaths > 0:
				break
		_release()
		_check("monkey %d: touching it loses" % index, _room.deaths == 1)
		await _picture("13_caught_%d" % index)
		await _wait(1.5)
		_check("monkey %d: and back, out of its reach" % index,
			_room.cat.is_on_floor() and not monkey.touches(Rect2(_room.cat.position - Vector2(28, 72),
				Vector2(56, 72))) and _column() < stretch.x)
		await _get_past(index, stretch.y + 1.0)
		_check("monkey %d: a jump gets past it" % index,
			_room.deaths == 1 and _column() > stretch.y)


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
		_put(cannon.position.x / T, 4.4, WINTER)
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
	_room.set_season(SPRING)    # walking there went through the gate
	await _wait(0.4)
	await _tap("use")
	_check("in the cart", _room.riding)
	await _ride("14")
	await _wait(1.2)
	_check("out on the other side", not _room.riding
		and absf(_room.cat.position.x - _room.EXIT * T) < 10)
	await _picture("14_z_east")
	_room.set_season(WINTER)
	await _wait(0.4)
	await _tap("use")
	await _wait(1.0)
	_check("no way back through the snow", not _room.riding)
	_room.set_season(SPRING)
	await _wait(0.4)
	await _tap("use")
	_check("in the cart again", _room.riding)
	await _ride("15")
	await _wait(1.2)
	_check("home on the first island", not _room.riding
		and absf(_room.cat.position.x - _room.MOUTH * T) < 10 and absf(_height()) < 0.1)
	await _tap("use")
	_check("and the cart can go again", _room.riding)


# Back over the ice, the tunnel is snowed in: round the gate, over its planks.
func _over_the_gate() -> void:
	await _start()
	await _run_to(_room.LAGOON.x + 3.0)
	await _run_to(_room.MOUTH)
	_check("home over the ice: still winter", _room.season == WINTER)
	await _run_to(7.5)
	_check("back through the gate: spring", _room.season == SPRING)
	await _run_to(3.2)
	await _jump_to(5.0)
	_check("on the first step", absf(_height() - 1.2) < 0.1)
	await _jump_to(7.6)
	_check("up on the planks", absf(_height() - 2.4) < 0.1)
	await _picture("12_over_the_gate")
	await _run_to(_room.MOUTH)
	_check("over the gate: still spring", _room.season == SPRING)


func _the_gate() -> void:
	await _start()
	await _run_to(11.0)
	_check("one way through: winter", _room.season == WINTER)
	await _run_to(7.0)
	_check("and back: spring", _room.season == SPRING)
	await _run_to(16.0)
	await _run_to(_room.LAGOON.x + 3.0)
	_check("winter again, and the lagoon holds", _room.season == WINTER and _room.deaths == 0)

	# In spring the lagoon is water.
	await _start()
	await _run_to(36.5)
	_room.set_season(SPRING)    # walking there went through the gate
	await _wait(0.4)
	await _into_the_sea()
	_check("walking into the lagoon in spring: a splash", _room.deaths == 1)


func _the_loose_raft() -> void:
	await _start_east()
	await _run_to(_room.SEA.x - 0.2)
	await _wait_for_raft(0.0, 0.5, -1.0)
	# A short hop, under the snowflake.
	Input.action_press("move_right")
	Input.action_press("jump")
	await _wait(0.02)
	Input.action_release("jump")
	await _wait(0.5)
	Input.action_release("move_right")
	await _wait(2.0)
	_check("a loose raft gives way", _room.deaths == 1)
	_check("back on the shore, in spring", _room.season == SPRING
		and _column() > 90.0 and _column() < _room.SEA.x)


func _the_open_sea() -> void:
	await _start_east()
	await _freeze_from_shore()
	_check("the snowflake brings winter in mid-jump", _room.season == WINTER)
	_check("and back to the shore", _room.deaths == 0 and _height() > -0.1)

	await _run_to(_room.BLOSSOM.x - 1.0)
	await _jump_to(_room.BLOSSOM.x + 1.0)
	_check("the blossom brings spring back", _room.season == SPRING)
	var was: float = _room.raft.along()
	await _wait(0.5)
	_check("and the raft drifts again", absf(_room.raft.along() - was) > 0.3)

	await _freeze_from_shore()
	await _into_the_sea()
	_check("the open sea never freezes", _room.deaths == 1)


# Over there with nothing, and home again for it: nothing is shut for good.
func _with_nothing() -> void:
	await _start_east()
	await _cross_the_sea()
	await _run_to(108.0)
	await _get_past(2, _room.PORT.y - 0.3)
	await _wait(0.6)
	_check("the ship stays for a cat with nothing", _room.sailing == 0.0
		and "cannot sail" in _room._message.text)
	await _picture("16_not_yet")
	await _get_past_west(2, 106.0)
	await _run_to(_room.SEA.y + 1.6)
	await _leap(_room.SEA.y + 0.05, _room.raft.x / T + 1.0)
	_check("back on the frozen raft", _on_raft())
	await _leap(_room.raft.x / T, _room.SEA.x - 1.5)
	_check("back on the island", _room.deaths == 0 and _height() > -0.1)



# Every way round that could be thought of, at every moment of the swinging: none
# may get there.
func _no_other_way() -> void:
	await _start()
	var on_second := func() -> bool:
		return _room.cat.is_on_floor() and _column() >= 45.0 and _column() < 61.0
	var in_first_hut := func() -> bool:
		return _room.cat.is_on_floor() and absf(_height() - 4.4) < 0.1 and _column() > 35.0 \
			and _column() < 41.0

	# In spring, from the first island: no liana, no hut, no cliff.
	var hits := 0
	for wait in 8:
		for takeoff: float in [36.2, 37.0, 37.8]:
			hits += await _attempt(takeoff, 0.0, SPRING, wait * 0.37, 1.0, -1,
				func() -> bool: return _room.hanging != null or on_second.call())
	_check("spring: the lagoon's lianas are out of reach (%d ways in)" % hits, hits == 0)
	hits = 0
	for takeoff: float in [29.6, 30.6, 31.4]:
		hits += await _attempt(takeoff, 4.5, SPRING, 0.0, 1.0, -1, in_first_hut)
	for takeoff: float in [30.0, 30.9, 33.0, 35.9, 37.5]:
		hits += await _attempt(takeoff, maxi(0, _room.height_at(floori(takeoff))), WINTER, 0.0,
			1.0, -1, func() -> bool: return in_first_hut.call() or on_second.call())
	_check("the hill and its ledge do not reach the hut (%d ways in)" % hits, hits == 0)

	# From the ice: the cliff is too high.
	hits = 0
	for takeoff: float in [42.0, 43.5, 44.2, 44.6]:
		for wait in 6:
			hits += await _attempt(takeoff, 0.0, WINTER, wait * 0.5, 1.0, -1, on_second)
	_check("from the ice, the cliff is not climbed (%d ways in)" % hits, hits == 0)

	# Off the lianas, and off the hut: not onto the cliff without the cannon.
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
	for takeoff: float in [37.0, 38.4, 39.9]:
		for wait in 10:
			# Straight off the deck, or by a liana and off again at once or later.
			for again: int in [-1, 1, 6, 14, 30]:
				var got := await _attempt(takeoff, 4.4, WINTER, wait * 0.3, 1.0, again, on_second)
				if got > 0:
					print("       deck %.1f, after %.1f s, again %d" % [takeoff, wait * 0.3, again])
				hits += got
	_check("nor from the hut's deck (%d ways in)" % hits, hits == 0)

	# The third island only by the cart, the port only by the raft.
	hits = 0
	for takeoff: float in [50.0, 55.9, 60.7]:
		hits += await _attempt(takeoff, _room.height_at(floori(takeoff)), WINTER, 0.0, 1.0, -1,
			func() -> bool: return _room.cat.is_on_floor() and _column() >= 68.0)
	_check("the strait is not crossed (%d ways in)" % hits, hits == 0)
	hits = 0
	for takeoff: float in [86.4, 92.8]:
		for season: int in [SPRING, WINTER]:
			hits += await _attempt(takeoff, 3.5 if takeoff < 87.0 else 0.0, season, 0.0, 1.0, -1,
				func() -> bool: return _room.cat.is_on_floor() and _column() >= 100.0)
	_check("nor the sea without the raft (%d ways in)" % hits, hits == 0)
	_room.queue_free()
	_room = null
	await process_frame


# The playground over the first island: each floor leads on, every coin up there
# can be had, and none of it leads to the hut.
func _the_treetops() -> void:
	await _start()
	var coins: Array = _room.get_children().filter(func(node: Node) -> bool:
		return node.get_script() != null and node.get_script().resource_path.ends_with("coin.gd") \
			and _room.TREE_COINS.any(func(spot: Vector2) -> bool:
				return node.position.distance_to(_room._at(spot.x, spot.y)) < 2))

	var floors := [["the gate's planks", [10.2, 10.9, 11.3], 2.4, "board 12"],
		["the first board", [12.8, 13.4, 14.2], 4.0, "swing"],
		["the swinging platform", [], 0.0, "board 20"],
		["the springboard's board", [21.1, 21.9, 22.8], 6.0, "board 27"],
		["the last board", [27.7, 29.0, 29.8], 7.0, ""]]
	var in_hut := false
	for floor_at: Array in floors:
		var seen := {}
		for wait in 8:
			for way: int in [-1, 0, 1]:
				for keep: int in [14, 30, 500]:
					for spot: float in floor_at[1]:
						_put(spot, floor_at[2], SPRING, true)
						await _wait(0.05 + wait * 0.43)
						seen[await _go(way, keep)] = true
					if (floor_at[1] as Array).is_empty():    # riding the swing
						_put(1.0, 0.0, SPRING, true)
						await _wait(0.05 + wait * 0.45)
						_room.cat.respawn(_room.swinging.position
							+ Vector2(_room.swinging.width / 2, -4), false)
						await _wait(0.2)
						seen[await _go(way, keep)] = true
		if floor_at[3] != "":
			_check("%s leads on" % floor_at[0], seen.has(floor_at[3]))
		in_hut = in_hut or seen.has("hut")
	for step in 30:
		for way: int in [-1, 1]:
			_put(30.0, 3.0, SPRING, true)
			await _wait(0.05)
			_room.hanging = _room.lianas[4]
			_room._grip = _room.hanging.length
			_room.call("_cling", way > 0)
			await _wait(step * 0.1 + 0.02)
			in_hut = in_hut or await _go(way, 500) == "hut"
	var left := coins.filter(func(coin: Variant) -> bool:
		return is_instance_valid(coin) and not coin._taken)
	_check("every coin of the treetops can be had (%d of %d)" % [coins.size() - left.size(),
		coins.size()], coins.size() == _room.TREE_COINS.size() and left.is_empty())
	_check("the treetops do not lead to the hut", not in_hut)


# Runs `way` and jumps, letting go of the arrow after `keep` frames: where that
# ends, on a floor or a liana.
func _go(way: int, keep: int) -> String:
	var from: Node = _room.hanging
	var key := "move_right" if way > 0 else "move_left"
	if way != 0:
		Input.action_press(key)
	Input.action_press("jump")
	var at := "air"
	for i in 220:
		await physics_frame
		if i == keep:
			Input.action_release(key)
		if _room.hanging != null and _room.hanging != from:
			at = "liana"
			break
		if _room.hanging == null and i > 12 and _room.cat.is_on_floor():
			at = _floor_name()
			break
	_release()
	return at


func _floor_name() -> String:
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
func _attempt(column: float, height: float, season: int, wait: float, side: float, again: int,
		there: Callable) -> int:
	_put(column, height, season, true)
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
	_put(30.0, 3.0, WINTER, true)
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
func _put(column: float, height: float, season: int, shut := false) -> void:
	_release()
	for cannon: Node2D in _room.cannons:
		cannon.reset()
		if shut:    # the right way is not tried
			cannon.set("_rest", 1000000.0)
	_room.hanging = null
	_room.set("_sunk", 0.0)
	_room.set("_shot", false)
	_room.set_season(season)
	_room.cat.respawn(_room._at(column, height), false)
	_room._last_x = _room.cat.position.x


# Helpers.

# Off the near shore when the raft is rightly placed, through the snowflake,
# onto the raft, and from there to the far rock.
func _cross_the_sea() -> void:
	await _run_to(_room.SEA.x - 1.6)
	# Running up and jumping takes the raft on by 1.1 tiles before it freezes.
	await _wait_for_raft(1.4, 1.8, 1.0)
	await _picture("07_drifting")
	Input.action_press("move_right")
	for i in 120:
		await physics_frame
		if _room.cat.position.x >= (_room.SEA.x + 0.05) * T:
			break
	Input.action_press("jump")
	for i in 120:
		await physics_frame
		if _room.cat.position.x >= _room.raft.x + 0.7 * T:
			Input.action_release("move_right")
		if i == 24:
			await _picture("08_frozen_in_mid_jump")
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	await _wait(0.4)
	_check("on the frozen raft (at %.1f)" % _room.raft.along(), _on_raft())
	await _picture("09_on_the_raft")
	await _leap(_room.raft.x / T + _room.RAFT_WIDE, _room.SEA.y + 1.5)
	_check("on the far rock", _height() > -0.1 and _room.cat.position.x > _room.SEA.y * T - 10)


# Run towards `to`, jumping when past `takeoff`.
func _leap(takeoff: float, to: float) -> void:
	var side := signf(to * T - _room.cat.position.x)
	var key := "move_right" if side > 0 else "move_left"
	Input.action_press(key)
	for i in 120:
		if (takeoff * T - _room.cat.position.x) * side <= 0:
			break
		await physics_frame
	Input.action_press("jump")
	for i in 120:
		await physics_frame
		if (to * T - _room.cat.position.x) * side <= 0:
			Input.action_release(key)
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	await _wait(0.4)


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


# Jump from the shore through the snowflake, and steer back.
func _freeze_from_shore() -> void:
	await _run_to(_room.SEA.x - 0.4)
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 90:
		await physics_frame
		if _room.season == WINTER:
			Input.action_release("move_right")
			Input.action_press("move_left")
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	await _wait(0.6)


func _wait_for_raft(low: float, high: float, way: float) -> void:
	for i in 1200:
		var along: float = _room.raft.along()
		if along >= low and along <= high and _room.raft.way() == way:
			return
		await physics_frame
	_check("the raft comes by", false)


# Sets off, hops the gaps and ducks. The view must follow without a jump.
func _ride(pictures: String) -> void:
	await _wait(0.3)
	var camera: Camera2D = _room._camera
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


func _start() -> void:
	if _room != null:
		_room.queue_free()
		await process_frame
	_release()
	_room = load("res://scenes/IslesTrial.tscn").instantiate()
	root.add_child(_room)
	current_scene = _room
	await _wait(2.0)    # the cat wakes up


func _start_east() -> void:
	await _start()
	_room.start_east()
	await _wait(0.5)


func _column() -> float:
	return _room.cat.position.x / T


# Would a jump now, going `speed`, take the hands within reach of the liana?
func _would_catch(liana: Node2D, speed: Vector2) -> bool:
	var from: Vector2 = _room.cat.position + Vector2(0, -_room.HANG)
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
	var liana: Node2D = _room.lianas[index]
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
		if _room.hanging == liana or (i > 10 and _room.cat.is_on_floor()):
			break
	_release()
	_check("caught liana %d" % index, _room.hanging == liana)
	await _wait(0.4)


# Waits for the swing and jumps off it: on to liana `next`, or else forward onto
# a floor.
func _swing_on(side: float, next := -1) -> void:
	var liana: Node2D = _room.hanging
	if liana == null:
		_check("hanging, to swing on", false)
		return
	for i in 900:
		var swing: Vector2 = liana.velocity()
		var off := Vector2(side * _room.LEAP.x + swing.x * 0.6,
			_room.LEAP.y + minf(swing.y, 0.0) * 0.3)
		var forward: bool = liana.angle() * side > 0.12 and swing.x * side > 0
		if forward and (next < 0 or _would_catch(_room.lianas[next], off)):
			break
		await physics_frame
	var key := "move_right" if side > 0 else "move_left"
	var deaths: int = _room.deaths
	Input.action_press(key)
	Input.action_press("jump")
	for i in 150:
		await physics_frame
		if (next >= 0 and _room.hanging == _room.lianas[next]) or _room.deaths > deaths \
				or (i > 10 and _room.cat.is_on_floor()):
			break
	_release()
	if next >= 0:
		_check("on to liana %d" % next, _room.hanging == _room.lianas[next])
	await _wait(0.3)


# West off the cliff: a liana may catch the cat on the way down.
func _down_the_cliff() -> void:
	await _run_to(42.0)
	if _room.hanging != null:
		await _tap("move_down")
	await _wait(0.8)
	await _run_to(42.0)


# East to `to`, over the monkey on the way.
func _get_past(index: int, to: float) -> void:
	await _past(index, to, 1.0)


func _get_past_west(index: int, to: float) -> void:
	await _past(index, to, -1.0)


# Walks up to the monkey's stretch, waits for it to come near, and jumps it.
func _past(index: int, to: float, side: float) -> void:
	var monkey: Node2D = _room.monkeys[index]
	var stretch: Vector3 = _room.MONKEYS[index]
	var near := stretch.x if side > 0 else stretch.y
	await _run_to(near - side * 1.4)
	for i in 900:    # till it stands at our end
		if absf(monkey.position.x / T - near) < 0.05:
			break
		await physics_frame
	var key := "move_right" if side > 0 else "move_left"
	Input.action_press(key)
	Input.action_press("jump")
	for i in 90:
		await physics_frame
		if i > 10 and _room.cat.is_on_floor():
			break
	_release()
	await _run_to(to)


func _height() -> float:
	return (Art.GROUND_Y - _room.cat.position.y) / T


func _on_raft() -> bool:
	var at: float = _room.cat.position.x
	return _room.cat.is_on_floor() and at > _room.raft.x - 30 \
		and at < _room.raft.x + _room.RAFT_WIDE * T + 30 \
		and absf(_height() - _room.RAFT_TOP) < 0.1


# Walks to `column`, jumping up the steps of the land on the way. Stops short in
# a cannon.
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
		if held < -10 and _room.cat.is_on_floor() and _room.cat.is_on_wall():
			Input.action_press("jump")
			held = 15
	_release()
	await _wait(0.4)


# Waits for the barrel to come by `aim`, fires, and lands.
func _fire(index: int, aim: float, picture: String) -> void:
	var cannon: Node2D = _room.cannons[index]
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
	paused = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, name])
	paused = false
