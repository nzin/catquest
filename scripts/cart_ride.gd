class_name CartRide
extends Node2D
## The mine cart ride: draws the track, carries the cat along it, and ends with
## the cart flying out of the hillside into the jungle. The track starts at this
## node's origin; `view` says where the camera should look.
##
## Everything it draws stays on its own side of the mouth of the mine, so that
## level 9 (`embedded`) can have its own jungle beyond it, and no cut.

signal finished
signal changed    # a coin taken, or a miss

enum Run { WAITING, ROLLING, FLYING, BRAKING, DONE }

const T := CartTrack.T
const SPILL := 5              # coins lost at each miss
const SPILL_SECONDS := 0.9    # they are seen flying off
const HURT_SECONDS := 1.0     # the cat blinks
const BEHIND := 4.2           # tiles of screen behind the cart: the rest is ahead
const DROP_OUT := 3.0 * T     # the ground outside, under the end of the track
const SEAT := 30.0            # where the cat sits, above the wheels

const CART_WIDTH := 124.0
const WHEEL := 40.0           # across
const AXLES := 28.0           # either side of the middle
const RAIL_HIGH := 25.0       # the rail art, sleepers and all
const BROKEN_HIGH := 38.0     # its broken ends, which bend down

const OUTLINE := Color("2a1638")
const WARNING := Color("ffc93c")
const TRESTLE := Color(0.72, 0.66, 0.62)    # darker than the rails: it is behind
const CLIFF := Color(0.66, 0.55, 0.43)      # the grey rock of the pack, warmed up
const SKY_LOW := Color("e6fbdc")
const SKY_HIGH := Color("78cbe6")
const LEAVES := Color("149333")             # above the jungle's canopy

var cat: Cat
var track: CartTrack
var cart: Cart
var state := Run.WAITING
var coins_taken := 0
var coins_total := 0
var bumps := 0
var embedded := false    # the jungle past the mouth is level 9's, not drawn here

var _hurt := 0.0
var _spilled: Array[Dictionary] = []    # {coin, speed, age}
var _duck := 0.0         # 0 upright, 1 down in the cart
var _turned := 0.0       # how far the wheels have rolled
var _flight := Vector2.ZERO
var _view_y := 0.0
var _body: Node2D
var _wheels: Array[Sprite2D] = []
var _coins: Array[Sprite2D] = []
var _art := {}           # what _draw uses, by path: see _tex
var _tunnel: Array[Node2D] = []    # the layers behind the rails


func _init(on: CartTrack, cruise: float, part_of_level := false) -> void:
	track = on
	cart = Cart.new(on, cruise)
	embedded = part_of_level


func _ready() -> void:
	_build_tunnel()
	_layer(-20, _draw_outside)
	_layer(-12, _draw_trestle)    # behind the rock of the vault it starts in
	_layer(0, _draw_track)
	_layer(3, _draw_hanging)    # in front of the cat
	_build_cart()
	for place in track.coins():
		_coins.append(_coin(place))
	coins_total = _coins.size()
	_view_y = -150.0
	_move_tunnel()


## Puts the cat in the cart, waiting at the start.
func board(who: Cat) -> void:
	cat = who
	cat.ride()
	_settle()


func _physics_process(delta: float) -> void:
	if cat == null:
		return
	match state:
		Run.WAITING:
			if Input.is_action_just_pressed("jump"):
				state = Run.ROLLING
		Run.ROLLING:
			_roll(delta)
		Run.FLYING, Run.BRAKING:
			_fly(delta)
	if _hurt > 0:
		_hurt -= delta
		cat.show_blink(_hurt)
	_take_coins()
	_fly_coins(delta)
	_place(delta)


## Where the camera should be, given half the size of the screen.
func view(half: Vector2) -> Vector2:
	return to_global(Vector2(cart.x + half.x - BEHIND * T, _view_y))


## Where the mouth of the mine is, along the track.
func mouth() -> float:
	return track.end + 1.5 * T


## Where the cart will come to rest outside: the flight and the braking of
## `_fly`, worked out ahead.
func landing() -> Vector2:
	var delta := 1.0 / Engine.physics_ticks_per_second
	var at := Vector2(track.end, track.height(track.end))
	var ground := at.y + DROP_OUT
	var speed := _leap()
	while at.y < ground or speed.y < 0:
		speed.y += Cart.GRAVITY * delta
		at.y += speed.y * delta
		at.x += speed.x * delta
	while speed.x > 0:
		speed.x = move_toward(speed.x, 0.0, 450.0 * delta)
		at.x += speed.x * delta
	return Vector2(at.x, ground)


