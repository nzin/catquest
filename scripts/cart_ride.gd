class_name CartRide
extends Node2D
## The mine cart ride: draws the tracks, carries the cat along them, and ends
## with a great spring throwing the cart up out of the ground. The first leg
## starts at this node's origin, the cart facing right; `view` says where the
## camera should look.
##
## Each leg is drawn and ridden as if it went right: the leg's node is mirrored
## when it goes left. In level 9 (`embedded`) the grass above is the level's own.

signal finished
signal changed    # a coin taken, or a miss
signal burst      # through the grass, on the way out

enum Run { WAITING, ROLLING, SWITCHING, FLYING, BRAKING, DONE }

const T := CartTrack.T
const SPILL := 5              # coins lost at each miss
const SPILL_SECONDS := 0.9    # they are seen flying off
const HURT_SECONDS := 1.0     # the cat blinks
const BEHIND := 4.2           # tiles of screen behind the cart: the rest is ahead
const SEAT := 30.0            # where the cat sits, above the wheels
const STOP := 4.0             # short of the end of a leg, against its buffer
const RESTART := 0.45         # of its speed, as it rolls off after a drop
# The great spring: it rises gently enough to be followed, peaks this far over
# the grass, then drifts forwards as it comes down.
const RISE_GRAVITY := 1200.0
const APEX := 2.5 * T
const DRIFT := 330.0
const BRAKES := 450.0

const CART_WIDTH := 124.0
const WHEEL := 40.0           # across
const AXLES := 28.0           # either side of the middle
const RAIL_HIGH := 25.0       # the rail art, sleepers and all
const BROKEN_HIGH := 38.0     # its broken ends, which bend down
const STILTS := 3.0 * T       # under the rails: not so long as to cross the next leg

const OUTLINE := Color("2a1638")
const WARNING := Color("ffc93c")
const TRESTLE := Color(0.72, 0.66, 0.62)    # darker than the rails: it is behind
const DARK := Color("1b1612")
const SKY_LOW := Color("e6fbdc")
const SKY_HIGH := Color("78cbe6")
const LEAVES := Color("149333")             # above the jungle's canopy

var cat: Cat
var tracks: Array[CartTrack]
var track: CartTrack          # of the leg being ridden
var leg := 0
var cart: Cart
var state := Run.WAITING
var coins_taken := 0
var coins_total := 0
var bumps := 0
var embedded := false

var _cruise: float
var _origins: Array[Vector2] = []    # where each leg starts
var _nodes: Array[Node2D] = []       # one a leg, mirrored when it goes left
var _coins: Array = []               # of each leg, its coin sprites
var _hurt := 0.0
var _spilled: Array[Dictionary] = []    # {coin, speed, age}
var _duck := 0.0         # 0 upright, 1 down in the cart
var _turned := 0.0       # how far the wheels have rolled
var _way := CartTrack.FIRST_WAY    # which way the cart faces
var _at := Vector2.ZERO  # of the cart, from this node's origin
var _flight := Vector2.ZERO
var _switch := 0.0       # seconds into the drop to the next leg
var _out := false        # above the grass
var _lead := 0.0         # of the view, ahead of the cart
var _view_y := 0.0
var _body: Node2D
var _wheels: Array[Sprite2D] = []
var _art := {}           # what _draw uses, by path: see _tex
var _tunnel: Array[Node2D] = []    # the layers behind the rails


func _init(cruise: float, part_of_level := false) -> void:
	_cruise = cruise
	embedded = part_of_level
	tracks = CartTrack.legs()
	var at := Vector2.ZERO
	for i in tracks.size():
		_origins.append(at)
		var way := _way_of(i)
		at += Vector2(way * (tracks[i].end - STOP), tracks[i].height(tracks[i].end) + CartTrack.DROP)
	track = tracks[0]
	cart = Cart.new(track, cruise)


func _ready() -> void:
	_build_tunnel()
	if not embedded:
		_layer(-20, _draw_outside)
	_layer(-13, _draw_chimney)
	for i in tracks.size():
		_build_leg(i)
	_build_cart()
	_at = _place_of(cart.x, cart.y)
	_view_y = _at.y - 150.0
	_show_tunnel(not embedded)


## How fast it rolls on the flat.
func set_cruise(speed: float) -> void:
	_cruise = speed
	cart.cruise = speed


