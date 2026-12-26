class_name CaveMaze
## Level 7: rooms on a grid, joined into a maze with dead ends. The yellow and the
## blue key are at the end of two of them, the chest behind both doors at the end
## of a third.
##
## A room is WIDE x HIGH tiles: five rows of air over three of rock. Side by side
## rooms are joined by a passage two tiles high. To go up, ledges zigzag to a
## hatch of ledges in the floor of the room above: jump up through it, or drop down
## with the Down key. Dangers (CaveRoomMaker.MAZE_KINDS) are only in rooms with no
## way up or down, which are crossed like those of level 6.

const COLUMNS := 6        # rooms
const ROWS := 4
const WIDE := 18          # tiles of a room
const HIGH := 8
const TOP := 2            # rows of rock above the first rooms
const FLOOR := 5          # the floor row, counted inside a room
const SHAFT := 6          # first column of a way up, and its width
const SHAFT_WIDE := 6
const DANGEROUS := 12     # rooms, at most: half of them

# Ways out of a room, as bits.
const LEFT := 1
const RIGHT := 2
const UP := 4
const DOWN := 8
const STEPS := {LEFT: Vector2i(-1, 0), RIGHT: Vector2i(1, 0), UP: Vector2i(0, -1),
	DOWN: Vector2i(0, 1)}


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	plan.maze = _design(random)
	plan.rooms = [0]
	for row in ROWS:
		plan.floors.append(TOP + row * HIGH + FLOOR)

	var links: Array = plan.maze.links
	var grid: Array = []    # strings, one for each row of the map
	for row in TOP + ROWS * HIGH:
		grid.append("#".repeat(COLUMNS * WIDE))
	for index in links.size():
		_draw_room(grid, plan.maze, index, random)
	# The ways up go through the floor of the room above, so they come last.
	for index in links.size():
		if links[index] & UP:
			_draw_way_up(grid, cell_of_index(index), random)

	for row in grid.size():
		plan.cave.append(grid[row])
		for column in grid[row].length():
			match grid[row][column]:
				"o":
					plan.coins.append(Vector2(column, row))
				"@":
					plan.spawn_column = column
	return plan


static func index_of(cell: Vector2i, columns := COLUMNS) -> int:
	return cell.y * columns + cell.x


static func cell_of_index(index: int, columns := COLUMNS) -> Vector2i:
	return Vector2i(index % columns, index / columns)


## The room a cat with its feet here is in: a room goes down to the rock under
## its floor, so a cat falling into a pit is still in it.
static func cell_of(at: Vector2, size := Vector2i(COLUMNS, ROWS)) -> Vector2i:
	return Vector2i(clampi(floori(at.x / (WIDE * Art.TILE)), 0, size.x - 1),
		clampi(floori(((at.y - 2.0) / Art.TILE - TOP) / HIGH), 0, size.y - 1))


## Where to come back to in a room: on the floor, at one side, away from dangers.
static func safe_spot(cell: Vector2i, left: bool) -> Vector2:
	var column := cell.x * WIDE + (2 if left else WIDE - 3)
	return Vector2((column + 0.5) * Art.TILE, (TOP + cell.y * HIGH + FLOOR) * Art.TILE)


# ------------------------------------------------------------------- the maze

# {links: the ways out of every room, start, chest: rooms, keys: {letter: room},
# dangers: {index of a room: its kind}}
static func _design(random: RandomNumberGenerator) -> Dictionary:
	while true:
		var links := _tree(random)
		var flat: Array[int] = []    # no way up or down
		var ends: Array[int] = []    # one way out
		var chest_ends: Array[int] = []    # entered from the left
		for index in links.size():
			var ways: int = links[index]
			if ways & (UP | DOWN) == 0:
				flat.append(index)
			if ways in [LEFT, RIGHT, UP, DOWN]:
				ends.append(index)
				if ways == LEFT:
					chest_ends.append(index)
		if flat.size() < 10 or chest_ends.is_empty() or ends.size() < 4:
			continue

		# The chest at a dead end entered from the left, as the chest opens on
		# that side only, and its doors need a side passage.
		var chest := chest_ends[random.randi_range(0, chest_ends.size() - 1)]
		var from_chest := _distances(links, chest)
		var start := -1
		for index in flat:
			if index != chest and (start < 0 or from_chest[index] > from_chest[start]):
				start = index
		# The keys at dead ends far from the start, and from each other.
		ends.erase(chest)
		ends.erase(start)
		if ends.size() < 2:
			continue
		var from_start := _distances(links, start)
		var first := ends[0]
		for index in ends:
			if from_start[index] > from_start[first]:
				first = index
		ends.erase(first)
		var from_first := _distances(links, first)
		var second := ends[0]
		for index in ends:
			if mini(from_start[index], from_first[index]) \
					> mini(from_start[second], from_first[second]):
				second = index
		if from_start[first] < 6 or mini(from_start[second], from_first[second]) < 4:
			continue
		var keys := [first, second]
		if random.randi_range(0, 1):
			keys.reverse()

		# Dangers: in front of the keys first, then anywhere flat.
		var guarded: Array = []
		var others: Array = []
		for index in flat:
			if index in keys:
				guarded.append(index)
			elif index != start and index != chest:
				others.append(index)
		var picked := (guarded + CaveGenerator._shuffled(others, random)).slice(0, DANGEROUS)
		var kinds := CaveGenerator._shuffled(CaveRoomMaker.MAZE_KINDS, random)
		var dangers := {}
		for i in picked.size():
			dangers[picked[i]] = kinds[i % kinds.size()]

		return {"size": Vector2i(COLUMNS, ROWS), "links": links, "start": cell_of_index(start), "chest": cell_of_index(chest),
			"keys": {"K": cell_of_index(keys[0]), "J": cell_of_index(keys[1])},
			"dangers": dangers}
	return {}