## Puts the cat and the cart where they are now, after the ride has been moved.
func settle() -> void:
	_place(0.0)
	reset_physics_interpolation()
	cat.reset_physics_interpolation()


## How far along the ride, from 0 to 1.
func progress() -> float:
	return clampf(cart.x / track.end, 0.0, 1.0)


func _roll(delta: float) -> void:
	var events := cart.step(delta, Input.is_action_just_pressed("jump"),
		Input.is_action_just_released("jump"), Input.is_action_pressed("move_down"))
	_turned += cart.speed * delta
	if events.has("jump"):
		Sound.play("jump", -4)
	if events.has("land"):
		Sound.play("land", -3)
	if events.has("ropes"):
		Sound.play("crumble")
	if events.has("stumble") or events.has("boing"):
		Sound.play("bounce")
	if events.has("stumble") or events.has("bonk"):
		_bump()

	if cart.x >= track.end:
		# Off the end of the rails, out into the daylight.
		state = Run.FLYING
		_flight = _leap()
		Sound.play("bounce")


# The speed it leaves the rails at: the same whatever happened on the way, so
# that where it lands is known.
func _leap() -> Vector2:
	return Vector2(cart.cruise * 1.1, -900.0)


# A miss: the cat blinks and some coins fly out of the cart.
func _bump() -> void:
	bumps += 1
	_hurt = HURT_SECONDS
	Sound.play("meow", -4)
	for i in mini(SPILL, coins_taken):
		coins_taken -= 1
		var coin := _coin(Vector2(cart.x, cart.y - 80.0))
		_spilled.append({"coin": coin, "age": 0.0,
			"speed": Vector2(-260.0 + 130.0 * i, -620.0 - 90.0 * (i % 2))})
	changed.emit()


func _fly_coins(delta: float) -> void:
	for i in range(_spilled.size() - 1, -1, -1):
		var spilled := _spilled[i]
		spilled.speed.y += Cart.GRAVITY * delta
		spilled.coin.position += spilled.speed * delta
		spilled.age += delta
		spilled.coin.modulate.a = clampf((SPILL_SECONDS - spilled.age) * 3.0, 0.0, 1.0)
		if spilled.age >= SPILL_SECONDS:
			spilled.coin.queue_free()
			_spilled.remove_at(i)


func _coin(at: Vector2) -> Sprite2D:
	var coin := Sprite2D.new()
	coin.texture = Art.tex("props/gold_coin_01")
	coin.scale = Vector2(0.14, 0.14)
	coin.position = at
	coin.z_index = 1
	add_child(coin)
	return coin


func _fly(delta: float) -> void:
	var ground := track.height(track.end) + DROP_OUT
	if state == Run.FLYING:
		_flight.y += Cart.GRAVITY * delta
		cart.y += _flight.y * delta
		if _flight.y > 0 and cart.y >= ground:
			cart.y = ground
			state = Run.BRAKING
			Sound.play("land")
	else:
		_flight.x = move_toward(_flight.x, 0.0, 450.0 * delta)
		_turned += _flight.x * delta
		if _flight.x == 0:
			state = Run.DONE
			finished.emit()
	cart.x += _flight.x * delta


# The cart and the cat, where the model says, and the camera's height.
func _place(delta: float) -> void:
	var tilt := 0.0
	if state == Run.FLYING:
		tilt = clampf(_flight.y / 2500.0, -0.3, 0.3)
	elif state == Run.ROLLING and not cart.grounded:
		tilt = clampf(cart.fall / 3500.0, -0.2, 0.2)
	elif state != Run.BRAKING:
		tilt = atan2(track.height(cart.x + 30) - track.height(cart.x - 30), 60.0)
	_body.position = Vector2(cart.x, cart.y)
	_body.rotation = tilt
	for wheel in _wheels:
		wheel.rotation = _turned / (WHEEL / 2.0)

	var down := cart.ducked and state == Run.ROLLING
	_duck = move_toward(_duck, 1.0 if down else 0.0, delta * 12.0)
	cat.position = to_global(_body.position + Vector2(0, -SEAT).rotated(tilt))
	cat.rotation = tilt
	cat.crouch(_duck)

	# The view follows the rails, not the hops.
	var follow := cart.y if state >= Run.FLYING else track.height(cart.x + 2 * T)
	_view_y = lerpf(_view_y, follow - 150.0, 1.0 - exp(-5.0 * delta))
	_move_tunnel()


