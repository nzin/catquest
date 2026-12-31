class_name QuestMap
## The torn map of level 12: draws its three pieces.

const PAPER := Color("e8cf98")
const INK := Color("5a3718")
const RED := Color("b3261e")


## A torn piece of the map, one of three, filling `box`. Dark while not found.
static func draw_piece(on: CanvasItem, index: int, box: Rect2, found: bool) -> void:
	# Its outline, in parts of the box: torn on the sides that meet the others.
	var torn: Array = [
		[0.0, 0.05, 0.7, 0.0, 0.62, 0.22, 0.86, 0.4, 0.68, 0.6, 0.9, 0.78, 0.74, 1.0, 0.03, 0.95],
		[0.12, 0.0, 0.88, 0.04, 0.8, 0.25, 0.97, 0.45, 0.82, 0.68, 0.95, 1.0, 0.1, 0.96, 0.24, 0.7,
			0.04, 0.5, 0.2, 0.26],
		[0.3, 0.0, 1.0, 0.05, 0.97, 0.95, 0.26, 1.0, 0.36, 0.78, 0.1, 0.6, 0.32, 0.4, 0.14, 0.22],
	][index]
	var points := PackedVector2Array()
	for i in range(0, torn.size(), 2):
		points.append(box.position + Vector2(torn[i], torn[i + 1]) * box.size)
	on.draw_colored_polygon(points, PAPER if found else Color(0.08, 0.12, 0.25, 0.6))
	var closed := points.duplicate()
	closed.append(points[0])
	on.draw_polyline(closed, INK if found else Color(0.08, 0.12, 0.25, 0.8), 3.0, true)
	if not found:
		return
	var at := func(x: float, y: float) -> Vector2: return box.position + Vector2(x, y) * box.size
	on.draw_dashed_line(at.call(0.18, 0.78), at.call(0.5, 0.38), INK, 3.0, 7.0)
	on.draw_line(at.call(0.46, 0.22), at.call(0.66, 0.4), RED, 4.0, true)
	on.draw_line(at.call(0.66, 0.22), at.call(0.46, 0.4), RED, 4.0, true)
