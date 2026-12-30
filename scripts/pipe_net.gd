class_name PipeNet
extends Node2D
## The pipes between the small rooms of level 10. A cat that jumps into a mouth
## in the floor is carried to the spout of another room, in its ceiling, and shot
## out of it. They go through the great hall and the river cavern, where they are
## seen; in the rock only the one the cat is in shows. Over each mouth is a sign:
## "?" until the cat has been through, then what is at the other end.
##
## One goes down to the river instead, over the raft, and one more, on the shore
## where that river ends, brings the cat home to the hall. The node is at the
## origin of the level.

signal arrived(at: Vector2)    # on its paws in a room

const T := Art.TILE
const SPEED := 1700.0
const LONGEST := 4.0          # seconds a trip takes, at most
const MOUTH_WIDE := 112.0
const MOUTH_HIGH := 96.0      # a row: it is jumped onto
const NEAR := 56.0            # of the middle of a mouth, and the cat goes in
const BEND := 1.2             # tiles a pipe takes to turn a corner
const DIM := Color(0.55, 0.52, 0.62)
const SHOT := 230.0           # sideways, out of a spout
const JUST_SHOT := 0.001

var _pipes: Array[Dictionary] = []    # {slide, mouth, to, out, way, badge}
## Where the last pipe taken let the cat out: a room, "river" or "home".
var reached := ""

var _current: Dictionary = {}
var _landing := 0.0           # seconds since shot out, until it is down
var _body: Cat                # the one in a pipe, out of reach of all it passes
var _layer := 0               # its collision layer, to give back


func _init() -> void:
	for pipe: Array in EscapeGenerator.PIPES:
		var room: String = pipe[0]
		var column: int = pipe[1]
		var to: String = pipe[2]
		var floor_row: int = EscapeGenerator.ROOMS[room][2]
		var top: int = EscapeGenerator.ROOMS[to][2] - EscapeGenerator.ROOM_HIGH
		var spout: int = EscapeGenerator.SPOUTS[to]
		var way: Array = [[column + 0.5, floor_row + 0.1]]
		way.append_array(pipe[3])
		way.append([spout + 0.5, top + 0.62])
		# Out towards the middle of the room.
		var middle: float = EscapeGenerator.ROOMS[to][0] + EscapeGenerator.ROOMS[to][1] / 2.0
		_pipes.append({
			"from": room, "to": to, "way_by": way, "slide": _slide(way),
			"mouth": Vector2((column + 0.5) * T, floor_row * T - MOUTH_HIGH),
			"out": Vector2((spout + 0.5) * T, top * T + 180.0),
			"way": 1.0 if middle > spout else -1.0,
		})
	var column: int = EscapeGenerator.RIVER_PIPE[0]
	var floor_row: int = EscapeGenerator.ROOMS["F"][2]
	var down: Array = [[column + 0.5, floor_row + 0.1]]
	down.append_array(EscapeGenerator.RIVER_PIPE[1])
	var under: Array = down[-1]
	_pipes.append({
		"from": "F", "to": "river", "way_by": down, "slide": _slide(down),
		"mouth": Vector2((column + 0.5) * T, floor_row * T - MOUTH_HIGH),
		"out": Vector2(under[0] * T, under[1] * T + 120.0), "way": 0.0,
	})
	var home_column: int = EscapeGenerator.HOME_MOUTH
	var shore: int = EscapeGenerator.SHORE[1]
	var home: Array = [[home_column + 0.5, shore + 0.1]]
	home.append_array(EscapeGenerator.HOME_PIPE)
	var end: Array = home[-1]
	_pipes.append({
		"from": "shore", "to": "home", "way_by": home, "slide": _slide(home),
		"mouth": Vector2((home_column + 0.5) * T, shore * T - MOUTH_HIGH),
		"out": Vector2(end[0] * T, end[1] * T + 160.0), "way": 1.0,
	})


func _ready() -> void:
	for pipe in _pipes:
		var mouth: Vector2 = pipe.mouth
		add_child(Cave._solid(Rect2(mouth.x - MOUTH_WIDE / 2.0, mouth.y, MOUTH_WIDE, MOUTH_HIGH)))
		_mouth_art(Vector2(mouth.x, mouth.y + MOUTH_HIGH - 26.0), PI / 2.0, 1.0)
		var badge := Badge.new(pipe.to)
		badge.position = mouth + Vector2(0, -58)
		add_child(badge)
		pipe.badge = badge
		_spout_art(pipe.slide)


