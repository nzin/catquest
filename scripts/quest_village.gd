class_name QuestVillage
extends QuestPlace
## The last island of level 12: the monkeys' village, deep in the jungle, and an
## old Maya temple behind it. The chief, past the temple, has the treasure chest
## and will give it for eight bananas: five about the village (on a roof, up the
## boughs, up where a springboard throws, beyond two vines, past a swinging
## board) and three in dead ends of the maze under the temple (see QuestMaze).
## A wall cuts the hall of the temple in two, and a stone gate shuts it: one goes
## down west of the wall and comes up east of it. The gate opens to the light of
## the sun, brought down on its crystal by the mirrors of the maze (see
## QuestMirrors). Bananas taken stay taken.

const WIDE := 104
const LANDS := [[3, 20, 0], [22, 34, 0], [36, 64, 0], [93, 104, 0]]    # between them, water, and the temple
const PIER := 3.2
const CHIEF := 96.4
const CHEST := Vector2(98.3, 0.62)    # behind him
## Bananas about the village: column and height.
const BANANAS := [Vector2(9.2, 2.45), Vector2(17.0, 4.2), Vector2(33.8, 5.25), Vector2(55.0, 8.75),
	Vector2(26.0, 6.65)]
const TEMPLE_BANANAS := 3
const BANANA_COUNT := 8       # 5 and 3
## The temple: its walls, the west door and the gate; the wall across its hall.
const TEMPLE := Vector2(64.5, 92.3)
const MIDDLE := Vector2(77.6, 79.4)
const ROOF := 7.2
const DOOR_TOP := 2.6
const LINTEL := DOOR_TOP + 0.45    # its top, over the gate
const EYE := 91.6                  # the column of the gate's crystal
## Its stepped front: from, to, top, foot. The hall is never seen outside it.
const TIERS := [[64.0, 93.0, 7.4, 0.0], [68.0, 89.0, 9.2, 7.4], [73.0, 84.0, 10.8, 9.2]]
## Carved ledges across its front: from, to, height.
const CORNICES := [Vector3(64.0, 93.0, 3.4), Vector3(66.0, 91.0, 5.6)]
## The maze under it: its west wall, rooms across and down, its coins.
const MAZE_AT := 64.0
const MAZE := Vector2i(4, 3)
const MAZE_COINS := 6
## Boards one can drop through: from, to, height.
const BOARDS := [Vector3(7.8, 10.8, 1.8), Vector3(13.0, 15.0, 1.8), Vector3(16.0, 18.0, 3.6),
	Vector3(24.8, 27.2, 6.0), Vector3(32.4, 35.2, 4.6), Vector3(42.5, 44.5, 1.9),
	Vector3(44.0, 47.4, 3.7), Vector3(52.4, 57.5, 8.1)]
const SWING := {"kind": "swing", "anchor": {"x": 20.8, "y": 8.6}, "length": 4.2,
	"arc": 0.62, "period": 3.4, "phase": 0.0, "w": 1.8}
const SPRING := Vector2(31.3, 0.0)
const VINES := [[49.4, 10.3, 4.3, 0.0], [51.6, 11.5, 4.0, 0.0]]
const MONKEY := [39.4, 4.3, 37.0, 41.8]    # column and height of its hand, its reach
const CRABS := [[24.8, 29.8, 0.0, "red"]]    # room to land before it, over the water
const COINS := [Vector2(11.5, 0.5), Vector2(12.5, 0.5), Vector2(14.0, 2.4), Vector2(25.5, 0.5),
	Vector2(29.0, 0.5), Vector2(33.0, 6.2), Vector2(45.7, 4.3), Vector2(50.0, 0.5),
	Vector2(52.0, 0.5), Vector2(53.3, 8.7), Vector2(56.8, 8.7), Vector2(57.0, 0.5),
	Vector2(70.0, 0.5), Vector2(74.0, 0.5), Vector2(83.0, 0.5), Vector2(85.5, 0.5)]
const CHIEF_SIZE := 0.9

