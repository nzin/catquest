extends SceneTree
## Plays level 10 by pressing its keys, map after map, to show that each can be
## finished:  godot --headless --fixed-fps 60 --path . -s tools/castle.gd -- 12
## It tries the spring, the cannon and the short cut of each map, then finds the
## two levers, crosses the drawbridge and opens the chest, waiting for the
## platforms and the fire balls as a player would.

const TILE := 96.0
const FALLS := 10    # deaths and misses, before giving up on a map
const ONE_WAY := ["spring", "cannon", "shortcut"]

var main: Node
var cat: Node
var castle: Node
var links: Array
var deaths := 0
var _dead := false
var _last := Vector2.ZERO    # where it was, alive, in tiles


func _initialize() -> void:
	_run()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var count := int(arguments[0]) if arguments.size() > 0 else 12
	var first := int(arguments[1]) if arguments.size() > 1 else 1
	await process_frame
	var failed := 0
	for seed_value in range(first, first + count):
		if not await _play(seed_value):
			failed += 1
	print("PLAYED %d maps, %d failures" % [count, failed])
	quit(1 if failed > 0 else 0)


func _play(seed_value: int) -> bool:
	load("res://scripts/settings.gd").difficulty = 0    # easy; nothing is saved
	load("res://scripts/main.gd")._next_seed = seed_value
	load("res://scripts/main.gd")._level = 10
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 3:
		await physics_frame
	main._menu.visible = false
	paused = false
	cat = main._cat
	castle = main._castle
	links = main._plan.castle.links
	deaths = 0
	_release()
	await _frames(2)
	await _press_once("jump")    # wake up
	while cat.state != cat.Mood.PLAYING:
		await physics_frame

	var trail := PackedStringArray()
	var ok := true

	# The links that go one way, or need the button: none is needed to finish.
	for link: Dictionary in links:
		if link.kind in ONE_WAY and not await _try(link):
			ok = false
			trail.append("%s from %d failed" % [link.kind, link.a])
	await _put(0)

	var frames := Engine.get_physics_frames()
	var falls := 0
	var crossed := 0
	while ok and not main._finished:
		_release()
		_dead = false
		var here: int = castle.island
		var what := ""
		var done := false
		var lever := _lever_left()
		if here == -2 or (lever.is_empty() and here == 1):
			what = "castle"
			done = await _finale()
		else:
			var goal: int = 1 if lever.is_empty() else lever.island
			if here == goal:
				what = "lever"
				done = await _pull(lever)
			else:
				var link := _next_link(here, goal)
				var up: bool = link.a == here
				what = "%s %s %d" % [link.kind, "from" if up else "back from", link.a]
				done = await _go(link, up)
				# It may have come down on a lift: step off it, onto the island.
				done = done and await _walk((castle.islands[link.b if up else link.a].x + 4.0) * TILE)
				# The castle looks before the cat moves: a frame more to see it land.
				await _frames(2)
				done = done and castle.island == (link.b if up else link.a)
				crossed += 1
		_release()
		if not done and OS.get_environment("TRACE") != "":
			print("  ", what, " at ", (cat.position / TILE).snapped(Vector2(0.01, 0.01)), " island ", castle.island,
				" bridge ", castle.bridge.down, " floor ", cat.is_on_floor(), " last ", _last)
		if not done:
			falls += 1
			trail.append("%s %s (%.1f, %.1f)" % [what, "died" if _dead else "missed",
				cat.position.x / TILE, (624.0 - cat.position.y) / TILE])
			while paused:
				await physics_frame
			if not _dead:
				cat.respawn(main._checkpoint)
			castle.reset()
			await _frames(20 + falls * 23)    # another moment of the beat
			ok = falls < FALLS
	var seconds := (Engine.get_physics_frames() - frames) / 60.0
	print("map %d: %s in %.0f s, %d links, %d deaths, %d/%d coins %s" % [seed_value,
		"finished" if ok else "FAILED", seconds, crossed, deaths, main._coins,
		main._plan.coins.size(), "" if trail.is_empty() else str(trail)])
	paused = false
	main.queue_free()
	await process_frame
	return ok


# --------------------------------------------------------------------- the web

# The first lever still to pull, or nothing.
func _lever_left() -> Dictionary:
	var levers: Array = main._plan.castle.levers
	for i in levers.size():
		if not castle.levers[i].done:
			return levers[i]
	return {}


# The link to take from here on a shortest way to the goal, both ways only.
func _next_link(from: int, goal: int) -> Dictionary:
	var toward := {goal: {}}
	var queue := [goal]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for link: Dictionary in links:
			if link.type != "two_way" or (link.a != at and link.b != at):
				continue
			var other: int = link.b if link.a == at else link.a
			if not toward.has(other):
				toward[other] = link
				queue.append(other)
	return toward[from]


