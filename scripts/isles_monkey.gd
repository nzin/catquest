class_name IslesMonkey
extends Node2D
## A monkey of the Pirate Isles. It walks up and down its stretch of ground, and
## touching it loses: the cat has to jump over it. The node is at its feet.

const SIZE := 0.9
const SPEED := 70.0          # pixels per second: the cat runs at 380
const TURN_PAUSE := 0.9      # it stops for a moment at each end
## What catches, from its feet. Smaller than the drawing, to be fair.
const BODY := Rect2(-24, -64, 48, 60)
# From the middle of its 240 px pictures (it looks to the left in them) to its feet.
const AT_FEET := Vector2(22, -69)

var _left: float
var _right: float
var _way := 1.0
var _pause := 0.0
var _gloating := false
var _sprite := AnimatedSprite2D.new()


func _init(left: float, right: float, surface: float) -> void:
	_left = left
	_right = right
	position = Vector2(left, surface)


func _ready() -> void:
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "walk", "pirate/monkey/walk_", 10, 12, true)
	Art.add_animation(frames, "jump", "pirate/monkey/jump_", 10, 14, true)
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2(SIZE, SIZE)
	add_child(_sprite)
	_face(_way)
	_sprite.play("walk")


func _face(way: float) -> void:
	_sprite.flip_h = way > 0
	_sprite.offset = Vector2(-AT_FEET.x if way > 0 else AT_FEET.x, AT_FEET.y)


func step(delta: float) -> void:
	if _gloating:
		return
	if _pause > 0:
		_pause -= delta
		if _pause <= 0:
			_face(_way)
			_sprite.play("walk")
		return
	position.x += _way * SPEED * delta
	if position.x <= _left or position.x >= _right:
		position.x = clampf(position.x, _left, _right)
		_way = -_way
		_pause = TURN_PAUSE
		_sprite.pause()


func touches(body: Rect2) -> bool:
	return Rect2(position + BODY.position, BODY.size).intersects(body)


## Too near its stretch to be a place to come back to.
func guards(at: Vector2) -> bool:
	return absf(at.y - position.y) < 2.0 * Art.TILE and at.x > _left - 1.2 * Art.TILE \
		and at.x < _right + 1.2 * Art.TILE


## Hops with joy at the cat it has caught.
func gloat(cat_x: float) -> void:
	_gloating = true
	_face(1.0 if cat_x >= position.x else -1.0)
	_sprite.play("jump")


func reset() -> void:
	_gloating = false
	_pause = 0.0
	position.x = _left
	_way = 1.0
	_face(_way)
	_sprite.play("walk")