var monkey: IslesMonkey
var spring: CastleParts.Spring
var board: CastleParts.Mover    # the swinging one
var taken: Array[bool] = []
var carrying := false     # the chest is the cat's
var _bananas: Array[Node2D] = []
var _banana_art: Texture2D
var _chest: Node2D
var _chest_art: Texture2D
var _chief_said := 0.0    # seconds till it speaks again
var maze: QuestMaze
var mirrors: QuestMirrors
var gate_open := false
var _gate_body: StaticBody2D
var _lifted := 0.0
var _facade: Node2D        # the front of the temple, gone while one is inside
var _inside: Node2D
var _flames: Node2D
var _art := {}


func _ready() -> void:
	_banana_art = Art.tex("pirate/monkey/banana")
	_build_land()
	_build_village()
	_build_temple()
	# A great bough for the vines to hang from, and its tree.
	var fork := at(VINES[1][0], VINES[1][1])
	var top := Vector2(54.2, 10.8)
	for ends: Array in [[at(VINES[0][0] - 0.6, VINES[0][1] - 0.3), fork], [fork, at(top.x, top.y)]]:
		add_child(IslesTreetops.Bough.new(ends[0], ends[1]))
	_trunk(top.x, top.y)
	for data: Array in VINES:
		var vine := IslesLiana.new(at(data[0], data[1]), data[2] * T, data[3])
		vine.z_index = -6
		add_child(vine)
		rigging.lianas.append(vine)
	board = CastleParts.Mover.new(_in_world(SWING))
	add_child(board)
	spring = CastleParts.Spring.new({"x": origin + SPRING.x, "h": SPRING.y, "kind": "up"})
	add_child(spring)
	var hand := at(MONKEY[0], MONKEY[1])
	add_child(IslesTreetops.Bough.new(hand + Vector2(-1.2 * T, 0), hand + Vector2(1.2 * T, 0)))
	_trunk(MONKEY[0] + 1.3, MONKEY[1] + 0.4)
	monkey = IslesMonkey.new(hand, Vector2(origin + MONKEY[2], origin + MONKEY[3]) * T, "coconut",
		func(_x: float) -> float: return Art.GROUND_Y)
	monkey.z_index = -1
	add_child(monkey)
	for data: Array in CRABS:
		_add_crab(data[0], data[1], data[2], data[3])
	var spots: Array = BANANAS.duplicate()
	for room: int in maze.data.rewards:
		var spot := maze.spot(room, maze.far_side(room), 0.75)
		spots.append(Vector2(MAZE_AT + spot.x, spot.y))
	for spot: Vector2 in spots:
		var banana := _treasure(spot)
		var picture := Sprite2D.new()
		picture.texture = _banana_art
		picture.scale = Vector2(0.55, 0.55)
		banana.add_child(picture)
		_bananas.append(banana)
		taken.append(false)
	_chest_art = Art.tex("quest/chest")
	_chest = _treasure(CHEST, -1)
	var chest := Sprite2D.new()
	chest.texture = _chest_art
	chest.scale = Vector2(0.62, 0.62)
	_chest.add_child(chest)
	_build_coins()


# A tree trunk, from the ground up to `height`.
func _trunk(column: float, height: float) -> void:
	var trunk := Art.standing("jungle/trunk_2", at(column, -0.1), 1.0, -12)
	trunk.scale = Vector2(0.4, height * T / trunk.texture.get_height())
	trunk.position.y = Art.surface_y(0.0) - height * T / 2.0 + 8
	add_child(trunk)


## The maze of the temple of a map, and the puzzle of its mirrors, "puzzle" (see
## QuestMirrors.design), in rooms of it without a trap.
static func maze_plan(map_seed: int) -> Dictionary:
	var puzzle := {}
	var plan := QuestMaze.design(map_seed * 31 + 1, MAZE.x, MAZE.y, [0, MAZE.x - 1], TEMPLE_BANANAS,
		["spikes", "bat", "spikes", "bat"], MAZE_COINS, func(trapped: Array) -> Array:
			puzzle.merge(QuestMirrors.design(map_seed * 31 + 2, MAZE.x, MAZE.y, trapped))
			return puzzle.solution.keys() + puzzle.decoys.keys())
	plan["puzzle"] = puzzle
	return plan


## All the coins of the island for a map: columns of this place and heights.
static func coins_of(map_seed: int) -> Array:
	var all: Array = COINS.duplicate()
	for spot: Vector2 in maze_plan(map_seed).coins:
		all.append(Vector2(MAZE_AT + spot.x, spot.y))
	return all


