class_name SkyMap
extends Control
## The small map of level 9, top right: the islands the cat has been on, with
## their links, so that those not yet taken show as stubs. Orange: where the cat
## is. A diamond is a lever not yet pulled, the towers are the castle. An arrow
## is a link that only goes one way.

const ISLAND := Vector2(30, 13)
const PITCH := Vector2(46, 31)
const PAD := Vector2(8, 8)
const BACK := Color(0.11, 0.05, 0.2, 0.78)
const SEEN := Color("9fb0e0")
const HERE := Color("ff9f43")
const LINK := Color("d8c39a")
const LEVER := Color("ffd23f")

var _castle: Castle
var _links: Array
var _levers: Array
var _shown := ""


static func create(castle: Castle, plan: LevelPlan) -> SkyMap:
	var map := SkyMap.new()
	map._castle = castle
	map._links = plan.castle.links
	map._levers = plan.castle.levers
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# One column more, for the castle.
	var size := Vector2(CastleGenerator.COLUMNS + 1, CastleGenerator.ROWS) * PITCH + PAD * 2
	map.anchor_left = 1.0    # top right of any screen, under the level and the clock
	map.anchor_right = 1.0
	map.offset_left = -24 - size.x
	map.offset_right = -24
	map.offset_top = 112
	map.offset_bottom = 112 + size.y
	return map


func _process(_delta: float) -> void:
	var now := "%d %d %s" % [_castle.island, _castle.visited.size(),
		_castle.levers.map(func(l: CastleParts.Lever) -> bool: return l.done)]
	if now != _shown:
		_shown = now
		queue_redraw()


func _island(cell: Vector2i) -> Rect2:
	var row := CastleGenerator.ROWS - 1 - cell.y    # the highest at the top
	return Rect2(PAD + Vector2(cell.x, row) * PITCH + (PITCH - ISLAND) / 2, ISLAND)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var islands := _castle.islands
	for link: Dictionary in _links:
		var from := _island(islands[link.a].cell).get_center()
		var to := _island(islands[link.b].cell).get_center()
		var a: bool = _castle.visited.has(link.a)
		var b: bool = _castle.visited.has(link.b)
		# Only what can be seen from an island: a stub if the other end is unknown.
		if a and not b:
			to = from.lerp(to, 0.5)
		elif b and not a:
			from = to.lerp(from, 0.5)
		if not (a or b) or (link.type == "one_way" and not a):
			continue
		var color := LINK if link.type != "one_way" else HERE.darkened(0.15)
		draw_line(from, to, color, 4.0)
		if link.type == "one_way":
			var way := (to - from).normalized()
			var tip := from.lerp(to, 0.7) + way * 5
			draw_colored_polygon(PackedVector2Array([tip, tip - way * 11 + way.orthogonal() * 7,
				tip - way * 11 - way.orthogonal() * 7]), color)

	for i in islands.size():
		if _castle.visited.has(i):
			draw_rect(_island(islands[i].cell), HERE if _castle.island == i else SEEN)
	for i in _levers.size():
		var lever: Dictionary = _levers[i]
		if _castle.visited.has(lever.island) and not _castle.levers[i].done:
			var centre := _island(islands[lever.island].cell).get_center()
			for diamond: Array in [[9.0, CastleParts.DARK], [6.5, LEVER]]:
				var r: float = diamond[0]
				draw_colored_polygon(PackedVector2Array([centre + Vector2(-r, 0),
					centre + Vector2(0, -r), centre + Vector2(r, 0), centre + Vector2(0, r)]),
					diamond[1])

	# The castle, past the doorstep.
	if _castle.visited.has(1):
		var door := _island(islands[1].cell)
		var at := door.get_center() + Vector2(PITCH.x, 0)
		draw_line(Vector2(door.end.x, at.y), at, LINK, 4.0)
		var color := HERE if _castle.island == Castle.FINALE else SEEN
		draw_rect(Rect2(at + Vector2(-13, -4), Vector2(26, 13)), color)
		for x in [-13, 5]:
			draw_rect(Rect2(at + Vector2(x, -14), Vector2(8, 11)), color)