# No sliding across the screen when the cat gets in.
func _settle() -> void:
	_duck = 0.0
	_view_y = track.height(cart.x) - 150.0
	_place(0.0)
	cat.reset_physics_interpolation()
	_body.reset_physics_interpolation()


func _take_coins() -> void:
	if state != Run.ROLLING:
		return
	var middle := Vector2(cart.x, cart.y - 70.0)
	for coin in _coins:
		if coin.visible and coin.position.distance_to(middle) < 62:
			coin.visible = false
			coins_taken += 1
			Sound.play("coin", -6)
			changed.emit()


# ----------------------------------------------------------------------- the cart

## The cart: the body and, in front of it, two wheels, its origin under them.
static func cart_picture() -> Node2D:
	var picture := Node2D.new()
	var tub := Sprite2D.new()
	tub.texture = Art.tex("mine/cart")
	var size := CART_WIDTH / tub.texture.get_width()
	tub.scale = Vector2(size, size)
	tub.position = Vector2(0, -15 - tub.texture.get_height() * size / 2.0)
	picture.add_child(tub)
	for x: float in [-AXLES, AXLES]:
		var wheel := Sprite2D.new()
		wheel.texture = Art.tex("mine/wheel")
		var across := WHEEL / wheel.texture.get_width()
		wheel.scale = Vector2(across, across)
		wheel.position = Vector2(x, -WHEEL / 2.0)
		picture.add_child(wheel)
	return picture


# The wheels turn; the cat sits behind them and the body.
func _build_cart() -> void:
	_body = cart_picture()
	_body.z_index = 2
	add_child(_body)
	for i in [1, 2]:
		_wheels.append(_body.get_child(i))


# ----------------------------------------------------------------------- the mine

func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


# Behind the track: the rock wall, pillars with crystals, lamps and the roof.
# Each goes by at its own pace, which shows the speed. They are drawn here, and
# not as parallax layers, to stop at the mouth of the mine.
func _build_tunnel() -> void:
	_tunnel.append(_layer(-35, _draw_dark))
	# pace, how often it comes again, shade, [picture, x, y on the screen, size]
	var layers := [
		[0.15, 1024.0, Color(0.6, 0.55, 0.52), [["mine/wall", 0, 0, 1.0],
			["mine/wall", 0, 768, 1.0]]],
		[0.35, 1600.0, Color(0.62, 0.57, 0.55), [["mine/pillar_1", 60, -40, 0.85],
			["mine/pillar_3", 640, -40, 0.8], ["mine/pillar_2", 1160, -40, 0.85]]],
		[0.35, 1600.0, Color(0.85, 0.82, 0.9, 0.85), [["mine/crystal_purple", 430, 555, 0.9],
			["mine/crystal_blue", 1010, 600, 0.75], ["mine/crystal_orange", 1520, 575, 0.6]]],
		[0.6, 1370.0, Color.WHITE, [["mine/chain", 253, -50, 0.5], ["mine/lamp", 212, 112, 0.5],
			["mine/chain", 973, 20, 0.5], ["mine/lamp", 932, 182, 0.5]]],
		[0.75, 1022.0, Color(0.7, 0.64, 0.58), [["mine/roof", 0, -16, 1.0]]]]
	for i in layers.size():
		var layer: Array = layers[i]
		_tunnel.append(_layer(-34 + i, _draw_far.bind(layer[0], layer[1], layer[2], layer[3])))


# The layers follow the view: what they show slides inside them.
func _move_tunnel() -> void:
	var half := get_viewport_rect().size / 2.0
	var corner := Vector2(cart.x + half.x - BEHIND * T, _view_y) - half
	for layer in _tunnel:
		layer.position = corner
		layer.queue_redraw()


# The margins cover a camera still on its way to this view.
func _draw_dark(node: Node2D) -> void:
	var size := get_viewport_rect().size
	var right := minf(size.x + 500, mouth() - node.position.x)
	if right > -500:
		node.draw_rect(Rect2(-500, -400, right + 500, size.y + 800), Color("1b1612"))


func _draw_far(node: Node2D, pace: float, every: float, shade: Color,
		pictures: Array) -> void:
	var width := get_viewport_rect().size.x
	var edge := mouth() - node.position.x    # nothing is drawn past it
	var slid := fposmod(node.position.x * pace, every)
	for turn in range(-2, ceili((width + 500) / every) + 1):
		for one: Array in pictures:
			var picture := _tex(one[0])
			var size: float = one[3]
			var at := Vector2(turn * every - slid + one[1], one[2])
			var wide := minf(picture.get_width() * size, edge - at.x)
			if wide <= 0 or at.x + wide < -500:
				continue
			node.draw_texture_rect_region(picture,
				Rect2(at, Vector2(wide, picture.get_height() * size)),
				Rect2(0, 0, wide / size, picture.get_height()), shade)


