class_name IslesMonkey
extends Node2D
## A monkey of the Pirate Isles. It hangs from a bough, out of the cat's reach,
## and when the cat comes by it throws: coconuts or exploding bananas (see
## IslesAmmo), one at a time. It aims where the cat will be when the thing goes
## off, so it is running on blindly that gets one hit. On easy it does not aim at
## the cat at all: its things come down right under it. The node is at the hand it
## hangs by.

const T := Art.TILE
const SIZE := 0.9
const WIND_UP := 0.55             # seconds its arm is back before it lets go
const REST := Vector2(0.7, 1.4)   # seconds between two throws: least, most
const NOTICE := 0.15              # seconds before the first one
const WATCH := 2.5                # it looks this many tiles past where it can hit
# From the middle of its 240 px pictures to the hand that holds the bough, and
# from that hand to the one that throws. It looks to the left in the pictures.
const GRIP := Vector2(-8, -78)
const THROW_FROM := Vector2(-83, 65)

var what: String           # "coconut" or "banana"
var ammo: IslesAmmo        # the one in the air or on the ground
var _reach: Vector2        # where its things can come down: from, to, in pixels
var _ground: float         # the floor below it
var _ground_at: Callable   # the floor at any x of its reach
var _wait := NOTICE
var _winding := -1.0       # seconds since the arm went back, if it did
var _gloating := false
var _way := -1.0
var _rng := RandomNumberGenerator.new()
var _sprite := AnimatedSprite2D.new()


func _init(hand: Vector2, reach: Vector2, kind: String, ground_at: Callable) -> void:
	position = hand
	what = kind
	_reach = reach
	_ground_at = ground_at
	_ground = ground_at.call(hand.x)
	_rng.seed = int(hand.x)    # the same throws in every game


func _ready() -> void:
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "idle", "pirate/monkey/idle_", 20, 12, true)
	Art.add_animation(frames, "throw", "pirate/monkey/throw_", 10, 9, false)
	Art.add_animation(frames, "swing", "pirate/monkey/swing_", 10, 14, true)
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2(SIZE, SIZE)
	_sprite.animation_finished.connect(_sprite.play.bind("idle"))
	add_child(_sprite)
	_face(_way)
	_sprite.play("idle")


func _face(way: float) -> void:
	_way = way
	_sprite.flip_h = way > 0
	_sprite.offset = Vector2(GRIP.x if way > 0 else -GRIP.x, -GRIP.y)


## `catchable` is false while the cat is where nothing thrown should find it.
func step(delta: float, cat: Cat, catchable: bool) -> void:
	if _gloating:
		return
	if _winding >= 0:
		if not catchable:
			_winding = -1.0
			_sprite.play("idle")
			return
		_winding += delta
		if _winding >= WIND_UP:
			_winding = -1.0
			_throw(cat)
		return
	var at := cat.position
	if not catchable or at.x < _reach.x - WATCH * T or at.x > _reach.y + WATCH * T \
			or not _level_with(at):
		_wait = NOTICE
		return
	_face(1.0 if at.x > position.x else -1.0)
	if is_instance_valid(ammo) and not ammo.spent:
		return
	_wait -= delta
	if _wait <= 0:
		_wait = _rng.randf_range(REST.x, REST.y)
		_winding = 0.0
		_sprite.play("throw")


func _throw(cat: Cat) -> void:
	var x := position.x
	if not Settings.is_easy():
		var lead := IslesAmmo.FLIGHT + (IslesAmmo.FUSE if what == "banana" else 0.0)
		x = clampf(cat.position.x + cat.velocity.x * lead, _reach.x, _reach.y)
	ammo = IslesAmmo.new(what, position + Vector2(-_way * THROW_FROM.x, THROW_FROM.y),
		x, _ground_at)
	get_parent().add_child(ammo)


# Near enough the height of the ground below it.
func _level_with(at: Vector2) -> bool:
	return at.y > _ground - 2.5 * T and at.y < _ground + T


func hits(body: Rect2) -> bool:
	return is_instance_valid(ammo) and ammo.hits(body)


## Too near what it can hit to be a place to come back to.
func guards(at: Vector2) -> bool:
	var past := IslesAmmo.past(what)
	return _level_with(at) and at.x > _reach.x - past and at.x < _reach.y + past


## Swings with joy at the cat it has caught.
func gloat() -> void:
	_gloating = true
	_winding = -1.0
	_sprite.play("swing")


func reset() -> void:
	if is_instance_valid(ammo):
		ammo.queue_free()
	ammo = null
	_gloating = false
	_winding = -1.0
	_wait = NOTICE
	_rng.seed = int(position.x)
	_sprite.play("idle")
