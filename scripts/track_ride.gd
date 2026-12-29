class_name TrackRide
extends Node2D
## A ride along a CartTrack that only goes to the right: the cat waits, sets off
## with Space, hops and ducks as in the mine cart of level 9 (see Cart), and is
## braked to a stop near the end. The track starts at this node's origin. What is
## ridden and what it goes past are drawn by the two rides.

signal finished
signal changed    # a coin taken, or a miss

enum Run { WAITING, ROLLING, DONE }

const T := CartTrack.T
const SPILL := 5              # coins lost at each miss
const SPILL_SECONDS := 0.9    # they are seen flying off
const HURT_SECONDS := 1.0     # the cat blinks
const BEHIND := 4.2           # tiles of screen behind the rider: the rest is ahead
const BRAKES := 420.0

var cat: Cat
var track: CartTrack
var cart: Cart
var state := Run.WAITING
var coins_taken := 0
var coins_total := 0
var bumps := 0

var seat := 30.0              # where the cat sits, above the track
var _start := 0.0             # where it waits
var _stop := 0.0              # where it comes to rest
var _cruise: float
var _coins: Array[Sprite2D] = []
var _held: Array[int] = []    # those taken on this ride, not yet counted
var _spilled: Array[Dictionary] = []    # {coin, speed, age}
var _hurt := 0.0
var _duck := 0.0
var _lead := 0.0
var _half_width := 640.0
var _time := 0.0
var _art := {}                # what _draw uses, by path: see _tex


## The coins counted on an earlier ride on this water, by their number. A new
## ride on the same water is given the same ones, before it enters the tree.
var counted := {}


func _init(text: String, cruise: float, start: float, stop: float) -> void:
	track = CartTrack.new(text)
	_cruise = cruise
	_start = start
	_stop = stop
	cart = Cart.new(track, cruise)
	cart.place(start)


func _ready() -> void:
	for place in track.coins():
		var coin := _coin(place)
		coin.visible = not counted.has(_coins.size())
		_coins.append(coin)
	coins_total = _coins.size()


## Puts the cat on it, waiting.
func board(who: Cat) -> void:
	cat = who
	cat.ride()
	_lead = _ahead()
	_place(1.0)
	cat.reset_physics_interpolation()


## The coins taken have been counted: they will not hang there again.
func bank() -> void:
	for i in _held:
		counted[i] = true
	_held.clear()
	coins_taken = 0


## The cat has got off: everything stays where it is.
func release() -> void:
	cat = null


## Where the camera should be, given half the size of the screen.
func view(half: Vector2) -> Vector2:
	_half_width = half.x
	return position + Vector2(cart.x + _lead, track.height(cart.x) - 150.0)


func _physics_process(delta: float) -> void:
	_time += delta
	_animate(delta)
	if cat == null:
		return
	if state == Run.WAITING:
		if Input.is_action_just_pressed("jump"):
			state = Run.ROLLING
	elif state == Run.ROLLING:
		_roll(delta)
	if _hurt > 0:
		_hurt -= delta
		cat.show_blink(_hurt)
	_take_coins()
	_fly_coins(delta)
	_place(delta)


func _roll(delta: float) -> void:
	# Slow enough to stop where it should.
	var left := maxf(0.0, _stop - cart.x)
	var limit := sqrt(2.0 * BRAKES * left)
	cart.cruise = minf(_cruise, limit)
	# No new hop once there.
	var events := cart.step(delta, left > 3.0 and Input.is_action_just_pressed("jump"),
		Input.is_action_just_released("jump"), Input.is_action_pressed("move_down"))
	cart.speed = minf(cart.speed, maxf(limit, 40.0))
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
	# In a hop, it comes down first: else it would stay in the air.
	if left <= 3.0 and cart.grounded:
		state = Run.DONE
		finished.emit()


# The rider and the cat, where the model says.
func _place(delta: float) -> void:
	var at := Vector2(cart.x, cart.y)
	var tilt := 0.0
	if not cart.grounded:
		tilt = clampf(cart.fall / 3500.0, -0.2, 0.2)
	else:
		# Clamped: at the edge of a waterfall the drop is all but upright.
		tilt = clampf(atan2(track.height(cart.x + 30) - track.height(cart.x - 30), 60.0), -0.5, 0.5)
	_put(at, tilt)
	var down := cart.ducked and state == Run.ROLLING
	_duck = move_toward(_duck, 1.0 if down else 0.0, delta * 12.0)
	cat.position = position + at + Vector2(0, -seat).rotated(tilt)
	cat.rotation = tilt
	cat.crouch(_duck)
	_lead = lerpf(_lead, _ahead(), 1.0 - exp(-3.0 * delta))


func _ahead() -> float:
	return 0.0 if state == Run.DONE else _half_width - BEHIND * T


## Draws what is ridden at `at`.
func _put(_at: Vector2, _tilt: float) -> void:
	pass


func _animate(_delta: float) -> void:
	pass


func _take_coins() -> void:
	if state != Run.ROLLING:
		return
	var middle := Vector2(cart.x, cart.y - 70.0)
	for i in _coins.size():
		var coin := _coins[i]
		if coin.visible and coin.position.distance_to(middle) < 62:
			coin.visible = false
			_held.append(i)
			coins_taken += 1
			Sound.play("coin", -6)
			changed.emit()


# A miss: the cat blinks and some coins fly away.
func _bump() -> void:
	bumps += 1
	_hurt = HURT_SECONDS
	Sound.cry(-4)
	for i in mini(SPILL, coins_taken):
		coins_taken -= 1
		_held.pop_back()    # dropped, not counted: it is there on another ride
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


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


# A drawing does not keep its textures: without this they would be freed, and
# show as white.
func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]