func coins() -> Array:
	return coins_of(seed_value)


func arrival() -> Vector2:
	return at(1.2, 0.0)


## How many bananas are in the bag.
func count() -> int:
	return taken.count(true)


# The same swing, its anchor counted from the start of the world.
func _in_world(swing: Dictionary) -> Dictionary:
	var there := swing.duplicate(true)
	there.anchor.x += origin
	return there


func _physics_process(delta: float) -> void:
	rigging.step(delta)
	_bob_temple(delta)
	for banana in _bananas:
		_bob(banana)


func step(delta: float) -> void:
	super(delta)
	spring.step(cat, delta)
	rigging.work(cat, delta)
	monkey.step(delta, cat, catchable() and rigging.hanging == null)
	for i in _bananas.size():
		if not taken[i] and _reaches(_bananas[i]):
			taken[i] = true
			_bananas[i].visible = false
			Sound.play("coin")
			if count() == BANANA_COUNT:
				told.emit("QUEST_BANANAS")
	_deal(delta)
	mirrors.step(cat, delta)
	maze.step(delta)


# The chief: eight bananas for the chest.
func _deal(delta: float) -> void:
	_chief_said -= delta
	if carrying or not cat.is_on_floor() or absf(cat.position.y - Art.GROUND_Y) > 10 \
			or absf(cat.position.x - at(CHIEF, 0.0).x) > 70:
		return
	if count() == BANANA_COUNT:
		carrying = true
		_chest.visible = false
		Sound.play("chest")
		told.emit("QUEST_CHEST")
	elif _chief_said <= 0:
		_chief_said = 4.0
		told.emit("QUEST_CHIEF")


func hurts(body: Rect2) -> bool:
	if monkey.hits(body):
		monkey.gloat()
		told.emit("ISLES_HIT")
		return true
	var trap := maze.hurts(body)
	if not trap.is_empty():
		told.emit({"spikes": "QUEST_SPIKES", "bat": "QUEST_BAT", "saw": "QUEST_SAW", "steam": "QUEST_STEAM"}[trap])
		return true
	return super(body)


# Firm land or a board, away from the crab and the coconuts.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if cat.held or rigging.hanging != null or monkey.guards(spot):
		return current
	var column := spot.x / T - origin
	var height := (Art.GROUND_Y - spot.y) / T
	if height < -0.5:    # in the maze: any floor of a room without a trap
		return spot if maze.safe(spot) else current
	if column > TEMPLE.x - 0.5 and column < TEMPLE.y + 0.5:
		return spot
	if absf(height) < 0.1:
		for land: Array in LANDS:
			if column > land[0] + 0.5 and column < land[1] - 0.5:
				return super(spot, current)
		return current
	for plank: Vector3 in BOARDS:
		if column > plank.x + 0.3 and column < plank.y - 0.3 and absf(height - plank.z) < 0.1:
			return super(spot, current)
	return current


func reset() -> void:
	super()
	monkey.reset()
	maze.reset()


func inside() -> bool:
	var column := cat.position.x / T - origin
	return column > TEMPLE.x - 1.0 and column < TEMPLE.y + 0.5


# The maze is below ground: there are floors to fall on.
func fell(spot: Vector2) -> bool:
	var column := spot.x / T - origin
	if column > MAZE_AT and column < MAZE_AT + QuestMaze.width(MAZE.x):
		return spot.y > Art.surface_y(-QuestMaze.depth(MAZE.y)) + 60
	return super(spot)


# Down in the maze, the view goes down with the cat.
func lowest_view() -> float:
	var column := cat.position.x / T - origin
	if column < MAZE_AT or column > MAZE_AT + QuestMaze.width(MAZE.x):
		return 360.0
	var deep := clampf((cat.position.y - Art.GROUND_Y) / (2.0 * T), 0.0, 1.0)
	return lerpf(360.0, Art.surface_y(-QuestMaze.depth(MAZE.y)) - 220.0, deep)


func hint() -> String:
	var column := cat.position.x / T - origin
	if not gate_open and absf(cat.position.y - Art.GROUND_Y) < 10 and column > TEMPLE.y - 2.0 and column < TEMPLE.y:
		return "QUEST_TEMPLE_GATE"
	return super()