## Puts the cat in the cart, waiting at the start.
func board(who: Cat) -> void:
	cat = who
	cat.ride()
	cat.face(_way > 0)
	_lead = _ahead()
	_show_tunnel(true)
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
		Run.SWITCHING:
			_drop(delta)
		Run.FLYING:
			_fly(delta)
		Run.BRAKING:
			_brake(delta)
	if _hurt > 0:
		_hurt -= delta
		cat.show_blink(_hurt)
	_take_coins()
	_fly_coins(delta)
	_place(delta)


## The cat has got out: the rails stay, and the cart where it stopped.
func release() -> void:
	cat = null
	_body.z_index = -2    # behind the cat
	_show_tunnel(false)


## Where the camera should be, given half the size of the screen.
func view(half: Vector2) -> Vector2:
	_half_width = half.x
	return to_global(Vector2(_at.x + _lead, _view_y))


## Where the cart is, from this node's origin.
func where() -> Vector2:
	return _at


## How far along the rails, from 0 to 1.
func progress() -> float:
	var done := cart.x
	var whole := 0.0
	for i in tracks.size():
		whole += tracks[i].end
		if i < leg:
			done += tracks[i].end
	return 1.0 if state >= Run.FLYING else clampf(done / whole, 0.0, 1.0)


## Where the cart will come to rest on the grass: the flight and the braking,
## worked out ahead.
func landing() -> Vector2:
	var delta := 1.0 / Engine.physics_ticks_per_second
	var at := Vector2(CartTrack.LAUNCH_AT, _launch_from())
	var speed := Vector2(0, _launch_speed())
	var out := false
	while not out or speed.y < 0 or at.y < CartTrack.SURFACE:
		out = out or at.y < CartTrack.SURFACE - T
		speed.y += (RISE_GRAVITY if speed.y < 0 else Cart.GRAVITY) * delta
		speed.x = DRIFT if out else 0.0
		at += speed * delta
	while speed.x > 0:
		speed.x = move_toward(speed.x, 0.0, BRAKES * delta)
		at.x += speed.x * delta
	return Vector2(at.x, CartTrack.SURFACE)


func _place_of(x: float, y: float) -> Vector2:
	return _origins[leg] + Vector2(_way_of(leg) * x, y)


# Which way this leg goes.
static func _way_of(number: int) -> float:
	return CartTrack.FIRST_WAY if number % 2 == 0 else -CartTrack.FIRST_WAY


# The bottom of the last leg, where the spring is.
func _launch_from() -> float:
	return _origins[-1].y + tracks[-1].height(tracks[-1].end)


func _launch_speed() -> float:
	return -sqrt(2.0 * RISE_GRAVITY * (_launch_from() - CartTrack.SURFACE + APEX))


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
	_at = _place_of(cart.x, cart.y)

	if leg < tracks.size() - 1:
		if cart.x >= track.end - STOP:    # against the buffer: down to the next leg
			state = Run.SWITCHING
			_switch = 0.0
			cart.x = track.end - STOP
			cart.y = track.height(cart.x)
			_at = _place_of(cart.x, cart.y)
			Sound.play("land")
	elif _way * (_at.x - CartTrack.LAUNCH_AT) >= 0:    # onto the great spring
		state = Run.FLYING
		_flight = Vector2(0, _launch_speed())
		_at = Vector2(CartTrack.LAUNCH_AT, _launch_from())
		_out = false
		Sound.play("boom")


# The rail tips the cart down to the leg below, which goes the other way.
func _drop(delta: float) -> void:
	var from := _origins[leg] + Vector2(_way_of(leg) * (track.end - STOP), track.height(track.end))
	var seconds := 0.25 + sqrt(2.0 * CartTrack.DROP / Cart.GRAVITY)
	_switch += delta
	var fallen := maxf(0.0, _switch - 0.25)    # a moment against the buffer first
	_at = Vector2(from.x, from.y + minf(CartTrack.DROP, 0.5 * Cart.GRAVITY * fallen * fallen))
	if _switch >= 0.25:
		_turn(_way_of(leg + 1))
	if _switch < seconds:
		return
	leg += 1
	track = tracks[leg]
	cart = Cart.new(track, _cruise)
	cart.speed = _cruise * RESTART
	_at = _place_of(cart.x, cart.y)
	state = Run.ROLLING
	Sound.play("land")


func _turn(way: float) -> void:
	if way == _way:
		return
	_way = way
	cat.face(way > 0)


