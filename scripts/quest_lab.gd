class_name QuestLab
extends QuestPlace
## The third island of level 12: where a professor with strange ideas once lived,
## and left the jungle to grow over his machines. The last piece of the map is deep
## in his bunker, under a long mound. Its steel door has three buttons, to be pushed in an order
## only his three notes give: one in a cave under the hill, one in a hut up a
## tree, one on top of a tower. Behind the door is the first wing of the bunker, a
## maze (see QuestMaze); a travel pipe (see QuestPipes) in one of its dead ends
## shoots the cat up to a lookout hut in the canopy, a second pipe across to
## another, and a third down into the second wing, where the piece is. A fourth,
## by it, shoots the cat back to where it came from: there an airship is moored,
## for whoever has the whole map. Leaking pipes blow steam, and a saw or two still
## turn.

const PART := 2
const WIDE := 144
const MOORING := 7.0         # where one boards the airship
## The land: from, to, height of its top. Between some, the ravine.
const LANDS := [[0, 10, 0.0], [10, 14, 1.0], [14, 18, 2.5], [18, 24, 4.0], [40, 44, 4.0], [50, 66, 5.5],
	[66, 70, 4.0], [70, 73, 2.0], [73, 90, 0.0]]
## The hill over the cave: its top, in pieces around the two holes.
const CAVE := Vector2(24.0, 40.0)
const HILL := 4.0
const HILL_TOP := [Vector2(24.0, 28.0), Vector2(31.0, 34.0), Vector2(38.8, 40.0)]
const CAVE_ROOF := 3.3
## Ledges and decks: from, to, height.
const LEDGES := [Vector3(34.2, 36.2, 1.35), Vector3(36.8, 38.8, 2.65),     # out of the cave
	Vector3(56.5, 61.5, 10.0),      # the hut in the tree
	Vector3(76.3, 81.0, 6.0)]       # the tower
const VINES := [[46.3, 10.6, 4.3, 0.0], [48.5, 11.8, 4.0, 0.0]]
const SPRING := 55.0               # up to the hut
## The lift of the tower: its left end, from and to. Seconds there and back.
const LIFTS := [[74.2, 0.0, 6.0]]
const LIFT_WIDE := 2.0
const LIFT_ROUND := 6.0
## Where the notes lie: first, second, third button.
const NOTES := [Vector2(25.4, 0.0), Vector2(60.0, 10.0), Vector2(79.4, 6.0)]
const BUTTONS := [82.6, 84.3, 86.0, 87.7]
const COLOURS := ["red", "blue", "green", "yellow"]
const TINTS := [Color("e8261f"), Color("1fb7f0"), Color("73c80c"), Color("ffcc12")]
const DOOR := 90.0
## The mound over the bunker: from, to, its top.
const BUNKER := Vector3(90.0, 143.0, 3.6)
const BUNKER_ROOF := 2.8     # of the hall behind the door
const HALL_END := 97.0
## The two wings under it: their west walls, rooms across and down, coins each.
const WINGS := [90.0, 118.0]
const WING := Vector2i(3, 3)
const WING_COINS := 6
## The lookout huts in the canopy: from, to, the height of their floor.
const LOOKOUTS := [Vector3(29.0, 36.0, 9.0), Vector3(95.0, 102.0, 8.5)]
const RAIL := 2.4            # too high to jump over
## Leaks in the pipes: column, height of the floor, when in its round.
const JETS := [[12.0, 1.0, 0.0], [16.2, 2.5, 0.5]]
const JET_QUIET := 1.6
const JET_WARN := 0.5
const JET_BLOW := 1.0
const JET_ROUND := JET_QUIET + JET_WARN + JET_BLOW
const JET_HIGH := 2.2
## The saws: from, to, height, seconds there and back.
const SAWS := [[31.2, 32.8, 0.0, 2.2]]
const COINS := [Vector2(8.0, 0.5), Vector2(12.0, 3.4), Vector2(16.0, 4.0), Vector2(21.0, 4.5),
	Vector2(29.5, 0.5), Vector2(35.0, 2.0), Vector2(42.0, 4.5), Vector2(53.0, 6.0), Vector2(58.0, 10.5),
	Vector2(63.0, 6.0), Vector2(68.0, 4.5), Vector2(75.2, 3.5), Vector2(77.8, 6.5), Vector2(32.0, 9.5),
	Vector2(33.0, 9.5), Vector2(98.0, 9.0)]

var code: Array[int] = []        # the colours to push, in order
var known: Array[bool] = [false, false, false]
var pushed := 0                  # how many of them, so far
var open := false
var clock := 0.0                 # of the jets
var saws: Array[CastleParts.Saw] = []
var lifts: Array[CastleParts.Mover] = []
var spring: CastleParts.Spring
var _piece: Node2D
var _earth: Array[Texture2D] = []
var wings: Array[QuestMaze] = []
var pipes: QuestPipes
var _door: StaticBody2D
var _lifted := 0.0
var _buttons: Array[Sprite2D] = []
var _steam: Node2D
var _door_art: Node2D
var _facade: Node2D
var _marks: Node2D
var _art := {}


