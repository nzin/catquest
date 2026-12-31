class_name IslesTunnel
extends Node2D
## The cutting from one station of the cart to the other, through the ground and
## under the sea: the dark way itself, its rails, lamps, beam and ropes. The node
## is at the west station, on the ground.

const T := CartTrack.T
const FLOOR := 30.0          # under the rails
const LOW := 180.0           # how high it is near the surface
const HIGH := 340.0          # and down below: room to hop
const RAIL_HIGH := 25.0
const DARK := Color("12202c")
const OUTLINE := Color("2a1638")
const WARNING := Color("ffc93c")

var track: CartTrack
var _art := {}    # what is drawn, kept from being freed


func _init(on: CartTrack) -> void:
	track = on


func _ready() -> void:
	_layer(-8, _draw_cutting)
	_layer(-6, _draw_rails)
	_layer(3, _draw_hanging)    # in front of the cat


## The roof of the tunnel at x, from the node. 0 where it is open to the sky.
func roof(x: float) -> float:
	var deep := track.height(x)
	return maxf(0.0, deep - lerpf(LOW, HIGH, clampf((deep - 3.0 * T) / (2.0 * T), 0.0, 1.0)))


func _length() -> float:
	return (track.cells.length() - 2) * T    # the last two are past the station


func _draw_cutting(node: Node2D) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var x := T / 2.0
	while x <= _length() - T / 2.0:
		top.append(Vector2(x, roof(x)))
		bottom.append(Vector2(x, track.height(x) + FLOOR))
		x += T / 2.0
	bottom.reverse()
	var outline := top + bottom
	node.draw_colored_polygon(outline, DARK)
	outline.append(outline[0])
	node.draw_polyline(outline, OUTLINE, 5.0, true)
	var lamp := _tex("mine/lamp")
	var size := lamp.get_size() * (60.0 / lamp.get_height())
	x = 9.0 * T
	while x < _length() - 7.0 * T:
		var under := roof(x) + 10.0
		node.draw_circle(Vector2(x, under + 40), 44, Color(0.55, 0.85, 1.0, 0.18))
		node.draw_texture_rect(lamp, Rect2(x - size.x / 2, under, size.x, size.y), false)
		x += 7.0 * T


func _draw_rails(node: Node2D) -> void:
	var rails: Array[Texture2D] = [_tex("mine/rail_1"), _tex("mine/rail_2")]
	for i in range(-2, track.cells.length()):
		if i >= 0 and track.cells[i] == "_":
			continue
		var from := Vector2(i * T, track.height(i * T))
		var along := Vector2((i + 1) * T, track.height((i + 1) * T)) - from
		node.draw_set_transform(from, along.angle())
		node.draw_texture_rect(rails[posmod(i, 2)],
			Rect2(-1, -6, along.length() + 2, RAIL_HIGH), false)
	var buffer := _tex("mine/buffer")
	node.draw_set_transform(Vector2(track.end, 0), 0.0, Vector2(-1, 1))
	node.draw_texture_rect(buffer, Rect2(-20, -68, 122, 108), false)
	node.draw_set_transform(Vector2(-2.0 * T, 0))
	node.draw_texture_rect(buffer, Rect2(-20, -68, 122, 108), false)
	node.draw_set_transform(Vector2.ZERO)


# The beam to duck under, on its chains, and the ropes.
func _draw_hanging(node: Node2D) -> void:
	var chain := _tex("mine/chain")
	var plank := _tex("mine/beam")
	var rope := _tex("mine/rope")
	for beam in track.beams:
		var rail := track.height(beam.x)
		var under := rail - Cart.BEAM
		var hang := under - 50.0 - roof(beam.x)
		for x: float in [beam.x + 12, beam.y - 34]:
			node.draw_texture_rect_region(chain, Rect2(x, under - 50 - hang, 24, hang),
				Rect2(0, 0, chain.get_width(), chain.get_height() * minf(1.0, hang / 172.0)))
		node.draw_texture_rect(plank, Rect2(beam.x - 4, under - 50, beam.y - beam.x + 8, 50), false)
		var x := beam.x
		var dark := false
		while x < beam.y:
			node.draw_rect(Rect2(x, under - 12, minf(24, beam.y - x), 10),
				OUTLINE if dark else WARNING)
			x += 24
			dark = not dark
	for stretch in track.ropes:
		var under := track.height(stretch.x) - Cart.BEAM
		var x := stretch.x + 16
		while x < stretch.y:
			node.draw_texture_rect(rope, Rect2(x, roof(x), 14, under - roof(x)), false)
			x += 48


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]