func _say(step: String) -> void:
	if OS.get_environment("TRACE") != "":
		print("    ", step, " ", (Vector2(cat.position.x, 624.0 - cat.position.y) / TILE).snapped(Vector2(0.01, 0.01)),
			" floor ", cat.is_on_floor(), " gate ", castle.gate.lifted, " left ", castle.gate.left)


# Stands the cat on an island, as a checkpoint would.
func _put(i: int) -> void:
	_release()
	while paused:
		await physics_frame
	var island: Dictionary = castle.islands[i]
	var spot := Vector2((island.x + 3.0) * TILE, _floor(island.h))
	main._checkpoint = spot
	cat.respawn(spot)
	castle.reset()
	await _frames(20)


func _try(link: Dictionary) -> bool:
	await _put(link.a)
	_dead = false
	var a: Dictionary = castle.islands[link.a]
	var there := false
	match link.kind:
		"spring":
			var x: float = (a.x + (7.4 if link.side > 0 else 0.6)) * TILE
			there = await _fly(x, x)
		"cannon":
			var cannon: Node = castle.cannon
			if await _walk_until_held(cannon):
				Input.action_release("move_right")
				if await _wait(func() -> bool: return absf(cannon.angle - 35.0) < 1.5):
					Input.action_press("jump")
					await _frames(2)
					there = await _land((castle.islands[link.b].x + 4.0) * TILE)
		"shortcut":
			# From the button, through the portcullis before it comes down.
			there = await _walk((a.x + 1.5) * TILE)
			_say("button")
			there = there and await _walk((a.x + 7.6) * TILE)
			_say("through")
			there = there and await _across(link.by, a, true)
			_say("across by " + link.by)
	# It may have come down on a lift: step off it, onto the island.
	there = there and await _walk((castle.islands[link.b].x + 4.0) * TILE)
	_say("walked")
	await _frames(30)
	if OS.get_environment("TRACE") != "":
		print("  try ", link.kind, " from ", link.a, " ", a, " to ", link.b, " ", castle.islands[link.b],
			": moved ", there, " island ", castle.island, " last ", _last, " dead ", _dead)
	there = there and castle.island == link.b
	# And it does no harm to come back to the island it lands on.
	_release()
	while paused:
		await physics_frame
	return there


func _go(link: Dictionary, forward: bool) -> bool:
	var a: Dictionary = castle.islands[link.a]
	match link.kind:
		"lift", "ledges", "tower":
			return await _climb(link.kind, a) if forward else await _drop(link.kind, a)
	return await _across(link.kind, a, forward)


# Sideways from the island `a`, or back to it.
func _across(kind: String, a: Dictionary, forward: bool) -> bool:
	var start: float = a.x + 8.0    # of the air, in tiles
	var edge := (start if forward else start + 9.0) * TILE
	var way := 1.0 if forward else -1.0
	var at := func(tiles: float) -> float: return edge + way * tiles * TILE
	if not await _walk(at.call(-0.4)):
		return false
	match kind:
		"movers", "swing":
			var found: Array = castle.movers.filter(func(m: Node) -> bool:
				if kind == "swing":
					return m.data.kind == "swing" and absf(m.data.anchor.x - start - 4.5) < 0.1 \
						and absf(m.data.anchor.y - a.h - 4.2) < 0.1
				return m.data.kind == "slide" and absf(m.data.a.x - start - 0.25) < 0.1 and absf(m.data.a.y - a.h) < 0.1)
			var m: Node = found[0]
			var near := 0.8 if kind == "swing" else 0.5
			var far := 6.7 if kind == "swing" else 5.4    # a swing: near the top of it
			# Its end on the side the cat comes from, or goes to, in tiles from the edge.
			var back := func() -> float:
				return ((m.position.x if forward else m.position.x + m.width) - edge) * way / TILE
			var middle := func() -> float:
				return (m.position.x + m.width / 2 - edge) * way / TILE
			var ride := func() -> float: return m.position.x + m.width / 2
			var lead := func() -> float: return m.position.x + m.width * (0.5 + 0.15 * way)
			return await _wait(func() -> bool: return back.call() < near) \
				and await _hop(ride) and await _walk(lead) \
				and await _wait(func() -> bool:
					return middle.call() > far if kind == "swing" else back.call() > far) \
				and await _hop(at.call(10.0))
		"stones":
			return await _hop(at.call(2.0)) and await _hop(at.call(4.5)) \
				and await _hop(at.call(7.0)) and await _hop(at.call(10.0))
		"bridge":
			return await _walk(at.call(10.0))
		"fire":
			for jump: Array in [[0.9, 2.6, 3.4], [4.5, 6.1, 6.9], [8.1, 10.0, 10.0]]:
				var gap: float = at.call(jump[0])
				for ball: Node in castle.balls:
					if absf(ball.data.x * TILE - gap) < 40 and absf(ball.data.top - a.h - 2.6) < 0.1:
						if not (await _wait(func() -> bool: return ball.visible)
								and await _wait(func() -> bool: return not ball.visible)):
							return false
				if not (await _hop(at.call(jump[1])) and await _walk(at.call(jump[2]))):
					return false
			return true
	return false