# A drawing does not keep its textures: without this they would be freed, and
# show as white.
func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]


# Stilts under the rails: none under a gap, so it shows as a hole.
func _draw_trestle(node: Node2D) -> void:
	var leg := _tex("mine/leg")
	var brace := _tex("mine/brace")
	for i in range(0, track.cells.length() - 1, 2):
		if track.cells[i] == "_":
			continue
		var x := i * T + 30.0
		var top := track.height(x)
		node.draw_texture_rect(leg, Rect2(x - 9, top + 16, 18, 900), false, TRESTLE)
		# A cross piece to the next stilt, if the rail goes on that far.
		if i + 2 < track.cells.length() and not track.cells.substr(i, 3).contains("_"):
			var from := Vector2(x, top + 40)
			var to := Vector2(x + 2 * T, track.height(x + 2 * T) + 180)
			node.draw_set_transform(from, from.angle_to_point(to))
			node.draw_texture_rect(brace, Rect2(0, -7, from.distance_to(to), 14), false, TRESTLE)
			node.draw_set_transform(Vector2.ZERO)


# A piece of rail a tile, sheared to follow the slopes; broken beside a gap.
func _draw_track(node: Node2D) -> void:
	var rails: Array[Texture2D] = [_tex("mine/rail_1"), _tex("mine/rail_2")]
	var broken_right := _tex("mine/rail_broken_right")
	var broken_left := _tex("mine/rail_broken_left")
	var cells := track.cells
	for i in range(-1, cells.length()):
		if i >= 0 and cells[i] == "_":
			continue
		var x := i * T
		var picture := rails[posmod(i, 2)]
		var high := RAIL_HIGH
		if i + 1 < cells.length() and cells[i + 1] == "_":
			picture = broken_right
			high = BROKEN_HIGH
		elif i > 0 and cells[i - 1] == "_":
			picture = broken_left
			high = BROKEN_HIGH
		var climb := (track.height(x + T) - track.height(x)) / T
		node.draw_set_transform_matrix(Transform2D(Vector2(1, climb), Vector2(0, 1),
			Vector2(x, track.height(x))))
		node.draw_texture_rect(picture, Rect2(-1, -2, T + 2, high), false)
	node.draw_set_transform_matrix(Transform2D.IDENTITY)
	# The end of the line, behind the cart as it waits.
	node.draw_texture_rect(_tex("mine/buffer"), Rect2(-196, -68, 122, 108), false)


func _draw_hanging(node: Node2D) -> void:
	var chain := _tex("mine/chain")
	var plank := _tex("mine/beam")
	for beam in track.beams:
		var under := track.height(beam.x) - Cart.BEAM
		for x in [beam.x + 18, beam.y - 18]:
			for i in 5:
				node.draw_texture_rect(chain, Rect2(x - 12, under - 200 - 158 * i, 24, 172), false)
		node.draw_texture_rect(plank, Rect2(beam.x - 4, under - 50, beam.y - beam.x + 8, 50), false)
		# Yellow and black along the underside: this is what hurts.
		var x := beam.x
		var dark := false
		while x < beam.y:
			node.draw_rect(Rect2(x, under - 12, minf(24, beam.y - x), 10),
				OUTLINE if dark else WARNING)
			x += 24
			dark = not dark
	# Slack ropes from a pole: soft, they only ruffle the cat.
	var pole := _tex("mine/pole")
	var rope := _tex("mine/rope")
	for stretch in track.ropes:
		var under := track.height(stretch.x) - Cart.BEAM
		var x := stretch.x
		while x < stretch.y - 1:
			node.draw_texture_rect(rope, Rect2(x + 2, under - 94, T - 4, 100), false)
			x += T
		node.draw_texture_rect(pole, Rect2(stretch.x - 30, under - 104, stretch.y - stretch.x + 60,
			18), false)


# ----------------------------------------------------------------- the way out

