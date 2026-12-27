class_name JungleHouse
extends Node2D
## The end of level 9: a home carved inside one giant trunk, cut open, with
## leaves overhead. The front door is at its left edge, the inner one before the
## room of the chest (both are JungleParts.WoodDoor). Only a picture: nothing
## here is solid, and nothing stands between the cat and the front door.

const T := Art.TILE
const EDGE := Color("2a170c")
const BARK := Color("8a5326")
const GROOVE := Color("5e3516")
const WOOD := Color("e6bd7c")    # inside
const RING := Color("c99a58")

var _front: float    # x of the front door
var _ground: float
var _inner: float    # the inner door and the chest, in tiles from the front door
var _chest: float
var _end: float      # where the room ends, in the same way
var _art := {}       # a drawing does not keep its textures


func _init(front: Vector2, inner: float, chest: float) -> void:
	_front = front.x
	_ground = front.y
	_inner = (inner - _front) / T
	_chest = (chest - _front) / T
	_end = _chest + 1.4
	z_index = -9


func _draw() -> void:
	# The boughs' leaves behind the trunk.
	for leaf: Vector3 in [Vector3(0.6, 6.5, 1.3), Vector3(2.4, 7.5, 1.6), Vector3(8.8, 7.5, 1.6),
			Vector3(11.0, 6.5, 1.4), Vector3(12.8, 5.3, 0.9)]:
		_centred("jungle/crown_dark", _p(leaf.x, leaf.y), leaf.z)
	_draw_trunk()
	_draw_boughs()
	_draw_crown()
	_draw_room()
	for plant: Vector2 in [Vector2(_end + 1.0, 0.45), Vector2(_end + 2.3, 0.35)]:
		_stand("jungle/bush", _p(plant.x, 0), plant.y)


# A point x tiles from the front door, h tiles over the floor.
func _p(x: float, h: float) -> Vector2:
	return Vector2(_front + x * T, _ground - h * T)


# From the eave over the front door up to the neck, high enough for the view of
# the cat in flight, and down to the roots behind the chest.
func _draw_trunk() -> void:
	var outside := PackedVector2Array([_p(-0.75, 3.0), _p(-0.35, 3.75), _p(0.5, 4.25), _p(1.9, 4.8),
		_p(2.8, 5.8), _p(3.1, 7.2), _p(3.0, 14.0), _p(8.0, 14.0), _p(7.9, 7.2), _p(8.3, 5.8),
		_p(9.3, 4.9), _p(_end + 0.1, 4.1), _p(_end + 1.0, 2.9), _p(_end + 1.2, 1.3),
		_p(_end + 1.6, 0.55), _p(_end + 2.7, 0.0)])
	var shape := outside.duplicate()
	shape.append_array(PackedVector2Array([_p(_end, 0), _p(_end, 2.0), _p(_end - 0.3, 2.7),
		_p(_end - 1.0, 3.0)]))
	draw_colored_polygon(shape, BARK)
	# The grooves of the bark: over the rooms, up the trunk, down the roots.
	for i in 29:
		var x := 0.2 + i * 0.37
		var high := 4.0 + 0.9 * sin(clampf((x - 0.2) / 11.0, 0.0, 1.0) * PI)
		draw_line(_p(x, 3.45 + fmod(i * 0.37, 0.6)), _p(x + 0.04, high), GROOVE, 8, true)
		if x > 3.3 and x < 7.8:
			draw_line(_p(x, 5.5 + fmod(i * 0.53, 1.0)), _p(x, 7.0 + fmod(i * 0.71, 1.4)), GROOVE, 8, true)
			draw_line(_p(x, 8.8 + fmod(i * 0.61, 1.2)), _p(x, 10.8 + fmod(i * 0.47, 1.6)), GROOVE, 8, true)
	for i in 4:
		draw_line(_p(_end + 0.3 + i * 0.22, 2.3 - i * 0.15), _p(_end + 0.45 + i * 0.3, 0.45), GROOVE, 8, true)
	draw_polyline(outside, EDGE, 11, true)


# Two boughs with their leaves, a window up in the trunk and a knot.
func _draw_boughs() -> void:
	for bough: Array in [[_p(2.9, 5.6), _p(-1.6, 6.2)], [_p(8.1, 5.9), _p(12.2, 6.6)]]:
		_log(bough[0], bough[1], 0.32 * T, BARK)
		_centred("jungle/crown_bright", bough[1] - Vector2(0, 0.15 * T), 0.7)
	_centred("jungle/round_window", _p(5.5, 4.75), 0.75)
	_centred("jungle/knot", _p(8.0, 4.0), 0.5)


# The head of the tree, above the view from the floor: seen from higher up, the
# trunk must not end flat.
func _draw_crown() -> void:
	for leaf: Vector3 in [Vector3(2.6, 10.8, 1.9), Vector3(8.6, 10.8, 1.9), Vector3(5.6, 13.3, 2.3)]:
		_centred("jungle/crown_dark", _p(leaf.x, leaf.y), leaf.z)
	for leaf: Vector3 in [Vector3(4.0, 10.4, 1.2), Vector3(7.3, 10.9, 1.2), Vector3(5.6, 12.2, 1.4)]:
		_centred("jungle/crown_bright", _p(leaf.x, leaf.y), leaf.z)


# The rooms: pale wood with its rings, windows, lamps and drapes over the chest.
func _draw_room() -> void:
	draw_colored_polygon(PackedVector2Array([_p(0, 0), _p(0, 3.0), _p(_end - 1.0, 3.0),
		_p(_end - 0.3, 2.7), _p(_end, 2.0), _p(_end, 0)]), WOOD)
	var windows := [2.5, _inner + 2.3]
	for x: float in windows:
		draw_set_transform(_p(x, 1.55), 0.0, Vector2(1.6, 1.0))
		for i in 6:
			draw_arc(Vector2.ZERO, 14.0 + 17 * i, 0.3 * i, 0.3 * i + 5.2, 40, RING, 5, true)
		draw_set_transform(Vector2.ZERO)
	_log(_p(-0.75, 3.06), _p(_end - 1.0, 3.06), 0.34 * T, GROOVE)
	draw_polyline(PackedVector2Array([_p(_end - 1.0, 3.06), _p(_end - 0.3, 2.75), _p(_end + 0.03, 2.0),
		_p(_end + 0.03, 0)]), GROOVE, 34, true)
	for x: float in windows:
		_centred("jungle/round_window", _p(x, 1.85), 0.7)
	for x: float in [1.2, 3.8, _inner + 3.4]:
		_stand("mine/lamp", _p(x, 1.6), 0.36)
	_centred("jungle/drapes", _p(_chest, 2.35), 0.45)


# A round piece of wood from a to b, outlined, with light along one side.
func _log(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	for layer: Array in [[width, EDGE], [width - 9, color]]:
		draw_line(a, b, layer[1], layer[0], true)
		draw_circle(a, layer[0] / 2.0, layer[1])
		draw_circle(b, layer[0] / 2.0, layer[1])
	var side := (b - a).orthogonal().normalized() * width * 0.18
	draw_line(a + side, b + side, color.lightened(0.22), width * 0.16, true)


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
