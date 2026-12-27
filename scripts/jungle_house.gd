class_name JungleHouse
extends Node2D
## The end of level 9: a burrow house under a grassy hill, cut open. The front
## door is under its eave, the inner one before the room of the chest (both are
## JungleParts.WoodDoor). Only a picture: nothing here is solid, and nothing
## stands between the cat and the front door.

const T := Art.TILE
const CEILING := 3 * T         # as high as the doors
const EAVE := 0.75 * T         # the roof begins this far before the front door
const GRASS_SCALE := T / 256.0    # of the picture of the ground, as on the floor
const EDGE := Color("2a170c")
const BEAM := Color("7a4523")
const PLASTER := Color("e9cd9e")
const PANEL := Color("a8693a")
const SEAM := Color("7d4722")
const RAIL := Color("6b3a1f")

var _front: float    # x of the front door
var _inner: float    # of the inner door
var _chest: float
var _ground: float
var _art := {}       # a drawing does not keep its textures


func _init(front: Vector2, inner: float, chest: float) -> void:
	_front = front.x
	_ground = front.y
	_inner = inner
	_chest = chest


func _ready() -> void:
	z_index = -9
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var top := _ground - CEILING
	var far := _chest + 1.7 * T    # the end wall
	var crest := PackedVector2Array()
	for i in 61:
		var x := lerpf(_front - EAVE, _chest + 3.5 * T, i / 60.0)
		crest.append(Vector2(x, _ground - _high(x)))
	# The corner between the ceiling and the end wall.
	var corner := PackedVector2Array()
	for i in 13:
		var angle := 1.5 * PI + i * PI / 24.0
		corner.append(Vector2(far - 1.5 * T, top + 1.5 * T) + Vector2.from_angle(angle) * 1.5 * T)

	_draw_chimney(_inner + 1.6 * T)
	_draw_hill(crest, corner, far)
	_draw_grass(crest)
	for bush: Array in [[_front + 0.3 * T, 0.4], [_front + 3.6 * T, 0.45], [_front + 9.6 * T, 0.6]]:
		_stand("jungle/bush", Vector2(bush[0], _ground - _high(bush[0]) + 4), bush[1])

	# The back wall of the rooms, with its wooden panels.
	var wall := PackedVector2Array([Vector2(_front, _ground), Vector2(_front, top)])
	wall.append_array(corner)
	wall.append(Vector2(far, _ground))
	draw_colored_polygon(wall, PLASTER)
	var panels := 0.95 * T
	draw_rect(Rect2(_front, _ground - panels, far - _front, panels), PANEL)
	var x := _front + 30
	while x < far:
		draw_rect(Rect2(x, _ground - panels, 5, panels), SEAM)
		x += 42
	draw_rect(Rect2(_front, _ground - panels - 12, far - _front, 14), RAIL)
	# The beam of the ceiling, which only goes down at the far end.
	var beam := PackedVector2Array([Vector2(_front - EAVE, top)])
	beam.append_array(corner)
	beam.append(Vector2(far, _ground))
	_trim(beam, 40, EDGE)
	_trim(beam, 28, BEAM)

	for at: float in [_front + 2.5 * T, _inner + 2.3 * T]:
		_centred("jungle/round_window", Vector2(at, _ground - 1.95 * T), 0.75)
	for at: float in [_front + 1.2 * T, _front + 3.8 * T, _inner + 3.4 * T]:
		_stand("mine/lamp", Vector2(at, top + 118), 0.36)
	_centred("jungle/drapes", Vector2(_chest, top + 62), 0.5)


# How high the hill is over the ground at x: from its eave, over its top, to its
# foot behind the chest.
func _high(x: float) -> float:
	var eave := _front - EAVE
	var apex := _front + 3.5 * T
	if x < apex:
		return 3.3 * T + 2.1 * T * pow(sin((x - eave) / (apex - eave) * PI / 2), 0.8)
	var foot := _chest + 3.5 * T
	return 5.4 * T * pow(maxf(cos((x - apex) / (foot - apex) * PI / 2), 0.0), 0.45)


# Earth, above the ceiling and behind the end wall only.
func _draw_hill(crest: PackedVector2Array, corner: PackedVector2Array, far: float) -> void:
	var outline := crest.duplicate()
	outline.append(Vector2(far, _ground))
	for i in range(corner.size() - 1, -1, -1):
		outline.append(corner[i])
	outline.append(Vector2(_front - EAVE, _ground - CEILING))
	var uvs := PackedVector2Array()
	for point in outline:
		uvs.append(point / Vector2(T, T / 2.0))
	draw_colored_polygon(outline, Color.WHITE, uvs, _tex("jungle/ground_fill"))


# The grass of the floor, bent along the top of the hill.
func _draw_grass(crest: PackedVector2Array) -> void:
	var picture := _tex("jungle/ground_top_1")
	var walked := 0.0
	for i in crest.size() - 1:
		var step := crest[i + 1] - crest[i]
		var length := step.length()
		draw_set_transform(crest[i], step.angle())
		draw_texture_rect_region(picture, Rect2(-1, -14, length + 2, 112 * GRASS_SCALE),
			Rect2(fmod(walked / GRASS_SCALE, 384.0), 0, (length + 2) / GRASS_SCALE, 112))
		walked += length
	draw_set_transform(Vector2.ZERO)


func _draw_chimney(x: float) -> void:
	var roof := _ground - _high(x)
	for i in 4:
		draw_circle(Vector2(x + 18 * i, roof - 1.5 * T - 48 * i), 22.0 + 7 * i,
			Color(1, 1, 1, 0.75 - 0.15 * i))
	_centred("jungle/chimney", Vector2(x, roof - 0.35 * T), 0.75)


# A wooden trim along these points, round at both ends.
func _trim(points: PackedVector2Array, width: float, color: Color) -> void:
	draw_polyline(points, color, width, true)
	for end: Vector2 in [points[0], points[points.size() - 1]]:
		draw_circle(end, width / 2.0, color)


func _centred(path: String, center: Vector2, size: float) -> void:
	var picture := _tex(path)
	var box := picture.get_size() * size
	draw_texture_rect(picture, Rect2(center - box / 2.0, box), false)


func _stand(path: String, feet: Vector2, size: float) -> void:
	_centred(path, feet - Vector2(0, _tex(path).get_height() * size / 2.0), size)


func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]
