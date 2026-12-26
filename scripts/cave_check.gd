class_name CaveCheck
## Can the cat get through a room? It walks and jumps over the grid of CaveRooms
## characters with the numbers, and the order of operations, of cat.gd.
##
## Dangers that move are not timed: wherever a bat, a spider or a spike that comes
## and goes can ever be is off limits, so a way that passes is safe at any moment.
## A plate gate has a time limit. Only icicles are left to the rules the rooms are
## built from (CaveRoomMaker).

const T := 96.0
const STEP := 24.0       # between the places the cat stands, along a floor
const HALF := 28.0       # the cat's box, as in Cat.tscn
const HIGH := 72.0
const RUN := 380.0
const ACCEL := 2600.0
const GRAVITY := 2400.0
const JUMP := 950.0
const MAX_FALL := 1200.0
const DT := 1.0 / 60.0
const HEADROOM := 10.0   # a jump counts only if it rises this far above where it lands
const SLACK := 10.0      # and if it also works taking off this far to either side
const GRIP := 8.0        # how much of the box must be over a floor to stand there
const GRAZE := 0.1       # but in flight the cat lands with much less, as in the game
const BERTH := 12.0      # kept from crumbling ice while standing on firm floor
const PAD := 3           # columns of passage added on each side of a room
const NEAR := 60.0       # how close to a key or a switch counts, as in cave.gd
# The box that hurts, inside the tile of a spike (cave.gd).
const SPIKE := Rect2(10, 58, 76, 38)
# The plate's gate must be reached with this much of its time to spare.
const SPARE := 0.5
# What a tile is made of, as bits.
const ROCK := 1
const GATE := 2
const LEDGE := 4         # firm or crumbling

# A way of using the keys: [arrow, first frame it is held, for how many frames
# (0: until landing), frames the jump button is held (0: all the way)].
static var _jumps: Array = []
static var _falls: Array = [[0, 0, 0, 0], [-1, 0, 0, 0], [1, 0, 0, 0], [-1, 0, 10, 0],
	[1, 0, 10, 0], [-1, 12, 0, 0], [1, 12, 0, 0]]

var _rows := PackedStringArray()
# Flying is where the time goes, so it reads the room as numbers.
var _cells := PackedByteArray()
var _wide := 0
var _high := 0
var _danger_below := INF    # the cat cannot be hurt with its feet above this
var _spikes := false
var _zones: Array[Rect2] = []    # where bats and spiders go
var _wall := ROCK           # what stops it: gates too, when they are shut
var _closed := false     # are gates shut?
var more_jumps: Array = []       # tried on top of jumps(), see tools/maze.gd
var ice_returns := false         # long journeys: crumbled ice has time to come back
var _came := {}          # of the search under way: state -> [previous state, move]


static func jumps() -> Array:
	if _jumps.is_empty():
		for held in [0, 5]:
			_jumps.append([0, 0, 0, held])
			for arrow in [-1, 1]:
				for start in [0, 14]:
					for length in [12, 24, 0]:
						_jumps.append([arrow, start, length, held])
	return _jumps


## These rows as they are, with rock all around: a part of the maze.
static func of(rows: PackedStringArray) -> CaveCheck:
	var check := CaveCheck.new()
	check._rows = rows.duplicate()
	check._index()
	return check


## The room with a passage on both sides, as when it is between two others.
static func padded(room: Array) -> CaveCheck:
	var check := CaveCheck.new()
	for row in room.size():
		var side := "."
		if row != 8 and row != 9:
			side = "#"
		check._rows.append(side.repeat(PAD) + room[row] + side.repeat(PAD))
	check._index()
	return check


func _index() -> void:
	_high = _rows.size()
	_wide = _rows[0].length()
	_cells.resize(_wide * _high)
	for row in _high:
		for column in _wide:
			var letter := _rows[row][column]
			var bits := 0
			if letter == "#":
				bits = ROCK
			elif letter == "G":
				bits = GATE
			elif letter == "=" or letter == "-":
				bits = LEDGE
			elif letter == "^" or letter == "~":
				_spikes = true
				_danger_below = minf(_danger_below, row * T + SPIKE.position.y)
			_cells[row * _wide + column] = bits
	# All that a bat or a spider sweeps (as in cave.gd and spider.gd), and a
	# little more.
	_sweep("b", 20.0, 0.5 * T - 30.0, 60.0)
	_sweep("s", 24.0, T - 54.0, 54.0)