func riding() -> bool:
	return not _current.is_empty()


## How far along the pipe the cat is, in pixels.
func travelled() -> float:
	return (_current.slide as TreeSlide).travelled if riding() else 0.0


## The pipes the cat has been through: {from, to, way_by}, way_by in tiles.
func known() -> Array:
	return _pipes.filter(func(pipe: Dictionary) -> bool: return pipe.badge.known)


func step(cat: Cat, delta: float) -> void:
	if riding():
		var slide: TreeSlide = _current.slide
		slide.step(cat, delta)
		if not slide.riding:
			_shoot(cat)
		return
	if _landing > 0:
		_landing += delta
		# Not at once: the cat still counts the floor it last stood on.
		if _landing > 0.2 and cat.is_on_floor():
			_landing = 0.0
			arrived.emit(cat.position)
		return
	if not cat.is_on_floor() or cat.held or cat.riding or cat.state != Cat.Mood.PLAYING:
		return
	for pipe in _pipes:
		if absf(cat.position.x - pipe.mouth.x) < NEAR and absf(cat.position.y - pipe.mouth.y) < 8:
			pipe.badge.tell()
			_take(pipe, cat)
			return


## After a death.
func reset() -> void:
	if riding():
		var slide: TreeSlide = _current.slide
		slide.reset()
		slide.z_index = -9
		slide.modulate = DIM
		_body.collision_layer = _layer
	_current = {}
	_landing = 0.0


func _take(pipe: Dictionary, cat: Cat) -> void:
	_current = pipe
	_landing = 0.0
	var slide: TreeSlide = pipe.slide
	slide.z_index = 5    # over the rock and the river, to be followed
	slide.modulate = Color.WHITE
	slide.take(cat)
	# Coins on the way must not be taken through the wall of the pipe.
	_body = cat
	_layer = cat.collision_layer
	cat.collision_layer = 0


func _shoot(cat: Cat) -> void:
	var slide: TreeSlide = _current.slide
	slide.z_index = -9
	slide.modulate = DIM
	cat.position = _current.out
	cat.collision_layer = _layer
	cat.launch(Vector2(SHOT * _current.way, 60.0), false)
	reached = _current.to
	_landing = JUST_SHOT if reached not in ["river", "home"] else 0.0
	_current = {}


# A pipe along `way`, in tiles, with round corners.
func _slide(way: Array) -> TreeSlide:
	var corners := _rounded(way)
	var long := 0.0
	for i in corners.size() - 1:
		long += Vector2(corners[i][0], corners[i][1]).distance_to(
			Vector2(corners[i + 1][0], corners[i + 1][1])) * T
	var slide := TreeSlide.new({"parts": [["pipe", corners]], "coins": []}, Callable())
	slide.speed = maxf(SPEED, long / LONGEST)
	slide.walled = false
	slide.z_index = -9    # behind the rock: seen in the hall and the cavern
	slide.modulate = DIM
	add_child(slide)
	return slide


# The way with its corners rounded off, in points less than a tile apart: the
# slide smooths through them, and would swing wide of points far apart.
static func _rounded(way: Array) -> Array:
	var points: Array[Vector2] = []
	for corner: Array in way:
		points.append(Vector2(corner[0], corner[1]))
	var path: Array[Vector2] = [points[0]]
	for i in range(1, points.size() - 1):
		var corner := points[i]
		var into := (corner - points[i - 1]).limit_length(minf(BEND, corner.distance_to(points[i - 1]) / 2.0))
		var out := (points[i + 1] - corner).limit_length(minf(BEND, corner.distance_to(points[i + 1]) / 2.0))
		for k in 7:
			var t := k / 6.0
			path.append((corner - into).lerp(corner, t).lerp(corner.lerp(corner + out, t), t))
	path.append(points[-1])
	var even: Array = []
	for i in path.size() - 1:
		var count := maxi(1, ceili(path[i].distance_to(path[i + 1]) / 0.8))
		for k in count:
			var at := path[i].lerp(path[i + 1], k / float(count))
			even.append([at.x, at.y])
	even.append([path[-1].x, path[-1].y])
	return even


