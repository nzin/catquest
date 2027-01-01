class_name QuestMirrors
extends Node2D
## The light of the temple of level 12. A beam comes straight down from the sky,
## in at a hole in its front, and into the maze under it. Mirrors in the rooms
## turn it: each shines on one side only, at 45 degrees, and Up gives it a quarter
## turn. Slits in every wall and floor let the light through, where the cat cannot
## go. Brought up again east of the wall that cuts the hall, it is caught by two
## mirrors set high up, and falls on the crystal over the stone gate: the gate
## opens.
##
## The puzzle is one of rooms: the beam goes from the middle of a room to the
## middle of the next. It changes with the map (see design); on medium there are
## mirrors more, off its way, to lead it astray. Once the crystal is lit the
## mirrors hold, and so the light stays on it.

signal lit      # the light has got to the crystal

const T := Art.TILE
const ENTRY := 0              # the room, in the top row, the light falls into
const BEAM_X := 3.0           # of a room's mirror, from its west side
const BEAM_HIGH := 1.55       # over its floor: clear of the cat and the low ledges
const SUN_HOLE := 4.5         # the height of the hole in the front of the temple
const HIGH := 5.4             # of the two mirrors over the gate
const REACH := 60.0           # pixels from a mirror, to turn it
const SLIT := 0.22            # how wide a slit is
const DECOYS := 3
const FEWEST := 4             # mirrors on the way of the light
const MOST := 6
const ASKEW := 3              # of those, at least, are turned wrong at first
## Where a mirror's shining side looks, a quarter turn apart, clockwise. Rows go
## down: up and right, down and right, down and left, up and left.
const FACES: Array[Vector2i] = [Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]
const DARK := Color("241f10")

var maze: QuestMaze
var puzzle: Dictionary        # see design()
var turned: Dictionary = {}   # by room: which way each mirror looks now
var done := false             # the crystal has been lit: it stays so
var points := PackedVector2Array()    # of the beam, as it goes now
var _eye: Vector2             # the crystal over the gate, in the world
var _roof: float              # of the hall, where stray light ends
var _spin: Dictionary = {}    # by room: how far a mirror has still to turn
var _time := 0.0
var _slits: Node2D
var _beam: Node2D
var _sky: Node2D
var _crystal: Sprite2D
var _holder: Node2D
var _label: Label


func _init(under: QuestMaze, plan: Dictionary, decoys: bool, eye: Vector2, roof: float) -> void:
	maze = under
	puzzle = plan
	_eye = eye
	_roof = roof
	for room: int in puzzle.solution:
		turned[room] = puzzle.start[room]
	if decoys:
		for room: int in puzzle.decoys:
			turned[room] = puzzle.start[room]


# ------------------------------------------------------------------- the plan

## A puzzle in a maze of `columns` by `rows`: {exit: the column the light comes up
## in, order: the rooms of the mirrors it needs, first to last, solution: {room:
## face} for those, decoys: {room: face} more of them for medium, start: {room:
## face} how they all stand at first}. Its mirrors keep out of `trapped`, the rooms
## with a trap, unless there is no way for the light without one of them.
static func design(seed_value: int, columns: int, rows: int, trapped: Array) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var exits := [2, 3] if random.randf() < 0.5 else [3, 2]
	var found: Array = []
	var best := 999
	var exit: int = exits[0]
	for column: int in exits:
		var ways: Array = []    # [turns, rooms passed]
		_ways(Vector2i(ENTRY, 0), Vector2i.DOWN, {}, [], columns, rows, column, ways)
		for way: Array in ways:
			var turns: Array = way[0]
			if turns.size() < FEWEST or turns.size() > MOST:
				continue
			# The fewer traps in the way the better, and then the more rooms left
			# for other mirrors, up to DECOYS.
			var taken := turns.filter(func(turn: Array) -> bool: return turn[0] in trapped).size()
			var left: int = range(columns * rows).filter(func(room: int) -> bool:
				return room not in way[1] and room not in trapped).size()
			var score := taken * 10 - mini(left, DECOYS)
			if score < best:
				best = score
				exit = column
				found = []
			if score == best and column == exit:
				found.append(turns)
	var chosen: Array = found[random.randi_range(0, found.size() - 1)]

	var solution := {}
	var order: Array[int] = []
	for turn: Array in chosen:
		order.append(turn[0])
		solution[turn[0]] = FACES.find(turn[1])

	# More mirrors, off the way, in rooms without a trap.
	var passed := trace(solution, columns, rows).cells as Array
	var spare: Array = range(columns * rows).filter(func(room: int) -> bool:
		return room not in trapped and Vector2i(room % columns, room / columns) not in passed)
	var decoys := {}
	while decoys.size() < DECOYS and not spare.is_empty():
		decoys[spare.pop_at(random.randi_range(0, spare.size() - 1))] = random.randi_range(0, 3)

	var start := {}
	for room: int in decoys:
		start[room] = decoys[room]
	var puzzle := {"exit": exit, "order": order, "solution": solution, "decoys": decoys, "start": start}
	for attempt in 100:
		for room: int in order:
			start[room] = random.randi_range(0, 3)
		if start[order[0]] == solution[order[0]]:    # never right from the first
			start[order[0]] = (solution[order[0]] + random.randi_range(1, 3)) % 4
		var easy := {}
		for room: int in order:
			easy[room] = start[room]
		var askew := order.filter(func(room: int) -> bool: return start[room] != solution[room]).size()
		if askew >= ASKEW and not arrives(puzzle, easy, columns, rows) \
				and not arrives(puzzle, start, columns, rows):
			break
	return puzzle