func _sweep(letter: String, inset: float, top: float, height: float) -> void:
	for row in _high:
		var start := -1
		for column in _wide + 1:
			if column < _wide and _rows[row][column] == letter:
				if start < 0:
					start = column
			elif start >= 0:
				var zone := Rect2(start * T + inset, row * T + top,
					(column - start) * T - 2 * inset, height).grow(BERTH)
				_zones.append(zone)
				_danger_below = minf(_danger_below, zone.position.y)
				start = -1


## What is wrong with a room, or "" when it can be finished, both ways.
static func problem(room: Array) -> String:
	for trip in trips(room):
		if trip.path == null:
			return trip.name
	return ""


## Every journey the cat must be able to make in this room, each with the moves
## that make it (`path`, null when it cannot be done) from `from`, in the
## coordinates of the padded room.
static func trips(room: Array) -> Array:
	var check := padded(room)
	var width: int = room[0].length()
	var floor_y := 10 * T
	var entrance := Vector2((PAD + 1.5) * T, floor_y)
	if check._find("@") != Vector2i(-1, -1):
		var at := check._find("@")
		entrance = Vector2((at.x + 0.5) * T, (at.y + 1) * T)
	var out := Vector2((PAD + width - 0.5) * T, floor_y)
	var at_out := func(p: Vector2, _near: bool) -> bool:
		return p.y == floor_y and p.x >= (PAD + width - 1) * T
	var at_entrance := func(p: Vector2, _near: bool) -> bool:
		return p.y == floor_y and p.x <= entrance.x
	var done: Array = []

	var chest := check._find("C")
	if chest != Vector2i(-1, -1):    # the last room: no way out on the right
		var goal := Vector2((chest.x + 0.5) * T, (chest.y + 1) * T)
		done.append(check._trip("chest", entrance, goal, false,
			func(p: Vector2, _near: bool) -> bool: return p.y == goal.y and absf(p.x - goal.x) < NEAR))
		return done

	var lever := check._find("L")
	var plate := check._find("P")
	if lever != Vector2i(-1, -1) or plate != Vector2i(-1, -1):
		var letter := "L" if lever != Vector2i(-1, -1) else "P"
		var on_switch := func(p: Vector2, _near: bool) -> bool:
			return check._on(letter, p)
		var first := check._trip("switch", entrance, Vector2((check._find(letter).x + 0.5) * T,
			(check._find(letter).y + 1) * T), true, on_switch)
		done.append(first)
		var start: Vector2 = first.end if first.path != null else entrance
		done.append(check._trip("way out", start, out, false, at_out))
		if letter == "L":    # a gate opened by a lever stays open
			done.append(check._trip("way back", out, entrance, false, at_entrance))
		else:                # a plate's gate shuts: it must open from both sides
			var second := check._trip("switch from the far side", out, start, true, on_switch)
			done.append(second)
			var from: Vector2 = second.end if second.path != null else out
			done.append(check._trip("way back", from, entrance, false, at_entrance))
			for trip: Dictionary in done:
				if trip.name.begins_with("way") and trip.path != null \
						and check._seconds_to_gate(trip) > Cave.PLATE_SECONDS - SPARE:
					trip.path = null
					trip.name += " too slow"
	else:
		done.append(check._trip("way out", entrance, out, false, at_out))
		done.append(check._trip("way back", out, entrance, false, at_entrance))

	for letter in ["K", "J"]:
		var key := check._find(letter)
		if key == Vector2i(-1, -1):
			continue
		var centre := Vector2((key.x + 0.5) * T, (key.y + 0.5) * T)
		var got := check._trip("key", entrance, centre, false,
			func(_p: Vector2, near: bool) -> bool: return near, centre)
		done.append(got)
		if got.path != null:
			done.append(check._trip("out with the key", got.end, out, false, at_out))
			done.append(check._trip("back with the key", got.end, entrance, false, at_entrance))
	return done