func _climb(kind: String, a: Dictionary) -> bool:
	if kind == "lift":
		var x: float = a.x + (1.0 if a.cell.y == 0 else 4.5)
		var found: Array = castle.movers.filter(func(m: Node) -> bool:
			return m.data.kind == "slide" and absf(m.data.a.x - x) < 0.1 \
				and absf(m.data.a.y - a.h - 0.3) < 0.1)
		var lift: Node = found[0]
		var middle := (x + 1.25) * TILE
		return await _walk(middle) \
			and await _wait(func() -> bool: return lift.position.y > _floor(a.h + 0.45)) \
			and await _hop(middle) \
			and await _wait(func() -> bool: return lift.position.y < _floor(a.h + 4.45)) \
			and await _walk((a.x + 4.0) * TILE)

	var places: Array = [1.4, 3.9, 1.4, 3.9, 1.4]
	if kind == "ledges":
		places = [0.8, 2.6] if a.cell.y == 0 else [5.2, 3.6]
	var middles: Array = places.map(func(p: float) -> float: return (a.x + p + 0.9) * TILE)
	if not await _walk(middles[0]):
		return false
	for middle: float in middles:
		if not await _hop(middle):
			return false
	return await _hop(middles.back())    # straight up, through the island


# Down through the island above, and whatever is in the way, to `a`.
func _drop(kind: String, a: Dictionary) -> bool:
	var x: float = a.x + 4.0
	if kind == "lift":
		x = a.x + (5.0 if a.cell.y == 0 else 2.5)    # clear of the shaft
	if not await _walk(x * TILE):
		return false
	for i in 8:
		if cat.is_on_floor() and absf(cat.position.y - _floor(a.h)) < 4:
			return true
		await _press_once("move_down")
		var fell := false
		for frame in 200:
			fell = fell or not cat.is_on_floor()
			if not await _tick():
				return false
			if fell and cat.is_on_floor():
				break
	return cat.is_on_floor() and absf(cat.position.y - _floor(a.h)) < 4


func _pull(lever: Dictionary) -> bool:
	if not await _walk(lever.x * TILE):
		return false
	await _press_once("use")
	await _frames(40)    # the scratching
	return castle.levers[main._plan.castle.levers.find(lever)].done


# The drawbridge, the courtyard and the keep, from wherever a death left the cat.
func _finale() -> bool:
	var finale: Dictionary = main._plan.castle.finale
	var door: float = finale.x * TILE
	var keep: float = finale.keep * TILE
	var low := _floor(finale.h)
	if castle.island != -2:
		if not (await _walk(door - 0.6 * TILE)
				and await _wait(func() -> bool: return castle.bridge.down)
				and await _walk(door + 8.0 * TILE)):
			return false
	if cat.position.x < keep and absf(cat.position.y - low) < 4:
		for i in 900:    # run for the keep, hopping over the saws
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
			if cat.position.x > keep - 1.5 * TILE:
				break
		_release()
		if cat.position.x < keep - 1.5 * TILE:
			return false
	if absf(cat.position.y - low) < 4:
		if not (await _walk(keep + 0.8 * TILE)
				and await _fly(keep + 2.5 * TILE, keep + 6.5 * TILE)):
			return false
	var lift: Node = castle.movers.filter(func(m: Node) -> bool:
		return m.data.kind == "slide" and m.data.a.x * TILE > keep)[0]
	if cat.position.y > _floor(finale.h + 6):
		if not (await _walk(keep + 8.6 * TILE)
				and await _wait(func() -> bool: return absf(lift.position.y - _floor(finale.h + 3.8)) < 30)
				and await _hop(func() -> float: return lift.position.x + lift.width * 0.4)
				and await _wait(func() -> bool: return lift.position.y < _floor(finale.h + 6.9))
				and await _hop(keep + 14.5 * TILE)):
			return false
	return await _walk_to_chest(keep + 19.0 * TILE)


# --------------------------------------------------------------------- moves

func _floor(h: float) -> float:
	return 624.0 - h * TILE


func _release() -> void:
	for action in ["move_left", "move_right", "move_down", "jump", "use"]:
		Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _press_once(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await physics_frame


# One frame. False once the cat has died.
func _tick() -> bool:
	await physics_frame
	if paused and not _dead:
		_dead = true
		deaths += 1
		if OS.get_environment("TRACE") != "":
			print("  died last ", _last, " lava ", castle.lava_y / TILE, " balls ", castle.balls.filter(
				func(b: Node) -> bool: return absf(b.position.x - cat.position.x) < 2 * TILE).map(
				func(b: Node) -> Array: return [(b.position / TILE).snapped(Vector2(0.01, 0.01)), b.visible]),
				" cat ", (cat.position / TILE).snapped(Vector2(0.01, 0.01)), " v ", cat.velocity.round())
	if not _dead:
		_last = (cat.position / TILE).snapped(Vector2(0.01, 0.01))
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
