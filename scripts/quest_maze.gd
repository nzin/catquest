class_name QuestMaze
extends Node2D
## A small maze under the ground of level 12: under the temple, and the two wings
## of the professor's bunker. Rooms on a grid, joined into a maze with dead ends,
## a new one with each map (its seed). What is drawn and what is stood on come from
## the same grid of tiles.
##
## A room is 6 tiles wide and 3 high, with a wall of one tile to its sides and a
## floor of one under it. Side by side rooms are joined by a doorway. To go up,
## two ledges lead to a hatch in the floor of the room above: jump up through it,
## or drop down with the Down key. A shaft is the same way up to the surface.
## Traps are only in rooms with no way up or down, which are waited out.
##
## Columns are counted from the maze's west wall, heights from the ground, so all
## its floors are under zero.

const T := Art.TILE
const LEFT := 1
const RIGHT := 2
const UP := 4
const DOWN := 8
const STEPS := {LEFT: Vector2i(-1, 0), RIGHT: Vector2i(1, 0), UP: Vector2i(0, -1), DOWN: Vector2i(0, 1)}
const WIDE := 7              # columns of a room and its west wall
const HIGH := 4              # rows of a room and the floor under it
const HOLE := Vector2(1.0, 4.0)       # of a way up, from the room's west side
const LOW_LEDGE := Vector3(1.0, 2.5, 1.35)     # from, to, over the floor
const HIGH_LEDGE := Vector3(2.5, 4.0, 2.7)
const SPIKES := Vector2(2.4, 3.6)
const SPIKES_DOWN := 1.7
const SPIKES_WARN := 0.4
const SPIKES_UP := 0.9
const JET := 3.0             # where steam comes out
const JET_QUIET := 1.6
const JET_WARN := 0.5
const JET_BLOW := 1.0
const JET_HIGH := 2.2
const SAW := Vector2(2.7, 3.3)        # to and fro: little, to be jumped over
const DARK := Color("1d1710")

var left: float              # the world column of its west wall
var theme: String            # "temple" or "bunker"
var data: Dictionary         # see design()
var shafts: Array            # [room of the top row, with a hatch]: ways up to the surface
var clock := 0.0             # of the traps
var bats: Dictionary = {}    # by room
var saws: Dictionary = {}
var _grid: Array[PackedByteArray] = []    # 1 rock, 0 air; row 0 is just under the ground
var _traps: Node2D
var _art := {}


func _init(world_column: float, look: String, plan: Dictionary, ways_up: Array) -> void:
	left = world_column
	theme = look
	data = plan
	shafts = ways_up


# ------------------------------------------------------------------- the plan

static func width(columns: int) -> int:
	return columns * WIDE + 1


## How many tiles under the ground its lowest floor is.
static func depth(rows: int) -> int:
	return rows * HIGH


## A maze of `columns` by `rows`, entered at its first room: {columns, rows,
## links: the ways out of every room, rewards: the rooms for what is to be found,
## dead ends first, the furthest before the others, traps: {room: kind}, coins: [column, height]}.
## Rooms in `kept` get no reward and no trap. `clear`, if given, is told the rooms
## that got a trap and answers with those that must have none.
static func design(seed_value: int, columns: int, rows: int, kept: Array, wanted: int,
		kinds: Array, coins: int, clear := Callable()) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var links: Array[int] = []
	var rewards: Array[int] = []
	var flat: Array[int] = []
	for attempt in 200:
		links = _tree(random, columns, rows)
		var far := distances(links, columns, 0)
		var ends: Array[int] = []
		var others: Array[int] = []
		flat = []
		for index in links.size():
			if index in kept:
				continue
			(ends if links[index] in [LEFT, RIGHT, UP, DOWN] else others).append(index)
			if links[index] & (UP | DOWN) == 0:
				flat.append(index)
		var further := func(a: int, b: int) -> bool: return far[a] > far[b] or (far[a] == far[b] and a < b)
		ends.sort_custom(further)
		others.sort_custom(further)
		rewards = (ends + others).slice(0, wanted)
		if ends.size() >= mini(wanted, 2) and flat.filter(func(index: int) -> bool: return index not in rewards).size() >= 2 \
				and far[rewards[0]] >= columns + rows - 2:
			break

	var traps := {}
	var free := flat.filter(func(index: int) -> bool: return index not in rewards)
	for kind: String in kinds:
		if free.is_empty():
			break
		traps[free.pop_at(random.randi_range(0, free.size() - 1))] = kind
	if clear.is_valid():
		for index: int in clear.call(traps.keys()):
			traps.erase(index)

	var spots: Array[Vector2] = []
	var rooms := range(1, links.size()).filter(func(index: int) -> bool:
		return index not in traps and index not in rewards)
	while spots.size() < coins and not rooms.is_empty():
		var index: int = rooms.pop_at(random.randi_range(0, rooms.size() - 1))
		var cell := Vector2i(index % columns, index / columns)
		var y := floor_of(cell.y)
		for x: float in [2.0, 4.0]:
			if spots.size() < coins:
				spots.append(Vector2(cell.x * WIDE + 1 + x, y + 0.5))
	return {"columns": columns, "rows": rows, "links": links, "rewards": rewards, "traps": traps,
		"coins": spots}