# Every way of the light from a room, entered going `way`, that comes up out of
# column `exit`: [its turns as [room, face], the rooms it passes]. No room is
# passed twice.
static func _ways(cell: Vector2i, way: Vector2i, passed: Dictionary, turns: Array, columns: int,
		rows: int, exit: int, found: Array) -> void:
	passed[cell] = true
	for next_way: Vector2i in [way, Vector2i(way.y, -way.x), Vector2i(-way.y, way.x)]:
		var turning := next_way != way
		if turning:
			turns.append([cell.y * columns + cell.x, next_way - way])
		var next := cell + next_way
		if next.y < 0:
			if cell.x == exit:
				found.append([turns.duplicate(), passed.keys().map(func(at: Vector2i) -> int:
					return at.y * columns + at.x)])
		elif Rect2i(0, 0, columns, rows).has_point(next) and not passed.has(next):
			_ways(next, next_way, passed, turns, columns, rows, exit, found)
		if turning:
			turns.pop_back()
	passed.erase(cell)


## Where the light goes with the mirrors so: {cells: the rooms it passes, out: the
## way it leaves the maze by, or zero if it ends on the back of a mirror}. It
## cannot go round and round: turned back, it would come out where it went in.
static func trace(mirrors: Dictionary, columns: int, rows: int) -> Dictionary:
	var cell := Vector2i(ENTRY, 0)
	var way := Vector2i.DOWN
	var cells: Array[Vector2i] = []
	while Rect2i(0, 0, columns, rows).has_point(cell):
		cells.append(cell)
		var room := cell.y * columns + cell.x
		if mirrors.has(room):
			var face := FACES[mirrors[room]]
			if way.x * face.x + way.y * face.y >= 0:
				return {"cells": cells, "out": Vector2i.ZERO}
			way += face
		cell += way
	return {"cells": cells, "out": way}


## Does the light get to the gate with the mirrors so?
static func arrives(plan: Dictionary, mirrors: Dictionary, columns: int, rows: int) -> bool:
	var way := trace(mirrors, columns, rows)
	return way.out == Vector2i.UP and way.cells[-1] == Vector2i(plan.exit, 0)


# ------------------------------------------------------------------- the place

## The middle of a room's mirror.
func spot(room: int) -> Vector2:
	return maze.point(room, BEAM_X, BEAM_HIGH)


func _entry_x() -> float:
	return spot(ENTRY).x


func _ready() -> void:
	_slits = _layer(-3, _draw_slits)
	_beam = _layer(-1, _draw_light)
	_sky = _layer(7, _draw_sky)    # over the front of the temple
	_crystal = Sprite2D.new()
	_crystal.texture = Art.tex("quest/sun_crystal")
	_crystal.scale = Vector2.ONE * (0.75 * T / _crystal.texture.get_height())
	_crystal.position = _eye + Vector2(0, -0.375 * T + 6)
	_crystal.z_index = -1
	_crystal.modulate = Color(0.45, 0.4, 0.5)
	add_child(_crystal)
	_holder = Node2D.new()
	add_child(_holder)
	_label = Cave._hint("QUEST_MIRROR", 100)
	_holder.add_child(_label)
	_follow()


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


