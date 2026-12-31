class_name QuestBat
extends Node2D
## A bat of the grotto of level 12. It goes to and fro, always the same way: up
## and down across one's path, or along a stretch. Its eyes show in the dark.
## Touching it is deadly.

const BODY := Rect2(-24, -20, 48, 40)    # smaller than the drawing, to be fair
const CENTRE := Vector2(16, 14)          # from the body to the middle of the picture

var period: float
var _from: Vector2
var _to: Vector2
var _phase: float
var _time := 0.0
var _way := 1.0
var _sprite := AnimatedSprite2D.new()
var _eyes := Node2D.new()


func _init(from: Vector2, to: Vector2, seconds: float, phase: float) -> void:
	_from = from
	_to = to
	period = seconds
	_phase = phase
	z_index = 2
	position = spot_at(0.0)


func _ready() -> void:
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "fly", "cave/bat_", 8, 14, true)
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2(0.62, 0.62)
	add_child(_sprite)
	_sprite.play("fly")
	_eyes.z_index = 19    # seen through the dark
	_eyes.z_as_relative = true
	_eyes.draw.connect(func() -> void:
		for dx: float in [-22.0, -10.0]:
			_eyes.draw_circle(Vector2(dx * -_way, -6), 3.5, Color(1.0, 0.25, 0.15)))
	add_child(_eyes)
	_face()


## Where it is, `later` seconds from now.
func spot_at(later: float) -> Vector2:
	var turn := TAU * ((_time + later) / period + _phase)
	return _from.lerp(_to, 0.5 - 0.5 * cos(turn))


func step(delta: float) -> void:
	_time += delta
	position = spot_at(0.0)
	var going := spot_at(0.05).x - position.x
	if absf(going) > 0.5 and signf(going) != _way:
		_way = signf(going)
		_face()


func hits(body: Rect2) -> bool:
	return Rect2(position + BODY.position, BODY.size).intersects(body)


func reset() -> void:
	_time = 0.0
	position = spot_at(0.0)


func _face() -> void:
	_sprite.flip_h = _way > 0    # the artwork faces left
	_sprite.offset = Vector2(-CENTRE.x if _sprite.flip_h else CENTRE.x, CENTRE.y)
	_eyes.queue_redraw()
