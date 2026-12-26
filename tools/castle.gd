extends SceneTree
## Plays level 9 by pressing its keys, map after map, to show that each can be
## finished:  godot --headless --fixed-fps 60 --path . -s tools/castle.gd -- 6
## It knows where each section starts and what is in it, and it waits for the
## platforms and the fire balls as a player would.

const TILE := 96.0
const TRIES := 6    # of each section, before giving up on a map

var main: Node
var cat: Node
var castle: Node
var deaths := 0
var _dead := false
var _where := Vector2.ZERO    # in tiles from the start of the section, h up
var _origin := Vector2.ZERO


func _initialize() -> void:
	_run()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var count := int(arguments[0]) if arguments.size() > 0 else 6
	await process_frame
	var failed := 0
	for seed_value in range(1, count + 1):
		if not await _play(seed_value):
			failed += 1
	print("PLAYED %d maps, %d failures" % [count, failed])
	quit(1 if failed > 0 else 0)


func _play(seed_value: int) -> bool:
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
	castle = main._castle
	deaths = 0
	_release()
	await _frames(2)
	await _press_once("jump")    # wake up
	while cat.state != cat.Mood.PLAYING:
		await physics_frame

	var frames := Engine.get_physics_frames()
	var trail := PackedStringArray()
	var ok := true
	for section: Dictionary in castle.sections:
		var done := false
		for attempt in TRIES:
			_origin = Vector2(section.x * TILE, 624.0 - section.h * TILE)
			_dead = false
			done = await _section(section, attempt)
			_release()
			if done:
				break
			# Back to where the section starts, as after a death there.
			var died := await _recover(section)
			trail.append("%s%s at %s" % [section.name, " died" if died else " lost",
				_where.snapped(Vector2(0.1, 0.1))])
		if not done:
			ok = false
			break
	if ok:
		await _frames(60)
		ok = main._finished
	var seconds := (Engine.get_physics_frames() - frames) / 60.0
	print("map %d: %s in %.0f s, %d deaths, %d/%d coins %s" % [seed_value,
		"finished" if ok else "FAILED", seconds, deaths, main._coins, main._plan.coins.size(),
		"" if trail.is_empty() else str(trail)])
	paused = false
	main.queue_free()
	await process_frame
	return ok


# --------------------------------------------------------------------- moves

