class_name PipeMap
extends Control
## The small map of level 10, top right, seen only under the ground: the great
## hall and the river cavern, and the small rooms the cat has been in, each with
## what is in it until it is done. In a room, a line shows where each of its
## mouths the cat has been through leads.
## Orange: where the cat is, also on its way through a pipe.

const SCALE := 3.4         # pixels for a tile
const WEST := 1.0          # the column and row at its top left
const NORTH := 14.0
const WIDE := 95.0         # tiles shown
const HIGH := 56.0
const BACK := Color(0.04, 0.07, 0.19, 0.78)
const ROCK := Color("5b7aa6")
const SEEN := Color("86b6dc")
const WATER := Color("2f9fd8")
const HERE := Color("ff9f43")
const LINE := Color("ffd23f")
const ICON := 0.34         # of a sign over a mouth
const Badge := PipeNet.Badge

var _level: EscapeLevel
var _pipes: PipeNet
var _visited := {}         # the small rooms the cat has been in
var _here := ""            # the one it is in
var _art: Dictionary
var _time := 0.0


static func create(level: EscapeLevel, pipes: PipeNet) -> PipeMap:
	var map := PipeMap.new()
	map._level = level
	map._pipes = pipes
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size := Vector2(WIDE, HIGH) * SCALE
	map.anchor_left = 1.0    # top right of any screen, under the level and the clock
	map.anchor_right = 1.0
	map.offset_left = -24 - size.x
	map.offset_right = -24
	map.offset_top = 112
	map.offset_bottom = 112 + size.y
	map.visible = false
	return map


func _ready() -> void:
	_art = PipeNet.pictures()


func _physics_process(delta: float) -> void:
	_time += delta
	var cat: Cat = _level.cat
	if cat == null:
		return
	var at := cat.position / Art.TILE
	visible = at.y > EscapeGenerator.GROUND + 2.0 and _level.area not in ["cart", "far", "log"]
	if not visible:
		return
	_here = "" if _pipes.riding() else _room_at(at)
	if _here != "":
		_visited[_here] = true
	queue_redraw()


func _room_at(at: Vector2) -> String:
	for room: String in EscapeGenerator.ROOMS:
		var area := _room(room)
		if area.has_point(at + Vector2(0, -0.5)):
			return room
	return ""


# A small room, in tiles.
static func _room(room: String) -> Rect2:
	var place: Array = EscapeGenerator.ROOMS[room]
	return Rect2(place[0], place[2] - EscapeGenerator.ROOM_HIGH, place[1], EscapeGenerator.ROOM_HIGH)


static func _on_map(tile: Vector2) -> Vector2:
	return (tile - Vector2(WEST, NORTH)) * SCALE


func _box(tiles: Rect2, colour: Color) -> void:
	draw_rect(Rect2(_on_map(tiles.position), tiles.size * SCALE), colour)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	# The great hall, its deck and the passage of the gate.
	var top := EscapeGenerator.HALL_TOP
	var east := EscapeGenerator.HALL_EAST
	_box(Rect2(3, top, east - 3, EscapeGenerator.HALL_FLOOR - top), ROCK)
	_box(Rect2(east, EscapeGenerator.STATION - 4, 10, 4), ROCK)
	draw_dashed_line(_on_map(Vector2(3, EscapeGenerator.STATION)),
		_on_map(Vector2(94, EscapeGenerator.STATION)), Color("b98a55"), 3.0, 6.0)
	_box(Rect2(EscapeGenerator.SHAFT, EscapeGenerator.HALL_FLOOR, 3,
		EscapeGenerator.UPPER - EscapeGenerator.ROOM_HIGH - EscapeGenerator.HALL_FLOOR), ROCK)
	# The cavern, its water and its shore.
	var bed: int = EscapeGenerator.CAVERN[1]
	_box(Rect2(3, EscapeGenerator.CAVERN[0], 91, bed - EscapeGenerator.CAVERN[0]), ROCK)
	var water := EscapeGenerator.BLACK_WATER
	_box(Rect2(3, water, EscapeGenerator.SHORE[0] - 3, bed - water), WATER)
	_box(Rect2(EscapeGenerator.SHORE[0], EscapeGenerator.SHORE[1], 94 - EscapeGenerator.SHORE[0],
		bed - EscapeGenerator.SHORE[1]), BACK)

	for room: String in _visited:
		_box(_room(room), HERE.darkened(0.25) if room == _here else SEEN)

	# The pipes it knows that start where it is: all of them would be a tangle.
	for pipe: Dictionary in _pipes.known():
		if pipe.from == _here:
			_line(pipe, LINE, 2.5)
			draw_circle(_on_map(Vector2(pipe.way_by[-1][0], pipe.way_by[-1][1])), 3.5, LINE)

	for room: String in _visited:
		if _level.to_do(room):
			var middle := _on_map(_room(room).get_center())
			draw_circle(middle, 31.0 * ICON + 1.0, Badge.EDGE)
			draw_circle(middle, 26.0 * ICON + 1.0, Badge.PAPER)
			PipeNet.draw_icon(self, room, middle, ICON * 1.15, _art)

	var cat: Cat = _level.cat
	var at := _on_map(cat.position / Art.TILE + Vector2(0, -0.6))
	at = at.clamp(Vector2(5, 5), size - Vector2(5, 5))
	draw_circle(at, 6.0 + sin(_time * 7.0), Badge.EDGE)
	draw_circle(at, 4.0 + sin(_time * 7.0), HERE)


func _line(pipe: Dictionary, colour: Color, width: float) -> void:
	var points := PackedVector2Array()
	for corner: Array in pipe.way_by:
		points.append(_on_map(Vector2(corner[0], corner[1])))
	draw_polyline(points, colour, width)


