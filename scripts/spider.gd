class_name Spider
extends Node2D
## A black widow that walks up and down its floor. Touching it is deadly: Main
## asks `touches`. A cat that comes down on it bounces off, and the spider sees
## stars for a while: Main asks `stomp` first. The node is at its feet.

const SPEED := 80.0          # pixels per second, as a crab walks: the cat runs at 380
const TURN_PAUSE := 0.8      # it stops for a moment at each end of its floor
const HALF_WIDTH := 72.0     # of the drawing, to stay on the floor
## What kills, from its feet. Smaller than the drawing, to be fair.
const BODY := Rect2(-48, -54, 96, 54)
const STUN := 2.0            # seconds it sees stars, as a crab does
const BOUNCE := 800.0        # how hard the cat is thrown up off its back
const STOMP := 16.0          # the paws at least this high above its feet
const STARS := Vector2(6, -70)    # from its feet, as it faces right

# What another creature that walks the same way changes, before `_place`.
var speed := SPEED
var half_width := HALF_WIDTH
var body_box := BODY
var stars_at := STARS

var _left := 0.0
var _right := 0.0
var _direction := 1.0
var _pause_left := 0.0
var _stunned := 0.0          # seconds left
var _sprite := AnimatedSprite2D.new()
var _stars := AnimatedSprite2D.new()


## A spider on the floor going from `left` to `right`. `start` is from 0 to 1.
static func create(left: float, right: float, surface: float, start: float,
		direction: float) -> Spider:
	var spider := Spider.new()
	spider._place(left, right, surface, start, direction)
	return spider


func _place(left: float, right: float, surface: float, start: float, direction: float) -> void:
	_left = left + half_width
	_right = right - half_width
	_direction = direction
	position = Vector2(lerpf(_left, _right, start), surface)


func _ready() -> void:
	var frames := SpriteFrames.new()
	_load_frames(frames)
	Art.add_animation(frames, "stars", "spider/stars_", 16, 16, true)
	_sprite.sprite_frames = frames
	add_child(_sprite)
	_stars.sprite_frames = frames
	_stars.scale = Vector2(0.4, 0.4)
	_stars.visible = false
	add_child(_stars)
	z_index = 1    # in front of the coins; the cat is added later, so still on top
	_face(_direction)
	_sprite.play("move")
	reset_physics_interpolation()


# Its "move", "idle", "bite" and "stunned", and how large it is drawn.
func _load_frames(frames: SpriteFrames) -> void:
	Art.add_animation(frames, "move", "spider/move_", 8, 13, true)    # in step with SPEED
	Art.add_animation(frames, "idle", "spider/idle_", 20, 12, true)
	Art.add_animation(frames, "bite", "spider/bite_", 7, 12, false)
	Art.add_animation(frames, "stunned", "spider/hurt_", 5, 14, false)    # then stays down
	_sprite.scale = Vector2(0.42, 0.42)


func _physics_process(delta: float) -> void:
	if _stunned > 0:
		_stunned -= delta
		if _stunned <= 0:
			_stars.visible = false
			_face(_direction)
			_sprite.play("idle" if _pause_left > 0 else "move")
		return

	if _pause_left > 0:
		_pause_left -= delta
		if _pause_left <= 0:
			_face(_direction)
			_sprite.play("move")
		return

	position.x += _direction * speed * delta
	if position.x <= _left or position.x >= _right:
		position.x = clampf(position.x, _left, _right)
		_direction = -_direction
		_pause_left = TURN_PAUSE
		_sprite.play("idle")


func touches(body: Rect2) -> bool:
	return _stunned <= 0 and _overlaps(body)


## Stuns it if the cat comes down on it, and throws the cat back up.
func stomp(cat: Cat, body: Rect2) -> void:
	if _stunned > 0:
		# It does not come to under the cat's paws.
		if _overlaps(body.grow(8)):
			_stunned = maxf(_stunned, 0.1)
		return
	if cat.held or cat.is_on_floor() or cat.velocity.y <= 0 \
			or cat.position.y - _origin().y > position.y - STOMP or not _overlaps(body):
		return
	_stunned = STUN
	_sprite.play("stunned")
	_stars.position = Vector2(stars_at.x * (-1.0 if _sprite.flip_h else 1.0), stars_at.y)
	_stars.visible = true
	_stars.play("stars")
	cat.launch(Vector2(cat.velocity.x, -BOUNCE), false)
	Sound.play("bounce")


func stunned() -> bool:
	return _stunned > 0


func _overlaps(body: Rect2) -> bool:
	body.position -= _origin()
	return Rect2(position + body_box.position, body_box.size).intersects(body)


## Turns to the cat and bites, even while the game is frozen.
func bite(cat_x: float) -> void:
	cat_x -= _origin().x
	_face(1.0 if cat_x >= position.x else -1.0)
	_sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	_sprite.play("bite")


# Of what it walks in: the mine of level 9 is not at the origin.
func _origin() -> Vector2:
	var parent := get_parent() as Node2D
	return parent.position if parent != null else Vector2.ZERO


## Back to walking.
func calm() -> void:
	_sprite.process_mode = Node.PROCESS_MODE_INHERIT
	_face(_direction)
	_sprite.play("idle" if _pause_left > 0 else "move")


# The artwork faces right, its body a little off the middle of the picture, and
# its feet near the bottom.
func _face(direction: float) -> void:
	_sprite.flip_h = direction < 0
	_sprite.offset = Vector2(-15 * direction, -113)