func _release() -> void:
	for action in ["move_left", "move_right", "jump", "use"]:
		Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _press_once(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await physics_frame


# One frame. False once the cat has died in this section.
func _tick() -> bool:
	await physics_frame
	if paused and not _dead:
		_dead = true
		deaths += 1
	if not _dead:
		_where = Vector2(cat.position.x - _origin.x, _origin.y - cat.position.y) / TILE
	return not _dead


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


func _wait(ready: Callable, limit := 900) -> bool:
	for i in limit:
		if ready.call():
			return true
		if not await _tick():
			return false
	return false


# Walk to a place, given in pixels, or by a function for one that moves.
func _walk(to: Variant) -> bool:
	for i in 600:
		var target: float = to.call() if to is Callable else to
		if absf(cat.position.x - target) < 10 and cat.is_on_floor():
			Input.action_release("move_left")
			Input.action_release("move_right")
			return true
		_steer(target)
		if not await _tick():
			return false
	return false


# Jump, steering for the target, until standing again.
func _hop(to: Variant) -> bool:
	# A frame with the key up, or the game does not see it pressed again.
	Input.action_release("jump")
	if not await _tick():
		return false
	Input.action_press("jump")
	_steer(to.call() if to is Callable else to)
	if not await _tick() or not await _tick():
		return false
	return await _land(to)


# Steer for the target until the cat lands.
func _land(to: Variant) -> bool:
	var left := false
	for i in 400:
		if not cat.held:
			_steer(to.call() if to is Callable else to)
		left = left or not cat.is_on_floor()
		if not await _tick():
			return false
		if left and cat.is_on_floor():
			_release()
			return true
	return false


# Back to the start of the section: it is where a player would try again from.
func _recover(section: Dictionary) -> bool:
	var died := _dead
	while paused:
		await physics_frame
	var start := Vector2((section.x - 0.8) * TILE, 624.0 - section.h * TILE)
	cat.respawn(start)
	main._checkpoint = start
	castle.reset()
	await _frames(20)
	return died


# ------------------------------------------------------------------- sections

func _section(section: Dictionary, attempt: int) -> bool:
	var x: float = section.x * TILE
	var y: float = 624.0 - section.h * TILE
	var at := func(tiles: float) -> float: return x + tiles * TILE
	var up := func(tiles: float) -> float: return y - tiles * TILE
	# A moving platform near here, counted from the left.
	var movers: Array = castle.movers.filter(func(m: Node) -> bool:
		var from: float = m.data.a.x if m.data.kind == "slide" else m.data.anchor.x
		return from * TILE >= x and from * TILE < x + 20 * TILE)
	movers.sort_custom(func(a: Node, b: Node) -> bool: return a.position.x < b.position.x)
	var on := func(m: Node, share: float) -> Callable:
		return func() -> float: return m.position.x + m.width * share
	if attempt > 0:
		await _frames(attempt * 23)    # another moment of the beat

	match section.name:
		"movers":
			var one: Node = movers[0] if movers[0].data.a.x * TILE < at.call(8) else movers[1]
			var two: Node = movers[1] if one == movers[0] else movers[0]
			return await _walk(at.call(-0.4)) \
				and await _wait(func() -> bool: return one.position.x < at.call(0.7)) \
				and await _hop(on.call(one, 0.5)) \
				and await _walk(on.call(one, 0.8)) \
				and await _wait(func() -> bool:
					return one.position.x > at.call(5.5) and two.position.x < at.call(10.6)) \
				and await _hop(on.call(two, 0.4)) \
				and await _walk(on.call(two, 0.8)) \
				and await _wait(func() -> bool: return two.position.x > at.call(14.6)) \
				and await _hop(at.call(20.0))
		"lifts":
			var one: Node = movers[0]
			var two: Node = movers[1]
			return await _walk(at.call(-0.4)) \
				and await _wait(func() -> bool: return one.position.y > up.call(0.2)) \
				and await _hop(on.call(one, 0.5)) \
				and await _wait(func() -> bool: return one.position.y < up.call(4.8)) \
				and await _hop(at.call(6.0)) \
				and await _walk(at.call(8.6)) \
				and await _wait(func() -> bool: return absf(two.position.y - up.call(4.3)) < 30) \
				and await _hop(on.call(two, 0.4)) \
				and await _wait(func() -> bool: return two.position.y < up.call(7.8)) \
				and await _hop(at.call(15.5))
		"springs":
			return await _walk(at.call(-0.4)) and await _hop(at.call(1.8)) \
				and await _fly(at.call(3.5), at.call(8.0)) \
				and await _fly(at.call(11.0), at.call(19.0))
		"swings":
			var one: Node = movers[0] if movers[0].data.anchor.x * TILE < at.call(8) else movers[1]
			var two: Node = movers[1] if one == movers[0] else movers[0]
			return await _walk(at.call(-0.4)) \
				and await _wait(func() -> bool: return one.position.x < at.call(0.8)) \
				and await _hop(on.call(one, 0.5)) \
				and await _walk(on.call(one, 0.8)) \
				and await _wait(func() -> bool:
					return one.position.x > at.call(5.6) and two.position.x < at.call(9.4)) \
				and await _hop(on.call(two, 0.35)) \
				and await _walk(on.call(two, 0.8)) \
				and await _wait(func() -> bool: return two.position.x > at.call(14.2)) \
				and await _hop(at.call(19.0))
		"stones":
			var ball: Node = castle.balls.filter(func(b: Node) -> bool:
				return b.data.x * TILE > x and b.data.x * TILE < x + 6 * TILE)[0]
			return await _walk(at.call(-0.5)) \
				and await _wait(func() -> bool: return ball.visible) \
				and await _wait(func() -> bool: return not ball.visible) \
				and await _hop(at.call(2.3)) and await _hop(at.call(5.8)) \
				and await _hop(at.call(9.3)) and await _hop(at.call(12.8)) \
				and await _hop(at.call(16.5))
		"cannon":
			var cannon: Node = castle.cannon
			if not (await _walk(at.call(-0.4)) and await _hop(at.call(1.8))
					and await _walk_until_held(cannon)):
				return false
			Input.action_release("move_right")
			if not await _wait(func() -> bool: return absf(cannon.angle - 45.0 - attempt * 3) < 1.5):
				return false
			Input.action_press("jump")
			await _frames(2)
			return await _land(at.call(17.0))
		"tower":
			var ball: Node = castle.balls.filter(func(b: Node) -> bool:
				return b.data.x * TILE > x + 8 * TILE and b.data.x * TILE < x + 16 * TILE)[0]
			return await _walk(at.call(4.6)) \
				and await _hop(at.call(7.0)) \
				and await _walk(at.call(6.4)) and await _hop(at.call(4.2)) \
				and await _walk(at.call(4.6)) and await _hop(at.call(6.8)) \
				and await _walk(at.call(6.4)) and await _hop(at.call(4.2)) \
				and await _walk(at.call(4.6)) and await _hop(at.call(7.0)) \
				and await _hop(at.call(9.4)) \
				and await _walk(at.call(10.4)) \
				and await _wait(func() -> bool: return ball.visible) \
				and await _wait(func() -> bool: return not ball.visible) \
				and await _walk(at.call(17.5))
		"drawbridge":
			var lift: Node = movers[0]
			if not (await _walk(at.call(5.0))
					and await _wait(func() -> bool: return lift.position.y > up.call(0.5))
					and await _hop(on.call(lift, 0.5))
					and await _wait(func() -> bool: return lift.position.y < up.call(4.4))
					and await _hop(at.call(4.0))
					and await _walk(at.call(3.0))):
				return false
			await _press_once("use")
			await _frames(40)    # the scratching
			return castle.lever.done \
				and await _walk(at.call(5.6)) \
				and await _wait(func() -> bool: return castle.bridge.down) \
				and await _walk(at.call(19.0))
		"courtyard":
			if not await _walk(at.call(3.5)):
				return false
			for i in 600:    # run for the gate, hopping over the saws
				Input.action_press("move_right")
				var close: bool = castle.saws.any(func(s: Node) -> bool:
					var ahead: float = s.position.x - cat.position.x
					return ahead > 60 and ahead < 125)
				if close and cat.is_on_floor():
					Input.action_press("jump")
				elif cat.is_on_floor():
					Input.action_release("jump")
				if not await _tick():
					return false
				if cat.position.x > at.call(22.0):
					break
			Input.action_release("move_right")
			return cat.position.x > at.call(22.0)
		"keep":
			var lift: Node = movers[0]
			return await _walk(at.call(0.8)) \
				and await _fly(at.call(2.5), at.call(6.5)) \
				and await _walk(at.call(8.6)) \
				and await _wait(func() -> bool: return absf(lift.position.y - up.call(3.8)) < 30) \
				and await _hop(on.call(lift, 0.4)) \
				and await _wait(func() -> bool: return lift.position.y < up.call(6.9)) \
				and await _hop(at.call(14.5)) \
				and await _walk_to_chest(at.call(19.0))
	return false


# Walk onto a spring and steer for the target while in the air.
func _fly(spring: float, to: float) -> bool:
	for i in 300:
		_steer(spring, 2.0)
		if not await _tick():
			return false
		if cat.velocity.y < -900:
			break
	for i in 300:
		# Braking only when past the target: a blue spring's flight keeps going.
		_steer(to, 40.0)
		if not await _tick():
			return false
		if cat.is_on_floor():
			_release()
			return true
	return false


func _walk_until_held(cannon: Node) -> bool:
	for i in 300:
		if cat.held:
			return true
		_steer(cannon.position.x, 2.0)
		if not await _tick():
			return false
	return false


func _walk_to_chest(to: float) -> bool:
	for i in 300:
		if main._finished:
			return true
		_steer(to)
		if not await _tick():
			return false
	return false
