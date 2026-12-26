extends SceneTree
## Makes and verifies the list of generated rooms of levels 6 to 8
## (scripts/cave_seeds.gd).
##
##   godot --headless --path . -s tools/rooms.gd -- build
##       draws rooms, keeps those CaveCheck passes, writes the list
##   godot --headless --fixed-fps 60 --path . -s tools/rooms.gd -- play [part parts]
##       loads the listed rooms in the game and does, with the game's own
##       controls, every journey the check found. `part parts`: one share only.
##
## "make rooms" does both, "make check-rooms" the second: run it after touching
## the cat, the cave, the check or the rules of the rooms.
##
## Icicles are switched off while playing: the rules of the rooms leave floor to
## wait on before each one. Everything else moves as in the game.

const LIST := "res://scripts/cave_seeds.gd"
const PER_KIND := 200      # rooms to list of each kind, if there are that many
const TRIES := 3000        # numbers tried for each
const ROOMS_AT_ONCE := 8   # in one map
const T := 96.0
const PLAYING := 2         # Cat.Mood.PLAYING

var Maker: GDScript
var Check: GDScript
var main: Node
var cat: Node
var cave: Node
var died := false


func _initialize() -> void:
	Maker = load("res://scripts/cave_room_maker.gd")
	Check = load("res://scripts/cave_check.gd")
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() > 0 and arguments[0] == "build":
		_build()
		quit()
	elif arguments.size() > 0 and arguments[0] == "play":
		var part := int(arguments[1]) if arguments.size() > 2 else 0
		var parts := int(arguments[2]) if arguments.size() > 2 else 1
		_play(part, parts)
	else:
		printerr("Say what to do: -- build, or -- play")
		quit(1)


# ---------------------------------------------------------------------- build

func _build() -> void:
	var text := "class_name CaveSeeds\n" \
		+ "## Written by tools/rooms.gd (make rooms): do not edit. The numbers from which\n" \
		+ "## CaveRoomMaker draws the rooms of levels 6 to 8, each one checked and played\n" \
		+ "## through in the game.\n\nconst SEEDS := {\n"
	for kind: String in Maker.POOL + Maker.KEY_KINDS + Maker.MAZE_KINDS + [Maker.MAZE_PLATE]:
		var seeds: Array[int] = []
		var seen := {}
		var refused := 0
		for seed_value in range(1, TRIES + 1):
			var room: Array = Maker.draw(kind, seed_value)
			var key := "\n".join(room)
			if room.is_empty() or seen.has(key):
				continue
			seen[key] = true
			if Maker.passes(room):
				seeds.append(seed_value)
				if seeds.size() == PER_KIND:
					break
			else:
				refused += 1
		print("%-10s %3d rooms listed, %d refused by the check" % [kind, seeds.size(), refused])
		text += "\t\"%s\": [\n" % kind
		for i in range(0, seeds.size(), 16):
			text += "\t\t%s,\n" % ", ".join(seeds.slice(i, i + 16).map(str))
		text += "\t],\n"
	text += "}\n"
	FileAccess.open(LIST, FileAccess.WRITE).store_string(text)


# ----------------------------------------------------------------------- play

func _play(part: int, parts: int) -> void:
	var list: Dictionary = load(LIST).get_script_constant_map().SEEDS
	var rooms: Array = []    # [kind, number]
	for kind: String in list:
		for seed_value: int in list[kind]:
			rooms.append([kind, seed_value])
	rooms = range(part, rooms.size(), parts).map(func(i: int) -> Array: return rooms[i])

	var trips := 0
	var failed := 0
	for start in range(0, rooms.size(), ROOMS_AT_ONCE):
		var batch := rooms.slice(start, start + ROOMS_AT_ONCE)
		await _load_map(batch.map(func(r: Array) -> Array: return Maker.draw(r[0], r[1])))
		for i in batch.size():
			var result: Array = await _play_room(2 + i)    # after the start and the lever
			trips += result[0]
			if result[1] != "":
				failed += 1
				print("FAILED %s %d: %s" % [batch[i][0], batch[i][1], result[1]])
		main.queue_free()
		await process_frame
		if (start / ROOMS_AT_ONCE) % 10 == 9:
			print("... %d of %d rooms" % [start + batch.size(), rooms.size()])
	print("PLAYED %d rooms, %d journeys, %d rooms failed" % [rooms.size(), trips, failed])
	quit(1 if failed else 0)