func _ready() -> void:
	for name: String in ["jungle/ground_top_1", "jungle/ground_top_2", "jungle/ground_fill", "jungle/cliff_edge",
			"jungle/vine_down", "jungle/bush", "jungle/bush_2", "jungle/ground_leaves", "quest/note", "quest/wheel_spoked", "quest/winch",
			"mine/lamp", "quest/bucket_wheel", "quest/pulley_gold", "quest/pulley_rust", "quest/gear", "quest/tank",
			"quest/temple_web_01", "quest/temple_web_02", "cave/glow"]:
		_art[name.get_file()] = Art.tex(name)
	var order: Array = range(COLOURS.size())
	order.shuffle()
	for i in NOTES.size():
		code.append(order[i])
	IslesScenery.jungle(self, (origin + 0.5) * T, (origin + 23.0) * T, 1211)
	IslesScenery.jungle(self, (origin + 40.5) * T, (origin + 43.5) * T, 1212)
	IslesScenery.jungle(self, (origin + 50.5) * T, (origin + 89.0) * T, 1213)
	IslesScenery.jungle(self, (origin + 108.5) * T, (origin + 115.0) * T, 1214)
	_build_land()
	_build_machines()
	_build_bunker()
	_build_pipes()
	_build_lookouts()    # the huts stand in front of the pipes
	_build_things()
	_build_coins()


## The mazes of the two wings for a map: the pipe out is in the furthest dead end
## of the first, the piece of the map and the pipe back in that of the second.
static func wing_plans(map_seed: int) -> Array:
	return [QuestMaze.design(map_seed * 31 + 2, WING.x, WING.y, [0], 1, ["steam", "saw", "steam"], WING_COINS),
		QuestMaze.design(map_seed * 31 + 3, WING.x, WING.y, [0], 1, ["saw", "steam", "saw"], WING_COINS)]


## All the coins of the island for a map: columns of this place and heights.
static func coins_of(map_seed: int) -> Array:
	var all: Array = COINS.duplicate()
	var plans := wing_plans(map_seed)
	for i in WINGS.size():
		for spot: Vector2 in plans[i].coins:
			all.append(Vector2(WINGS[i] + spot.x, spot.y))
	return all


func coins() -> Array:
	return coins_of(seed_value)


func arrival() -> Vector2:
	return at(1.6, 0.0)


func arrive() -> void:
	clock = 0.0


## What a leak does, `later` seconds from now: 0 quiet, 1 hissing, 2 blowing.
func jet_at(index: int, later := 0.0) -> int:
	var t := fposmod(clock + later + JETS[index][2] * JET_ROUND, JET_ROUND)
	return 0 if t < JET_QUIET else (1 if t < JET_QUIET + JET_WARN else 2)


## Is the cat in the bunker: behind the door, under the mound, or below?
func inside() -> bool:
	var column := cat.position.x / T - origin
	return column > DOOR + 0.1 and column < BUNKER.y and cat.position.y > Art.surface_y(BUNKER.z)


func fell(spot: Vector2) -> bool:
	var column := spot.x / T - origin
	if column > DOOR - 0.3 and column < BUNKER.y:
		return spot.y > Art.surface_y(-QuestMaze.depth(WING.y)) + 60
	return super(spot)


# Down in the bunker, the view goes down with the cat.
func lowest_view() -> float:
	var column := cat.position.x / T - origin
	if column < DOOR or column > BUNKER.y:
		return 360.0
	var deep := clampf((cat.position.y - Art.GROUND_Y) / (2.0 * T), 0.0, 1.0)
	return lerpf(360.0, Art.surface_y(-QuestMaze.depth(WING.y)) - 220.0, deep)


func travelling() -> bool:
	return pipes.riding()


func step(delta: float) -> void:
	pipes.step(cat, delta)
	for wing in wings:
		wing.step(delta)
	clock += delta
	if pipes.riding():    # nothing is met on the way
		return
	super(delta)
	spring.step(cat, delta)
	rigging.work(cat, delta)
	_read_notes()
	_push_buttons()
	if not found and _reaches(_piece):
		_take_piece(_piece)
		told.emit("QUEST_MAP_WHOLE")


func _physics_process(delta: float) -> void:
	rigging.step(delta)
	_bob(_piece)
	if open and _lifted < 1.0:
		_lifted = move_toward(_lifted, 1.0, delta * 0.8)
		_door_art.queue_redraw()
	if cat != null:
		var column := cat.position.x / T - origin    # coming up to the open door, one sees in
		var seen := inside() or (open and column > DOOR - 5.0 and column < DOOR + 1.0)
		_facade.modulate.a = move_toward(_facade.modulate.a, 0.0 if seen else 1.0, delta * 3.5)
		_facade.queue_redraw()
	_steam.queue_redraw()


func _read_notes() -> void:
	for i in NOTES.size():
		var spot := at(NOTES[i].x, NOTES[i].y)
		if not known[i] and absf(cat.position.x - spot.x) < 60 and absf(cat.position.y - spot.y) < 40:
			known[i] = true
			_marks.queue_redraw()
			Sound.play("key")
			told.emit("QUEST_NOTE")


## The button under the cat's paws, or -1.
func button_at() -> int:
	if not cat.is_on_floor() or absf(cat.position.y - Art.GROUND_Y) > 14:
		return -1
	for i in BUTTONS.size():
		if absf(cat.position.x - at(BUTTONS[i], 0.0).x) < 44:
			return i
	return -1