# A tree through all the rooms, and a way more, for a loop. The walls are knocked
# through in a random order, the upright ones rather first, so that there are flat
# rooms for the traps.
static func _tree(random: RandomNumberGenerator, columns: int, rows: int) -> Array[int]:
	var links: Array[int] = []
	links.resize(columns * rows)
	links.fill(0)
	var walls: Array = []    # [order, column, row, way]
	for row in rows:
		for column in columns:
			if column < columns - 1:
				walls.append([random.randf(), column, row, RIGHT])
			if row < rows - 1:
				walls.append([random.randf() * 1.6, column, row, DOWN])
	walls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var group := range(columns * rows)
	for wall: Array in walls:
		var cell := Vector2i(wall[1], wall[2])
		var next: Vector2i = cell + STEPS[wall[3]]
		var from: int = group[cell.y * columns + cell.x]
		var to: int = group[next.y * columns + next.x]
		if from == to:
			continue
		_join(links, columns, cell, wall[3])
		for index in group.size():
			if group[index] == to:
				group[index] = from
	var at := Vector2i(random.randi_range(0, columns - 2), random.randi_range(0, rows - 1))
	_join(links, columns, at, RIGHT)
	return links


static func _join(links: Array[int], columns: int, cell: Vector2i, way: int) -> void:
	var next: Vector2i = cell + STEPS[way]
	links[cell.y * columns + cell.x] |= way
	var back := {LEFT: RIGHT, RIGHT: LEFT, UP: DOWN, DOWN: UP}
	links[next.y * columns + next.x] |= back[way]


## How many rooms away each one is from `from`.
static func distances(links: Array[int], columns: int, from: int) -> Array[int]:
	var far: Array[int] = []
	far.resize(links.size())
	far.fill(-1)
	far[from] = 0
	var queue := [from]
	while not queue.is_empty():
		var index: int = queue.pop_front()
		for way: int in STEPS:
			if links[index] & way:
				var next: int = index + STEPS[way].x + STEPS[way].y * columns
				if far[next] < 0:
					far[next] = far[index] + 1
					queue.append(next)
	return far


## The floor of the rooms of a row, over the ground: under zero.
static func floor_of(row: int) -> float:
	return -HIGH * (row + 1)


## The rooms on the way from one to another, both counted.
func path(from: int, to: int) -> Array[int]:
	var far := distances(data.links, data.columns, to)
	var way: Array[int] = [from]
	while way[-1] != to:
		var index := way[-1]
		for step: int in STEPS:
			if data.links[index] & step:
				var next: int = index + STEPS[step].x + STEPS[step].y * data.columns
				if far[next] == far[index] - 1:
					way.append(next)
					break
	return way


## The earth about a maze: from one x to another, from a height down.
static func soil(parent: Node2D, from: float, to: float, top: float) -> void:
	var node := Node2D.new()
	node.z_index = -11    # behind the ground of the island, over the rocks of the sea
	var pictures := earth_pictures()
	node.draw.connect(func() -> void:
		draw_earth(node, pictures, Rect2(from, Art.surface_y(top), to - from, 20 * T)))
	parent.add_child(node)


