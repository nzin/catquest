class_name IslesAmmo
extends Node2D
## What a monkey of the Pirate Isles throws. A coconut flies in an arc, lands,
## rolls on a little the way it was going and breaks: it hurts all along. A banana
## lands, blinks and blows up: only the blast hurts. A shadow shows where it comes
## down, and for a banana a ring how far the blast goes. The node is at the thing.

const T := Art.TILE
const FLIGHT := 0.8          # seconds from the hand to the ground
const GRAVITY := 1800.0
const NUT := 24.0            # the radius of a coconut
const ROLL_SPEED := 230.0
const ROLL_TIME := 0.7
const FUSE := 0.9            # seconds a banana lies before it blows up
const BLAST := 1.3 * T       # how far
const BANG := 0.15           # seconds the blast can hurt
const SMOKE := 0.55          # seconds till it is all gone
const HEART := Vector2(0, -16)    # of the blast, from the lying banana

enum Run { FLYING, ROLLING, FUSED, BURST }

var what: String             # "coconut" or "banana"
var run := Run.FLYING
var target: Vector2          # where it comes down: the floor there
var spent := false           # it can do nothing any more
var _from: Vector2
var _speed: Vector2          # as it leaves the hand
var _time := 0.0             # since the last change of `run`
var _ground_at: Callable
var _picture := Sprite2D.new()


func _init(kind: String, from: Vector2, x: float, ground_at: Callable) -> void:
	what = kind
	_from = from
	position = from
	_ground_at = ground_at
	target = Vector2(x, ground_at.call(x))
	var end := target - Vector2(0, NUT if kind == "coconut" else 14.0)
	_speed = Vector2((end.x - from.x) / FLIGHT,
		(end.y - from.y - 0.5 * GRAVITY * FLIGHT * FLIGHT) / FLIGHT)
	z_index = 2


func _ready() -> void:
	_picture.texture = Art.tex("pirate/monkey/" + what)
	_picture.scale = Vector2.ONE * (0.6 if what == "coconut" else 0.75)
	if what == "coconut":    # the nut, not its trail, is where the node is
		var size := _picture.texture.get_size()
		_picture.offset = Vector2(-(size.x - size.y) / 2.0, 0)
		_picture.rotation = _speed.angle()
	add_child(_picture)


func _physics_process(delta: float) -> void:
	_time += delta
	match run:
		Run.FLYING:
			var t := minf(_time, FLIGHT)
			position = _from + _speed * t + Vector2(0, 0.5 * GRAVITY * t * t)
			if what == "coconut":
				_picture.rotation = (_speed + Vector2(0, GRAVITY * t)).angle()
			else:
				_picture.rotation += 14.0 * delta
			if _time >= FLIGHT:
				_land()
		Run.ROLLING:
			var way := signf(_speed.x)
			var x := position.x + way * ROLL_SPEED * delta
			# It breaks at a step, up or down.
			if _time >= ROLL_TIME or not is_equal_approx(_ground_at.call(x), target.y):
				_burst()
			else:
				position.x = x
				_picture.rotation += way * ROLL_SPEED * delta / NUT
		Run.FUSED:
			# Blinking, faster near the end.
			var lit := fmod(_time * (6.0 + 10.0 * _time / FUSE), 1.0) < 0.5
			_picture.modulate = Color(2.0, 0.6, 0.5) if lit else Color.WHITE
			if _time >= FUSE:
				_burst()
		Run.BURST:
			if _time >= SMOKE:
				queue_free()
	queue_redraw()


func _land() -> void:
	_time = 0.0
	if what == "banana":
		run = Run.FUSED
		_picture.rotation = 0.0
		return
	run = Run.ROLLING
	# The nut alone: a square off the right of the picture.
	var size := _picture.texture.get_size()
	_picture.region_enabled = true
	_picture.region_rect = Rect2(size.x - size.y, 0, size.y, size.y)
	_picture.offset = Vector2.ZERO


func _burst() -> void:
	run = Run.BURST
	_time = 0.0
	spent = true
	_picture.visible = false
	var banana := what == "banana"
	Sound.play("boom" if banana else "crumble", -2.0 if banana else -6.0)
	var puff := _smoke()
	var wide: float = puff.sprite_frames.get_frame_texture("puff", 0).get_width()
	puff.position = HEART if banana else Vector2.ZERO
	puff.scale = Vector2.ONE * BLAST * (2.1 if banana else 0.6) / wide
	puff.modulate = Color(1.0, 0.6, 0.15) if banana else Color(0.75, 0.55, 0.4)
	add_child(puff)
	puff.play("puff")
	if banana:    # from fire to smoke
		puff.create_tween().tween_property(puff, "modulate", Color.WHITE, SMOKE)


# The sixteen puffs of the sheet, four by four.
func _smoke() -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.add_animation("puff")
	frames.set_animation_speed("puff", 30)
	frames.set_animation_loop_mode("puff", SpriteFrames.LOOP_NONE)
	var sheet := Art.tex("pirate/smoke")
	var side := sheet.get_width() / 4.0
	for i in 16:
		var part := AtlasTexture.new()
		part.atlas = sheet
		part.region = Rect2(Vector2(i % 4, i / 4) * side, Vector2(side, side))
		frames.add_frame("puff", part)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	return sprite


## How far from where it comes down a thing can still hurt a cat's middle.
static func past(kind: String) -> float:
	var far := BLAST if kind == "banana" else ROLL_SPEED * ROLL_TIME + NUT
	return far + 28.0    # half a cat


## The way it is going: 1 east, -1 west.
func way() -> float:
	return 1.0 if _speed.x >= 0 else -1.0


## Breaks at once, such as on the cat.
func smash() -> void:
	if not spent:
		_burst()


func hits(body: Rect2) -> bool:
	if what == "coconut":
		return (run == Run.FLYING or run == Run.ROLLING) and _near(body, position, NUT - 4.0)
	return run == Run.BURST and _time < BANG and _near(body, position + HEART, BLAST)


static func _near(body: Rect2, center: Vector2, radius: float) -> bool:
	return center.clamp(body.position, body.end).distance_to(center) <= radius


func _draw() -> void:
	if what == "banana" and run == Run.BURST and _time < 0.12:    # the flash
		draw_circle(HEART, BLAST * (0.5 + _time * 4.0), Color(1.0, 0.85, 0.3, 0.8))
	if run != Run.FLYING and run != Run.FUSED:
		return
	var at := target - position
	var near := clampf(_time / FLIGHT, 0.0, 1.0) if run == Run.FLYING else 1.0
	draw_set_transform(at, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, lerpf(14.0, 36.0, near), Color(0, 0, 0, lerpf(0.15, 0.4, near)))
	draw_set_transform(Vector2.ZERO)
	if what == "banana":    # how far it will reach
		var shade := Color(0.85, 0.12, 0.05, 0.4 if run == Run.FLYING else 0.8)
		for i in 9:
			var turn := PI + i * PI / 9.0
			draw_arc(at + Vector2(0, -14) + HEART, BLAST, turn, turn + PI / 15.0, 6, shade, 5, true)