func _fly(delta: float) -> void:
	var before := _at.y
	_flight.y += (RISE_GRAVITY if _flight.y < 0 else Cart.GRAVITY) * delta
	_flight.x = DRIFT if _out else 0.0
	_at += _flight * delta
	# Through the rock, as high as the floors of the mine, then the grass.
	for row: int in [23, 15, 7, 0]:
		var floor_y := CartTrack.SURFACE + row * T
		if _flight.y < 0 and before >= floor_y and _at.y < floor_y:
			_debris(Vector2(_at.x, floor_y))
			Sound.play("crumble", -4)
			if row == 0:
				burst.emit()
	_out = _out or _at.y < CartTrack.SURFACE - T
	if _out and _flight.y > 0 and _at.y >= CartTrack.SURFACE:
		_at.y = CartTrack.SURFACE
		state = Run.BRAKING
		Sound.play("land")


func _brake(delta: float) -> void:
	_flight.x = move_toward(_flight.x, 0.0, BRAKES * delta)
	_turned += _flight.x * delta
	_at.x += _flight.x * delta
	if _flight.x == 0:
		state = Run.DONE
		finished.emit()


# A miss: the cat blinks and some coins fly out of the cart.
func _bump() -> void:
	bumps += 1
	_hurt = HURT_SECONDS
	Sound.cry(-4)
	for i in mini(SPILL, coins_taken):
		coins_taken -= 1
		var coin := _coin(_nodes[leg], Vector2(cart.x, cart.y - 80.0))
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


func _coin(parent: Node, at: Vector2) -> Sprite2D:
	var coin := Sprite2D.new()
	coin.texture = Art.tex("props/gold_coin_01")
	coin.scale = Vector2(0.14, 0.14)
	coin.position = at
	coin.z_index = 1
	parent.add_child(coin)
	return coin


# Lumps of rock thrown out as the cart goes through.
func _debris(at: Vector2) -> void:
	for i in 10:
		var lump := Sprite2D.new()
		lump.texture = Art.tex("mine/boulder_%d" % (2 + i % 3))
		lump.scale = Vector2.ONE * (randf_range(14.0, 34.0) / lump.texture.get_width())
		lump.position = at + Vector2(randf_range(-90, 90), randf_range(-10, 30))
		lump.z_index = 4
		add_child(lump)
		var across := randf_range(-260, 260)
		var up := randf_range(-520, -180)
		var from := lump.position
		var tween := lump.create_tween()
		tween.tween_method(func(t: float) -> void:
			lump.position = from + Vector2(across * t, up * t + 1100.0 * t * t)
			lump.rotation = across * t / 60.0, 0.0, 1.1, 1.1)
		tween.tween_callback(lump.queue_free)


# The cart and the cat, where the model says, and the camera.
func _place(delta: float) -> void:
	var tilt := 0.0
	if state == Run.ROLLING and not cart.grounded:
		tilt = clampf(cart.fall / 3500.0, -0.2, 0.2)
	elif state == Run.ROLLING or state == Run.WAITING:
		tilt = atan2(track.height(cart.x + 30) - track.height(cart.x - 30), 60.0)
	elif state == Run.FLYING and _out:
		tilt = clampf(_flight.y / 2500.0, -0.3, 0.3)
	tilt *= _way
	_body.position = _at
	_body.rotation = tilt
	_body.scale.x = _way
	for wheel in _wheels:
		wheel.rotation = _turned / (WHEEL / 2.0)

	var down := cart.ducked and state == Run.ROLLING
	_duck = move_toward(_duck, 1.0 if down else 0.0, delta * 12.0)
	cat.position = to_global(_at + Vector2(0, -SEAT).rotated(tilt))
	cat.rotation = tilt
	cat.crouch(_duck)

	_lead = lerpf(_lead, _ahead(), 1.0 - exp(-3.0 * delta))
	# The view follows the rails, not the hops.
	var follow := _at.y
	if state == Run.ROLLING or state == Run.WAITING:
		follow = _origins[leg].y + track.height(cart.x + 2 * T)
	_view_y = lerpf(_view_y, follow - 150.0, 1.0 - exp(-5.0 * delta))
	_view_y = clampf(_view_y, _at.y - 330.0, _at.y + 120.0)
	_move_tunnel()


var _half_width := 640.0

# Where the view goes to, ahead of the cart; over it as it flies.
func _ahead() -> float:
	return 0.0 if state >= Run.FLYING else _way * (_half_width - BEHIND * T)


# No sliding across the screen when the cat gets in.
func _settle() -> void:
	_duck = 0.0
	_view_y = _at.y - 150.0
	_place(0.0)
	cat.reset_physics_interpolation()
	_body.reset_physics_interpolation()


