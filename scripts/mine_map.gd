class_name MineMap
extends MazeMap
## The small map of the mine of level 9, seen only in there: that of level 8,
## with what the mine adds. The green arrow is the way in, white diamonds the
## levers of the two lamps, the round lamps those they light over the gate of the
## vault, then the key, the cart and the golden fish.

const LAMP_ON := Color("ffe066")
const LAMP_OFF := Color("4a4455")
const KEY := Color("3f7bff")
const FISH := Color("ffd23f")
const WOOD := Color("8a5a2b")
const WAY_IN := Color("4fd67a")

var _level: JungleLevel
var _mine: Dictionary
var _shown: Array = []    # what was last drawn, to draw again only on a change


static func create_map(level: JungleLevel, cave: MineCave, mine: Dictionary) -> MineMap:
	var map := MineMap.new()
	map._level = level
	map._cave = cave
	map._mine = mine
	map._maze = mine.maze
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size := Vector2(mine.maze.size) * (ROOM + Vector2(GAP, GAP)) + Vector2(GAP, GAP)
	map.anchor_left = 1.0    # top right of any screen, under the level and the clock
	map.anchor_right = 1.0
	map.offset_left = -24 - size.x
	map.offset_right = -24
	map.offset_top = 112
	map.offset_bottom = 112 + size.y
	return map


func _process(_delta: float) -> void:
	if not visible:
		return
	var state := [_cave.visited.size(), _cave.cell, _level.keys.blue, _level.fish,
		_level._ride.state]
	for wire in MineMaze.LEVERS:
		state.append(_cave.is_open(wire))
	for wire: int in MineMaze.LAMP_WIRES:
		state.append((_cave as MineCave).pulled(wire))
	if state != _shown:
		_shown = state
		queue_redraw()


func _draw() -> void:
	super()
	var cave := _cave as MineCave
	var columns: int = _maze.size.x
	var lit: Array = MineMaze.LAMP_WIRES.map(func(wire: int) -> bool: return cave.pulled(wire))

	if cave.visited.has(MineMaze.ENTRANCE):
		# The tube comes in from the right: the arrow points where it took the cat.
		var way := _room(MineMaze.ENTRANCE).get_center()
		var head := PackedVector2Array([way + Vector2(0, -7), way + Vector2(-8, 0),
			way + Vector2(0, 7)])
		draw_colored_polygon(head, WAY_IN)
		draw_rect(Rect2(way + Vector2(0, -2.5), Vector2(6, 5)), WAY_IN)

	for i in 2:
		var cell := CaveMaze.cell_of_index(_maze.lamps[i], columns)
		if cave.visited.has(cell) and not lit[i]:
			_diamond(_room(cell).get_center(), Color.WHITE)

	_draw_fish()

	# The vault, once the cat has seen its gate: from it or from beside it.
	var vault := MineMaze.VAULT
	if not (cave.visited.has(vault) or cave.visited.has(vault + Vector2i.LEFT)):
		return
	var room := _room(vault)
	var passage := Vector2(room.position.x - GAP / 2.0, room.get_center().y)
	if not (lit[0] and lit[1]):
		draw_rect(Rect2(passage + Vector2(-3, -7), Vector2(6, 14)), Cave.OUTLINE)
		draw_rect(Rect2(passage + Vector2(-2, -6), Vector2(4, 12)), LAMP_OFF.lightened(0.6))
	for i in 2:
		var lamp := passage + Vector2(-5 if i == 0 else 5, -10)
		draw_circle(lamp, 4.0, Cave.OUTLINE)
		draw_circle(lamp, 2.8, LAMP_ON if lit[i] else LAMP_OFF)
	if _level._ride.state == CartRide.Run.WAITING:    # the cart, not yet ridden
		var cart := room.position + Vector2(room.size.x - 7, 8)
		draw_rect(Rect2(cart + Vector2(-5, -4), Vector2(10, 6)), Cave.OUTLINE)
		draw_rect(Rect2(cart + Vector2(-3.5, -2.5), Vector2(7, 3)), WOOD)
		for dx in [-3.0, 3.0]:
			draw_circle(cart + Vector2(dx, 3), 2.0, Cave.OUTLINE)
	if not _level.keys.blue:
		var key := room.position + Vector2(7, 8)
		draw_circle(key, 4.5, Cave.OUTLINE)
		draw_circle(key, 3.0, KEY)


func _draw_fish() -> void:
	var cell := CaveMaze.cell_of_index(_maze.fish_room, _maze.size.x)
	if _level._fish_below.visible and _cave.visited.has(cell):
		var fish := _room(cell).get_center() + Vector2(2, 0)
		draw_circle(fish, 4.5, Cave.OUTLINE)
		draw_circle(fish, 3.0, FISH)
		draw_colored_polygon(PackedVector2Array([fish + Vector2(-2, 0), fish + Vector2(-7, -4),
			fish + Vector2(-7, 4)]), FISH)


func _diamond(centre: Vector2, colour: Color) -> void:
	for diamond: Array in [[7.0, Cave.OUTLINE], [5.0, colour]]:
		var r: float = diamond[0]
		draw_colored_polygon(PackedVector2Array([centre + Vector2(-r, 0), centre + Vector2(0, -r),
			centre + Vector2(r, 0), centre + Vector2(0, r)]), diamond[1])