# A spanning tree of the grid (Kruskal), with more passages sideways than up, so
# that there are long corridors.
static func _tree(random: RandomNumberGenerator) -> Array:
	var walls: Array = []    # [weight, room, way, the room on the other side]
	for index in COLUMNS * ROWS:
		var cell := cell_of_index(index)
		if cell.x < COLUMNS - 1:
			walls.append([random.randf() * 0.6, index, RIGHT, index + 1])
		if cell.y < ROWS - 1:
			walls.append([random.randf(), index, DOWN, index + COLUMNS])
	walls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

	var links: Array = []
	var group: Array = []
	for index in COLUMNS * ROWS:
		links.append(0)
		group.append(index)
	for wall: Array in walls:
		var a: int = group[wall[1]]
		var b: int = group[wall[3]]
		if a == b:
			continue
		links[wall[1]] |= wall[2]
		links[wall[3]] |= LEFT if wall[2] == RIGHT else UP
		for index in group.size():
			if group[index] == b:
				group[index] = a
	return links


# How many rooms away each room is from this one.
static func _distances(links: Array, from: int, columns := COLUMNS) -> Array:
	var far: Array = []
	far.resize(links.size())
	far.fill(-1)
	far[from] = 0
	var next: Array[int] = [from]
	while not next.is_empty():
		var index: int = next.pop_front()
		for way: int in STEPS:
			if links[index] & way == 0:
				continue
			var other := index_of(cell_of_index(index, columns) + STEPS[way], columns)
			if far[other] < 0:
				far[other] = far[index] + 1
				next.append(other)
	return far


# ------------------------------------------------------------------- drawing

# Writes `letters` at this column and row of a room.
static func _put(grid: Array, cell: Vector2i, column: int, row: int, letters: String) -> void:
	CaveRoomMaker._put(grid, cell.x * WIDE + column, TOP + cell.y * HIGH + row, letters)


static func _draw_room(grid: Array, maze: Dictionary, index: int,
		random: RandomNumberGenerator) -> void:
	var cell := cell_of_index(index)
	var ways: int = maze.links[index]
	if maze.dangers.has(index):
		var room := CaveRoomMaker.build(maze.dangers[index], random)
		for row in HIGH:
			_put(grid, cell, 0, row, room[5 + row])
	else:
		for row in FLOOR:
			_put(grid, cell, 1, row, ".".repeat(WIDE - 2))

	# The passages to the sides, two tiles high.
	for row in [FLOOR - 2, FLOOR - 1]:
		_put(grid, cell, 0, row, "." if ways & LEFT else "#")
		_put(grid, cell, WIDE - 1, row, "." if ways & RIGHT else "#")

	# The column of the far side from the way in, for what a dead end holds.
	var far := WIDE - 3 if ways == LEFT else 2
	if not ways in [LEFT, RIGHT]:
		far = WIDE - 3 if random.randi_range(0, 1) else 2

	if cell == maze.chest:
		# Both doors, with rock above them, then the chest.
		for door: Array in [["D", 7], ["E", 10]]:
			for row in FLOOR - 2:
				_put(grid, cell, door[1], row, "#")
			for row in [FLOOR - 2, FLOOR - 1]:
				_put(grid, cell, door[1], row, door[0])
		_put(grid, cell, WIDE - 4, FLOOR - 1, "C")
		return
	if cell == maze.start:
		_put(grid, cell, 4, FLOOR - 1, "@")
		return
	for key: String in maze.keys:
		if cell == maze.keys[key]:
			_put(grid, cell, far, FLOOR - 1, key)
			return
	if not maze.dangers.has(index):    # a calm room: some coins
		var column := random.randi_range(3, WIDE - 7)
		for i in 3:
			_put(grid, cell, column + i, FLOOR - 1, "o")


# From the floor of this room to the one above: seven ledges, left and right in
# turn, and the hatch.
static func _draw_way_up(grid: Array, cell: Vector2i, random: RandomNumberGenerator) -> void:
	var above := cell + Vector2i(0, -1)
	# The rock of the floor above (its rows 6 and 7) is opened.
	for row in [FLOOR + 1, FLOOR + 2]:
		_put(grid, above, SHAFT, row, ".".repeat(SHAFT_WIDE))
	_put(grid, above, SHAFT, FLOOR, "=".repeat(SHAFT_WIDE))    # the hatch
	var side := random.randi_range(0, 1)
	for step in range(1, HIGH):
		var length := random.randi_range(2, 3)
		var column := SHAFT if (step + side) % 2 == 0 else SHAFT + SHAFT_WIDE - length
		# Levels 6 and 7 are in the rows of the room above.
		var room := cell if step <= FLOOR else above
		var row := FLOOR - step if step <= FLOOR else FLOOR - step + HIGH
		_put(grid, room, column, row, "=".repeat(length))
		if step % 2 == 1 and step < HIGH - 1:    # a coin above every other ledge
			var coin_room := cell if step + 1 <= FLOOR else above
			var coin_row := FLOOR - step - 1 if step + 1 <= FLOOR else FLOOR - step - 1 + HIGH
			_put(grid, coin_room, column + 1, coin_row, "o")
