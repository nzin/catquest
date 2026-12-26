class_name MazeMap
extends Control
## The small map of level 7, top right: the rooms the cat has been in, with their
## ways out, so that those not yet taken show as stubs. Orange: where the cat is.
## A dot in a room is a key still to take, a square the chest.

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
	var size := Vector2(CaveMaze.COLUMNS, CaveMaze.ROWS) * (ROOM + Vector2(GAP, GAP)) \
		+ Vector2(GAP, GAP)
	map.anchor_left = 1.0    # top right of any screen, under the level and the clock
	map.anchor_right = 1.0
	map.offset_left = -24 - size.x
	map.offset_right = -24
	map.offset_top = 112
	map.offset_bottom = 112 + size.y
	return map


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	for cell: Vector2i in _cave.visited:
		var room := Rect2(Vector2(cell) * (ROOM + Vector2(GAP, GAP)) + Vector2(GAP, GAP), ROOM)
		var ways: int = _maze.links[CaveMaze.index_of(cell)]
		for way: int in CaveMaze.STEPS:
			if ways & way == 0:
				continue
			# A passage as far as the next room if the cat has been there, a
			# stub if not.
			var step := Vector2(CaveMaze.STEPS[way])
			var known: bool = _cave.visited.has(cell + CaveMaze.STEPS[way])
			var length := GAP if known else GAP / 2.0
			var from := room.get_center() + step * ROOM / 2.0
			draw_line(from, from + step * length, SEEN, 4.0)
		draw_rect(room, HERE if cell == _cave.cell else SEEN)
		for key: String in _maze.keys:
			if cell == _maze.keys[key] and not _cave.keys.has(key):
				draw_circle(room.get_center(), 5.0, Cave.OUTLINE)
				draw_circle(room.get_center(), 3.5, DOTS[key])
		if cell == _maze.chest:
			draw_rect(Rect2(room.get_center() - Vector2(5, 4), Vector2(10, 8)), Cave.OUTLINE)
			draw_rect(Rect2(room.get_center() - Vector2(3.5, 2.5), Vector2(7, 5)), CHEST)
