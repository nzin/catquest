class_name QuestChart
extends Control
## The sea chart of level 12, over the screen while the cat holds the wheel: the
## islands, which of them can be sailed to, and whose piece of the map is found.
## It also draws the pieces of that map.

const SIZE := Vector2(900, 470)
const PAPER := Color("e8cf98")
const INK := Color("5a3718")
const SEA_INK := Color("8a6b3a")
const RED := Color("b3261e")

## One entry an island: {name (a text key), spot (on the chart), art, ready, found}.
var islands: Array[Dictionary] = []
var selected := 0
var _labels: Array[Label] = []
var _title: Label
var _foot: Label
var _art := {}    # held on to: a picture drawn and then dropped comes out white


func _init(of: Array[Dictionary]) -> void:
	islands = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_title = _label(34)
	_foot = _label(22)
	for i in islands.size():
		_labels.append(_label(18))
	resized.connect(refresh)
	refresh()


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	add_child(label)
	return label


func _corner() -> Vector2:
	return ((size - SIZE) / 2.0).round()


## Writes and draws it anew.
func refresh() -> void:
	var corner := _corner()
	_title.text = tr("QUEST_CHART_TITLE")
	_title.position = corner + Vector2(0, 22)
	_title.size = Vector2(SIZE.x, 40)
	_foot.text = tr("QUEST_CHART_HINT")
	_foot.position = corner + Vector2(0, SIZE.y - 50)
	_foot.size = Vector2(SIZE.x, 30)
	for i in islands.size():
		var island := islands[i]
		var lines := tr(island.name)
		if island.found:
			lines += "\n" + tr("QUEST_FOUND")
		elif not island.ready:
			lines += "\n" + tr("QUEST_NEEDS_MAP")
		_labels[i].text = lines
		_labels[i].position = corner + island.spot + Vector2(-110, 62)
		_labels[i].size = Vector2(220, 60)
		_labels[i].modulate = Color.WHITE if island.ready else Color(1, 1, 1, 0.55)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.12, 0.55))
	var corner := _corner()
	var paper := Rect2(corner, SIZE)
	draw_rect(paper.grow(12), INK)
	draw_rect(paper, PAPER)
	draw_rect(paper.grow(-12), SEA_INK, false, 3.0)
	# Waves here and there.
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for i in 40:
		var spot := corner + Vector2(random.randf_range(40, SIZE.x - 60), random.randf_range(80, SIZE.y - 80))
		draw_arc(spot, 9, PI * 1.15, PI * 1.85, 8, Color(SEA_INK, 0.5), 2.0, true)
		draw_arc(spot + Vector2(17, 0), 9, PI * 1.15, PI * 1.85, 8, Color(SEA_INK, 0.5), 2.0, true)
	# The way from one island to the next.
	for i in islands.size() - 1:
		var from: Vector2 = corner + islands[i].spot
		var to: Vector2 = corner + islands[i + 1].spot
		draw_dashed_line(from.move_toward(to, 80), to.move_toward(from, 80), INK, 3.0, 12.0)
	for i in islands.size():
		var island := islands[i]
		var centre: Vector2 = corner + island.spot
		# The sand it rises from.
		draw_set_transform(centre + Vector2(0, 40), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 74, Color("c9a35c"))
		draw_set_transform(Vector2.ZERO)
		if island.ready:
			if not _art.has(island.art):
				_art[island.art] = Art.tex(island.art)
			var art: Texture2D = _art[island.art]
			var shown := art.get_size() * (104.0 / art.get_height())
			draw_texture_rect(art, Rect2(centre - Vector2(shown.x / 2, 66), shown), false)
		else:
			draw_string(ThemeDB.fallback_font, centre + Vector2(-18, 20), "?",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(INK, 0.6))
		if island.found:
			var cross := centre + Vector2(62, -40)
			for way: float in [1.0, -1.0]:
				draw_line(cross + Vector2(-16, -16 * way), cross + Vector2(16, 16 * way), RED, 8.0, true)
		if i == selected:
			draw_arc(centre + Vector2(0, -12), 72, 0, TAU, 48, RED, 5.0, true)    # clear of its name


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