func _spout_art(slide: TreeSlide) -> void:
	_mouth_art(slide.end_at() + Vector2(0, -36), PI / 2.0, -1.0)


# The open end of a pipe, facing up (flip 1) or down (flip -1), bright over the
# dim pipe.
func _mouth_art(at: Vector2, angle: float, flip: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://art/slide/pipe_mouth.svg")
	sprite.centered = false
	sprite.offset = Vector2(-70, -80)
	sprite.position = at
	sprite.rotation = angle
	sprite.scale.x = flip
	sprite.z_index = -2
	add_child(sprite)


## The pictures of the rooms that have one, for the signs and the small map.
static func pictures() -> Dictionary:
	return {"F": Art.tex("jungle/key_gold"), "A": Art.tex("cave/lever_off"),
		"D": Art.tex("mine/rail_1"), "home": Art.tex("mine/cart")}


## Draws what is in `room` at `at`, `size` times the size of a sign.
static func draw_icon(on: CanvasItem, room: String, at: Vector2, size: float,
		art: Dictionary) -> void:
	on.draw_set_transform(at, 0.0, Vector2(size, size))
	if art.has(room):
		var picture: Texture2D = art[room]
		var fit := picture.get_size() * (42.0 / maxf(picture.get_width(), picture.get_height()))
		on.draw_texture_rect(picture, Rect2(-fit / 2.0, fit), false)
	match room:
		"river":    # waves
			for y: float in [-9.0, 1.0, 11.0]:
				on.draw_polyline(PackedVector2Array([Vector2(-18, y), Vector2(-9, y - 6), Vector2(0, y),
					Vector2(9, y - 6), Vector2(18, y)]), Color("1f7fb8"), 4.0, true)
		"B":    # the lever of the gate: the number of the two
			on.draw_circle(Vector2.ZERO, 19, Cave.MARKS[1])
			on.draw_string(ThemeDB.fallback_font, Vector2(-19, 10), "2",
				HORIZONTAL_ALIGNMENT_CENTER, 38, 28, Badge.EDGE)
		"C":    # a spider
			for side: float in [-1.0, 1.0]:
				for i in 3:
					on.draw_polyline(PackedVector2Array([Vector2.ZERO,
						Vector2(side * 14, -10 + i * 8), Vector2(side * 19, -2 + i * 9)]), Badge.EDGE, 3.0)
			on.draw_circle(Vector2.ZERO, 9, Badge.EDGE)
		"E":    # a golden fish
			var gold := Color("e8a200")
			on.draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-4, -10),
				Vector2(10, -6), Vector2(14, 0), Vector2(10, 6), Vector2(-4, 10)]), gold)
			on.draw_colored_polygon(PackedVector2Array([Vector2(10, 0), Vector2(20, -10),
				Vector2(20, 10)]), gold)
			on.draw_circle(Vector2(-8, -2), 2.5, Badge.EDGE)
		"H":    # the hub: three mouths
			for x: float in [-13.0, 0.0, 13.0]:
				on.draw_rect(Rect2(x - 4, -8, 8, 18), Color("cf7440"))
				on.draw_rect(Rect2(x - 6, -12, 12, 6), Color("46948c"))
	on.draw_set_transform(Vector2.ZERO)


## The sign over a mouth.
class Badge extends Node2D:
	const EDGE := Color("2a1638")
	const PAPER := Color("f6e8c8")

	var known := false

	var _room: String
	var _label := Label.new()
	var _art: Dictionary

	func _init(room: String) -> void:
		_room = room
		z_index = 1

	func _ready() -> void:
		_art = PipeNet.pictures()
		_label.add_theme_font_size_override("font_size", 34)
		_label.add_theme_color_override("font_color", EDGE)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.position = Vector2(-28, -28)
		_label.size = Vector2(56, 56)
		_label.text = "?"
		add_child(_label)

	func tell() -> void:
		if known:
			return
		known = true
		_label.visible = false
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 31, EDGE)
		draw_circle(Vector2.ZERO, 26, PAPER)
		if known:
			PipeNet.draw_icon(self, _room, Vector2.ZERO, 1.0, _art)
