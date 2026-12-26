class_name KeyIcon
extends Control
## The picture of a keyboard key, drawn in code, for the instructions screen.

enum Picture { UP, DOWN, LEFT, RIGHT, SPACE, ENTER }

const CAP := Color("f4f0fa")
const SIDE := Color("b3a6c9")    # the depth of the key, under its face
const INK := Color("2a1638")
const HIGH := 52.0               # all keys are this high; most are as wide
const WIDE := {Picture.SPACE: 132.0, Picture.ENTER: 84.0}

var key: Picture


func _init(which: Picture) -> void:
	key = which
	custom_minimum_size = Vector2(WIDE.get(key, HIGH), HIGH)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, custom_minimum_size)
	_round_rect(box, SIDE)
	_round_rect(Rect2(box.position + Vector2(3, 2), box.size - Vector2(6, 9)), CAP)

	var middle := Vector2(box.size.x / 2.0, (box.size.y - 5.0) / 2.0)    # of the face
	match key:
		Picture.UP:
			_arrow(middle, Vector2.UP)
		Picture.DOWN:
			_arrow(middle, Vector2.DOWN)
		Picture.LEFT:
			_arrow(middle, Vector2.LEFT)
		Picture.RIGHT:
			_arrow(middle, Vector2.RIGHT)
		Picture.SPACE:    # a long bracket, as printed on the bar
			draw_polyline(PackedVector2Array([middle + Vector2(-30, -5), middle + Vector2(-30, 6),
				middle + Vector2(30, 6), middle + Vector2(30, -5)]), INK, 5.0, true)
		Picture.ENTER:    # down, then back to the left
			draw_polyline(PackedVector2Array([middle + Vector2(18, -13), middle + Vector2(18, 4),
				middle + Vector2(-10, 4)]), INK, 5.0, true)
			draw_colored_polygon(PackedVector2Array([middle + Vector2(-21, 4),
				middle + Vector2(-7, -6), middle + Vector2(-7, 14)]), INK)


func _arrow(middle: Vector2, way: Vector2) -> void:
	var across := way.orthogonal()
	draw_line(middle - way * 13.0, middle + way * 2.0, INK, 6.0, true)
	draw_colored_polygon(PackedVector2Array([middle + way * 15.0,
		middle + across * 12.0, middle - across * 12.0]), INK)


func _round_rect(rect: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(9)
	style.anti_aliasing = true
	draw_style_box(style, rect)