func draw_bag(bag: Control, x: float) -> void:
	if carrying:
		_icon(bag, _chest_art, Vector2(x + 34, 27), 50.0)
		return
	_icon(bag, _banana_art, Vector2(x + 24, 27), 40.0)
	bag.draw_string(ThemeDB.fallback_font, Vector2(x + 54, 40), "%d / %d" % [count(), BANANA_COUNT],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)


func _build_land() -> void:
	# One island to the eye: under the temple, the maze is the ground.
	var sand := IslesScenery.Sand.new([[3, 20, 0], [22, 34, 0], [36, 104, 0]], WIDE, LANDS)
	sand.position.x = origin * T
	add_child(sand)
	IslesScenery.pier(self, origin, origin + PIER)
	IslesScenery.jungle(self, (origin + 3.5) * T, (origin + 19.5) * T, 1201)
	IslesScenery.jungle(self, (origin + 22.0) * T, (origin + 33.5) * T, 1202)
	IslesScenery.jungle(self, (origin + 36.5) * T, (origin + 63.5) * T, 1203)
	IslesScenery.jungle(self, (origin + 92.0) * T, (origin + 103.0) * T, 1204)
	for plank: Vector3 in BOARDS:
		_floor(plank.x, plank.y, plank.z)


func _build_village() -> void:
	# The chief's house, on stilts, and the others behind.
	add_child(IslesTreetops.Hut.new(at(7.8, 1.8), 3.0 * T, Art.GROUND_Y, 150.0, "window_round"))
	var house := IslesTreetops.Hut.new(at(92.6, 1.8), 3.0 * T, Art.GROUND_Y, 150.0, "window_square")
	house.z_index = -8
	add_child(house)
	for spot: Vector2 in [Vector2(42.6, 1.9), Vector2(54.0, 8.1)]:
		var hut := IslesTreetops.Hut.new(at(spot.x, spot.y), 3.0 * T, Art.GROUND_Y, 150.0,
			"window_square" if spot.y > 4 else "window_round")
		hut.modulate = Color(0.85, 0.85, 0.9)
		hut.z_index = -7
		add_child(hut)
	for palm: Vector2 in [Vector2(4.6, 3.8), Vector2(12.0, 4.4), Vector2(23.0, 3.5), Vector2(47.0, 4.0),
			Vector2(58.5, 3.6), Vector2(62.0, 4.6), Vector2(93.8, 4.2), Vector2(102.6, 3.6)]:
		IslesScenery.palm(self, at(palm.x, 0.0), palm.y)
	for thing: Array in [["jungle/bush", 4.4, 0.4], ["jungle/bush_2", 15.5, 0.4], ["jungle/flower_1", 18.8, 0.5],
			["pirate/rum", 29.8, 0.4], ["jungle/bush", 45.0, 0.45], ["jungle/rock_head", 58.0, 0.35],
			["jungle/stone_face", 61.6, 0.5], ["jungle/rock_head", 99.0, 0.3]]:
		add_child(Art.standing(thing[0], at(thing[1], 0.0) + Vector2(0, 6), thing[2], -4))
	# Posts holding the boards up.
	var posts := Node2D.new()
	posts.z_index = -7
	posts.draw.connect(func() -> void:
		for plank: Vector3 in BOARDS:
			for column: float in [plank.x + 0.25, plank.y - 0.25]:
				var top := at(column, plank.z)
				var high := Art.GROUND_Y - top.y - 10
				posts.draw_rect(Rect2(top.x - 8, top.y + 10, 16, high), Color("241407"))
				posts.draw_rect(Rect2(top.x - 4, top.y + 10, 8, high), Color("7a4f26")))
	add_child(posts)
	# The chief, sitting.
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "sit", "quest/chief_", 20, 12, true)
	var chief := AnimatedSprite2D.new()
	chief.sprite_frames = frames
	chief.scale = Vector2.ONE * CHIEF_SIZE
	chief.position = at(CHIEF, 0.0) + Vector2(31, -71) * CHIEF_SIZE
	chief.z_index = -2
	add_child(chief)
	chief.play("sit")


