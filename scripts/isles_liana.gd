class_name IslesLiana
extends Node2D
## A liana of the jungle, swinging from a bough. The cat catches its lower part in
## mid-air and hangs there until it jumps off: see IslesLevel. The node is where it
## is tied.

const SWING := 0.42        # radians, to each side
const PACE := 2.1          # of the swinging: a full one in three seconds
const GRIP := 60.0         # how near its end catches
const END_PART := 0.85      # where its end starts, of its length
const END_HIGH := 120.0    # of the picture of its end
const ROPE_SIZE := 0.34    # of the vine's picture

var length: float
var rigging := false      # a ship's rope, knotted at its end, and not a vine
var _phase: float
var _time := 0.0


func _init(tied: Vector2, long: float, phase: float) -> void:
	position = tied
	length = long
	_phase = phase


func _ready() -> void:
	if rigging:
		draw.connect(_draw_rope)
		_turn()
		return
	var rope := Art.tex("jungle/vine_straight")
	var down := 0.0
	var left := length - END_HIGH + 8.0
	while left - down > 0:
		var part := minf(rope.get_height() * ROPE_SIZE, left - down)
		var piece := Sprite2D.new()
		piece.texture = rope
		piece.centered = false
		piece.region_enabled = true
		piece.region_rect = Rect2(0, 0, rope.get_width(), part / ROPE_SIZE)
		piece.position = Vector2(-rope.get_width() * ROPE_SIZE / 2.0, down)
		piece.scale = Vector2(ROPE_SIZE, ROPE_SIZE)
		add_child(piece)
		down += part
	var end := Art.tex("pirate/liana_end")
	var tip := Sprite2D.new()
	tip.texture = end
	tip.scale = Vector2.ONE * (END_HIGH / end.get_height())
	tip.position = Vector2(0, length - END_HIGH / 2.0 + 6.0)
	add_child(tip)
	_turn()


# Hung straight: the node turns with the swing.
func _draw_rope() -> void:
	var end := Vector2(0, length)
	draw_line(Vector2.ZERO, end, CastleParts.DARK, 12, true)
	draw_line(Vector2.ZERO, end, CastleParts.ROPE, 6, true)
	for down: float in [length * END_PART, length]:    # the knots to hold on by
		draw_circle(Vector2(0, down), 13, CastleParts.DARK)
		draw_circle(Vector2(0, down), 9, CastleParts.ROPE)


func step(delta: float) -> void:
	_time += delta
	_turn()


func _turn() -> void:
	rotation = -angle()


## Away from straight down: positive to the right.
func angle() -> float:
	return SWING * sin(_time * PACE + _phase)


## Where its end is now.
func end() -> Vector2:
	var now := angle()
	return position + Vector2(sin(now), cos(now)) * length


## How fast its end moves.
func velocity() -> Vector2:
	var now := angle()
	var turning := SWING * PACE * cos(_time * PACE + _phase)
	return Vector2(cos(now), -sin(now)) * length * turning


## The point of the rope that far from where it is tied.
func at(down: float) -> Vector2:
	var now := angle()
	return position + Vector2(sin(now), cos(now)) * down


## How far down the rope `point` catches its end, or -1. Only its end: caught
## higher, one would be thrown higher than the level means.
func grip_at(point: Vector2) -> float:
	var near := Geometry2D.get_closest_point_to_segment(point, at(length * END_PART), end())
	return position.distance_to(near) if near.distance_to(point) < GRIP else -1.0