static func earth_pictures() -> Array[Texture2D]:
	return [Art.tex("pirate/sand/stone_fill_variation_01"), Art.tex("pirate/sand/stone_fill_variation_02")]


## Stones in dark earth, over a rectangle, the same wherever it is drawn from.
static func draw_earth(node: Node2D, pictures: Array[Texture2D], rect: Rect2) -> void:
	node.draw_rect(rect, Color("241c14"))
	for row in range(floori(rect.position.y / T), ceili(rect.end.y / T)):
		for column in range(floori(rect.position.x / T), ceili(rect.end.x / T)):
			var part := Rect2(Vector2(column, row) * T, Vector2(T, T)).intersection(rect)
			var picture := pictures[0 if posmod(column * 7 + row * 3, 9) < 6 else 1]
			node.draw_texture_rect_region(picture, part, Rect2(
				(part.position - Vector2(column, row) * T) * picture.get_size() / T,
				part.size * picture.get_size() / T), Color(0.42, 0.34, 0.3))


# ------------------------------------------------------------------- the place

func cell(index: int) -> Vector2i:
	return Vector2i(index % int(data.columns), index / int(data.columns))


## A column and height in a room: `x` from its west side, `above` its floor.
func spot(index: int, x: float, above := 0.0) -> Vector2:
	var room := cell(index)
	return Vector2(room.x * WIDE + 1 + x, floor_of(room.y) + above)


## The same, in the world.
func point(index: int, x: float, above := 0.0) -> Vector2:
	var place := spot(index, x, above)
	return at(place.x, place.y)


func at(column: float, height: float) -> Vector2:
	return Vector2((left + column) * T, Art.surface_y(height))


## Where in a room what stands there is out of the way: clear of the ledges up,
## and away from the way on when it can be.
func far_side(index: int) -> float:
	return 1.0 if data.links[index] & RIGHT and not data.links[index] & UP else 5.0


## The room a cat with its feet here is in, or -1 outside the maze.
func room_of(place: Vector2) -> int:
	var column := place.x / T - left
	var height := (Art.GROUND_Y - place.y) / T
	var row := ceili((-height - 0.05) / HIGH) - 1
	if column < 0.0 or column > width(data.columns) or row < 0 or row >= int(data.rows):
		return -1
	return row * int(data.columns) + clampi(floori((column - 0.5) / WIDE), 0, int(data.columns) - 1)


## Is it safe to come back to this room after a death?
func safe(place: Vector2) -> bool:
	var index := room_of(place)
	return index < 0 or not data.traps.has(index)


func _ready() -> void:
	_cut()
	for row in _grid.size():    # rock, in runs along each row
		var column := 0
		while column < _grid[row].size():
			if _grid[row][column] == 0:
				column += 1
				continue
			var from := column
			while column < _grid[row].size() and _grid[row][column] == 1:
				column += 1
			add_child(CastleParts.box(Rect2(at(from, -row), Vector2((column - from) * T, T)), false))
	var ledges: Array[Vector3] = []    # from, to, height
	for index in data.links.size():
		if data.links[index] & UP:
			ledges.append_array(_climb(index))
	for shaft: Array in shafts:    # open, one falls in; with a hatch, one drops in
		var climb := _climb(shaft[0])
		ledges.append_array(climb if shaft[1] else climb.slice(0, 2))
	for ledge in ledges:
		var body := CastleParts.box(Rect2(at(ledge.x, ledge.z), Vector2((ledge.y - ledge.x) * T, 20)), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)
	for name: String in ["temple_wall", "temple_web_01", "temple_web_02", "temple_spike", "temple_idol",
			"temple_broken", "temple_pillar", "pot_brown", "pot_green", "pot_yellow", "pot_grey", "torch_1",
			"torch_2", "torch_3", "torch_4", "torch_5", "gear", "tank", "wheel_spoked", "winch"]:
		_art[name] = Art.tex("quest/" + name)
	_art["lamp"] = Art.tex("mine/lamp")
	_art["glow"] = Art.tex("cave/glow")
	_layer(-3, _draw_tiles)    # over the ground of the island
	_layer(-2, _draw_things)
	_layer(-2, func(node: Node2D) -> void:
		for ledge in ledges:
			_draw_plank(node, ledge))
	_traps = _layer(1, _draw_traps)
	for index: int in data.traps:
		match data.traps[index]:
			"bat":
				var bat := QuestBat.new(point(index, JET, 0.45), point(index, JET, 2.5), 2.6, (index % 5) / 5.0)
				add_child(bat)
				bats[index] = bat
			"saw":
				var from := spot(index, SAW.x)
				var saw := CastleParts.Saw.new({"x0": left + from.x, "x1": left + spot(index, SAW.y).x,
					"h": from.y, "period": 2.0, "phase": (index % 4) / 4.0})
				add_child(saw)
				saws[index] = saw