# The temple: walls and gate, the maze under it, and its stone front.
func _build_temple() -> void:
	for name: String in ["temple_wall", "temple_floor", "temple_door", "temple_door_up",
			"temple_gate", "temple_window", "temple_beam", "temple_lintel_01", "temple_lintel_02",
			"temple_lintel_03", "temple_idol", "temple_pillar", "temple_broken", "temple_web_01",
			"temple_web_02", "pot_brown", "pot_green", "pot_yellow", "pot_grey", "torch_1", "torch_2",
			"torch_3", "torch_4", "torch_5"]:
		_art[name] = Art.tex("quest/" + name)
	_art["vine"] = Art.tex("jungle/vine_down")
	_art["leaves"] = Art.tex("jungle/ground_leaves")
	_art["sand_top"] = Art.tex("pirate/sand/sand_top")
	add_child(CastleParts.box(Rect2(at(TEMPLE.x, ROOF + 0.5), Vector2((TEMPLE.y - TEMPLE.x) * T, 0.5 * T)), false))
	add_child(CastleParts.box(Rect2(at(MIDDLE.x, ROOF), Vector2((MIDDLE.y - MIDDLE.x) * T, ROOF * T)), false))
	for column: float in [TEMPLE.x, TEMPLE.y]:    # nothing gets over it
		add_child(CastleParts.box(Rect2((origin + column) * T - 16, -2400, 32,
			Art.surface_y(DOOR_TOP) + 2400), false))
	_gate_body = CastleParts.box(Rect2(at(TEMPLE.y - 0.2, DOOR_TOP), Vector2(0.4 * T, DOOR_TOP * T)), false)
	add_child(_gate_body)
	QuestMaze.soil(self, at(MAZE_AT - 14.0, 0.0).x, at(MAZE_AT + QuestMaze.width(MAZE.x) + 14.0, 0.0).x, -3.0)
	_inside = _layer(-8, _draw_inside)
	_flames = _layer(-7, _draw_flames)
	maze = QuestMaze.new(origin + MAZE_AT, "temple", maze_plan(seed_value), [[0, false], [MAZE.x - 1, true]])
	add_child(maze)
	_layer(-2, _draw_stones)
	_facade = _layer(6, _draw_facade)
	mirrors = QuestMirrors.new(maze, maze.data.puzzle, Settings.is_medium(), at(EYE, LINTEL), ROOF)
	mirrors.lit.connect(func() -> void:
		gate_open = true
		_gate_body.process_mode = Node.PROCESS_MODE_DISABLED
		Sound.play("gate")
		told.emit("QUEST_GATE_LIT"))
	add_child(mirrors)


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(func() -> void: painter.call(node))
	add_child(node)
	return node


func _bob_temple(delta: float) -> void:
	if cat == null:
		return
	var seen := 0.0 if inside() else 1.0
	_facade.modulate.a = move_toward(_facade.modulate.a, seen, delta * 3.5)
	_flames.queue_redraw()
	if gate_open and _lifted < 1.0:
		_lifted = move_toward(_lifted, 1.0, delta)
		_inside.queue_redraw()


func _span(from: float, to: float, top: float, bottom: float) -> Rect2:
	return Rect2(at(from, top), Vector2((to - from) * T, (top - bottom) * T))


# The carved wall of the pack over a rectangle, its stones at one size everywhere.
func _masonry(node: Node2D, rect: Rect2, tint: Color) -> void:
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


# A picture standing at a spot of the temple, `high` tiles tall.
func _stand(node: Node2D, name: String, column: float, height: float, high: float, tint := Color.WHITE) -> void:
	var picture: Texture2D = _art[name]
	var size := picture.get_size() * (high * T / picture.get_height())
	node.draw_texture_rect(picture, Rect2(at(column, height) - Vector2(size.x / 2, size.y), size), false, tint)


# The same, hung from a spot.
func _hang(node: Node2D, name: String, column: float, height: float, high: float, tint := Color.WHITE) -> void:
	_stand(node, name, column, height - high, high, tint)


