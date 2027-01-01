class_name QuestFlight
extends Node2D
## A ride through the air of level 12, from one island to another: the pedalled
## flying taxi, or the pirates' airship. It waits for the cat, flies it over the
## sea and sets it down. In the taxi, up and down steer a little, for coins:
## nothing can go wrong. The node stays at the origin, as the islands do.

signal arrived

enum Run { HIDDEN, COMING, WAITING, FLYING, LEAVING }

const T := Art.TILE
const WIDE := {"taxi": 300.0, "airship": 480.0}    # in pixels
## Where the cat sits, from the middle of the picture, which faces left.
const SEAT := {"taxi": Vector2(108, 86), "airship": Vector2(106, 74)}
const SHEET := Vector2i(5, 3)    # the taxi's frames
const STEER := 1.6       # tiles up and down from the way
const STEER_SPEED := 5.0    # tiles a second
const RAMP := 0.15       # of the flight, to get up speed, and as much to lose it
const COME_SECONDS := 1.2
const LEAVE_SECONDS := 2.0
const OVER := 8          # in flight, before all the islands hold, the cat before it

var kind: String
var from: Vector2    # where the cat's paws are when it gets in
var to: Vector2      # and when it gets out
var lift: float      # how high above the two ends it goes, in pixels
var seconds: float
var state := Run.HIDDEN
var flown := 0.0     # of the way, from 0 to 1
var offset := 0.0    # steered off the way, in tiles
var cat: Cat
var _time := 0.0
var _state_time := 0.0
var _picture: Node2D
var _art: Texture2D


func _init(what: String, start: Vector2, end: Vector2, high: float, duration: float) -> void:
	kind = what
	from = start
	to = end
	lift = high * T
	seconds = duration


func _ready() -> void:
	_art = Art.tex("quest/" + kind)
	_picture = Node2D.new()
	_picture.z_index = _rest_z()
	_picture.draw.connect(_draw_picture)
	add_child(_picture)
	visible = false


## Where the cat's paws are `u` of the way, from 0 to 1, for a flight from `start`
## to `end` going `high` pixels above.
static func spot(start: Vector2, end: Vector2, high: float, u: float) -> Vector2:
	var along := u * u / (2.0 * RAMP * (1.0 - RAMP))
	if u > 1.0 - RAMP:
		along = 1.0 - (1.0 - u) * (1.0 - u) / (2.0 * RAMP * (1.0 - RAMP))
	elif u > RAMP:
		along = (u - RAMP / 2.0) / (1.0 - RAMP)
	var up := smoothstep(0.0, 0.22, u) * smoothstep(0.0, 0.22, 1.0 - u)
	return start.lerp(end, along) + Vector2(0, -high * up)


## How much steering moves it, `u` of the way: none at the two ends.
static func sway(u: float) -> float:
	return clampf(sin(PI * u) * 1.6, 0.0, 1.0)


## Comes to wait where it starts from.
func call_up() -> void:
	state = Run.COMING
	_state_time = 0.0
	flown = 0.0
	offset = 0.0
	visible = true
	_place(from + Vector2(0, -600))


## Is there from the start, waiting.
func moor() -> void:
	state = Run.WAITING
	visible = true
	_place(from)


## Is it there, ready, and the cat by it?
func within_reach(who: Cat) -> bool:
	return state == Run.WAITING and who.is_on_floor() and absf(who.position.x - from.x) < 62 \
		and absf(who.position.y - from.y) < 8


func board(who: Cat) -> void:
	cat = who
	cat.ride()
	cat.face(to.x > from.x)
	_picture.z_index = OVER
	cat.z_index = OVER + 1
	state = Run.FLYING
	_state_time = 0.0
	flown = 0.0
	offset = 0.0
	_carry()
	cat.reset_physics_interpolation()


## Back to waiting, the cat out of it: the clock ran out on the way.
func reset() -> void:
	if state != Run.FLYING:
		return
	_set_down()
	state = Run.WAITING
	_place(from)


func _physics_process(delta: float) -> void:
	_time += delta
	_state_time += delta
	match state:
		Run.COMING:
			var there := smoothstep(0.0, 1.0, _state_time / COME_SECONDS)
			_place(from + Vector2(0, -600.0 * (1.0 - there)))
			if _state_time >= COME_SECONDS:
				state = Run.WAITING
				_state_time = 0.0
		Run.WAITING:
			_place(from + Vector2(0, sin(_time * 2.0) * 4.0))
		Run.FLYING:
			if kind == "taxi":
				var steer := int(Input.is_action_pressed("move_down")) \
					- int(Input.is_action_pressed("use") or Input.is_action_pressed("jump"))
				offset = clampf(offset + steer * STEER_SPEED * delta, -STEER, STEER)
			flown = minf(1.0, flown + delta / seconds)
			_carry()
			if flown >= 1.0:
				state = Run.LEAVING
				_state_time = 0.0
				_set_down()
				arrived.emit()
		Run.LEAVING:
			var way := signf(to.x - from.x)
			_place(to + Vector2(way * 180.0, -420.0) * _state_time * _state_time)
			if _state_time >= LEAVE_SECONDS:
				state = Run.HIDDEN
				visible = false
	_picture.queue_redraw()


# The cat out of it, and both back behind what is in front of them.
func _set_down() -> void:
	_picture.z_index = _rest_z()
	cat.z_index = 0
	cat.unride()
	cat = null


func _rest_z() -> int:
	return -2 if kind == "airship" else -1


# The cat goes where the way is, as steered.
func _carry() -> void:
	var feet := spot(from, to, lift, flown) + Vector2(0, offset * T * sway(flown))
	cat.position = feet
	_place(feet)


# Puts the picture so that its seat is at `feet`.
func _place(feet: Vector2) -> void:
	var seat: Vector2 = SEAT[kind]
	_picture.scale.x = -1.0 if to.x > from.x else 1.0    # the artwork faces left
	_picture.position = feet - Vector2(seat.x * _picture.scale.x, seat.y)


func _draw_picture() -> void:
	var wide: float = WIDE[kind]
	if kind == "taxi":
		var cell := _art.get_size() / Vector2(SHEET)
		var pace := 16.0 if state == Run.FLYING else 6.0
		var frame := int(_time * pace) % (SHEET.x * SHEET.y)
		var shown := Vector2(wide, wide * cell.y / cell.x)
		_picture.draw_texture_rect_region(_art, Rect2(-shown / 2.0, shown),
			Rect2(Vector2(frame % SHEET.x, frame / SHEET.x) * cell, cell))
	else:
		var shown := _art.get_size() * (wide / _art.get_width())
		_picture.draw_texture_rect(_art, Rect2(-shown / 2.0, shown), false)