func _push_buttons() -> void:
	var button := button_at()
	if open or button < 0 or cat.state != Cat.Mood.PLAYING or not Input.is_action_just_pressed("use"):
		return
	cat.scratch(at(BUTTONS[button], 0.0).x)
	if known.has(false):
		told.emit("QUEST_NEEDS_NOTES")
		Sound.play("lever")
	elif button == code[pushed]:
		pushed += 1
		_press(button, true)
		Sound.play("lever")
		if pushed == code.size():
			open = true
			_door.process_mode = Node.PROCESS_MODE_DISABLED
			Sound.play("gate")
			told.emit("QUEST_DOOR")
	else:
		pushed = 0
		for i in BUTTONS.size():
			_press(i, false)
		Sound.play("crumble")
		told.emit("QUEST_WRONG")


func _press(button: int, down: bool) -> void:
	var sprite := _buttons[button]
	sprite.texture = Art.tex("quest/button_%s_%s" % [COLOURS[button], "down" if down else "up"])
	sprite.position = at(BUTTONS[button], 0.0) - Vector2(0, sprite.texture.get_height() * sprite.scale.y / 2.0 - 6)


func hurts(body: Rect2) -> bool:
	for i in JETS.size():
		var jet: Array = JETS[i]
		if jet_at(i) == 2 and Rect2(at(jet[0] - 0.35, jet[1] + JET_HIGH), Vector2(0.7 * T, JET_HIGH * T)) \
				.intersects(body):
			told.emit("QUEST_STEAM")
			return true
	for saw in saws:
		if saw.hurts(body):
			told.emit("QUEST_SAW")
			return true
	for wing in wings:
		var trap := wing.hurts(body)
		if not trap.is_empty():
			told.emit({"spikes": "QUEST_SPIKES", "bat": "QUEST_BAT", "saw": "QUEST_SAW", "steam": "QUEST_STEAM"}[trap])
			return true
	return super(body)


func hint() -> String:
	if rigging.hanging != null:
		return "ISLES_LIANA"
	if button_at() >= 0 and not open:
		return "QUEST_PUSH"
	if pipes.near(cat.position):
		return "QUEST_PIPE"
	return ""


# Firm footing, clear of the leaks and the saws, and not a lift.
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if rigging.hanging != null or pipes.on_mouth(spot):
		return current
	var column := spot.x / T - origin
	var height := (Art.GROUND_Y - spot.y) / T
	if height < -0.5 and column > DOOR:    # in a wing: any floor of a room without a trap
		return spot if wings.all(func(wing: QuestMaze) -> bool: return wing.safe(spot)) else current
	for deck: Vector3 in LOOKOUTS:
		if absf(height - deck.z) < 0.1 and column > deck.x and column < deck.y:
			return spot
	if absf(height) < 0.1 and column > DOOR + 0.4 and column < HALL_END:
		return current if column < DOOR + 5.3 and column > DOOR + 1.7 else spot    # not over the shaft
	for jet: Array in JETS:
		if absf(column - jet[0]) < 1.4 and absf(height - jet[1]) < 1.0:
			return current
	for saw: Array in SAWS:
		if column > saw[0] - 1.3 and column < saw[1] + 1.3 and absf(height - saw[2]) < 1.0:
			return current
	for lift: Array in LIFTS:
		if column > lift[0] - 0.8 and column < lift[0] + LIFT_WIDE + 0.3:
			return current
	for land: Array in LANDS:    # not right at the brink
		if absf(height - land[2]) < 0.1 and column > land[0] + 0.4 and column < land[1] - 0.4:
			return spot
	for ledge: Vector3 in LEDGES:
		if absf(height - ledge.z) < 0.1 and column > ledge.x + 0.3 and column < ledge.y - 0.3:
			return spot
	var under := column > CAVE.x + 0.4 and column < CAVE.y - 0.4 and absf(height) < 0.1
	var on_hill := HILL_TOP.any(func(top: Vector2) -> bool:
		return absf(height - HILL) < 0.1 and column > top.x + 0.4 and column < top.y - 0.4)
	return spot if under or on_hill else current


func reset() -> void:
	super()
	clock = 0.0
	pipes.reset()
	for wing in wings:
		wing.reset()