func _draw_inside(node: Node2D) -> void:
	# The hall, all of it behind the front.
	_masonry(node, _span(TIERS[0][0], TIERS[0][1], ROOF + 0.2, 0.0), Color(0.82, 0.76, 0.68))
	# The frieze along the foot of the wall.
	var frieze: Texture2D = _art["temple_floor"]
	var x := at(TEMPLE.x, 0.0).x
	while x < at(TEMPLE.y, 0.0).x:
		var wide := minf(384.0, at(TEMPLE.y, 0.0).x - x)
		node.draw_texture_rect_region(frieze, Rect2(x, Art.GROUND_Y - 70, wide, 70),
			Rect2(0, 0, frieze.get_width() * wide / 384.0, frieze.get_height() * 0.19), Color(0.85, 0.8, 0.7))
		x += 384.0
	for column: float in [71.0, 84.0]:
		_stand(node, "temple_window", column, 3.6, 2.0)
		_stand(node, "temple_beam", column + 0.1, 0.0, 4.6, Color(1, 1, 1, 0.7))
	for column: float in [66.8, 75.6, 81.2, 89.6]:
		_stand(node, "temple_pillar", column, 0.0, 5.5, Color(0.78, 0.76, 0.7))
	_stand(node, "temple_door_up", 73.6, 0.0, 2.9, Color(0.9, 0.86, 0.8))
	_stand(node, "temple_broken", 83.4, 0.0, 2.4)
	for data: Array in [["pot_brown", 70.4], ["pot_green", 72.0], ["pot_yellow", 75.0], ["pot_grey", 82.2],
			["pot_brown", 91.2]]:
		_stand(node, data[0], data[1], 0.0, 0.85)
	for data: Array in [["temple_lintel_01", 72.0, 1.1], ["temple_lintel_02", 78.5, 1.0], ["temple_lintel_03", 85.0, 1.1]]:
		_hang(node, data[0], data[1], ROOF, data[2])
	for data: Array in [["temple_web_01", 65.0, 7.2], ["temple_web_02", 91.8, 7.2], ["temple_web_01", 70.2, 7.2],
			["temple_web_02", 86.8, 7.2]]:
		_hang(node, data[0], data[1], data[2], 1.1)
	# The stone gate, sliding up into the wall.
	var picture: Texture2D = _art["temple_gate"]
	var part := 1.0 - _lifted * 0.9
	var gate := Rect2(at(TEMPLE.y - 0.65, DOOR_TOP), Vector2(1.3 * T, DOOR_TOP * T * part))
	node.draw_texture_rect_region(picture, gate, Rect2(0, picture.get_height() * (1.0 - part),
		picture.get_width(), picture.get_height() * part))
	# The walls the hall is closed with, cut through, a doorway under each.
	for side: Array in [[TEMPLE.x - 0.5, TEMPLE.x + 0.5, 1.0], [TEMPLE.y - 0.65, TEMPLE.y + 0.7, -1.0]]:
		node.draw_rect(_span(side[0] + 0.15, side[1] - 0.15, DOOR_TOP, 0.0), Color(0.08, 0.05, 0.02, 0.4))
		var wall := _span(side[0], side[1], ROOF + 0.2, DOOR_TOP)
		_masonry(node, wall, Color(0.52, 0.5, 0.34))
		node.draw_rect(wall, Color("1a1408"), false, 10.0)
		var edge: float = wall.end.x if side[2] > 0 else wall.position.x
		node.draw_polygon([Vector2(edge, wall.position.y), Vector2(edge + side[2] * 60, wall.position.y),
			Vector2(edge + side[2] * 60, wall.end.y), Vector2(edge, wall.end.y)], [Color(0, 0, 0, 0.45),
			Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45)])
		# Jutting into the hall only; the gate goes up into it.
		var lintel := _span(side[0] - (0.3 if side[2] < 0 else 0.0), side[1] + (0.3 if side[2] > 0 else 0.0),
			LINTEL, DOOR_TOP - 0.3)
		_masonry(node, lintel, Color(0.78, 0.8, 0.6))
		node.draw_rect(lintel, Color("1a1408"), false, 6.0)


# Torches: by the door, along the hall, by the wall across it.
func _draw_flames(node: Node2D) -> void:
	for data: Array in [[65.4, 0.8], [76.4, 1.0], [80.6, 1.0], [90.8, 0.8], [73.0, 4.6], [84.0, 4.6]]:
		var frame := 1 + int(_time * 10.0 + data[0]) % 5
		_stand(node, "torch_%d" % frame, data[0], data[1], 1.8)