# Starts level 6 with these rooms in it.
func _load_map(rooms: Array) -> void:
	load("res://scripts/cave_generator.gd").test_rooms = rooms
	load("res://scripts/main.gd")._level = 6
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


# Does every journey of the room with this place in the map. Returns how many
# there were and what went wrong, if anything.
func _play_room(index: int) -> Array:
	var starts: Array = main._plan.rooms
	var room: Array = []
	for row: String in main._plan.cave:
		room.append(row.substr(starts[index], starts[index + 1] - starts[index]))
	var shift := Vector2((starts[index] - Check.PAD) * T, 0)
	var trips: Array = Check.trips(room)
	for trip: Dictionary in trips:
		if trip.path == null:
			return [trips.size(), "no way: " + trip.name]
		died = false
		_release()
		cave.keys.clear()
		cave.reset()    # crumbled ledges come back, plates let go
		for piece: Node in cave._pieces:
			if piece.get_script() == cave.get_script().get_script_constant_map().Icicle:
				piece._state = 3    # gone, for good
				piece._time = -1.0e9
		cat.respawn(trip.from + shift)
		for i in 20:
			await _frame()
		for k in trip.path.size():
			if not await _move(trip.path[k], shift):
				return [trips.size(), "%s, move %d of %d %s, cat at %s%s" % [trip.name, k,
					trip.path.size(), trip.path[k], cat.position - shift, " died" if died else ""]]
		if trip.name == "switch" and "".join(room).contains("L"):
			_press("use", true)
			await _frame()
			_press("use", false)
			for i in 40:
				await _frame()
		if trip.name == "key" and cave.keys.is_empty():
			return [trips.size(), "the key was not picked up"]
	return [trips.size(), ""]


func _frame() -> void:
	await physics_frame
	if paused:    # the game freezes when the cat dies
		died = true
		_release()
		while paused:
			await physics_frame


func _press(action: String, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not down and Input.is_action_pressed(action):
		Input.action_release(action)


func _release() -> void:
	for action in ["move_left", "move_right", "jump", "move_down", "use"]:
		_press(action, false)


func _arrows(direction: int) -> void:
	_press("move_left", direction < 0)
	_press("move_right", direction > 0)


func _walk(x: float) -> bool:
	for i in 600:
		var left: float = x - cat.position.x
		if absf(left) < 4 and absf(cat.velocity.x) < 20:
			_release()
			return true
		var stop: float = cat.velocity.x * absf(cat.velocity.x) / (2.0 * cat.acceleration)
		_arrows(0 if absf(left - stop) <= 3 else int(signf(left - stop)))
		await _frame()
		if died:
			return false
	_release()
	return false


# The keys of one move, frame by frame, until the cat lands.
func _fly(keys: Array, jump: bool) -> void:
	for n in 150:
		var arrow := 0
		if n >= keys[1] and (keys[2] == 0 or n < keys[1] + keys[2]):
			arrow = keys[0]
		_arrows(arrow)
		_press("jump", jump and (keys[3] == 0 or n < keys[3]))
		await _frame()
		if died or (n > 2 and cat.is_on_floor()):
			break
	_release()
	for n in 20:    # let the cat slide to a stop
		await _frame()
		if absf(cat.velocity.x) < 1:
			break


# One move of a journey, as CaveCheck describes it. Did it end where it should?
func _move(move: Dictionary, shift: Vector2) -> bool:
	if move.has("walk"):
		return await _walk(move.walk.x + shift.x) and absf(cat.position.y - move.walk.y - shift.y) < 4
	var from: Vector2 = move.from + shift
	if not await _walk(from.x):
		return false
	await _frame()
	if move.has("jump"):
		await _fly(move.jump, true)
	elif move.has("drop"):
		_press("move_down", true)
		await _frame()
		_press("move_down", false)
		await _fly(move.drop, false)
	else:    # walk off the edge
		var side := signf(move.to.x + shift.x - from.x)
		for n in 60:
			_arrows(int(side))
			await _frame()
			if not cat.is_on_floor():
				break
		await _fly(move.fall, false)
	var to: Vector2 = move.to + shift
	return not died and absf(cat.position.y - to.y) < 4 and absf(cat.position.x - to.x) < 60