# The rock, and the rooms, doorways and holes cut into it.
func _cut() -> void:
	var wide := width(data.columns)
	for row in depth(data.rows) + 1:
		var line := PackedByteArray()
		line.resize(wide)
		line.fill(1)
		_grid.append(line)
	for index in data.links.size():
		var room := cell(index)
		var west := room.x * WIDE + 1
		var top := room.y * HIGH + 1
		for row in 3:
			for column in WIDE - 1:
				_grid[top + row][west + column] = 0
		if data.links[index] & RIGHT:
			for row in [1, 2]:
				_grid[top + row][west + WIDE - 1] = 0
		if data.links[index] & DOWN:
			for column in range(int(HOLE.x), int(HOLE.y)):
				_grid[top + 3][west + column] = 0
	for shaft: Array in shafts:
		for column in range(int(HOLE.x), int(HOLE.y)):
			_grid[0][cell(shaft[0]).x * WIDE + 1 + column] = 0


# The two ledges and the hatch over a room's floor.
func _climb(index: int) -> Array[Vector3]:
	var west := spot(index, 0.0)
	var found: Array[Vector3] = []
	for ledge: Vector3 in [LOW_LEDGE, HIGH_LEDGE, Vector3(HOLE.x, HOLE.y, HIGH)]:
		found.append(Vector3(west.x + ledge.x, west.x + ledge.y, west.y + ledge.z))
	return found


func _solid(row: int, column: int) -> bool:
	return row >= 0 and (row >= _grid.size() or column < 0 or column >= _grid[0].size()
		or _grid[row][column] == 1)


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


# The wall picture of the temple over a tile, its stones at one size everywhere.
func _stones(node: Node2D, rect: Rect2, tint: Color) -> void:
	var picture: Texture2D = _art["temple_wall"]
	var tile := Vector2(512, 384)
	var y := floorf(rect.position.y / tile.y) * tile.y
	while y < rect.end.y:
		var x := floorf(rect.position.x / tile.x) * tile.x
		while x < rect.end.x:
			var part := Rect2(Vector2(x, y), tile).intersection(rect)
			if part.has_area():
				node.draw_texture_rect_region(picture, part,
					Rect2((part.position - Vector2(x, y)) * picture.get_size() / tile,
					part.size * picture.get_size() / tile), tint)
			x += tile.x
		y += tile.y


func _draw_tiles(node: Node2D) -> void:
	for row in _grid.size():
		for column in _grid[row].size():
			var rect := Rect2(at(column, -row), Vector2(T, T))
			var solid := _grid[row][column] == 1
			if theme == "temple":
				_stones(node, rect, Color(0.62, 0.65, 0.47) if solid else Color(0.45, 0.38, 0.27))
			else:
				node.draw_rect(rect, Color("66757b") if solid else Color("2b3438"))
				if solid:    # plates, riveted
					node.draw_rect(rect.grow(-5), Color("586569"))
					for corner: Vector2 in [Vector2(12, 12), Vector2(84, 12), Vector2(12, 84), Vector2(84, 84)]:
						node.draw_circle(rect.position + corner, 4.0, Color("aebcc0"))
				elif column % 2 == 0:
					node.draw_line(rect.position, rect.position + Vector2(0, T), Color("222a2d"), 4.0)
	# The edges of the rock, where it meets the air: a light lip to walk on.
	var lip := Color("d8cc8a") if theme == "temple" else Color("c3d2d6")
	for row in _grid.size():
		for column in _grid[row].size():
			if _grid[row][column] == 0:
				continue
			var spot_at := at(column, -row)
			if row == 0 or not _solid(row - 1, column):
				node.draw_rect(Rect2(spot_at, Vector2(T, 9)), lip)
				node.draw_rect(Rect2(spot_at + Vector2(0, -2), Vector2(T, 3)), DARK)
			if not _solid(row + 1, column):
				node.draw_rect(Rect2(spot_at + Vector2(0, T - 5), Vector2(T, 6)), DARK)
			if not _solid(row, column - 1):
				node.draw_rect(Rect2(spot_at + Vector2(-3, 0), Vector2(6, T)), DARK)
			if not _solid(row, column + 1):
				node.draw_rect(Rect2(spot_at + Vector2(T - 3, 0), Vector2(6, T)), DARK)