func _take_coins() -> void:
	if state != Run.ROLLING:
		return
	var middle := Vector2(cart.x, cart.y - 70.0)
	for coin: Sprite2D in _coins[leg]:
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


# ----------------------------------------------------------------------- the legs

func _layer(z: int, painter: Callable, parent: Node = self) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	parent.add_child(node)
	return node


func _build_leg(i: int) -> void:
	var node := Node2D.new()
	node.position = _origins[i]
	node.scale.x = _way_of(i)
	add_child(node)
	_nodes.append(node)
	_layer(-12, _draw_trestle.bind(tracks[i]), node)    # behind the rock of the vault
	_layer(0, _draw_track.bind(i), node)
	_layer(3, _draw_hanging.bind(tracks[i]), node)    # in front of the cat
	var coins: Array[Sprite2D] = []
	for place in tracks[i].coins():
		coins.append(_coin(node, place))
	_coins.append(coins)
	coins_total += coins.size()


# ---------------------------------------------------------------------- behind

# Behind the tracks: the rock wall, pillars with crystals, lamps and the roof.
# Each goes by at its own pace, which shows the speed. They stop at the grass.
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


func _show_tunnel(seen: bool) -> void:
	for layer in _tunnel:
		layer.visible = seen


# The layers follow the view: what they show slides inside them.
func _move_tunnel() -> void:
	var half := get_viewport_rect().size / 2.0
	var corner := Vector2(_at.x + _lead, _view_y) - half
	for layer in _tunnel:
		layer.position = corner
		layer.queue_redraw()


# The margins cover a camera still on its way to this view.
func _draw_dark(node: Node2D) -> void:
	var size := get_viewport_rect().size
	var top := maxf(-500.0, CartTrack.SURFACE - node.position.y)
	if top < size.y + 500:
		node.draw_rect(Rect2(-500, top, size.x + 1000, size.y + 500 - top), DARK)


func _draw_far(node: Node2D, pace: float, every: float, shade: Color,
		pictures: Array) -> void:
	var width := get_viewport_rect().size.x
	var cut := CartTrack.SURFACE - node.position.y    # nothing is drawn above it
	var slid := fposmod(node.position.x * pace, every)
	for turn in range(-2, ceili((width + 500) / every) + 1):
		for one: Array in pictures:
			var picture := _tex(one[0])
			var size: float = one[3]
			var at := Vector2(turn * every - slid + one[1], one[2])
			var whole := picture.get_size() * size
			var hidden := clampf(cut - at.y, 0.0, whole.y)
			if at.x + whole.x < -500 or hidden >= whole.y:
				continue
			node.draw_texture_rect_region(picture,
				Rect2(at + Vector2(0, hidden), whole - Vector2(0, hidden)),
				Rect2(0, hidden / size, picture.get_width(), picture.get_height() - hidden / size),
				shade)


# A drawing does not keep its textures: without this they would be freed, and
# show as white.
func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]


# Stilts under the rails: none under a gap, so it shows as a hole.
func _draw_trestle(node: Node2D, on: CartTrack) -> void:
	var stilt := _tex("mine/leg")
	var brace := _tex("mine/brace")
	for i in range(0, on.cells.length() - 1, 2):
		if on.cells[i] == "_":
			continue
		var x := i * T + 30.0
		var top := on.height(x)
		node.draw_texture_rect(stilt, Rect2(x - 9, top + 16, 18, STILTS), false, TRESTLE)
		# A cross piece to the next stilt, if the rail goes on that far.
		if i + 2 < on.cells.length() and not on.cells.substr(i, 3).contains("_"):
			var from := Vector2(x, top + 40)
			var to := Vector2(x + 2 * T, on.height(x + 2 * T) + 180)
			node.draw_set_transform(from, from.angle_to_point(to))
			node.draw_texture_rect(brace, Rect2(0, -7, from.distance_to(to), 14), false, TRESTLE)
			node.draw_set_transform(Vector2.ZERO)


