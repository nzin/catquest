class_name MazeMap
extends Control
## The small map of level 7, top right: the rooms the cat has been in, with their
## ways out, so that those not yet taken show as stubs. Orange: where the cat is.
## A dot in a room is a key still to take, a square the chest. In level 8 a tall
## room is a tall shape, a diamond a lever not yet pulled, and a bar across a
## passage its gate; both in their colour.

const ROOM := Vector2(24, 15)
const GAP := 6.0
const BACK := Color(0.04, 0.07, 0.19, 0.75)
const SEEN := Color("86b6dc")
const HERE := Color("ff9f43")
const DOTS := {"K": Color("ffd23f"), "J": Color("3f7bff")}
const CHEST := Color("8a5a2b")

var _maze: Dictionary
var _cave: Cave


static func create(cave: Cave, maze: Dictionary) -> MazeMap:
	var map := MazeMap.new()
	map._cave = cave
	map._maze = maze
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size := Vector2(maze.size) * (ROOM + Vector2(GAP, GAP)) + Vector2(GAP, GAP)
	map.anchor_left = 1.0    # top right of any screen, under the level and the clock
	map.anchor_right = 1.0
	map.offset_left = -24 - size.x
	map.offset_right = -24
	map.offset_top = 112
	map.offset_bottom = 112 + size.y
	return map


func _room(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * (ROOM + Vector2(GAP, GAP)) + Vector2(GAP, GAP), ROOM)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var columns: int = _maze.size.x
	for cell: Vector2i in _cave.visited:
		var room := _room(cell)
		var ways: int = _maze.links[CaveMaze.index_of(cell, columns)]
		var tall: Dictionary = _maze.get("tall", {})
		for way: int in CaveMaze.STEPS:
			var index := CaveMaze.index_of(cell, columns)
			# Between the two halves of a tall room there is no passage to draw.
			if ways & way == 0 or (way == CaveMaze.DOWN and tall.has(index)) \
					or (way == CaveMaze.UP and tall.has(index - columns)):
				continue
			# A passage as far as the next room if the cat has been there, a
			# stub if not.
			var step := Vector2(CaveMaze.STEPS[way])
			var known: bool = _cave.visited.has(cell + CaveMaze.STEPS[way])
			var length := GAP if known else GAP / 2.0
			var from := room.get_center() + step * ROOM / 2.0
			draw_line(from, from + step * length, SEEN, 4.0)
		var here: bool = cell == _cave.cell
		if _maze.get("tall", {}).has(CaveMaze.index_of(cell, columns)):    # one shape
			var whole := room.merge(_room(cell + Vector2i(0, 1)))
			here = here or _cave.cell == cell + Vector2i(0, 1)
			draw_rect(whole, HERE if here else SEEN)
		elif not _maze.get("tall", {}).has(CaveMaze.index_of(cell, columns) - columns):
			draw_rect(room, HERE if here else SEEN)
	# What is in the rooms, over them.
	for cell: Vector2i in _cave.visited:
		var room := _room(cell)
		for key: String in _maze.keys:
			if cell == _maze.keys[key] and not _cave.keys.has(key):
				draw_circle(room.get_center(), 5.0, Cave.OUTLINE)
				draw_circle(room.get_center(), 3.5, DOTS[key])
		if cell == _maze.chest:
			draw_rect(Rect2(room.get_center() - Vector2(5, 4), Vector2(10, 8)), Cave.OUTLINE)
			draw_rect(Rect2(room.get_center() - Vector2(3.5, 2.5), Vector2(7, 5)), CHEST)
	_draw_switches()


# A lever shows once its room has been seen; its gate once a room beside it has,
# or the lever has been pulled.
func _draw_switches() -> void:
	var columns: int = _maze.size.x
	var gates: Array = _maze.get("gates", [])
	for i in gates.size():
		var open := _cave.is_open(i)
		var lever := CaveMaze.cell_of_index(_maze.levers[i], columns)
		if _cave.visited.has(lever) and not open:
			var centre := _room(lever).get_center()
			for diamond: Array in [[7.0, Cave.OUTLINE], [5.0, Cave.MARKS[i]]]:
				var r: float = diamond[0]
				draw_colored_polygon(PackedVector2Array([centre + Vector2(-r, 0),
					centre + Vector2(0, -r), centre + Vector2(r, 0), centre + Vector2(0, r)]),
					diamond[1])
		var left := CaveMaze.cell_of_index(gates[i], columns)
		if open or _cave.visited.has(left) or _cave.visited.has(left + Vector2i(1, 0)):
			var at := Vector2(_room(left).end.x + GAP / 2.0, _room(left).get_center().y)
			# Barred: across the passage. Open: two posts, the way between them.
			if open:
				for side in [-1.0, 1.0]:
					draw_rect(Rect2(at + Vector2(-2, side * 5 - 1.5), Vector2(4, 3)), Cave.MARKS[i])
			else:
				draw_rect(Rect2(at + Vector2(-3, -7), Vector2(6, 14)), Cave.OUTLINE)
				draw_rect(Rect2(at + Vector2(-2, -6), Vector2(4, 12)), Cave.MARKS[i])
