class_name EscapeRide
extends TrackRide
## The cart out of level 10: a straight, level line from the station, through the
## tunnel, out of a cliff onto a wooden bridge over a gorge, to the far cliff.
## It draws the rails, the cart and all that lies past the grid of the level. The
## bridge falls behind the cart.

const SPEED := 550.0
const RAIL_HIGH := 25.0
const BROKEN_HIGH := 38.0
const CART_X := 0.0
const DEPTH := 9.0 * T          # from the rails to the river of the gorge
const FALL_BEHIND := 3.0 * T    # how far behind the cart the bridge gives way
const DARK := Color("1b1612")
const TRESTLE := Color(0.72, 0.6, 0.5)
const OUTLINE := Color("2a1638")
const WARNING := Color("ffc93c")

## Cells of rail not laid yet: the level empties it as the cat mends the line.
var missing := {}

var _mouth: float        # where the line comes out of the cliff
var _far: float          # where the far cliff starts
var _grid_end: float     # where the grid of the level stops, from this origin
var _body: Node2D
var _wheels: Array[Sprite2D] = []
var _turned := 0.0
var _rails: Node2D
var _bridge: Node2D
var _fallen := {}        # bridge cell -> when it gave way


func _init(text: String, mouth: int, far: int, grid_end: float) -> void:
	super(text, SPEED, CART_X, (text.length() - 2) * T)
	_mouth = mouth * T
	_far = far * T
	_grid_end = grid_end
	seat = 30.0


func _ready() -> void:
	super()
	_layer(-9, _draw_tunnel)
	_layer(-30, _draw_gorge)
	_bridge = _layer(-7, _draw_bridge)
	_rails = _layer(-6, _draw_rails)
	_layer(3, _draw_hanging)
	_body = CartRide.cart_picture()
	_body.z_index = 2
	add_child(_body)
	for i in [1, 2]:
		_wheels.append(_body.get_child(i))
	_body.position = Vector2(cart.x, cart.y)


## How much the view should draw back: none in the mine, the most on the bridge.
func openness() -> float:
	return clampf((cart.x - _mouth + 4.0 * T) / (6.0 * T), 0.0, 1.0) \
		* clampf((_far - cart.x + 2.0 * T) / (6.0 * T), 0.0, 1.0)


func outside() -> bool:
	return cart.x > _mouth - 2.0 * T


## The top of the far cliff, as far as the cat may walk: from and to, x.
func landing() -> Vector2:
	return Vector2(_far, track.end + 7.0 * T)


func lay(cell: int) -> void:
	missing.erase(cell)
	missing.erase(cell + 1)
	_rails.queue_redraw()


func _put(at: Vector2, tilt: float) -> void:
	_body.position = at
	_body.rotation = tilt
	for wheel in _wheels:
		wheel.rotation = _turned / 20.0


func _animate(delta: float) -> void:
	if state != Run.ROLLING:
		return
	_turned += cart.speed * delta
	var cell := int((cart.x - FALL_BEHIND) / T)
	if cell * T > _mouth + 2.0 * T and cell * T < _far and not _fallen.has(cell):
		_fallen[cell] = _time
		if cell % 6 == 0:
			Sound.play("crumble", -8)
	if outside():
		_bridge.queue_redraw()
		_rails.queue_redraw()


# How far a piece of the bridge has dropped, and turned.
func _drop(cell: int) -> Vector2:
	if not _fallen.has(cell):
		return Vector2.ZERO
	var seconds: float = _time - _fallen[cell]
	return Vector2(minf(1.3, seconds * (1.0 + 0.3 * (cell % 3))), 700.0 * seconds * seconds)


func _draw_rails(node: Node2D) -> void:
	var rails: Array[Texture2D] = [_tex("mine/rail_1"), _tex("mine/rail_2")]
	var broken_right := _tex("mine/rail_broken_right")
	var broken_left := _tex("mine/rail_broken_left")
	var cells := track.cells
	var gone := func(i: int) -> bool:
		return i >= 0 and i < cells.length() and (cells[i] == "_" or missing.has(i))
	for i in range(-2, cells.length()):
		if gone.call(i):
			continue
		var picture := rails[posmod(i, 2)]
		var high := RAIL_HIGH
		if gone.call(i + 1):
			picture = broken_right
			high = BROKEN_HIGH
		elif gone.call(i - 1):
			picture = broken_left
			high = BROKEN_HIGH
		var drop := _drop(i)
		if drop.y > DEPTH:
			continue
		node.draw_set_transform(Vector2(i * T, drop.y), drop.x * 0.5)
		node.draw_texture_rect(picture, Rect2(-1, -6, T + 2, high), false)
	node.draw_set_transform(Vector2.ZERO)
	var buffer := _tex("mine/buffer")
	node.draw_set_transform(Vector2(track.end, 0), 0.0, Vector2(-1, 1))
	node.draw_texture_rect(buffer, Rect2(-20, -68, 122, 108), false)
	node.draw_set_transform(Vector2.ZERO)