# The wall across the hall, and what fell before the doors.
func _draw_stones(node: Node2D) -> void:
	_stand(node, "temple_idol", 62.6, 0.0, 2.3)
	_stand(node, "temple_broken", 94.8, 0.0, 2.6)
	var wall := _span(MIDDLE.x, MIDDLE.y, ROOF, 0.0)
	_masonry(node, wall, Color(0.62, 0.66, 0.5))
	node.draw_rect(wall, Color("241f10"), false, 6.0)
	_stand(node, "temple_idol", (MIDDLE.x + MIDDLE.y) / 2.0, 0.0, 3.2, Color(0.85, 0.82, 0.72))


# The stepped front, over the whole of it.
func _draw_facade(node: Node2D) -> void:
	var stone := Color(0.8, 0.78, 0.6)
	for i in TIERS.size():    # each narrower than the one under it
		var tier: Array = TIERS[i]
		var rect := _span(tier[0], tier[1], tier[2], tier[3])
		_masonry(node, rect, stone.darkened(0.07 * (i % 2)))
		node.draw_rect(rect, Color("241f10"), false, 5.0)
	var ledges: Array = CORNICES + TIERS.map(func(tier: Array) -> Vector3:
		return Vector3(tier[0], tier[1], tier[2]))
	for ledge: Vector3 in ledges:    # carved, along the top of each and across the front
		var lip := _span(ledge.x - 0.25, ledge.y + 0.25, ledge.z, ledge.z - 0.3)
		_masonry(node, lip, Color(0.66, 0.68, 0.5))
		node.draw_rect(lip, Color("241f10"), false, 4.0)
		var x := ledge.x + 1.6
		while x < ledge.y - 1.6:
			_hang(node, "temple_lintel_0%d" % (1 + int(x) % 3), x, ledge.z - 0.28, 0.55, Color(1, 1, 1, 0.95))
			x += 4.3
	# The hole the sunlight gets in at.
	var hole := at(MAZE_AT + 1 + QuestMirrors.BEAM_X, QuestMirrors.SUN_HOLE)
	node.draw_circle(hole, 40.0, Color("241f10"))
	node.draw_circle(hole, 34.0, Color("d9a93a"))
	node.draw_circle(hole, 23.0, Color("241f10"))
	# The stair up to the shrine.
	for i in 9:
		var step := _span(76.4 - i * 0.2, 80.6 + i * 0.2, 7.4 - i * 0.56, 7.4 - i * 0.56 - 0.25)
		node.draw_rect(step, Color("8a7c4c"))
		node.draw_rect(step, Color("241f10"), false, 3.0)
	_stand(node, "temple_door_up", 78.5, 7.4, 1.8)
	_stand(node, "temple_door", 65.6, 0.0, 3.1)
	_stand(node, "temple_door", 91.4, 0.0, 3.1)
	for column: float in [69.4, 87.6]:
		_stand(node, "temple_window", column, 1.1, 1.75)
	for column: float in [72.6, 84.4]:
		_stand(node, "temple_idol", column, 3.4, 1.9)
	for data: Array in [[64.5, 3.4, 2.4], [70.0, 7.4, 1.7], [73.0, 5.6, 1.4], [81.4, 10.8, 2.4], [88.4, 5.6, 2.6],
			[92.4, 7.4, 2.8], [85.0, 5.6, 1.1]]:
		var vine: Texture2D = _art["vine"]
		var size := Vector2(T * 0.55, data[2] * T)
		node.draw_texture_rect(vine, Rect2(at(data[0], data[1]) - Vector2(size.x / 2, 8), size), false)
	for spot: Vector2 in [Vector2(66.0, 7.4), Vector2(75.0, 10.8), Vector2(86.0, 9.2), Vector2(90.5, 7.4)]:
		_stand(node, "leaves", spot.x, spot.y - 0.08, 0.6)
	# Outside, the beach runs on to its foot, over the stones of the maze.
	var sand: Texture2D = _art["sand_top"]
	for column in range(int(MAZE_AT), int(MAZE_AT) + QuestMaze.width(MAZE.x)):
		node.draw_texture_rect(sand, Rect2((origin + column) * T, Art.GROUND_Y - 32, T, T), false)    # as the beach is
