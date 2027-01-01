class_name Cave
extends Node2D
## The Ice Caverns: turns the grid of CaveRooms into rock, ledges, traps and
## switches, and runs them. Main asks `hurts` and `entrance`.
##
## Rows count down from the top: the floor of every room is the top of row 10.
## The art comes from tools/import_cave_art.sh; only the pressure plate is drawn
## here.

const T := Art.TILE
const FLOOR_ROW := 10
const PLATE_SECONDS := 5.5    # the gate stays open that long after a plate
# The two keys, "K" yellow and "J" blue: their picture and what a door says.
const KEYS := {
	"K": {"art": "cave/key", "locked": "DOOR_LOCKED_YELLOW"},
	"J": {"art": "cave/key_blue", "locked": "DOOR_LOCKED_BLUE"},
}
const DOORS := {"D": "K", "E": "J"}    # the key that opens each door letter
# The empty border around the art of the edge tiles, in pixels of the 256.
const SIDE_MARGIN := 56.0
const BOTTOM_MARGIN := 30.0
const TOP_MARGIN := 24.0      # a floor has some depth: paws go into it a little
const OUTLINE := Color("1b2f55")
const BACK_WALL := Color("0b1430")
# The three blues of the ice shader: rock, scenery behind, crumbling ledges.
const ROCK := [Color("0d1a36"), Color("2c5083"), Color("b4ddf8")]
const FAR := [Color("0a1230"), Color("122044"), Color("1d3563")]
const FRAGILE := [Color("2b4f7d"), Color("86b6dc"), Color("effaff")]
# The colour of each lever of level 8 and of the gate it opens.
const MARKS := [Color("ff5d5d"), Color("4fd67a"), Color("c77dff"), Color("ffffff")]

var cat: Cat                        # set by Main once the cat exists
var spawn: Vector2
var spiders: Array[Spider] = []
var keys := {}                      # letters of the keys the cat holds
var height := 0.0                   # of the whole map, in pixels
# In the maze of level 7 only.
var cell := Vector2i(-1, -1)        # the room the cat is in
var visited := {}                   # rooms it has been in
var _back: Vector2                  # where it comes back to after a death
var _map: MazeMap

var _plan: LevelPlan
var _pieces: Array[Piece] = []
var _key_icons := {}                # one in the HUD for each key
var _looks := {}                    # one material for each set of blues
var _random := RandomNumberGenerator.new()
var gate_bars := "cave/shard_1"     # the picture of each bar of a gate


