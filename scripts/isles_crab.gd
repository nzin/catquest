class_name IslesCrab
extends Node2D
## A crab of the Pirate Isles. It walks its stretch of sand to and fro, and when
## the cat comes near it puts its claws up and goes for it, never leaving the
## stretch. Touching it loses. A cat that comes down on it bounces off, and the
## crab sees stars for a while: nothing kills it. The node is at its feet.

const T := Art.TILE
const SIZE := 0.65
const WALK := 80.0              # pixels a second
const CHARGE := 140.0           # with its claws up
const NOTICE := 2.5 * T         # how near the cat is noticed
const STUN := 2.0               # seconds it sees stars
const BOUNCE := 800.0           # how hard the cat is thrown up off its back
const HALF := 55.0              # of what hurts, from its middle
const HIGH := 46.0
const STOMP := 16.0             # the paws at least this high above its feet
const FEET := Vector2(0, -59)   # from its feet to the middle of its pictures

var _from: float                # the stretch it walks, in pixels
var _to: float
var _way := -1.0
var _stunned := 0.0             # seconds left
var _gloating := false
var _colour: String
var _sprite := AnimatedSprite2D.new()


func _init(from: float, to: float, ground: float, colour: String) -> void:
	_from = from
	_to = to
	_colour = colour
	position = Vector2((from + to) / 2.0, ground)


func _ready() -> void:
	var frames := SpriteFrames.new()
	var path := "pirate/crab/%s_" % _colour
	for walk: Array in [["left", 14], ["right", 14], ["angry_left", 20], ["angry_right", 20],
			["snap", 14]]:
		Art.add_animation(frames, walk[0], path + walk[0] + "_", 10, walk[1], true)
	Art.add_animation(frames, "stunned", path + "stunned_", 16, 16, true)
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2(SIZE, SIZE)
	_sprite.position = FEET * SIZE
	add_child(_sprite)
	_sprite.play("left")


## Where it hurts.
func box() -> Rect2:
	return Rect2(position.x - HALF, position.y - HIGH, 2 * HALF, HIGH)


func stunned() -> bool:
	return _stunned > 0


## `catchable` is false while the cat is where no crab should find it.
func step(delta: float, cat: Cat, catchable: bool) -> void:
	if _gloating:
		return
	var body := Rect2(cat.position - Vector2(28, 72), Vector2(56, 72))    # as in Cat.tscn
	if _stunned > 0:
		# It does not come to under the cat's paws.
		if _stunned > delta or not box().grow(8).intersects(body):
			_stunned -= delta
		return
	var angry := catchable and _level_with(cat.position) \
		and cat.position.x > _from - NOTICE and cat.position.x < _to + NOTICE
	# It loses sight of a cat in the air: so it runs on under one that jumps over.
	if angry and cat.is_on_floor() and absf(cat.position.x - position.x) > 12.0:
		_way = signf(cat.position.x - position.x)
	position.x = clampf(position.x + _way * (CHARGE if angry else WALK) * delta, _from, _to)
	if not angry or not cat.is_on_floor():
		if position.x >= _to:
			_way = -1.0
		elif position.x <= _from:
			_way = 1.0
	_sprite.play(("angry_" if angry else "") + ("right" if _way > 0 else "left"))
	# After its own step: where it now is, is where it can be come down on.
	if catchable and not cat.is_on_floor() and cat.velocity.y > 0 \
			and cat.position.y <= position.y - STOMP and box().intersects(body):
		_stunned = STUN
		_sprite.play("stunned")
		cat.launch(Vector2(cat.velocity.x, -BOUNCE), false)
		Sound.play("bounce")


# On its stretch of ground, or in a low jump over it.
func _level_with(at: Vector2) -> bool:
	return at.y > position.y - 2.5 * T and at.y < position.y + T / 2.0


func hits(body: Rect2) -> bool:
	return _stunned <= 0 and box().intersects(body)


## Too near its stretch to be a place to come back to.
func guards(at: Vector2) -> bool:
	var past := HALF + 28.0 + T / 2.0    # its claws, half a cat and some room
	return absf(at.y - position.y) < T / 2.0 and at.x > _from - past and at.x < _to + past


## Snaps its claws with joy at the cat it has caught.
func gloat() -> void:
	_gloating = true
	_sprite.play("snap")


func reset() -> void:
	position.x = (_from + _to) / 2.0
	_way = -1.0
	_stunned = 0.0
	_gloating = false
	_sprite.play("left")