## A frame of the cat being about: Up turns the mirror it stands at.
func step(cat: Cat, delta: float) -> void:
	_time += delta
	for room: int in _spin.keys():
		_spin[room] = move_toward(_spin[room], 0.0, delta * 9.0)
	var near := -1 if done else mirror_at(cat.position)
	_label.visible = near >= 0
	if near >= 0:
		_holder.position = spot(near)
		if cat.state == Cat.Mood.PLAYING and Input.is_action_just_pressed("use"):
			cat.scratch(spot(near).x)
			turn(near)
	_beam.queue_redraw()
	_sky.queue_redraw()


## The room of the mirror a cat with its feet here can turn, or -1.
func mirror_at(feet: Vector2) -> int:
	for room: int in turned:
		var place := spot(room)
		if absf(feet.x - place.x) < REACH and absf(feet.y - maze.point(room, BEAM_X).y) < 8:
			return room
	return -1


## A quarter turn, clockwise.
func turn(room: int) -> void:
	turned[room] = (turned[room] + 1) % 4
	_spin[room] = -PI / 2.0
	Sound.play("lever")
	_follow()


# The way the light goes now, and what comes of it.
func _follow() -> void:
	var across: int = maze.data.columns
	var down: int = maze.data.rows
	var way := trace(turned, across, down)
	points = PackedVector2Array([Vector2(_entry_x(), Art.surface_y(SUN_HOLE))])
	for cell: Vector2i in way.cells:
		points.append(spot(cell.y * across + cell.x))
	var end: Vector2 = points[-1]
	var out: Vector2i = way.out
	var reached := arrives(puzzle, turned, across, down)
	if reached:    # up into the hall, along under its roof, and down on the crystal
		points.append(Vector2(end.x, Art.surface_y(HIGH)))
		points.append(Vector2(_eye.x, Art.surface_y(HIGH)))
		points.append(_eye + Vector2(0, -0.5 * T))
	elif out == Vector2i.UP:
		points.append(Vector2(end.x, Art.surface_y(_roof)))
	elif out == Vector2i.DOWN:
		points.append(Vector2(end.x, Art.surface_y(QuestMaze.floor_of(down - 1))))
	elif out == Vector2i.LEFT:
		points.append(Vector2(maze.at(1.0, 0.0).x, end.y))
	elif out == Vector2i.RIGHT:
		points.append(Vector2(maze.at(across * QuestMaze.WIDE, 0.0).x, end.y))
	_beam.queue_redraw()
	if reached and not done:
		done = true
		_crystal.modulate = Color.WHITE
		lit.emit()


# A slit through every wall and floor that has no way through.
func _draw_slits(node: Node2D) -> void:
	var across: int = maze.data.columns
	for room in maze.data.links.size():
		var cell := maze.cell(room)
		var links: int = maze.data.links[room]
		if cell.x < across - 1 and not links & QuestMaze.RIGHT:    # in the east wall
			_slit(node, Rect2(maze.point(room, QuestMaze.WIDE - 1, BEAM_HIGH + SLIT / 2), Vector2(T, SLIT * T)))
		if not links & QuestMaze.DOWN and cell.y < int(maze.data.rows) - 1:    # in the floor
			_slit(node, Rect2(maze.point(room, BEAM_X - SLIT / 2), Vector2(SLIT * T, T)))
		var shaft: bool = maze.shafts.any(func(way: Array) -> bool: return way[0] == room)
		if cell.y == 0 and not shaft:    # up into the hall
			_slit(node, Rect2(maze.point(room, BEAM_X - SLIT / 2, QuestMaze.HIGH), Vector2(SLIT * T, T)))


func _slit(node: Node2D, rect: Rect2) -> void:
	node.draw_rect(rect, Color("17120a"))
	node.draw_rect(rect, Color("d8cc8a"), false, 3.0)