# What has been found: the three places in the order, with their colours.
func draw_bag(bag: Control, x: float) -> void:
	if cat == null or open or found:
		return
	for i in NOTES.size():
		var middle := Vector2(x + 24 + i * 52, 27)
		bag.draw_circle(middle, 23, Color(0.1, 0.07, 0.05, 0.75))
		bag.draw_circle(middle, 18, TINTS[code[i]] if known[i] else Color(0.35, 0.32, 0.28))
		bag.draw_string_outline(ThemeDB.fallback_font, middle + Vector2(-8, 10), str(i + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 8, Color(0.1, 0.07, 0.05))
		bag.draw_string(ThemeDB.fallback_font, middle + Vector2(-8, 10), str(i + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(func() -> void: painter.call(node))
	add_child(node)
	return node


func _span(from: float, to: float, top: float, bottom: float) -> Rect2:
	return Rect2(at(from, top), Vector2((to - from) * T, (top - bottom) * T))


func _build_land() -> void:
	for land: Array in LANDS:
		add_child(CastleParts.box(_span(land[0], land[1], land[2], -5.0), false))
	for top: Vector2 in HILL_TOP:
		add_child(CastleParts.box(_span(top.x, top.y, HILL, CAVE_ROOF), false))
	add_child(CastleParts.box(_span(CAVE.x, CAVE.y, 0.0, -5.0), false))
	for ledge: Vector3 in LEDGES:
		var body := CastleParts.box(Rect2(at(ledge.x, ledge.z), Vector2((ledge.y - ledge.x) * T, 20)), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)
	_wall(0.0)
	_layer(-6, _draw_cave)
	_layer(-3, _draw_land)


# Blocks of the jungle pack, grass on top, from a height down.
func _ground(node: Node2D, from: float, to: float, top: float, bottom: float, grass := true) -> void:
	var tops: Array[Texture2D] = [_art["ground_top_1"], _art["ground_top_2"]]
	var fill: Texture2D = _art["ground_fill"]
	var column := from
	var i := int(from)
	while column < to - 0.01:
		var wide := minf(1.0, to - column)
		var spot := at(column, top)
		var half := Rect2((i % 2) * 256.0, 0, 256.0 * wide, 256)
		var row := 1
		while top - row > bottom - 0.01:
			node.draw_texture_rect_region(fill, Rect2(spot.x, spot.y + row * T - 10, wide * T, T), half)
			row += 1
		if grass:
			node.draw_texture_rect_region(tops[(i / 2) % 2], Rect2(spot.x, spot.y - 10, wide * T, T), half)
		else:
			node.draw_texture_rect_region(fill, Rect2(spot.x, spot.y, wide * T, minf(T, (top - bottom) * T)),
				Rect2(half.position, Vector2(half.size.x, 256.0 * minf(1.0, top - bottom))))
		column += wide
		i += 1


# Its cliffs, mossy where they meet the air.
func _side(node: Node2D, column: float, top: float, bottom: float, east: bool) -> void:
	var edge: Texture2D = _art["cliff_edge"]
	var x := at(column, 0.0).x
	var y := Art.surface_y(top) + T - 24
	while y < Art.surface_y(bottom) - 4:
		var part := minf(T, Art.surface_y(bottom) - y)
		node.draw_set_transform(Vector2(x, y), 0.0, Vector2(1 if east else -1, 1))
		node.draw_texture_rect_region(edge, Rect2(-T * 0.55, 0, T * 0.6, part),
			Rect2(0, 0, 256, 256.0 * part / T))
		y += T
	node.draw_set_transform(Vector2.ZERO)


func _draw_land(node: Node2D) -> void:
	for i in LANDS.size():
		var land: Array = LANDS[i]
		_ground(node, land[0], land[1], land[2], -5.0)
	for top: Vector2 in HILL_TOP:
		_ground(node, top.x, top.y, HILL, CAVE_ROOF)
	_ground(node, CAVE.x, CAVE.y, 0.0, -4.0, false)
	# Where the land drops away.
	for data: Array in [[10.0, 1.0, 0.0, false], [14.0, 2.5, 1.0, false], [18.0, 4.0, 2.5, false],
			[44.0, 4.0, -4.0, true], [50.0, 5.5, -4.0, false], [66.0, 5.5, 4.0, true], [70.0, 4.0, 2.0, true],
			[73.0, 2.0, 0.0, true]]:
		_side(node, data[0], data[1], data[2], data[3])
	for ledge: Vector3 in LEDGES:
		var slab := _span(ledge.x, ledge.y, ledge.z, ledge.z - 0.28)
		node.draw_rect(slab, Color("6e4a26"))
		node.draw_rect(Rect2(slab.position, Vector2(slab.size.x, 7)), Color("b07c3e"))
		node.draw_rect(slab, Color("241407"), false, 4.0)


func _draw_cave(node: Node2D) -> void:
	node.draw_rect(_span(CAVE.x, CAVE.y, CAVE_ROOF + 0.1, 0.0), Color("241a10"))
	for span: Vector2 in [Vector2(28.0, 31.0), Vector2(34.0, 38.8)]:    # the light down the holes
		var top := at(span.x, HILL)
		var wide := (span.y - span.x) * T
		node.draw_polygon([top, top + Vector2(wide, 0), Vector2(top.x + wide + 40, Art.GROUND_Y),
			Vector2(top.x - 40, Art.GROUND_Y)], [Color(0.95, 0.9, 0.6, 0.5), Color(0.95, 0.9, 0.6, 0.5),
			Color(0.95, 0.9, 0.6, 0.06), Color(0.95, 0.9, 0.6, 0.06)])
	for data: Array in [["temple_web_01", 24.0, 1.0], ["temple_web_02", 39.0, 1.0]]:
		node.draw_texture_rect(_art[data[0]], Rect2(at(data[1], CAVE_ROOF), Vector2(T, T * 1.1)), false)
	node.draw_texture_rect(_art["glow"], Rect2(at(25.4, 0.6) - Vector2(130, 130), Vector2(260, 260)), false,
		Color(1.0, 0.7, 0.3, 0.45))


# What the professor left: wheels, gears, tanks and pipes that lead nowhere.
func _build_machines() -> void:
	for pair: Array in VINES:
		var vine := IslesLiana.new(at(pair[0], pair[1]), pair[2] * T, pair[3])
		vine.z_index = -4
		add_child(vine)
		rigging.lianas.append(vine)
	spring = CastleParts.Spring.new({"x": origin + SPRING, "h": 5.5, "kind": "up"})
	add_child(spring)
	for data: Array in LIFTS:
		var lift := CastleParts.Mover.new({"kind": "slide", "w": LIFT_WIDE, "period": LIFT_ROUND, "phase": 0.0,
			"a": {"x": origin + data[0], "y": data[1]}, "b": {"x": origin + data[0], "y": data[2]}})
		add_child(lift)
		lifts.append(lift)
	for data: Array in SAWS:
		var saw := CastleParts.Saw.new({"x0": origin + data[0], "x1": origin + data[1], "h": data[2],
			"period": data[3], "phase": 0.0})
		add_child(saw)
		saws.append(saw)
	# A weird hut up in a great tree, and another on stilts gone crooked.
	var tree := IslesTreetops.Hut.new(at(58.0, 10.0), 3.0 * T, at(0.0, 5.5).y, 170.0, "window_round")
	tree.modulate = Color(0.8, 0.86, 0.72)
	add_child(tree)
	for data: Array in [[2.6, 2.2, -0.08, Color(0.7, 0.8, 0.75)], [63.4, 7.9, 0.07, Color(0.8, 0.72, 0.85)]]:
		var hut := IslesTreetops.Hut.new(at(data[0], data[1]), 3.0 * T, at(0.0, 0.0).y + 300, 150.0,
			"window_square")
		hut.rotation = data[2]
		hut.modulate = data[3]
		hut.z_index = -8
		add_child(hut)
	_layer(-7, _draw_pipes)
	_layer(-4, _draw_machines)
	_steam = _layer(2, _draw_steam)


# A thick pipe along a line, with its joints and rivets.
func _pipe(node: Node2D, points: Array, colour: Color) -> void:
	var line := PackedVector2Array()
	for point: Vector2 in points:
		line.append(at(point.x, point.y))
	node.draw_polyline(line, Color("1c120c"), 34.0, true)
	node.draw_polyline(line, colour, 24.0, true)
	node.draw_polyline(Transform2D(0.0, Vector2(-4, -6)) * line, colour.lightened(0.35), 5.0, true)
	for i in line.size():
		var along := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var across := Vector2(-along.y, along.x).normalized()
		node.draw_line(line[i] - across * 22, line[i] + across * 22, Color("1c120c"), 18.0)
		node.draw_line(line[i] - across * 18, line[i] + across * 18, colour.darkened(0.25), 11.0)
		for side: float in [-12.0, 12.0]:
			node.draw_circle(line[i] + across * side, 3.0, Color("e8dcc0"))


func _draw_pipes(node: Node2D) -> void:
	var copper := Color("b8662e")
	var verdigris := Color("4f9a86")
	var rust := Color("8c5a3c")
	_pipe(node, [Vector2(4.0, 0.0), Vector2(4.0, 2.6), Vector2(7.5, 3.4), Vector2(11.0, 2.0),
		Vector2(12.0, 1.0)], verdigris)
	_pipe(node, [Vector2(12.6, 1.0), Vector2(13.4, 4.4), Vector2(16.2, 4.8), Vector2(16.2, 2.5)], copper)
	_pipe(node, [Vector2(19.0, 4.0), Vector2(19.0, 7.2), Vector2(22.4, 7.2), Vector2(23.0, 6.0)], rust)
	_pipe(node, [Vector2(41.0, 4.0), Vector2(41.0, 7.0), Vector2(43.6, 7.8)], verdigris)
	_pipe(node, [Vector2(50.6, 5.5), Vector2(51.4, 9.0), Vector2(53.0, 8.2), Vector2(53.0, 10.4)], copper)
	_pipe(node, [Vector2(68.0, 4.0), Vector2(69.2, 7.6), Vector2(72.0, 6.4), Vector2(72.0, 2.0)], rust)
	_pipe(node, [Vector2(82.0, 0.0), Vector2(82.0, 3.6), Vector2(88.0, 4.4), Vector2(89.6, 3.0)], verdigris)


# A picture of a machine, at a spot, so wide, turned so much.
func _part(node: Node2D, name: String, spot: Vector2, wide: float, turn := 0.0, tint := Color.WHITE) -> void:
	var picture: Texture2D = _art[name]
	var size := picture.get_size() * (wide * T / picture.get_width())
	node.draw_set_transform(at(spot.x, spot.y), turn)
	node.draw_texture_rect(picture, Rect2(-size / 2.0, size), false, tint)
	node.draw_set_transform(Vector2.ZERO)


func _draw_machines(node: Node2D) -> void:
	# A great bucket wheel stuck in the slope, gears that bite on nothing.
	_part(node, "bucket_wheel", Vector2(20.8, 5.3), 2.8, 0.4)
	_part(node, "gear", Vector2(7.5, 3.4), 0.9, 0.3)
	_part(node, "gear", Vector2(8.45, 3.85), 0.6, 0.9)
	_part(node, "tank", Vector2(5.6, 0.55), 1.5, -0.12)
	_part(node, "wheel_spoked", Vector2(22.4, 7.2), 1.3, 0.7)
	_part(node, "winch", Vector2(42.4, 4.9), 2.0)
	_part(node, "wheel_spoked", Vector2(42.4, 5.7), 0.9, 0.2)
	# The arm of a crane over the ravine, that the lianas hang from.
	var arm := PackedVector2Array([at(42.4, 6.0), at(VINES[0][0], VINES[0][1]), at(VINES[1][0], VINES[1][1]),
		at(51.2, 11.0), at(51.2, 5.5)])
	node.draw_polyline(arm, Color("1c120c"), 30.0, true)
	node.draw_polyline(arm, Color("c58a2b"), 18.0, true)
	for i in arm.size() - 1:    # braced like a girder
		for part in 6:
			var from := arm[i].lerp(arm[i + 1], part / 6.0)
			var to := arm[i].lerp(arm[i + 1], (part + 1) / 6.0)
			node.draw_line(from + Vector2(0, -7), to + Vector2(0, 7), Color("5a3a10"), 4.0, true)
	for data: Array in VINES:
		_part(node, "pulley_gold", Vector2(data[0], data[1]), 0.6)
	_part(node, "tank", Vector2(52.0, 6.1), 1.4)
	_part(node, "gear", Vector2(65.0, 6.2), 1.2, 0.2)
	_part(node, "bucket_wheel", Vector2(71.6, 2.6), 1.9, -0.5)
	_part(node, "winch", Vector2(84.0, 1.7), 2.4, 0.0, Color(0.85, 0.85, 0.85))
	_part(node, "wheel_spoked", Vector2(88.0, 4.4), 1.4, 0.4)
	_part(node, "pulley_rust", Vector2(82.0, 3.6), 0.7)
	# The tower: its legs and braces, and the mast of the upper lift.
	for column: float in [76.6, 80.7]:
		node.draw_line(at(column, 0.0), at(column, 6.0), Color("241407"), 22.0)
		node.draw_line(at(column, 0.0), at(column, 6.0), Color("7a4f26"), 12.0)
	for i in 4:
		node.draw_line(at(76.6, i * 1.5), at(80.7, i * 1.5 + 1.5), Color("241407"), 10.0, true)
		node.draw_line(at(80.7, i * 1.5), at(76.6, i * 1.5 + 1.5), Color("241407"), 10.0, true)
	_part(node, "wheel_spoked", Vector2(80.0, 7.6), 1.1, 0.1)
	node.draw_line(at(80.0, 6.0), at(80.0, 7.6), Color("241407"), 10.0)
	# Crooked aerials on the huts.
	for spot: Vector2 in [Vector2(59.4, 12.6), Vector2(3.6, 4.8), Vector2(64.4, 10.4)]:
		var foot := at(spot.x, spot.y)
		node.draw_line(foot, foot + Vector2(14, -90), Color("1c120c"), 7.0, true)
		for i in 3:
			node.draw_line(foot + Vector2(-16 + i * 5, -40 - i * 22), foot + Vector2(34 - i * 3, -52 - i * 22),
				Color("1c120c"), 5.0, true)
		node.draw_circle(foot + Vector2(14, -92), 8.0, Color("ff5a3a"))


# Steam from the leaks: a wisp as one hisses, then a column of it.
func _draw_steam(node: Node2D) -> void:
	for i in JETS.size():
		var jet: Array = JETS[i]
		var foot := at(jet[0], jet[1])
		node.draw_rect(Rect2(foot + Vector2(-20, -14), Vector2(40, 16)), Color("1c120c"))
		node.draw_rect(Rect2(foot + Vector2(-15, -11), Vector2(30, 11)), Color("8c5a3c"))
		var state := jet_at(i)
		if state == 0:
			continue
		var high := (JET_HIGH if state == 2 else 0.35) * T
		var puffs := 14 if state == 2 else 4
		for p in puffs:
			var rise := fposmod(_time * 2.2 + p / float(puffs), 1.0)
			var spot := foot + Vector2(sin(p * 2.7 + _time * 9.0) * (6.0 + rise * 18.0), -14 - rise * high)
			node.draw_circle(spot, 9.0 + rise * (22.0 if state == 2 else 8.0),
				Color(0.93, 0.96, 0.98, 0.9 - rise * 0.55))


# The bunker: a steel door in a mound, a hall behind it, the two wings below.
func _build_bunker() -> void:
	add_child(CastleParts.box(_span(DOOR, HALL_END, BUNKER_ROOF + 0.5, BUNKER_ROOF), false))
	add_child(CastleParts.box(_span(HALL_END, HALL_END + 0.4, BUNKER_ROOF, 0.0), false))
	add_child(CastleParts.box(Rect2(at(DOOR, 0.0).x - 16, -2400, 32,
		Art.surface_y(2.4) + 2400), false))    # over the door, nothing passes
	_door = CastleParts.box(Rect2(at(DOOR - 0.2, 2.4), Vector2(0.4 * T, 2.4 * T)), false)
	add_child(_door)
	QuestMaze.soil(self, at(DOOR - 6.0, 0.0).x, at(BUNKER.y + 14.0, 0.0).x, 0.0)
	_earth = QuestMaze.earth_pictures()
	_layer(-6, _draw_den)
	var plans := wing_plans(seed_value)
	for i in WINGS.size():    # one falls into the first from the hall
		var wing := QuestMaze.new(origin + WINGS[i], "bunker", plans[i], [[0, false]] if i == 0 else [])
		add_child(wing)
		wings.append(wing)
	_door_art = _layer(-2, _draw_door)
	_facade = _layer(6, _draw_mound)


# The lookouts: a deck in the canopy, walled in so that one can only leave by a pipe.
func _build_lookouts() -> void:
	for i in LOOKOUTS.size():
		var deck: Vector3 = LOOKOUTS[i]
		_floor(deck.x, deck.y, deck.z, true)
		var hut := IslesTreetops.Hut.new(at((deck.x + deck.y) / 2.0 - 1.6, deck.z), 3.0 * T,
			at(0.0, 0.0 if i == 1 else HILL).y, 170.0, "window_round" if i == 0 else "window_square")
		hut.modulate = Color(0.85, 0.88, 0.8)
		hut.z_index = -3
		add_child(hut)
		for column: float in [deck.x - 0.1, deck.y + 0.1]:
			add_child(CastleParts.box(Rect2(at(column, deck.z + RAIL) - Vector2(10, 0), Vector2(20, RAIL * T)), false))
	_layer(3, func(node: Node2D) -> void:
		for deck: Vector3 in LOOKOUTS:
			for column: float in [deck.x - 0.1, deck.y + 0.1]:    # the posts of the rails
				var foot := at(column, deck.z)
				node.draw_line(foot + Vector2(0, 8), foot - Vector2(0, RAIL * T), Color("241407"), 24.0)
				node.draw_line(foot + Vector2(0, 8), foot - Vector2(0, RAIL * T), Color("8a5a2c"), 14.0)
				for i in 3:
					var y := foot.y - 40.0 - i * 80.0
					node.draw_line(Vector2(foot.x - 22, y), Vector2(foot.x + 22, y - 18), Color("241407"), 12.0)
					node.draw_line(Vector2(foot.x - 22, y), Vector2(foot.x + 22, y - 18), Color("c9a86a"), 6.0))


func _build_pipes() -> void:
	pipes = QuestPipes.new()
	add_child(pipes)
	var room: int = wings[0].data.rewards[0]
	var foot := wings[0].point(room, wings[0].far_side(room))
	var west: Vector3 = LOOKOUTS[0]
	var east: Vector3 = LOOKOUTS[1]
	var under := at(0.0, -QuestMaze.depth(WING.y) - 2.0).y
	# Out of the first wing, to the western hut.
	var into := west.x + 1.6
	pipes.add("out", foot, [Vector2(foot.x, under), Vector2(at(west.x - 2.0, 0.0).x, under),
		at(west.x - 2.0, west.z + 4.0), at(into, west.z + 4.0)], at(into, west.z + 3.0), 1.0)
	# Across the island, over the trees.
	var mouth := at(west.y - 1.2, west.z)
	into = east.x + 1.6
	pipes.add("across", mouth, [at(west.y - 1.2, west.z - 1.6), at(west.y + 2.0, west.z - 1.6),
		at(west.y + 2.0, west.z + 5.0), at(into, west.z + 5.0)], at(into, east.z + 3.0), 1.0)
	# And down through the mound, into the second wing.
	mouth = at(east.y - 1.2, east.z)
	var way := 1.0 if wings[1].data.links[0] & QuestMaze.RIGHT else -1.0
	var spout := wings[1].point(0, 3.0, 2.6)
	pipes.add("vault", mouth, [at(east.y - 1.2, east.z - 1.6), at(east.y + 2.5, east.z - 1.6),
		at(east.y + 2.5, east.z + 3.5), Vector2(spout.x, at(0.0, east.z + 3.5).y)], spout, way)
	# Back from the second wing, under it all, to the airship: once the piece is had.
	var vault := wings[1].data.rewards[0] as int
	var start := wings[1].point(vault, wings[1].far_side(vault))
	var below := under + T    # under the first pipe
	pipes.add("home", start, [Vector2(start.x, below), Vector2(at(0.8, 0.0).x, below), at(0.8, 4.2),
		at(4.4, 4.2)], at(4.4, 3.0), 1.0, func() -> bool: return found)


# Behind the door, the hall with its machines; the rest of the mound is earth.
func _draw_den(node: Node2D) -> void:
	QuestMaze.draw_earth(node, _earth, _span(HALL_END, BUNKER.y, BUNKER.z - 0.1, 0.0))
	QuestMaze.draw_earth(node, _earth, _span(DOOR - 0.55, HALL_END, BUNKER.z - 0.1, BUNKER_ROOF))
	_ground(node, DOOR - 0.55, BUNKER.y, BUNKER.z, BUNKER.z)    # grass on top of it all
	var room := _span(DOOR - 0.55, HALL_END, BUNKER_ROOF + 0.1, 0.0)
	node.draw_rect(room, Color("2b3438"))
	for column in range(int(DOOR), int(HALL_END)):    # plates of steel
		for row in 2:
			var plate := Rect2(at(column, BUNKER_ROOF - row * 1.4), Vector2(T, 1.4 * T)).intersection(room)
			node.draw_rect(plate, Color("1f2628"), false, 3.0)
			node.draw_circle(plate.position + Vector2(10, 10), 3.0, Color("8d9a9c"))
	_pipe(node, [Vector2(90.0, 1.8), Vector2(95.4, 1.8), Vector2(95.4, 0.0)], Color("8c5a3c"))
	_pipe(node, [Vector2(93.0, 2.8), Vector2(93.0, 2.3), Vector2(97.0, 2.3)], Color("4f9a86"))
	var board := _span(95.6, 96.8, 1.5, 0.4)
	node.draw_rect(board, Color("1f3a2c"))
	node.draw_rect(board, Color("8a5a2c"), false, 7.0)
	for i in 3:
		var y := board.position.y + 24 + i * 28
		var line := PackedVector2Array()
		for j in 8:
			line.append(Vector2(board.position.x + 14 + j * 12, y + sin(i * 5.0 + j * 1.9) * 7.0))
		node.draw_polyline(line, Color(0.9, 0.95, 0.9, 0.75), 3.0, true)
	_part(node, "tank", Vector2(91.4, 0.5), 1.2)
	var lamp := at(92.6, BUNKER_ROOF - 0.55)    # hung by its rope
	node.draw_texture_rect(_art["glow"], Rect2(lamp - Vector2(150, 110), Vector2(300, 300)), false,
		Color(1.0, 0.85, 0.5, 0.6))
	var lantern: Texture2D = _art["lamp"]
	var high := 1.05 * T
	var wide := lantern.get_width() * high / lantern.get_height()
	node.draw_texture_rect(lantern, Rect2(at(92.6, BUNKER_ROOF + 0.05) - Vector2(wide / 2, 0), Vector2(wide, high)),
		false)


# The steel door, going up into its frame as the buttons are pushed right.
func _draw_door(node: Node2D) -> void:
	var beam := _span(DOOR - 0.7, DOOR + 0.7, BUNKER_ROOF + 0.1, 2.4)    # it goes up into this
	var tall := 2.4 * T * (1.0 - _lifted)
	node.draw_rect(beam, Color("76827f"))
	node.draw_rect(beam, Color("1c2224"), false, 6.0)
	if tall < 4.0:
		return
	var door := Rect2(at(DOOR - 0.55, 2.4), Vector2(1.1 * T, tall))
	node.draw_rect(door, Color("8c999c"))
	node.draw_rect(door, Color("1c2224"), false, 6.0)
	for y in int(tall / 34.0):
		for x: float in [12.0, door.size.x - 12.0]:
			node.draw_circle(door.position + Vector2(x, 18 + y * 34), 5.0, Color("2e3638"))
	if _lifted < 0.2:
		node.draw_texture_rect(_art["wheel_spoked"], Rect2(door.get_center() - Vector2(36, 36), Vector2(72, 72)),
			false)


# The mound over the bunker, gone while one is inside; its portal stays.
func _draw_mound(node: Node2D) -> void:
	_ground(node, DOOR + 0.55, BUNKER.y, BUNKER.z, 0.0)
	_ground(node, DOOR + 0.55, BUNKER.y, 0.0, -1.0)    # and the grass runs on at its foot
	_side(node, BUNKER.y, BUNKER.z, -0.5, true)
	# The portal of concrete: over the door, and at its side.
	var lintel := _span(DOOR - 0.8, DOOR + 0.8, BUNKER.z, 2.4)
	node.draw_rect(lintel, Color("76827f"))
	node.draw_rect(lintel, Color("1c2224"), false, 6.0)
	var jamb := _span(DOOR + 0.55, DOOR + 0.8, 2.4, 0.0)
	node.draw_rect(jamb, Color("66716e"))
	node.draw_rect(jamb, Color("1c2224"), false, 5.0)
	for i in 6:    # black and yellow over the door
		node.draw_rect(_span(DOOR - 0.6 + i * 0.22, DOOR - 0.49 + i * 0.22, 2.64, 2.4), Color("ffcc12"))
	node.draw_circle(at(DOOR, 3.1), 16.0, Color("1c2224"))
	node.draw_circle(at(DOOR, 3.1), 10.0, Color("73c80c") if open else Color("e8261f"))
	for data: Array in [[91.6, 2.6], [95.0, 1.6], [101.5, 2.2], [107.6, 3.2], [116.0, 2.0], [124.5, 2.8],
			[133.0, 1.8], [141.0, 3.0]]:
		var size := Vector2(T * 0.55, data[1] * T)
		node.draw_texture_rect(_art["vine_down"], Rect2(at(data[0], BUNKER.z) - Vector2(size.x / 2, 8), size), false)
	for data: Array in [["bush", 93.0, 0.45], ["bush_2", 99.0, 0.5], ["bush", 105.0, 0.5], ["ground_leaves", 96.0, 0.5],
			["bush_2", 113.0, 0.55], ["bush", 121.0, 0.45], ["ground_leaves", 128.0, 0.5], ["bush_2", 138.0, 0.5]]:
		var picture: Texture2D = _art[data[0]]
		var size := picture.get_size() * float(data[2])
		node.draw_texture_rect(picture, Rect2(at(data[1], BUNKER.z - 0.05) - Vector2(size.x / 2, size.y), size), false)
	for data: Array in [[97.4, 1.4, 1.6], [110.0, 1.9, 1.2], [131.0, 1.6, 1.7]]:
		_part(node, "wheel_spoked", Vector2(data[0], data[1]), data[2], 0.9, Color(0.75, 0.7, 0.6))
	for data: Array in [[104.0, 0.8, 1.3], [118.0, 1.4, 1.5], [137.0, 0.9, 1.1]]:
		_part(node, "gear", Vector2(data[0], data[1]), data[2], 0.4, Color(0.75, 0.7, 0.6))


# His notes on their posts, his buttons, and the piece of the map.
func _build_things() -> void:
	for i in NOTES.size():
		var post := Art.standing("quest/note", at(NOTES[i].x, NOTES[i].y) + Vector2(0, 6), 0.6, -2)
		add_child(post)
	_marks = _layer(-1, func(node: Node2D) -> void:
		for i in NOTES.size():
			var paper := at(NOTES[i].x, NOTES[i].y) + Vector2(0, -74)
			if known[i]:
				node.draw_circle(paper, 17, Color("241407"))
				node.draw_circle(paper, 13, TINTS[code[i]])
			node.draw_string(ThemeDB.fallback_font, paper + (Vector2(-34, 6) if known[i] else Vector2(-6, 9)),
				str(i + 1) if known[i] else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("241407")))
	for i in BUTTONS.size():
		var button := Sprite2D.new()
		button.scale = Vector2(0.55, 0.55)
		button.z_index = -1
		add_child(button)
		_buttons.append(button)
		_press(i, false)
	# In the middle of its room: one passes it on the way to the pipe back.
	var room: int = wings[1].data.rewards[0]
	var spot := wings[1].spot(room, 3.0, 0.62)
	_piece = _map_piece(Vector2(WINGS[1] + spot.x, spot.y), PART)