# A piece of rail a tile, sheared to follow the slopes; broken beside a gap.
func _draw_track(node: Node2D, at_leg: int) -> void:
	var on := tracks[at_leg]
	var rails: Array[Texture2D] = [_tex("mine/rail_1"), _tex("mine/rail_2")]
	var broken_right := _tex("mine/rail_broken_right")
	var broken_left := _tex("mine/rail_broken_left")
	var cells := on.cells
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
		var climb := (on.height(x + T) - on.height(x)) / T
		node.draw_set_transform_matrix(Transform2D(Vector2(1, climb), Vector2(0, 1),
			Vector2(x, on.height(x))))
		node.draw_texture_rect(picture, Rect2(-1, -2, T + 2, high), false)
	node.draw_set_transform_matrix(Transform2D.IDENTITY)
	# A buffer at each end of the leg; a great spring at the end of the ride.
	var buffer := _tex("mine/buffer")
	node.draw_texture_rect(buffer, Rect2(-196, -68, 122, 108), false)
	if at_leg < tracks.size() - 1:
		node.draw_set_transform(Vector2(on.end, on.height(on.end)), 0.0, Vector2(-1, 1))
		node.draw_texture_rect(buffer, Rect2(-196, -68, 122, 108), false)
		node.draw_set_transform(Vector2.ZERO)
	else:
		var spring := _tex("castle/spring_up_1")
		var size := spring.get_size() * (130.0 / spring.get_width())
		node.draw_texture_rect(spring, Rect2(Vector2(on.end - 70, on.height(on.end) - 30), size), false)


func _draw_hanging(node: Node2D, on: CartTrack) -> void:
	var chain := _tex("mine/chain")
	var plank := _tex("mine/beam")
	for beam in on.beams:
		var under := on.height(beam.x) - Cart.BEAM
		for x in [beam.x + 18, beam.y - 18]:
			for i in 2:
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
	for stretch in on.ropes:
		var under := on.height(stretch.x) - Cart.BEAM
		var x := stretch.x
		while x < stretch.y - 1:
			node.draw_texture_rect(rope, Rect2(x + 2, under - 94, T - 4, 100), false)
			x += T
		node.draw_texture_rect(pole, Rect2(stretch.x - 30, under - 104, stretch.y - stretch.x + 60,
			18), false)


# ----------------------------------------------------------------- the way out

# The timbers of the chimney the cart is thrown up, from the grass down to the
# spring. Behind the rock of the mine: they show where it has been dug out.
func _draw_chimney(node: Node2D) -> void:
	var stilt := _tex("mine/stilt")
	var beam := _tex("mine/beam")
	var top := CartTrack.SURFACE + T
	var bottom := _launch_from() + 40.0
	for x in [CartTrack.LAUNCH_AT - 1.7 * T, CartTrack.LAUNCH_AT + 1.4 * T]:
		var y := top
		while y < bottom:
			node.draw_texture_rect(stilt, Rect2(x, y, 26, minf(3 * T, bottom - y)), false, TRESTLE)
			y += 3 * T
	var y := top + 2 * T
	while y < bottom - 2 * T:
		node.draw_texture_rect(beam, Rect2(CartTrack.LAUNCH_AT - 1.8 * T, y, 3.6 * T, 30), false,
			Color(TRESTLE, 0.7))
		y += 4 * T


# The ride on its own: the jungle over the grass.
func _draw_outside(node: Node2D) -> void:
	var from := CartTrack.LAUNCH_AT - 30 * T
	var far := CartTrack.LAUNCH_AT + 30 * T
	var ground := CartTrack.SURFACE
	var top := ground - 1600.0
	node.draw_polygon(PackedVector2Array([Vector2(from, top), Vector2(far, top),
			Vector2(far, ground), Vector2(from, ground)]),
		PackedColorArray([SKY_HIGH, SKY_HIGH, SKY_LOW, SKY_LOW]))
	# Hills, vines and trunks, the farthest first and palest.
	for depth: Array in [["jungle/far_1", 0.55, 0.0], ["jungle/far_2", 0.6, 300.0],
			["jungle/far_3", 0.85, 700.0]]:
		var picture := _tex(depth[0])
		var x: float = from - depth[2]
		while x < far:
			node.draw_texture_rect(picture, Rect2(Vector2(x, ground - picture.get_height() + 20),
				picture.get_size()), false, Color(1, 1, 1, depth[1]))
			x += picture.get_width()

	var canopy := _tex("jungle/canopy")
	var roof := ground - 800.0
	node.draw_rect(Rect2(from, top, far - from, roof - top), LEAVES)
	var across := from
	while across < far:
		node.draw_texture_rect(canopy, Rect2(Vector2(across, roof - 2), canopy.get_size()), false)
		across += canopy.get_width()

	var tops: Array[Texture2D] = [_tex("jungle/ground_top_1"), _tex("jungle/ground_top_2")]
	var x := from
	var i := 0
	while x < far:
		node.draw_texture_rect(tops[i % 2], Rect2(x, ground - 8, 2 * T, T), false)
		x += 2 * T
		i += 1