func _draw_light(node: Node2D) -> void:
	# The mirrors over the gate hang from the roof.
	var top := Art.surface_y(HIGH)
	var high := [[Vector2(spot(int(puzzle.exit)).x, top), 1], [Vector2(_eye.x, top), 2]]
	for data: Array in high:
		var place: Vector2 = data[0]
		node.draw_line(Vector2(place.x, Art.surface_y(_roof)), place, DARK, 12.0)
		node.draw_line(Vector2(place.x, Art.surface_y(_roof)), place, Color("8a7c4c"), 6.0)
	for room: int in turned:
		_stand(node, maze.point(room, BEAM_X), spot(room))
	_ray(node, points)
	if done:    # the crystal shines
		var middle := _eye + Vector2(0, -34)
		for ring: float in [80.0, 60.0, 40.0]:
			node.draw_circle(middle, ring + 5.0 * sin(_time * 4.0), Color(1.0, 0.8, 0.3, 0.16))
	for data: Array in high:
		_mirror(node, data[0], data[1], 0.0, Color("c9962e"))
	for room: int in turned:
		_mirror(node, spot(room), turned[room], _spin.get(room, 0.0), Color("8c5a2c"))


# From the sky down to the hole in the front of the temple.
func _draw_sky(node: Node2D) -> void:
	var hole := Vector2(_entry_x(), Art.surface_y(SUN_HOLE))
	_ray(node, PackedVector2Array([Vector2(hole.x, -2400), hole]))
	node.draw_circle(hole, 15.0 + 2.0 * sin(_time * 6.0), Color(1.0, 0.92, 0.55, 0.55))
	node.draw_circle(hole, 7.0, Color(1.0, 0.98, 0.85))


# A beam along a line: a soft glow about a bright heart, with motes going along it.
func _ray(node: Node2D, line: PackedVector2Array) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	node.draw_polyline(line, Color(1.0, 0.85, 0.3, 0.1 + 0.05 * pulse), 44.0)
	node.draw_polyline(line, Color(1.0, 0.86, 0.32, 0.38), 20.0)
	node.draw_polyline(line, Color(1.0, 0.97, 0.75, 0.95), 7.0)
	var gone := 0.0
	for i in line.size() - 1:
		var length := line[i].distance_to(line[i + 1])
		var along := fposmod(_time * 130.0 - gone, 74.0)
		while along < length:
			node.draw_circle(line[i].move_toward(line[i + 1], along), 4.5, Color(1.0, 1.0, 0.92))
			along += 74.0
		gone += length


# The stone a mirror sits on, from the floor up.
func _stand(node: Node2D, foot: Vector2, top: Vector2) -> void:
	var neck := top.y + 30.0
	var post := PackedVector2Array([Vector2(foot.x - 17, foot.y - 12), Vector2(foot.x - 9, neck),
		Vector2(foot.x + 9, neck), Vector2(foot.x + 17, foot.y - 12)])
	node.draw_colored_polygon(post, Color("a2935c"))
	node.draw_polyline(post, DARK, 4.0)
	for slab: Rect2 in [Rect2(foot.x - 27, foot.y - 14, 54, 14), Rect2(foot.x - 16, neck - 5, 32, 10)]:
		node.draw_rect(slab, Color("bcae74"))
		node.draw_rect(slab, DARK, false, 4.0)


# A mirror seen from the side, its glass looking along `face`: a bright side with
# a shine on it, and a dark back.
func _mirror(node: Node2D, place: Vector2, face: int, spin: float, back: Color) -> void:
	node.draw_set_transform(place, Vector2(FACES[face]).angle() + spin)
	var glass := Rect2(-1, -34, 11, 68)
	var frame := Rect2(-14, -39, 15, 78)
	node.draw_rect(frame, back)
	node.draw_rect(frame, DARK, false, 4.0)
	for y: float in [-24.0, 0.0, 24.0]:
		node.draw_circle(Vector2(-7, y), 3.5, DARK)
	node.draw_rect(glass, Color("aee6f2"))
	node.draw_line(Vector2(5, -26), Vector2(5, -6), Color.WHITE, 4.0)
	node.draw_line(Vector2(5, 4), Vector2(5, 11), Color.WHITE, 4.0)
	node.draw_rect(glass, DARK, false, 3.0)
	node.draw_set_transform(Vector2.ZERO)