# Looks for moves from `from` until `reached`, trying first what is nearest to
# `toward`. A move is {"walk": to} or {"jump" / "fall" / "drop": keys, "from", "to"}.
func _trip(name: String, from: Vector2, toward: Vector2, closed: bool, reached: Callable,
		key := Vector2.INF) -> Dictionary:
	_closed = closed
	_wall = ROCK | GATE if closed else ROCK
	var start := _state(from, false)
	_came = {start: null}
	var open: Array = [[0.0, start, false]]
	while not open.is_empty():
		var best := 0
		for i in range(1, open.size()):
			if open[i][0] < open[best][0]:
				best = i
		var entry: Array = open.pop_at(best)
		var node: Vector3i = entry[1]
		var here := _place(node)
		if reached.call(here, entry[2]):
			return {"name": name, "path": _path(node), "from": _place(start), "end": here}
		var used := node.z == 1
		for next: Array in _moves(here, key):
			# Crumbling ice the cat has been on is not there to come back to.
			if used and not ice_returns and not _on_fragile(here) and _over_fragile(next[0]):
				continue
			var other := _state(next[0], used or _over_fragile(next[0]))
			# A place reached with the ice still whole is at least as good.
			if _came.has(other) or _came.has(Vector3i(other.x, other.y, 0)):
				continue
			_came[other] = [node, next[1]]
			var there := _place(other)
			# Height is what is hard to get, so it weighs more.
			var far := absf(there.x - toward.x) + 3.0 * absf(there.y - toward.y)
			open.append([-1.0 if next[2] else far, other, next[2]])
	return {"name": name, "path": null, "from": from, "end": Vector2.ZERO}


# How long the way takes until the cat is past the gate.
func _seconds_to_gate(trip: Dictionary) -> float:
	var gate := (_find("G").x + 0.5) * T
	var before: bool = trip.from.x < gate
	var seconds := 0.0
	for move: Dictionary in trip.path:
		seconds += move.time
		var at: Vector2 = move.walk if move.has("walk") else move.to
		if (at.x < gate) != before:
			break
	return seconds


func _path(node: Vector3i) -> Array:
	var path: Array = []
	while _came[node] != null:
		path.push_front(_came[node][1])
		node = _came[node][0]
	return path


func _state(at: Vector2, used: bool) -> Vector3i:
	return Vector3i(roundi(at.x / STEP), roundi(at.y / T), 1 if used else 0)


# The place the cat stands nearest to `at`.
func _snap(at: Vector2) -> Vector2:
	return _place(_state(at, false))


func _place(node: Vector3i) -> Vector2:
	return Vector2(node.x * STEP, node.y * T)


# Where the cat can get from here: [place, move, did it come close to the key?].
func _moves(here: Vector2, key: Vector2) -> Array:
	var found: Array = []
	var fragile := _on_fragile(here)       # jump at once: no walking about on it
	for side in [-1.0, 1.0]:
		var next := here + Vector2(side * STEP, 0)
		if not _clear(next):
			continue
		if _supported(next):
			if fragile or _sets_off(next):
				continue
			found.append([next, {"walk": next, "time": STEP / RUN}, _near(next, key)])
		else:
			for keys: Array in _falls:
				_try(found, "fall", here, next, side * RUN * 0.5, 0.0, keys, -1.0, key)
	for keys: Array in jumps() + more_jumps:
		_try(found, "jump", here, here, 0.0, 0.0, keys, -1.0, key)
	if _on_ledge_only(here):
		for keys: Array in _falls:
			_try(found, "drop", here, here, 0.0, 100.0, keys, here.y, key)
	return found