static func create(plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> Cave:
	var cave := Cave.new()
	cave._plan = plan
	cave._random.seed = plan.seed_value ^ 0x1ce
	cave.height = plan.cave.size() * T
	cave.process_physics_priority = 5    # after the cat has moved, before Main
	cave._build_background()
	cave._build_scenery()
	cave._build_rock()
	cave._build_things(on_coin, on_chest)
	cave._build_key_icon()
	if not plan.maze.is_empty():
		cave._build_map()
	return cave


func _physics_process(delta: float) -> void:
	if cat == null:
		return
	if _map != null:
		_follow_rooms()
	for piece in _pieces:
		piece.step(delta, cat)
	# The gates of a room with plates are open while any of them says so.
	var pressed := {}
	for piece in _pieces:
		if piece is Plate:
			pressed[piece.room] = pressed.get(piece.room, false) or piece.is_open()
	for room: int in pressed:
		set_gates(room, pressed[room])
	for key: String in _key_icons:
		_key_icons[key].visible = keys.has(key)


## Is this box, the cat, on a spike, a bat or under a falling icicle?
func hurts(body: Rect2) -> bool:
	body.position -= position
	return _pieces.any(func(piece: Piece) -> bool: return piece.kills(body))


## After a death: what fell is back. Levers, the key and the door stay as they are.
func reset() -> void:
	for piece in _pieces:
		piece.reset()


## Where to come back to: the entrance of the room the cat, at this place, is in.
func entrance(at: Vector2) -> Vector2:
	if _map != null:
		return _back
	var index := _room_of(floori(at.x / T))
	if index == 0:
		return spawn
	return Vector2((_plan.rooms[index] + 1.5) * T, FLOOR_ROW * T)


func _room_of(column: int) -> int:
	var index := 0
	for i in _plan.rooms.size():
		if column >= _plan.rooms[i]:
			index = i
	return index


# Notes the room the cat is in, and the side it came in by.
func _follow_rooms() -> void:
	var now := CaveMaze.cell_of(cat.position, _plan.maze.size)
	if now != cell:
		if cell != Vector2i(-1, -1):
			var middle := (now.x + 0.5) * CaveMaze.WIDE * T
			_back = CaveMaze.safe_spot(now, cat.position.x < middle)
		cell = now
		_visit(now)
	_map.queue_redraw()


# A tall room is seen as a whole.
func _visit(at: Vector2i) -> void:
	visited[at] = true
	var columns: int = _plan.maze.size.x
	var index := CaveMaze.index_of(at, columns)
	var tall: Dictionary = _plan.maze.get("tall", {})
	if tall.has(index):
		visited[at + Vector2i(0, 1)] = true
	elif tall.has(index - columns):
		visited[at - Vector2i(0, 1)] = true


# ------------------------------------------------------------------- building

func _at(column: int, row: int) -> String:
	if row < 0 or row >= _plan.cave.size() or column < 0 or column >= _plan.cave[0].length():
		return "#"    # rock all around the map
	return _plan.cave[row][column]


func _rock(column: int, row: int) -> bool:
	return _at(column, row) == "#"


func _look(blues: Array) -> ShaderMaterial:
	if not _looks.has(blues):
		var look := ShaderMaterial.new()
		look.shader = load("res://scripts/ice_rock.gdshader")
		look.set_shader_parameter("dark", blues[0])
		look.set_shader_parameter("mid", blues[1])
		look.set_shader_parameter("light", blues[2])
		_looks[blues] = look
	return _looks[blues]


func _build_background() -> void:
	var columns := _plan.cave[0].length()
	var rows := _plan.cave.size()

	var wall := ColorRect.new()
	wall.color = BACK_WALL
	wall.size = Vector2(columns * T, rows * T)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wall.z_index = -20
	add_child(wall)

	# Rock all around, further than any screen can see.
	var margin := 12 * T
	for band: Rect2 in [
			Rect2(-margin, -margin, margin, rows * T + 2 * margin),
			Rect2(columns * T, -margin, margin, rows * T + 2 * margin),
			Rect2(0, -margin, columns * T, margin),
			Rect2(0, rows * T, columns * T, margin)]:
		var sprite := Sprite2D.new()
		sprite.texture = Art.tex("cave/flat-color-square")
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_rect = Rect2(Vector2.ZERO, band.size / Art.TILE_SCALE)
		sprite.scale = Vector2(Art.TILE_SCALE, Art.TILE_SCALE)
		sprite.position = band.position
		sprite.material = _look(ROCK)
		sprite.z_index = -12
		add_child(sprite)


# Pillars from floor to ceiling far behind, stalagmites and glowing crystals on
# the floor. Nothing here touches the cat.
func _build_scenery() -> void:
	for floor_row: int in _plan.floors if not _plan.floors.is_empty() else [FLOOR_ROW]:
		_build_floor_scenery(floor_row)


func _build_floor_scenery(floor_row: int) -> void:
	var floor_y := floor_row * T
	var column := 3
	while column < _plan.cave[0].length() - 2:
		var highest := _ceiling_row(column, floor_row)
		var top := floor_row - 1
		while top > highest and not _rock(column, top - 1):
			top -= 1
		var open := floor_y - top * T
		if not _rock(column, floor_row - 1) and open >= 4 * T:
			var pillar := Art.standing("cave/pillar_%d" % _random.randi_range(1, 5),
				Vector2((column + 0.5) * T, floor_y + 6), (open + 24) / 768.0, -18)
			pillar.material = _look(FAR)
			add_child(pillar)
		column += _random.randi_range(5, 7)

	for x in range(2, _plan.cave[0].length() - 2):
		# Only on bare floor.
		if _at(x, floor_row - 1) != "." or not _rock(x, floor_row):
			continue
		var feet := Vector2((x + _random.randf()) * T, floor_y + 4)
		var roll := _random.randf()
		if roll < 0.07:
			var rock := Art.standing("cave/rock_%d" % _random.randi_range(1, 3), feet,
				_random.randf_range(0.3, 0.45), -17)
			rock.material = _look(FAR)
			add_child(rock)
		elif roll < 0.16:
			var size := _random.randf_range(0.28, 0.42)
			var glow := Sprite2D.new()
			glow.texture = Art.tex("cave/glow")
			glow.position = feet - Vector2(0, 30)
			glow.scale = Vector2(0.7, 0.7)
			glow.modulate = Color(1, 1, 1, 0.45)
			glow.z_index = -16
			add_child(glow)
			add_child(Art.standing("cave/crystal_%d" % _random.randi_range(1, 4), feet, size, -6))


# How high a pillar may go. In the maze it stops at the ceiling of its room,
# shaft or not.
func _ceiling_row(column: int, floor_row: int) -> int:
	if _plan.maze.is_empty():
		return 0
	var cell_row := (floor_row - CaveMaze.TOP - CaveMaze.FLOOR) / CaveMaze.HIGH
	var index: int = cell_row * _plan.maze.size.x + column / CaveMaze.WIDE
	if _plan.maze.get("tall", {}).has(index - _plan.maze.size.x):    # its lower half
		return floor_row - CaveMaze.HIGH - CaveMaze.FLOOR
	return floor_row - CaveMaze.FLOOR


# Draws a tile so that its art, without the empty border given in `margin`
# (left, top, right, bottom), fills `area`.
func _tile(name: String, area: Rect2, z: int, margin := Vector4.ZERO, mirrored := false) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("cave/" + name)
	sprite.centered = false
	sprite.flip_h = mirrored
	var size := Vector2(area.size.x / (256.0 - margin.x - margin.z),
		area.size.y / (256.0 - margin.y - margin.w))
	sprite.scale = size
	sprite.position = area.position - Vector2(margin.x, margin.y) * size
	sprite.material = _look(ROCK)
	sprite.z_index = z
	add_child(sprite)


func _draw_rock(column: int, row: int) -> void:
	var cell := Rect2(column * T, row * T, T, T)
	var left := _rock(column - 1, row)
	var right := _rock(column + 1, row)

	if not _rock(column, row - 1):    # a floor
		var name := "top-edge-square"
		if not left:
			name = "outer-top-left"
		elif not right:
			name = "outer-top-right"
		# Where a wall rises beside it, the floor reaches the drawn face of the wall.
		var inset := SIDE_MARGIN * T / 256.0
		if left and _rock(column - 1, row - 1):
			cell = cell.grow_side(SIDE_LEFT, inset)
		if right and _rock(column + 1, row - 1):
			cell = cell.grow_side(SIDE_RIGHT, inset)
		var lip := Vector4(SIDE_MARGIN if not left else 0.0, TOP_MARGIN,
			SIDE_MARGIN if left and not right else 0.0, 0)
		_tile(name, cell, -10, lip)
		return

	var below := _rock(column, row + 1)
	if not left and not right:    # a wall one tile thick: a face on each side
		var half := Vector4(SIDE_MARGIN, 0, 0, 0.0 if below else BOTTOM_MARGIN)
		var face := "left-edge-2" if below else "left-bottom-outer"
		_tile(face, Rect2(cell.position, Vector2(T / 2, T)), -11, half)
		half = Vector4(0, 0, SIDE_MARGIN, half.w)    # the same, mirrored
		_tile(face, Rect2(cell.position + Vector2(T / 2, 0), Vector2(T / 2, T)), -11, half, true)
		return
	var margin := Vector4(0.0 if left else SIDE_MARGIN, 0, 0.0 if right else SIDE_MARGIN,
		0.0 if below else BOTTOM_MARGIN)
	var name := "flat-color-square"
	var mirrored := false
	if not below:    # a ceiling
		name = "bottom-edge-square"
		if not left:
			name = "left-bottom-outer"
		elif not right:
			name = "right-bottom-outer"
	elif not left:
		name = "left-edge-2"
	elif not right:
		name = "left-edge-2"
		mirrored = true
	_tile(name, cell, -11, margin, mirrored)


func _build_rock() -> void:
	for row in _plan.cave.size():
		for column in _plan.cave[row].length():
			if _rock(column, row):
				_draw_rock(column, row)

	# Solid boxes, as large as possible so the cat never snags on a seam.
	var done := {}
	for row in _plan.cave.size():
		for column in _plan.cave[row].length():
			if not _rock(column, row) or done.has(Vector2i(column, row)):
				continue
			var width := 1
			while column + width < _plan.cave[row].length() and _rock(column + width, row) \
					and not done.has(Vector2i(column + width, row)):
				width += 1
			var rows := 1
			while row + rows < _plan.cave.size() and range(width).all(func(i: int) -> bool:
					return _rock(column + i, row + rows) and not done.has(Vector2i(column + i, row + rows))):
				rows += 1
			for x in width:
				for y in rows:
					done[Vector2i(column + x, row + y)] = true
			add_child(_solid(Rect2(column * T, row * T, width * T, rows * T)))


static func _solid(rect: Rect2, one_way := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = one_way
	body.add_child(collision)
	return body


# A ledge `width` pixels wide whose walking surface is at the node: two ends and
# as many middle pieces as fit between them.
func _ledge_art(width: float, blues: Array) -> Node2D:
	var art := Node2D.new()
	var end := minf(188 * Art.TILE_SCALE, width / 2.0)
	var middle := width - 2 * end
	var parts: Array = [["platform-left-edge", 0.0, end], ["platform-right-edge", width - end, end]]
	var count := maxi(1, roundi(middle / T))
	for i in count:
		parts.append(["platform-short", end + i * middle / count, middle / count])
	for part: Array in parts:
		if part[2] <= 0:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = Art.tex("cave/" + part[0])
		sprite.centered = false
		sprite.position = Vector2(part[1], -TOP_MARGIN * Art.TILE_SCALE)
		sprite.scale = Vector2(part[2] / sprite.texture.get_width(), Art.TILE_SCALE)
		sprite.material = _look(blues)
		art.add_child(sprite)
	return art


# Calls `made` for every run of `letter` along the rows: column, row, length.
func _each_run(letter: String, made: Callable) -> void:
	for row in _plan.cave.size():
		var start := -1
		for column in _plan.cave[row].length() + 1:
			if column < _plan.cave[row].length() and _plan.cave[row][column] == letter:
				if start < 0:
					start = column
			elif start >= 0:
				made.call(start, row, column - start)
				start = -1


func _build_things(on_coin: Callable, on_chest: Callable) -> void:
	_each_run("=", func(column: int, row: int, length: int) -> void:
		var art := _ledge_art(length * T, ROCK)
		art.position = Vector2(column * T, row * T)
		art.z_index = -5
		add_child(art)
		var body := _solid(Rect2(column * T, row * T, length * T, 20), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body))
	_each_run("-", func(column: int, row: int, length: int) -> void:
		_add_piece(Crumble.new(length * T, _ledge_art(length * T, FRAGILE)),
			Vector2(column * T, row * T), column))
	_each_run("b", func(column: int, row: int, length: int) -> void:
		_add_piece(Bat.new(column * T, (column + length) * T, (row + 0.5) * T, _random.randf()),
			Vector2(column * T, (row + 0.5) * T), column))
	_each_run("s", func(column: int, row: int, length: int) -> void:
		var spider := _new_spider(column * T, (column + length) * T, (row + 1) * T,
			_random.randf(), 1.0 if _random.randi_range(0, 1) else -1.0)
		add_child(spider)
		spiders.append(spider))

	for row in _plan.cave.size():
		for column in _plan.cave[row].length():
			var middle := Vector2((column + 0.5) * T, (row + 0.5) * T)
			var feet := Vector2((column + 0.5) * T, (row + 1) * T)
			match _plan.cave[row][column]:
				"@":
					spawn = feet
				"o":
					var coin := Coin.new()
					coin.position = middle
					coin.collected.connect(on_coin)
					add_child(coin)
				"C":
					var chest := Chest.new()
					chest.position = feet
					chest.opened.connect(on_chest)
					add_child(chest)
				"^", "~":
					_add_piece(Spikes.new(_plan.cave[row][column] == "~"),
						Vector2(column * T, row * T), column)
				"i":
					var floor_row := row + 1
					while not _at(column, floor_row) in ["#", "=", "-"]:
						floor_row += 1
					var home := Vector2((column + 0.5) * T, row * T)
					_add_piece(Icicle.new(home, floor_row * T), home, column)
				"K", "J":
					_add_piece(CaveKey.new(self, _plan.cave[row][column]), middle, column)
				"L":
					var mark := _wired(Vector2i(column, row))
					_add_piece(Lever.new(self, mark if _is_far(mark) else -1), feet, column, mark)
				"P":
					_add_piece(Plate.new(), feet, column, _wired(Vector2i(column, row)))
				"G", "D", "E":
					var letter: String = _plan.cave[row][column]
					if _at(column, row - 1) == letter:
						continue    # one piece for the whole height
					var rows := 1
					while _at(column, row + rows) == letter:
						rows += 1
					if letter == "G":
						var wire := _wired(Vector2i(column, row))
						# Only the gates of levers have a number to show.
						var mark := wire if _is_far(wire) else -1
						var gate := Gate.new(rows * T, mark)
						gate.bars = gate_bars
						_add_piece(gate, Vector2(column * T, row * T), column, wire)
					else:
						_add_piece(Door.new(self, rows * T, DOORS[letter]),
							Vector2((column + 0.5) * T, (row + rows) * T), column)


# What walks where the grid has "s".
func _new_spider(left: float, right: float, surface: float, start: float,
		direction: float) -> Spider:
	return Spider.create(left, right, surface, start, direction)


# The number that ties this tile's lever or plate to a gate, in the maze of level
# 8. Elsewhere -1: they act on the gates of their room.
func _wired(tile: Vector2i) -> int:
	return _plan.maze.get("wires", {}).get(tile, -1)


# Is this the number of a lever with its gate elsewhere?
func _is_far(wire: int) -> bool:
	return wire >= 0 and wire < _plan.maze.get("gates", []).size()


func _add_piece(piece: Piece, at: Vector2, column: int, wire := -1) -> void:
	piece.position = at
	piece.room = wire if wire >= 0 else _room_of(column)
	add_child(piece)
	_pieces.append(piece)


## Is the gate of this number open?
func is_open(wire: int) -> bool:
	return _pieces.any(func(piece: Piece) -> bool:
		return piece is Gate and piece.room == wire and piece.open)


# A disc with the number of a lever and its gate, in their colour.
static func _badge(mark: int) -> Node2D:
	var badge := Node2D.new()
	for circle: Array in [[20.0, OUTLINE], [16.0, MARKS[mark]]]:
		var disc := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 20:
			points.append(Vector2.from_angle(i * TAU / 20) * circle[0])
		disc.polygon = points
		disc.color = circle[1]
		badge.add_child(disc)
	var label := Label.new()
	label.text = str(mark + 1)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", OUTLINE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(-20, -20)
	label.size = Vector2(40, 40)
	badge.add_child(label)
	badge.z_index = 3
	return badge


## Opens or closes the gates of a room.
func set_gates(room: int, open: bool) -> void:
	for piece in _pieces:
		if piece is Gate and piece.room == room:
			piece.open = open


func _build_key_icon() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	var x := 44.0
	for key: String in KEYS:
		var icon := Sprite2D.new()
		icon.texture = Art.tex(KEYS[key].art)
		icon.scale = Vector2(0.45, 0.45)
		icon.position = Vector2(x, 180)    # under the lives
		icon.visible = false
		hud.add_child(icon)
		_key_icons[key] = icon
		x += 36


func _build_map() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	_map = MazeMap.create(self, _plan.maze)
	hud.add_child(_map)
	cell = _plan.maze.start
	_visit(cell)
	_back = spawn


# A short text above a lever or the door. It is a translation key.
static func _hint(text: String, above: float) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-200, -above)
	label.size = Vector2(400, 30)
	label.z_index = 3
	label.visible = false
	return label


static func _cat_box(feet: Vector2) -> Rect2:
	return Rect2(feet - Vector2(28, 72), Vector2(56, 72))    # as in Cat.tscn


# --------------------------------------------------------------------- pieces

## Something of the cave that moves, can be used or can kill.
class Piece extends Node2D:
	var room := 0

	# The cat's feet as the cave counts: it need not be at the origin, such as the
	# mine of level 9, under the grass.
	func _feet(cat: Cat) -> Vector2:
		return cat.position - (get_parent() as Node2D).position

	func step(_delta: float, _cat: Cat) -> void:
		pass

	func kills(_body: Rect2) -> bool:
		return false

	func reset() -> void:
		pass


class Spikes extends Piece:
	const HIDDEN := 1.6     # seconds, then a short warning, then out
	const WARNING := 0.4
	const OUT := 1.2
	const SIZE := 0.41      # of the 78 pixel picture: three fit in a tile

	var _timed: bool
	var _time := 0.0
	var _stage := 3         # picture: 1 hidden, 2 tip, 3 out
	var _cones: Array[Sprite2D] = []

	func _init(timed: bool) -> void:
		_timed = timed
		if timed:
			_stage = 1

	func _ready() -> void:
		for i in 3:
			var cone := Art.standing("cave/spike_%d" % _stage,
				Vector2(16 + i * 32, Art.TILE + 4), SIZE, 0)
			add_child(cone)
			_cones.append(cone)

	func step(delta: float, _cat: Cat) -> void:
		if not _timed:
			return
		_time = fmod(_time + delta, HIDDEN + WARNING + OUT)
		var stage := 1
		if _time >= HIDDEN + WARNING:
			stage = 3
		elif _time >= HIDDEN:
			stage = 2
		if stage != _stage:
			_stage = stage
			for cone in _cones:
				cone.texture = Art.tex("cave/spike_%d" % stage)

	func kills(body: Rect2) -> bool:
		return _stage == 3 and Rect2(position + Vector2(10, 58), Vector2(76, 38)).intersects(body)


class Icicle extends Piece:
	const LENGTH := 84.0
	const SHAKE := 0.3
	const GRAVITY := 2400.0
	const BACK_AFTER := 3.0

	enum { HANGING, SHAKING, FALLING, GONE }

	var _home: Vector2
	var _floor: float
	var _reach: float       # the cat this close sets it off
	var _state := HANGING
	var _time := 0.0
	var _speed := 0.0

	func _init(home: Vector2, floor_y: float) -> void:
		_home = home
		_floor = floor_y
		# Far enough that a cat which does not stop is under it when it lands.
		var fall := sqrt(2.0 * maxf(0.0, floor_y - home.y - LENGTH) / GRAVITY)
		_reach = 380.0 * (SHAKE + fall) * 0.95

	func _ready() -> void:
		var shard := Sprite2D.new()
		shard.texture = Art.tex("cave/shard_2")
		shard.flip_v = true    # point down
		shard.scale = Vector2(40.0 / shard.texture.get_width(), LENGTH / shard.texture.get_height())
		shard.position = Vector2(0, LENGTH / 2.0 - 4)
		shard.modulate = Color(0.85, 0.95, 1.0)
		add_child(shard)

	func step(delta: float, cat: Cat) -> void:
		_time += delta
		match _state:
			HANGING:
				if absf(_feet(cat).x - _home.x) < _reach \
						and _feet(cat).y > _home.y and _feet(cat).y <= _floor + 4:
					_state = SHAKING
					_time = 0.0
			SHAKING:
				position.x = _home.x + sin(_time * 70.0) * 3.0
				if _time >= SHAKE:
					position.x = _home.x
					_state = FALLING
					_speed = 0.0
			FALLING:
				_speed += GRAVITY * delta
				position.y += _speed * delta
				if position.y + LENGTH >= _floor:
					_state = GONE
					_time = 0.0
					visible = false
					Sound.play("shatter", -6)
			GONE:
				if _time >= BACK_AFTER:
					reset()

	func kills(body: Rect2) -> bool:
		return _state == FALLING \
			and Rect2(position + Vector2(-14, 10), Vector2(28, LENGTH - 14)).intersects(body)

	func reset() -> void:
		_state = HANGING
		position = _home
		visible = true
		reset_physics_interpolation()


class Bat extends Piece:
	const SPEED := 150.0
	const HALF_WIDTH := 44.0
	const BODY := Rect2(-24, -22, 48, 44)    # smaller than the drawing, to be fair
	const CENTRE := Vector2(16, 14)          # from the body to the middle of the picture
	const SWOOP_PACE := 2.2                  # radians per second

	var swoop := 0.0    # pixels it also dips and rises, slowly

	var _left: float
	var _right: float
	var _height: float
	var _direction := 1.0
	var _time := 0.0
	var _sprite := AnimatedSprite2D.new()

	func _init(left: float, right: float, at_height: float, start: float) -> void:
		_left = left + HALF_WIDTH
		_right = right - HALF_WIDTH
		_height = at_height
		_time = start * TAU
		z_index = 2

	func _ready() -> void:
		var frames := SpriteFrames.new()
		Art.add_animation(frames, "fly", "cave/bat_", 8, 14, true)
		_sprite.sprite_frames = frames
		_sprite.scale = Vector2(0.8, 0.8)
		add_child(_sprite)
		_sprite.play("fly")
		position.x = lerpf(_left, _right, fmod(_time, 1.0))
		_face()
		reset_physics_interpolation()

	func _face() -> void:
		_sprite.flip_h = _direction > 0    # the artwork faces left
		_sprite.offset = Vector2(-CENTRE.x if _sprite.flip_h else CENTRE.x, CENTRE.y)

	func step(delta: float, _cat: Cat) -> void:
		_time += delta
		position.x += _direction * SPEED * delta
		if position.x <= _left or position.x >= _right:
			position.x = clampf(position.x, _left, _right)
			_direction = -_direction
			_face()
		position.y = _height + sin(_time * SWOOP_PACE) * swoop + sin(_time * 5.0) * 8.0

	func kills(body: Rect2) -> bool:
		return visible and Rect2(position + BODY.position, BODY.size).intersects(body)


class Crumble extends Piece:
	const HOLDS := 0.55     # seconds once the cat is on it
	const BACK_AFTER := 3.0

	enum { SOLID, CRACKING, GONE }

	var _width: float
	var _art: Node2D
	var _state := SOLID
	var _time := 0.0
	var _shape: CollisionShape2D

	func _init(width: float, art: Node2D) -> void:
		_width = width
		_art = art

	func _ready() -> void:
		add_child(_art)
		var x := 24.0
		while x < _width - 20:    # cracks
			var crack := Line2D.new()
			crack.points = PackedVector2Array([Vector2(x, -4), Vector2(x + 14, 8),
				Vector2(x + 4, 15), Vector2(x + 18, 28)])
			crack.width = 3.0
			crack.default_color = OUTLINE
			_art.add_child(crack)
			x += 44.0
		var body := Cave._solid(Rect2(0, 0, _width, 20), true)
		_shape = body.get_child(0)
		add_child(body)

	func step(delta: float, cat: Cat) -> void:
		_time += delta
		match _state:
			SOLID:
				var feet := _feet(cat)
				if cat.is_on_floor() and absf(feet.y - position.y) < 4 \
						and feet.x + 28 > position.x and feet.x - 28 < position.x + _width:
					_state = CRACKING
					_time = 0.0
			CRACKING:
				_art.position.x = sin(_time * 80.0) * 3.0
				if _time >= HOLDS:
					_state = GONE
					_time = 0.0
					visible = false
					_shape.set_deferred("disabled", true)
					Sound.play("crumble", -4)
			GONE:
				var box := Rect2(position, Vector2(_width, 40))
				if _time >= BACK_AFTER and not box.intersects(Cave._cat_box(_feet(cat))):
					reset()

	func reset() -> void:
		_state = SOLID
		visible = true
		_art.position.x = 0
		if _shape != null:
			_shape.set_deferred("disabled", false)


## Bars of ice hanging across a passage.
class Gate extends Piece:
	const SPEED := 3.0      # of the opening, per second

	var open := false
	var bars := "cave/shard_1"
	var _mark := -1          # the number of its lever, when that is far
	var _badge_node: Node2D
	var _height: float
	var _raised := 0.0      # 0 closed, 1 open
	var _shape: CollisionShape2D
	var _bars := Node2D.new()

	func _init(height: float, mark := -1) -> void:
		_height = height
		_mark = mark
		z_index = 2

	func _ready() -> void:
		var body := Cave._solid(Rect2(24, 0, T - 48, _height))
		_shape = body.get_child(0)
		add_child(body)
		add_child(_bars)
		for i in 3:
			var bar := Sprite2D.new()
			bar.texture = Art.tex(bars)
			bar.flip_v = true
			bar.centered = false
			bar.position = Vector2(19 + i * 20, 0)
			bar.scale = Vector2(20.0 / bar.texture.get_width(), _height / bar.texture.get_height())
			_bars.add_child(bar)
		if _mark >= 0:
			_badge_node = Cave._badge(_mark)
			_badge_node.position = Vector2(T / 2.0, _height / 2.0)
			add_child(_badge_node)

	func step(delta: float, cat: Cat) -> void:
		# It does not close on the cat.
		var target := 1.0 if open or (_raised > 0 and
			Rect2(position + Vector2(20, 0), Vector2(T - 40, _height)).intersects(Cave._cat_box(_feet(cat)))) else 0.0
		var raised := move_toward(_raised, target, SPEED * delta)
		if raised != _raised:
			if _raised == 0.0 or _raised == 1.0:
				Sound.play("gate", -6)
			_raised = raised
			_shape.set_deferred("disabled", _raised > 0.0)
			_bars.scale.y = 1.0 - _raised * 0.88
			if _badge_node != null:
				_badge_node.visible = _raised == 0.0


class Lever extends Piece:
	var _cave: Cave
	var _on := false
	var _label: Label
	var _sprite: Sprite2D
	var _mark := -1          # the number of its gate, when that is far
	var _telling := 0.0      # seconds left of the message about it

	func _init(cave: Cave, mark := -1) -> void:
		_cave = cave
		_mark = mark

	func _ready() -> void:
		_sprite = Art.standing("cave/lever_off", Vector2(0, 2), 0.48, -1)
		add_child(_sprite)
		_label = Cave._hint("LEVER_HINT", 130)
		add_child(_label)
		if _mark >= 0:
			var badge := Cave._badge(_mark)
			badge.position = Vector2(0, -86)
			add_child(badge)

	func step(delta: float, cat: Cat) -> void:
		var near := not _on and absf(_feet(cat).x - position.x) < 60 \
			and absf(_feet(cat).y - position.y) < 6 and cat.is_on_floor()
		_telling -= delta
		_label.visible = near or _telling > 0
		if near and cat.state == Cat.Mood.PLAYING and Input.is_action_just_pressed("use"):
			_on = true
			_label.visible = false
			if _mark >= 0:    # its gate is out of sight: say so
				_label.text = tr("LEVER_FAR").format([_mark + 1])
				_telling = 2.5
				_label.visible = true
			cat.scratch(position.x + cat.position.x - _feet(cat).x)
			Sound.play("lever")
			_cave.set_gates(room, true)
			_sprite.texture = Art.tex("cave/lever_on")


class Plate extends Piece:
	var _left := 0.0        # seconds the gate stays open
	var _down := false

	func step(delta: float, cat: Cat) -> void:
		var down := absf(_feet(cat).x - position.x) < 56 and absf(_feet(cat).y - position.y) < 6
		if down and not _down:
			Sound.play("lever", -4)
		if down != _down:
			_down = down
			queue_redraw()
		_left = PLATE_SECONDS if down else maxf(0.0, _left - delta)

	func is_open() -> bool:
		return _left > 0

	func reset() -> void:
		_left = 0.0

	func _draw() -> void:
		var high := 5.0 if _down else 14.0
		draw_rect(Rect2(-42, -high, 84, high), Color("e8b93f"))
		draw_rect(Rect2(-42, -high, 84, high), OUTLINE, false, 3.0)


class Door extends Piece:
	var _cave: Cave
	var _height: float
	var _key: String
	var _badge := Node2D.new()
	var _open := false
	var _sprite: Sprite2D
	var _shape: CollisionShape2D
	var _label: Label

	func _init(cave: Cave, height: float, key: String) -> void:
		_cave = cave
		_height = height
		_key = key

	func _ready() -> void:
		_sprite = Art.standing("cave/door_side", Vector2.ZERO, 1.0, 0)
		_fit()
		add_child(_sprite)
		var body := Cave._solid(Rect2(-30, -_height, 60, _height))
		_shape = body.get_child(0)
		add_child(body)
		# The picture of the key it takes, on a dark disc.
		var disc := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 24:
			points.append(Vector2.from_angle(i * TAU / 24) * 28)
		disc.polygon = points
		disc.color = OUTLINE
		_badge.add_child(disc)
		var icon := Sprite2D.new()
		icon.texture = Art.tex(KEYS[_key].art)
		icon.scale = Vector2(0.4, 0.4)
		_badge.add_child(icon)
		_badge.position.y = -_height / 2.0
		_badge.z_index = 1
		add_child(_badge)
		_label = Cave._hint(KEYS[_key].locked, _height + 40)
		add_child(_label)

	# The pictures of the door are as high as the passage, standing on the floor.
	func _fit() -> void:
		var size := _height / _sprite.texture.get_height()
		_sprite.scale = Vector2(size, size)
		_sprite.position.y = -_height / 2.0

	func step(_delta: float, cat: Cat) -> void:
		var near := not _open and absf(_feet(cat).x - position.x) < 140 \
			and absf(_feet(cat).y - position.y) < 100
		_label.visible = near and not _cave.keys.has(_key)
		if near and _cave.keys.has(_key):
			_open = true
			_badge.visible = false
			_shape.set_deferred("disabled", true)
			Sound.play("gate")
			# Swung open against the back wall, behind the cat.
			_sprite.texture = Art.tex("cave/door_open")
			_fit()
			_sprite.position.x = _sprite.texture.get_width() * _sprite.scale.x / 2.0 - 30
			_sprite.modulate = Color(0.6, 0.65, 0.8)
			_sprite.z_index = -3


class CaveKey extends Piece:
	var _cave: Cave
	var _time := 0.0
	var _key: String
	var _sprite := Sprite2D.new()

	func _init(cave: Cave, key: String) -> void:
		_cave = cave
		_key = key

	func _ready() -> void:
		_sprite.texture = Art.tex(KEYS[_key].art)
		_sprite.scale = Vector2(0.55, 0.55)
		add_child(_sprite)

	func step(delta: float, cat: Cat) -> void:
		if not visible:
			return
		_time += delta
		_sprite.position.y = sin(_time * 3.0) * 6.0
		if (_feet(cat) + Vector2(0, -36)).distance_to(position) < 60:
			visible = false
			_cave.keys[_key] = true
			Sound.play("key")