# A picture standing at a spot, `high` tiles tall; hung from it if asked.
func _stand(node: Node2D, name: String, place: Vector2, high: float, tint := Color.WHITE, hung := false) -> void:
	var picture: Texture2D = _art[name]
	var size := picture.get_size() * (high * T / picture.get_height())
	node.draw_texture_rect(picture, Rect2(place - Vector2(size.x / 2, 0.0 if hung else size.y), size),
		false, tint)


# What each room holds, all of it behind the cat.
func _draw_things(node: Node2D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = data.links.size() * 977 + int(left)
	for index in data.links.size():
		var kind := random.randi_range(0, 3)
		if theme == "temple":
			_stand(node, "torch_%d" % (1 + index % 5), point(index, 0.5 if index % 2 else 5.5, 0.9), 1.5)
			_stand(node, "temple_web_0%d" % (1 + index % 2), point(index, 0.55 if index % 3 else 5.45, 3.0),
				0.9, Color(1, 1, 1, 0.8), true)
			match kind:
				0:
					_stand(node, "pot_" + ["brown", "green", "yellow", "grey"][index % 4], point(index, 4.9), 0.75)
				1:
					_stand(node, "temple_idol", point(index, 3.0), 1.9, Color(0.66, 0.66, 0.6))
				2:
					_stand(node, "temple_pillar", point(index, 5.0), 3.0, Color(0.7, 0.68, 0.6))
				3:
					_stand(node, "temple_broken", point(index, 4.6), 1.8, Color(0.7, 0.68, 0.6))
		else:
			# A lantern on its rope, out of the way of a shaft or a pipe.
			var along := 5.2 if data.links[index] & UP or index == 0 else 3.0
			var lamp := point(index, along, 2.45)
			node.draw_texture_rect(_art["glow"], Rect2(lamp - Vector2(140, 100), Vector2(280, 280)), false,
				Color(1.0, 0.85, 0.5, 0.5))
			_stand(node, "lamp", point(index, along, 3.05), 0.95, Color.WHITE, true)
			match kind:
				0:
					_stand(node, "gear", point(index, 0.9, 1.7), 0.8)
					_stand(node, "gear", point(index, 1.6, 1.4), 0.5)
				1:
					_stand(node, "tank", point(index, 4.8), 1.1, Color(0.8, 0.8, 0.8))
				2:    # a vat of something green
					var vat := Rect2(point(index, 4.3, 1.8), Vector2(1.1 * T, 1.8 * T))
					node.draw_rect(vat, Color("12201c"))
					node.draw_rect(vat.grow_individual(-8, -34, -8, -8), Color("5fd64a", 0.75))
					for i in 4:
						node.draw_circle(vat.position + Vector2(24 + i * 19, vat.size.y - 30 - (i * 37 % 90)),
							6.0, Color("c9ff9a"))
					node.draw_rect(vat, Color("b9c6c8"), false, 6.0)
				3:
					_stand(node, "wheel_spoked", point(index, 1.0, 0.8), 1.3, Color(0.75, 0.75, 0.75))
		if data.traps.get(index, "") == "steam":    # the leak
			var foot := point(index, JET)
			node.draw_rect(Rect2(foot + Vector2(-22, -15), Vector2(44, 15)), DARK)
			node.draw_rect(Rect2(foot + Vector2(-16, -11), Vector2(32, 11)), Color("8c5a3c"))


func _draw_plank(node: Node2D, ledge: Vector3) -> void:
	var slab := Rect2(at(ledge.x, ledge.z), Vector2((ledge.y - ledge.x) * T, 22))
	node.draw_rect(slab, Color("6e4a26") if theme == "temple" else Color("4a5357"))
	node.draw_rect(Rect2(slab.position, Vector2(slab.size.x, 7)),
		Color("b07c3e") if theme == "temple" else Color("ffcc12"))
	node.draw_rect(slab, DARK, false, 4.0)
	var x := 30.0
	while x < slab.size.x - 10:
		node.draw_line(slab.position + Vector2(x, 9), slab.position + Vector2(x, 20), DARK, 3.0)
		x += 46.0


# ------------------------------------------------------------------- the traps

## What a trap of spikes or steam does, `later` seconds from now: 0 quiet, 1 about
## to, 2 out.
func trap_state(index: int, later := 0.0) -> int:
	var spikes: bool = data.traps[index] == "spikes"
	var quiet := SPIKES_DOWN if spikes else JET_QUIET
	var warn := SPIKES_WARN if spikes else JET_WARN
	var round_of := quiet + warn + (SPIKES_UP if spikes else JET_BLOW)
	var t := fposmod(clock + later + index * 0.7, round_of)
	return 0 if t < quiet else (1 if t < quiet + warn else 2)


func step(delta: float) -> void:
	clock += delta
	for bat: QuestBat in bats.values():
		bat.step(delta)
	_traps.queue_redraw()


func reset() -> void:
	clock = 0.0
	for bat: QuestBat in bats.values():
		bat.reset()


## The trap that gets a cat of this body: its kind, or nothing.
func hurts(body: Rect2) -> String:
	for index: int in data.traps:
		match data.traps[index]:
			"spikes":
				if trap_state(index) == 2 and Rect2(point(index, SPIKES.x, 0.4),
						Vector2((SPIKES.y - SPIKES.x) * T, 0.4 * T)).intersects(body):
					return "spikes"
			"steam":
				if trap_state(index) == 2 and Rect2(point(index, JET - 0.35, JET_HIGH),
						Vector2(0.7 * T, JET_HIGH * T)).intersects(body):
					return "steam"
			"bat":
				if bats[index].hits(body):
					return "bat"
			"saw":
				if saws[index].hurts(body):
					return "saw"
	return ""


func _draw_traps(node: Node2D) -> void:
	for index: int in data.traps:
		match data.traps[index]:
			"spikes":
				var picture: Texture2D = _art["temple_spike"]
				var state := trap_state(index)
				var high: float = [9.0, 17.0, 50.0][state]
				var x := point(index, SPIKES.x).x
				var foot := point(index, SPIKES.x).y
				while x < point(index, SPIKES.y).x - 22.0:
					var shake := sin(clock * 50.0 + x) * 2.5 if state == 1 else 0.0
					# The pack's points hang from a ceiling: these are turned about.
					node.draw_set_transform(Vector2(x + shake, foot), 0.0, Vector2(1, -1))
					node.draw_texture_rect_region(picture, Rect2(0, 0, 22, high), Rect2(0,
						picture.get_height() * (1.0 - high / 50.0), picture.get_width(),
						picture.get_height() * high / 50.0))
					x += 26.0
				node.draw_set_transform(Vector2.ZERO)
			"steam":
				var state := trap_state(index)
				if state == 0:
					continue
				var foot := point(index, JET)
				var high := (JET_HIGH if state == 2 else 0.35) * T
				var puffs := 14 if state == 2 else 4
				for p in puffs:
					var rise := fposmod(clock * 2.2 + p / float(puffs), 1.0)
					var place := foot + Vector2(sin(p * 2.7 + clock * 9.0) * (6.0 + rise * 18.0), -14 - rise * high)
					node.draw_circle(place, 9.0 + rise * (22.0 if state == 2 else 8.0),
						Color(0.93, 0.96, 0.98, 0.9 - rise * 0.55))