func _try(found: Array, kind: String, here: Vector2, start: Vector2, vx: float, vy: float,
		keys: Array, dropped: float, key: Vector2) -> void:
	var end := _fly(start, vx, vy, kind == "jump", keys, dropped, key)
	if end.is_empty():
		return
	var spot := _snap(end.at)
	var near: bool = end.near
	if _came.has(_state(spot, false)) and not near:
		return    # been there
	# Coming to rest with a paw near the ice sets it off too soon.
	if _sets_off(end.at) or _sets_off(spot):
		return
	if not _clear(spot) or not _supported(spot):
		return
	# One paw on crumbling ice sets it off: it has given way by the time the cat
	# comes down on it again.
	if spot.y == here.y and _over_fragile(here) and _over_fragile(spot):
		return
	if kind == "jump" and end.top > end.at.y - HEADROOM:
		return
	# A jump or a drop that needs one exact place to start from is not one to
	# rely on. (A fall starts where the floor ends, wherever that is.)
	if kind != "fall":
		for offset in [-SLACK, SLACK]:
			var beside := here + Vector2(offset, 0)
			if not _supported(beside) or not _clear(beside) \
					or (kind == "drop" and not _on_ledge_only(beside)):
				continue
			var other := _fly(beside, vx, vy, kind == "jump", keys, dropped, key)
			if other.is_empty() or other.at.y != end.at.y or absf(other.at.x - end.at.x) > 48 \
					or (near and not other.near):
				return
	found.append([spot, {kind: keys, "from": here, "to": spot, "time": end.frames * DT}, near])


# Flies until the cat lands: {"at", "top" (highest point), "near", "frames"}, or
# {} if it gets hurt or falls out of the map.
func _fly(at: Vector2, vx: float, vy: float, jump: bool, keys: Array, dropped: float,
		key: Vector2) -> Dictionary:
	var x := at.x
	var y := at.y
	var top := y
	var near := false
	var held: int = keys[0]
	var from_frame: int = keys[1]
	var to_frame: int = 150 if keys[2] == 0 else keys[1] + keys[2]
	var release: int = keys[3] if jump and keys[3] > 0 else -1
	var seeking := key != Vector2.INF
	var bottom := _high * T
	var free := Vector4i.MIN    # the tiles under the cat last seen to be clear
	for frame in 150:
		var arrow := held if frame >= from_frame and frame < to_frame else 0
		vx = move_toward(vx, arrow * RUN, ACCEL * DT)
		vy = minf(vy + GRAVITY * DT, MAX_FALL)
		if frame == 0 and jump:
			vy = -JUMP
		if frame == release and vy < -JUMP * 0.45:
			vy = -JUMP * 0.45

		var nx := x + vx * DT
		var tiles := _tiles(nx, y)
		if tiles != free:
			if not _walled(tiles):
				free = tiles
			else:
				if vx > 0:
					nx = floorf((nx + HALF) / T) * T - HALF
				else:
					nx = (floorf((nx - HALF) / T) + 1.0) * T + HALF
				vx = 0.0
		var ny := y + vy * DT
		if vy < 0:
			tiles = _tiles(nx, ny)
			if tiles != free:
				if not _walled(tiles):
					free = tiles
				else:    # a bumped head
					ny = (floorf((ny - HIGH) / T) + 1.0) * T + HIGH
					vy = 0.0
		else:
			var row := ceili((y - 0.5) / T)
			while row * T <= ny:
				var floor_y := row * T
				if floor_y >= y - 0.5 and _lands(nx, row, dropped):
					# The arrows are let go: the cat slides a little before it stops.
					var rest := Vector2(nx + vx * absf(vx) / (2.0 * ACCEL), floor_y)
					if not _lands(rest.x, row, dropped) or _blocked(rest.x, rest.y) \
							or _hurt(rest.x, rest.y):
						return {}
					return {"at": rest, "top": top, "near": near or _near(rest, key),
						"frames": frame + 1}
				row += 1
		x = nx
		y = ny
		top = minf(top, y)
		if y > _danger_below and _hurt(x, y):
			return {}
		if seeking and not near:
			near = _near(Vector2(x, y), key)
		if y > bottom:
			return {}
	return {}


func _at(column: int, row: int) -> String:
	if row < 0 or row >= _rows.size() or column < 0 or column >= _rows[0].length():
		return "#"
	return _rows[row][column]


func _solid(column: int, row: int) -> bool:
	var letter := _at(column, row)
	return letter == "#" or (_closed and letter == "G")


# The tiles the cat's box is over: first and last column, first and last row.
func _tiles(x: float, y: float) -> Vector4i:
	return Vector4i(floori((x - HALF) / T), floori((x + HALF - 0.01) / T),
		floori((y - HIGH) / T), floori((y - 0.01) / T))