# Past the grid of the level: the rock of the tunnel, and the face of the cliff.
func _draw_tunnel(node: Node2D) -> void:
	var from := _grid_end - 2.0 * T
	var wall := _tex("mine/wall")
	node.draw_rect(Rect2(from, -12.0 * T, _mouth - from, 22.0 * T), DARK)
	var x := from
	while x < _mouth - 1.0:
		var wide := minf(1024.0, _mouth - x)
		node.draw_texture_rect_region(wall, Rect2(x, -5.0 * T, wide, 5.0 * T),
			Rect2(0, 0, wall.get_width() * wide / 1024.0, wall.get_height() * 0.62),
			Color(0.6, 0.55, 0.52))
		x += 1024.0
	var rock := _tex("mine/rock_center_01")
	var roof := _tex("mine/rock_bottom_edge")
	var ground := _tex("mine/rock_top_edge")
	var shade := Color(0.66, 0.55, 0.43)
	for column in int((_mouth - from) / T):
		var left := from + column * T
		if left < _grid_end - 1.0:
			continue    # the grid has its own rock there
		node.draw_texture_rect(roof, Rect2(left, -5.0 * T, T, T), false, shade)
		node.draw_texture_rect(ground, Rect2(left, 0, T, T), false, shade)
		for row in range(1, 9):
			node.draw_texture_rect(rock, Rect2(left, row * T, T, T), false, shade)
			node.draw_texture_rect(rock, Rect2(left, -(5.0 + row) * T, T, T), false, shade)
	# Lamps along the roof.
	var lamp := _tex("mine/lamp")
	var size := lamp.get_size() * (70.0 / lamp.get_height())
	x = _grid_end + T
	while x < _mouth - 3.0 * T:
		node.draw_circle(Vector2(x, -3.3 * T), 46, Color(1.0, 0.85, 0.35, 0.18))
		node.draw_texture_rect(lamp, Rect2(x - size.x / 2, -4.0 * T, size.x, size.y), false)
		x += 6.0 * T
	# The face of the cliff, seen from the side, and the timbers of the mouth.
	var face := _tex("mine/rock_right_edge")
	for row in range(-14, 12):
		if row >= -4 and row < 0:
			continue    # the opening
		node.draw_texture_rect(face, Rect2(_mouth - T + 24, row * T, T, T), false, shade)
	var stilt := _tex("mine/stilt")
	var beam := _tex("mine/beam")
	for dx: float in [-70.0, -4.0]:
		node.draw_texture_rect(stilt, Rect2(_mouth + dx, -4.2 * T, 24, 4.2 * T), false)
	node.draw_texture_rect(beam, Rect2(_mouth - 110, -4.4 * T, 170, 48), false)


# The open air: hills, the river far below and the far cliff. The sky is the
# level's.
func _draw_gorge(node: Node2D) -> void:
	var end := track.end + 20.0 * T
	for depth: Array in [["jungle/far_1", 0.45, -2.0 * T], ["jungle/far_2", 0.6, 1.5 * T],
			["jungle/far_3", 0.85, 3.5 * T]]:
		var picture := _tex(depth[0])
		var x := _mouth - 2.0 * T
		while x < end:
			node.draw_texture_rect(picture, Rect2(Vector2(x, depth[2] + DEPTH
				- picture.get_height()), picture.get_size()), false, Color(1, 1, 1, depth[1]))
			x += picture.get_width()
	var water := _tex("water/water_tile_frame_01")
	var x := _mouth
	while x < end:
		node.draw_texture_rect(water, Rect2(x, DEPTH - 30, T, T), false)
		x += T
	node.draw_rect(Rect2(_mouth, DEPTH + T - 31, end - _mouth, 12.0 * T), Color("1f7fb8"))

	# The far cliff, with its grass.
	var top := _tex("jungle/ground_top_1")
	var fill := _tex("jungle/ground_fill")
	var column := 0
	x = _far
	while x < end:
		node.draw_texture_rect_region(top, Rect2(x, -10, T, T),
			Rect2((column % 2) * 256.0, 0, 256, 256))
		for row in range(1, 14):
			node.draw_texture_rect_region(fill, Rect2(x, row * T - 10, T, T),
				Rect2((column % 2) * 256.0, 0, 256, 256))
		x += T
		column += 1


# The trestle under the rails, from the mouth to the far cliff, piece by piece.
func _draw_bridge(node: Node2D) -> void:
	var stilt := _tex("mine/stilt")
	var brace := _tex("mine/brace")
	var plank := _tex("mine/beam")
	var first := int(_mouth / T)
	var last := int(_far / T)
	for i in range(first, last):
		if track.cells[i] == "_":
			continue
		var drop := _drop(i)
		if drop.y > DEPTH:
			continue
		node.draw_set_transform(Vector2(i * T, drop.y), drop.x)
		node.draw_texture_rect(plank, Rect2(0, 14, T, 24), false)
		if i % 2 == 0:
			node.draw_texture_rect(stilt, Rect2(20, 30, 20, DEPTH), false, TRESTLE)
			node.draw_set_transform(Vector2(i * T + 30, 50 + drop.y), 0.72 + drop.x)
			node.draw_texture_rect(brace, Rect2(0, -7, 250, 14), false, TRESTLE)
			node.draw_set_transform(Vector2(i * T + 30, 3.0 * T + drop.y), -0.72 + drop.x)
			node.draw_texture_rect(brace, Rect2(0, -7, 250, 14), false, TRESTLE)
	node.draw_set_transform(Vector2.ZERO)


# Beams to duck under, on chains in the tunnel and on posts on the bridge.
func _draw_hanging(node: Node2D) -> void:
	var chain := _tex("mine/chain")
	var plank := _tex("mine/beam")
	var stilt := _tex("mine/stilt")
	for beam in track.beams:
		var under := -Cart.BEAM
		for x: float in [beam.x + 12, beam.y - 34]:
			if beam.x < _mouth:
				for i in 2:
					node.draw_texture_rect(chain, Rect2(x, under - 200 - 158 * i, 24, 172), false)
			else:
				node.draw_texture_rect(stilt, Rect2(x, under - 90, 20, -under + 90), false)
		node.draw_texture_rect(plank, Rect2(beam.x - 4, under - 50, beam.y - beam.x + 8, 50), false)
		var x := beam.x
		var dark := false
		while x < beam.y:
			node.draw_rect(Rect2(x, under - 12, minf(24, beam.y - x), 10),
				OUTLINE if dark else WARNING)
			x += 24
			dark = not dark
