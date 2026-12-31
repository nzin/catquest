class_name QuestBoat
extends Node2D
## The rowing boat of the cenote. The cat gets in by coming down on it. Left and
## right row, down ducks, Space jumps out. Left alone, it floats where it was.
## Its position is the middle of its thwart, where the cat sits.

const T := Art.TILE
const HALF := 86.0            # of its length
const REACH := 80.0           # how near its middle the cat must come down
const SPEED := 230.0
const PULL := 430.0           # gathering way, under the oar
const DRAG := 340.0           # and losing it, the oar at rest
const JUMP := 950.0
const DARK := Color("2b1609")
const WOOD := Color("a4642f")
const LIGHT := Color("d49a55")

var aboard := false
var ducked := false
var speed := 0.0
var from_x := 0.0             # how far west and east its middle may go
var to_x := 0.0
var _way := 1.0               # which way it was last rowed
var _stroke := 0.0
var _time := 0.0
var _front: Node2D


func _ready() -> void:
	draw.connect(_draw_inside)
	_front = Node2D.new()
	_front.z_index = 2         # before the cat: it sits in it
	_front.draw.connect(_draw_hull)
	add_child(_front)


func step(cat: Cat, delta: float) -> void:
	_time += delta
	var way := 0.0
	if aboard and cat.state == Cat.Mood.PLAYING:
		way = Input.get_axis("move_left", "move_right")
	if way != 0:
		_way = signf(way)
		speed = move_toward(speed, way * SPEED, PULL * delta)
		_stroke += delta * 5.0
	else:
		speed = move_toward(speed, 0.0, DRAG * delta * (1.0 if aboard else 4.0))
	position.x = clampf(position.x + speed * delta, from_x, to_x)
	if position.x <= from_x or position.x >= to_x:
		speed = 0.0
	if aboard:
		if cat.state == Cat.Mood.PLAYING and Input.is_action_just_pressed("jump"):
			leave(cat)
			cat.velocity = Vector2(way * cat.run_speed, -JUMP)
			Sound.play("jump")
		else:
			ducked = Input.is_action_pressed("move_down")
			_seat(cat)
	elif _caught(cat):
		aboard = true
		cat.ride()
		cat.face(_way > 0)
		Sound.play("splash", -14.0)
		_seat(cat)
	queue_redraw()
	_front.queue_redraw()


# Coming down on it.
func _caught(cat: Cat) -> bool:
	var feet := cat.position - position
	return not cat.held and not cat.riding and cat.state == Cat.Mood.PLAYING and cat.velocity.y >= 0 \
		and absf(feet.x) < REACH and feet.y > -6.0 and feet.y < 34.0


func _seat(cat: Cat) -> void:
	cat.position = position + Vector2(0, _bob() + (14.0 if ducked else 0.0))
	cat.crouch(1.0 if ducked else 0.0)
	if speed != 0:
		cat.face(_way > 0)


## The cat gets out, or is taken out.
func leave(cat: Cat) -> void:
	if aboard:
		aboard = false
		ducked = false
		cat.unride()


## Put there, at rest and empty.
func moor(x: float) -> void:
	position.x = x
	speed = 0.0


func _bob() -> float:
	return sin(_time * 2.3) * 2.0


# What is behind the cat: the far side of the hull, and its dark inside.
func _draw_inside() -> void:
	var y := _bob()
	draw_colored_polygon(PackedVector2Array([Vector2(-HALF, y - 26), Vector2(HALF, y - 26),
		Vector2(HALF - 20, y + 4), Vector2(-HALF + 20, y + 4)]), Color("5a3116"))
	draw_line(Vector2(-HALF, y - 26), Vector2(HALF, y - 26), DARK, 6.0, true)


func _draw_hull() -> void:
	var y := _bob()
	var hull := PackedVector2Array([Vector2(-HALF - 8, y - 20), Vector2(-HALF + 14, y - 6),
		Vector2(HALF - 14, y - 6), Vector2(HALF + 8, y - 20), Vector2(HALF - 16, y + 24),
		Vector2(HALF - 40, y + 34), Vector2(-HALF + 40, y + 34), Vector2(-HALF + 16, y + 24)])
	_front.draw_colored_polygon(hull, WOOD)
	for plank: float in [8.0, 21.0]:
		_front.draw_line(Vector2(-HALF + 6 + plank, y + plank), Vector2(HALF - 6 - plank, y + plank),
			DARK, 3.0, true)
	hull.append(hull[0])
	_front.draw_polyline(hull, DARK, 6.0, true)
	_front.draw_line(Vector2(-HALF + 14, y - 7), Vector2(HALF - 14, y - 7), LIGHT, 6.0, true)
	for side: float in [-1.0, 1.0]:    # iron at the stem and the stern
		_front.draw_circle(Vector2(side * (HALF - 14), y + 8), 5.0, DARK)
		_front.draw_circle(Vector2(side * (HALF - 14), y + 8), 2.5, Color("c9d2d8"))
	# The oar, dipping in turn while one rows.
	var swing := sin(_stroke) * 0.55 if aboard else 0.35
	var lock := Vector2(-_way * 26.0, y - 8)
	var blade := lock + Vector2(-_way * 66.0, 0).rotated(-_way * (0.6 + swing * 0.5))
	var grip := lock - (blade - lock) * 0.35
	_front.draw_line(grip, blade, DARK, 10.0, true)
	_front.draw_line(grip, blade, LIGHT, 5.0, true)
	_front.draw_circle(blade, 11.0, DARK)
	_front.draw_circle(blade, 7.0, LIGHT)