# Is there rock in these tiles? (All there is outside the room.)
func _walled(tiles: Vector4i) -> bool:
	if tiles.x < 0 or tiles.y >= _wide or tiles.z < 0 or tiles.w >= _high:
		return true
	for row in range(tiles.z, tiles.w + 1):
		for column in range(tiles.x, tiles.y + 1):
			if _cells[row * _wide + column] & _wall:
				return true
	return false


# Is the cat's box inside rock?
func _blocked(x: float, y: float) -> bool:
	return _walled(_tiles(x, y))


func _lands(x: float, row: int, dropped: float, grip := GRAZE) -> bool:
	if row < 0 or row >= _high:
		return true
	var floors := _wall if row * T == dropped else _wall | LEDGE
	for column in range(floori((x - HALF + grip) / T), floori((x + HALF - grip) / T) + 1):
		if column < 0 or column >= _wide or _cells[row * _wide + column] & floors:
			return true
	return false


func _supported(at: Vector2) -> bool:
	return _lands(at.x, roundi(at.y / T), -1.0, GRIP)


# On ledges and nothing else, none of them crumbling: Down drops through.
func _on_ledge_only(at: Vector2) -> bool:
	var row := roundi(at.y / T)
	for column in range(floori((at.x - HALF + 0.5) / T), floori((at.x + HALF - 0.5) / T) + 1):
		if _solid(column, row) or _at(column, row) == "-":
			return false
	return true


# Would a spike, a bat or a spider get the cat here?
func _hurt(x: float, y: float) -> bool:
	if y <= _danger_below:
		return false
	var body := Rect2(x - HALF, y - HIGH, 2 * HALF, HIGH)
	for zone in _zones:
		if zone.intersects(body):
			return true
	if not _spikes:
		return false
	for column in range(floori((x - HALF) / T), floori((x + HALF) / T) + 1):
		for row in range(floori((y - HIGH) / T), floori(y / T) + 1):
			var letter := _at(column, row)
			if (letter == "^" or letter == "~") \
					and Rect2(Vector2(column, row) * T + SPIKE.position, SPIKE.size).intersects(body):
				return true
	return false


func _clear(at: Vector2) -> bool:
	return not _blocked(at.x, at.y) and not _hurt(at.x, at.y)


# On crumbling ledges and nothing else.
func _on_fragile(at: Vector2) -> bool:
	var row := roundi(at.y / T)
	var fragile := false
	for column in range(floori((at.x - HALF + 0.5) / T), floori((at.x + HALF - 0.5) / T) + 1):
		if _solid(column, row) or _at(column, row) == "=":
			return false
		fragile = fragile or _at(column, row) == "-"
	return fragile


# Is any part of the cat on a crumbling ledge?
func _over_fragile(at: Vector2) -> bool:
	var row := roundi(at.y / T)
	for column in range(floori((at.x - HALF) / T), floori((at.x + HALF - 0.01) / T) + 1):
		if _at(column, row) == "-":
			return true
	return false


# On firm floor, but touching (or about to) a crumbling ledge beside it.
func _sets_off(at: Vector2) -> bool:
	if _on_fragile(at):
		return false
	var row := roundi(at.y / T)
	for column in range(floori((at.x - HALF - BERTH) / T), floori((at.x + HALF + BERTH) / T) + 1):
		if _at(column, row) == "-":
			return true
	return false


func _near(at: Vector2, key: Vector2) -> bool:
	return key != Vector2.INF and (at + Vector2(0, -36)).distance_to(key) < NEAR - 6.0


# Is the cat on the lever or the plate?
func _on(letter: String, at: Vector2) -> bool:
	for row in _rows.size():
		for column in _rows[row].length():
			if _rows[row][column] == letter and at.y == (row + 1) * T \
					and absf(at.x - (column + 0.5) * T) < 50:
				return true
	return false


func _find(letter: String) -> Vector2i:
	for row in _rows.size():
		var column := _rows[row].find(letter)
		if column >= 0:
			return Vector2i(column, row)
	return Vector2i(-1, -1)
