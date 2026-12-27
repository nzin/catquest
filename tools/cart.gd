extends SceneTree
## Checks the mine cart ride. First, without the game: every miss costs one bump,
## the ropes none, and how long there is to press Space at each gap, at several
## speeds; then mad key presses, which must never stop the cart. Then it rides the
## real scene by pressing the keys: with no miss, and touching nothing.
##
##   godot --headless --fixed-fps 60 --path . -s tools/cart.gd
##   godot --fixed-fps 60 --path . -s tools/cart.gd -- shots FOLDER [miss]

const DT := 1.0 / 60.0
const T := 96.0
const SPEEDS := [350.0, 550.0, 800.0]    # slowest, usual, fastest of the trial
const WINDOW := 0.15    # seconds to press Space in, at the least

var _cart: GDScript    # loaded late: they need the classes of the game
var _track: GDScript
var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_cart = load("res://scripts/cart.gd")
	_track = load("res://scripts/cart_track.gd")
	var arguments := OS.get_cmdline_user_args()

	if arguments.size() > 1 and arguments[0] == "shots":
		await _play(550.0, not arguments.has("miss"), arguments[1])
		quit(1 if _failures > 0 else 0)
		return

	for speed: float in SPEEDS:
		_check_hazards(speed)
	_check_mashing()
	for speed: float in SPEEDS:
		await _play(speed, true)
		await _play(speed, false)
	print("CART: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)


func _fail(what: String) -> void:
	_failures += 1
	print("FAILED ", what)


# ------------------------------------------------------------- the hazards

func _check_hazards(speed: float) -> void:
	for leg: RefCounted in _track.legs():
		_check_leg(leg, speed)


func _check_leg(track: RefCounted, speed: float) -> void:
	var windows := PackedStringArray()
	for i in track.gaps.size():
		var gap: Vector2 = track.gaps[i]
		var tiles := int((gap.y - gap.x) / T)
		var missed := _misses(track, speed, gap, INF, false)
		if missed != 1:
			_fail("gap %d without a hop costs %d bumps at %d" % [i, missed, speed])
		var window := _takeoffs(track, speed, gap).size() * DT
		windows.append("%d:%.2f" % [tiles, window])
		if window < WINDOW:
			_fail("gap %d at %d leaves %.2f s" % [i, speed, window])
	for beam: Vector2 in track.beams:
		if _misses(track, speed, beam, INF, false) != 1:
			_fail("beam at tile %d does not cost one bump at %d" % [beam.x / T, speed])
		if _misses(track, speed, beam, INF, true) != 0:
			_fail("beam at tile %d bumps a ducking cat at %d" % [beam.x / T, speed])
	for rope: Vector2 in track.ropes:
		if _misses(track, speed, rope, INF, false) != 0:
			_fail("the ropes at tile %d cost a bump at %d" % [rope.x / T, speed])
	print("speed %d, tiles of each gap and seconds to press Space: %s" % [speed, windows])


# The places a hop over the gap can start from without a bump.
func _takeoffs(track: RefCounted, speed: float, gap: Vector2) -> Array[float]:
	var found: Array[float] = []
	var at := gap.x - 600.0
	while at < gap.x + 150.0:
		if _misses(track, speed, gap, at, true) == 0:
			found.append(at)
		at += speed * DT
	return found


# Rides past one hazard, hopping at `takeoff` (INF: never). Returns the bumps.
func _misses(track: RefCounted, speed: float, hazard: Vector2, takeoff: float,
		ducks: bool) -> int:
	var cart: RefCounted = _cart.new(track, speed)
	var start := maxf(0.0, minf(takeoff, hazard.x) - 300.0)
	for gap: Vector2 in track.gaps:
		if gap.y <= hazard.x:
			start = maxf(start, gap.y + 50.0)    # past the gap before
	cart.place(start)
	var hopped := false
	var bumps := 0
	var steps := 0
	while (cart.x < hazard.y + 300.0 or not cart.grounded) and steps < 600:
		var jump: bool = not hopped and cart.x >= takeoff
		hopped = hopped or jump
		var events: PackedStringArray = cart.step(DT, jump, false,
			ducks and _low_ahead(track, cart.x))
		bumps += events.count("stumble") + events.count("bonk")
		steps += 1
	return bumps if steps < 600 else 99


# Keys pressed at random: the cart must always reach the end, never far below the
# rails.
func _check_mashing() -> void:
	var random := RandomNumberGenerator.new()
	var tracks: Array = _track.legs()
	var lowest := 0.0
	for round in 300:
		random.seed = round
		var track: RefCounted = tracks[round % tracks.size()]
		var cart: RefCounted = _cart.new(track, random.randf_range(SPEEDS[0], SPEEDS[-1]))
		var down := false
		var steps := 0
		while cart.x < track.end and steps < 60 * 120:
			if random.randf() < 0.05:
				down = not down
			cart.step(DT, random.randf() < 0.05, random.randf() < 0.05, down)
			lowest = maxf(lowest, cart.y - track.height(cart.x))
			steps += 1
		if cart.x < track.end:
			_fail("mashing %d is stuck at tile %.1f" % [round, cart.x / T])
	print("300 rides with mad key presses, never more than %d px below the rails" % lowest)
	if lowest > 40:
		_fail("the cart sinks %d px below the rails" % lowest)


func _low_ahead(track: RefCounted, x: float) -> bool:
	return (track.beams + track.ropes).any(func(low: Vector2) -> bool:
		return x + 90.0 > low.x and x - 32.0 < low.y)


# ------------------------------------------------------------- the real thing

# Rides the scene by its keys, hopping and ducking, or touching nothing.
func _play(speed: float, plays: bool, shots := "") -> void:
	load("res://scripts/settings.gd").difficulty = 0    # nothing is saved
	load("res://scripts/cart_trial.gd").cruise = speed
	var trial: Node = load("res://scenes/CartTrial.tscn").instantiate()
	root.add_child(trial)
	current_scene = trial
	var ride: Node = trial.ride
	var takeoffs: Array[float] = []
	var leg := -1
	var turns := 0
	var taken := 0
	var misses := 0
	for one: RefCounted in ride.tracks:
		misses += one.gaps.size() + one.beams.size()
	for i in 3:
		await physics_frame
	Input.action_press("jump")
	var held := 0
	var frames := 0
	var next := 0
	while ride.state != ride.Run.DONE and frames < 60 * 180:
		await physics_frame
		frames += 1
		held += 1
		if held == 20:
			Input.action_release("jump")
		if ride.leg != leg:
			leg = ride.leg
			turns += 1
			takeoffs.clear()
			next = 0
			for gap: Vector2 in ride.track.gaps:
				var found := _takeoffs(ride.track, speed, gap)
				takeoffs.append(found[found.size() / 2] if not found.is_empty() else gap.x)
		var x: float = ride.cart.x
		if plays and ride.state == ride.Run.ROLLING:
			if next < takeoffs.size() and x >= takeoffs[next]:
				Input.action_press("jump")
				held = 0
				next += 1
			if _low_ahead(ride.track, x):
				Input.action_press("move_down")
			else:
				Input.action_release("move_down")
		# A picture every few seconds, and at each drop.
		if not shots.is_empty() and (frames % 150 == 0 or (ride.state == ride.Run.SWITCHING
				and frames % 12 == 0)):
			taken += 1
			await _picture("%s/cart_%02d.png" % [shots, taken])

	if not shots.is_empty():
		for i in 40:
			await physics_frame
		await _picture("%s/cart_landed.png" % shots)
	Input.action_release("jump")
	Input.action_release("move_down")
	var done: bool = ride.state == ride.Run.DONE
	var expected: int = 0 if plays else misses
	var at: Vector2 = ride.where()
	print("ride at %d%s: %s in %.0f s, %d legs, %d bumps, %d/%d coins, landed at %s tiles" % [
		speed, "" if plays else " touching nothing", "out" if done else "STUCK",
		frames * DT, turns, ride.bumps, ride.coins_taken, ride.coins_total, (at / T).snapped(
		Vector2(0.1, 0.1))])
	if not done or ride.bumps != expected or turns != ride.tracks.size():
		_fail("the ride at %d, %d bumps for %d, last on leg %d at tile %.1f" % [speed,
			ride.bumps, expected, ride.leg, ride.cart.x / T])
	if at.distance_to(ride.landing()) > 8:
		_fail("it lands at %s, not at %s" % [at, ride.landing()])
	trial.queue_free()
	await process_frame


func _picture(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