# The mouth of the mine in its cliff, then the jungle.
func _draw_outside(node: Node2D) -> void:
	var end := track.end
	var low := track.height(end)
	var mouth := end + 1.5 * T
	var top := low - 1600.0
	var ground := low + DROP_OUT
	var far := mouth + 40 * T
	# Daylight coming in.
	node.draw_polygon(PackedVector2Array([Vector2(mouth - 7 * T, top), Vector2(mouth, top),
			Vector2(mouth, ground + 600), Vector2(mouth - 7 * T, ground + 600)]),
		PackedColorArray([Color(SKY_LOW, 0.0), Color(SKY_LOW, 0.4), Color(SKY_LOW, 0.4),
			Color(SKY_LOW, 0.0)]))
	if not embedded:
		_draw_jungle(node, mouth, far, top, ground)

	# The cliff, over the mouth and under the last rails.
	_draw_rocks(node, Rect2(mouth - 4 * T, top, 5 * T, low - 300.0 - top), false)
	_draw_rocks(node, Rect2(end, low + 18.0, 3 * T, 5 * T), true)

	# The timber frame of the way out.
	var stilt := _tex("mine/stilt")
	for post in [mouth - 2 * T, mouth + 0.4 * T]:
		node.draw_texture_rect(stilt, Rect2(post, low - 320, 36, 345), false)
	node.draw_texture_rect(_tex("mine/beam"), Rect2(mouth - 2.3 * T, low - 346, 3.3 * T, 52),
		false)


# A block of rock, a tile at a time, with its faces left and right and, below the
# ground or above the mouth, its flat side.
func _draw_rocks(node: Node2D, area: Rect2, flat_top: bool) -> void:
	var columns := roundi(area.size.x / T)
	var rows := ceili(area.size.y / T)
	for row in rows:
		# Counted from the flat side, so that it is a whole tile.
		var y := area.position.y + row * T if flat_top else area.end.y - (row + 1) * T
		for column in columns:
			var side := column == 0 or column == columns - 1
			var rock := "center_01" if (column + 2 * row) % 3 else "center_04"
			if row == 0:
				var corner := "top_right" if flat_top else "bottom_right"
				rock = corner if side else ("top_edge" if flat_top else "bottom_edge")
			elif side:
				rock = "right_edge"
			# A negative width mirrors it: the left face.
			var width := -T if column == 0 else T
			node.draw_texture_rect(_tex("mine/rock_" + rock),
				Rect2(area.position.x + column * T, y, width, T), false, CLIFF)


func _draw_jungle(node: Node2D, mouth: float, far: float, top: float, ground: float) -> void:
	node.draw_polygon(PackedVector2Array([Vector2(mouth, top), Vector2(far, top),
			Vector2(far, ground), Vector2(mouth, ground)]),
		PackedColorArray([SKY_HIGH, SKY_HIGH, SKY_LOW, SKY_LOW]))
	# Hills, vines and trunks, the farthest first and palest.
	for depth: Array in [["jungle/far_1", 0.55, 0.0], ["jungle/far_2", 0.6, 300.0],
			["jungle/far_3", 0.85, 700.0]]:
		var picture := _tex(depth[0])
		var x: float = mouth - depth[2]
		while x < far:
			node.draw_texture_rect(picture, Rect2(Vector2(x, ground - picture.get_height() + 20),
				picture.get_size()), false, Color(1, 1, 1, depth[1]))
			x += picture.get_width()

	var canopy := _tex("jungle/canopy")
	var roof := ground - 800.0
	node.draw_rect(Rect2(mouth, top, far - mouth, roof - top), LEAVES)
	var across := mouth
	while across < far:
		node.draw_texture_rect(canopy, Rect2(Vector2(across, roof - 2), canopy.get_size()), false)
		across += canopy.get_width()

	var tops: Array[Texture2D] = [_tex("jungle/ground_top_1"), _tex("jungle/ground_top_2")]
	var fill := _tex("jungle/ground_fill")
	var x := mouth
	var i := 0
	while x < far:
		for row in range(1, 7):
			node.draw_texture_rect(fill, Rect2(x, ground + row * T - 8, 2 * T, T), false)
		node.draw_texture_rect(tops[i % 2], Rect2(x, ground - 8, 2 * T, T), false)
		x += 2 * T
		i += 1
	var bush := _tex("jungle/bush")
	var plant := _tex("jungle/plant")
	for spot: Array in [[bush, 3.5, 0.6], [plant, 7.0, 0.55], [bush, 12.0, 0.75],
			[plant, 13.6, 0.5], [bush, 19.0, 0.6]]:
		var picture: Texture2D = spot[0]
		var size: Vector2 = picture.get_size() * spot[2]
		node.draw_texture_rect(picture, Rect2(Vector2(mouth + spot[1] * T, ground - size.y + 6),
			size), false)
