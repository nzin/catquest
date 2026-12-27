class_name MineMap
extends Control
## The small map of the mine of level 9, top right, seen only down there: the
## rooms the cat has been in, drawn where they lie, with stubs for the ways not
## yet taken. Orange: the cat. A diamond is a lever not yet pulled, the two round
## lamps are those they light over the vault gate, then the key, the cart, the
## golden fish, and the green arrow is the way out.

const S := 4.0    # pixels a tile
const PAD := 6.0
const BACK := Color(0.08, 0.06, 0.04, 0.8)
const SEEN := Color("b98d5c")
const HERE := Color("ff9f43")
const LAMP_ON := Color("ffe066")
const LAMP_OFF := Color("4a4455")
const LEVER := Color("ff5d5d")
const KEY := Color("3f7bff")
const FISH := Color("ffd23f")
const WOOD := Color("8a5a2b")
const WAY_OUT := Color("4fd67a")

var visited := {}    # the names of the places been in
var _level: JungleLevel
var _mine: Dictionary
var _places := {}    # name: Rect2 in tiles of the mine
var _ways: Array = []    # [a, b]: the places beside each other
var _shown: Array = []   # what was last drawn, to draw again only on a change


static func create(level: JungleLevel, mine: Dictionary) -> MineMap:
	var map := MineMap.new()
	map._level = level
	map._mine = mine
	map._lay_out()
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size := Vector2(JungleGenerator.MINE_WIDE, JungleGenerator.MINE_HIGH - 1) * S \
		+ Vector2(PAD, PAD) * 2
	map.anchor_left = 1.0    # top right of any screen, under the level and the clock
	map.anchor_right = 1.0
	map.offset_left = -24 - size.x
	map.offset_right = -24
	map.offset_top = 112
	map.offset_bottom = 112 + size.y
	return map


# The rooms, and the shaft in three: one part to each floor.
func _lay_out() -> void:
	var shaft: Array = JungleGenerator.SHAFT
	var floors: Array = JungleGenerator.FLOORS
	var top := 1
	for i in floors.size():
		_places["shaft %d" % i] = Rect2(shaft[0], top, shaft[1] - shaft[0], floors[i] - top)
		top = floors[i]
	for i in floors.size() - 1:
		_ways.append(["shaft %d" % i, "shaft %d" % (i + 1)])
	# Each room beside the one before it, going away from the shaft.
	var rooms: Array = _mine.rooms.duplicate()
	rooms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absf((a.from + a.to) / 2.0 - 40) < absf((b.from + b.to) / 2.0 - 40))
	var last := {}    # of each side of each floor
	for room: Dictionary in rooms:
		_places[room.name] = Rect2(room.from, room.floor - 6, room.to - room.from, 6)
		var level: int = floors.find(room.floor)
		var side := [level, room.from >= shaft[1]]
		_ways.append([last.get(side, "shaft %d" % level), room.name])
		last[side] = room.name


# Which place the cat is in, or "".
func _place_of(feet: Vector2) -> String:
	for name: String in _places:
		var place: Rect2 = _places[name]
		if feet.x >= place.position.x and feet.x < place.end.x \
				and feet.y > place.position.y and feet.y <= place.end.y + 0.05:
			return name
	return ""


func _process(_delta: float) -> void:
	if not visible or _level.cat == null:
		return
	var feet := (_level.cat.position - _level._mine.position) / Art.TILE
	var here := _place_of(feet)
	if here != "":
		visited[here] = true
	var cave := _level._mine
	var state := [visited.size(), here, (feet * S).round(), _level.keys.blue, _level.fish,
		cave.pulled(JungleGenerator.LAMP_WIRES[0]), cave.pulled(JungleGenerator.LAMP_WIRES[1]),
		cave.pulled(1), cave.pulled(2), _level._ride.state]
	if state != _shown:
		_shown = state
		queue_redraw()


func _at(tiles: Vector2) -> Vector2:
	return Vector2(PAD, PAD) + tiles * S


func _box(name: String) -> Rect2:
	var place: Rect2 = _places[name]
	return Rect2(_at(place.position), place.size * S).grow(-1.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var here: String = _shown[1] if not _shown.is_empty() else ""
	for way: Array in _ways:
		var a := _box(way[0])
		var b := _box(way[1])
		var seen := [visited.has(way[0]), visited.has(way[1])]
		if not seen[0] and not seen[1]:
			continue
		# Across the wall between them: a passage if both are known, else a stub.
		var from := a.get_center()
		var to := b.get_center()
		var down := absf(from.x - to.x) < 1.0
		if down:
			from = Vector2(a.get_center().x, a.end.y)
			to = Vector2(from.x, b.position.y)
		else:
			var y := minf(a.end.y, b.end.y) - 5.0
			from = Vector2(a.end.x if from.x < to.x else a.position.x, y)
			to = Vector2(b.position.x if from.x <= b.position.x else b.end.x, y)
		var step := (to - from).normalized()
		if seen[0] and seen[1]:
			draw_line(from - step, to + step, SEEN, 4.0)
		else:
			var start := from if seen[0] else to
			draw_line(start, start + (step if seen[0] else -step) * 6.0, SEEN, 4.0)
	for name: String in visited:
		draw_rect(_box(name), HERE.darkened(0.45) if name == here else SEEN)
	_draw_marks()
	if not _shown.is_empty():
		var cat := Vector2(PAD, PAD) + Vector2(_shown[2]) - Vector2(0, 4)
		draw_circle(cat, 5.0, Cave.OUTLINE)
		draw_circle(cat, 3.5, HERE)


func _draw_marks() -> void:
	var cave := _level._mine
	# The way out, over the shaft.
	var out := _at(Vector2((JungleGenerator.HOLE[0] + JungleGenerator.HOLE[1]) / 2.0, 3.0))
	draw_colored_polygon(PackedVector2Array([out + Vector2(-7, 3), out + Vector2(0, -7),
		out + Vector2(7, 3)]), WAY_OUT)
	draw_rect(Rect2(out + Vector2(-2.5, 3), Vector2(5, 6)), WAY_OUT)

	for tile: Vector2i in _mine.wires:
		if _mine.cave[tile.y][tile.x] != "L" or cave.pulled(_mine.wires[tile]) \
				or not visited.has(_place_of(Vector2(tile) + Vector2(0.5, 1.0))):
			continue
		var centre := _at(Vector2(tile) + Vector2(0.5, 0.0))
		for diamond: Array in [[6.0, Cave.OUTLINE], [4.0, LEVER]]:
			var r: float = diamond[0]
			draw_colored_polygon(PackedVector2Array([centre + Vector2(-r, 0), centre + Vector2(0, -r),
				centre + Vector2(r, 0), centre + Vector2(0, r)]), diamond[1])

	# The vault and what is in it, once the cat has seen its gate.
	var bottom: int = JungleGenerator.FLOORS[2]
	var low := "shaft %d" % (JungleGenerator.FLOORS.size() - 1)
	if visited.has(low):
		var lit := [cave.pulled(JungleGenerator.LAMP_WIRES[0]),
			cave.pulled(JungleGenerator.LAMP_WIRES[1])]
		var gate := _at(Vector2(JungleGenerator.SHAFT[1] + 0.5, bottom - 5))
		if not (lit[0] and lit[1]):
			draw_rect(Rect2(gate + Vector2(-3, 0), Vector2(6, 5 * S)), Cave.OUTLINE)
			draw_rect(Rect2(gate + Vector2(-2, 1), Vector2(4, 5 * S - 2)), LAMP_OFF.lightened(0.5))
		for i in 2:
			var lamp: Vector2 = _at(_mine.lamps[i] + Vector2(0, -1.0))
			draw_circle(lamp, 4.5, Cave.OUTLINE)
			draw_circle(lamp, 3.0, LAMP_ON if lit[i] else LAMP_OFF)
		if not _level.keys.blue:
			var key := _at(Vector2(JungleGenerator.VAULT_KEY + 0.5, bottom - 1.0))
			draw_circle(key, 5.0, Cave.OUTLINE)
			draw_circle(key, 3.5, KEY)
		if _level._ride.state == CartRide.Run.WAITING:    # not yet ridden
			var cart := _at(Vector2(JungleGenerator.VAULT_CART + 1.0, bottom - 1.2))
			draw_rect(Rect2(cart + Vector2(-6, -4), Vector2(12, 7)), Cave.OUTLINE)
			draw_rect(Rect2(cart + Vector2(-4.5, -2.5), Vector2(9, 4)), WOOD)
			for dx in [-3.5, 3.5]:
				draw_circle(cart + Vector2(dx, 4), 2.0, Cave.OUTLINE)

	if _level._fish_below.visible and visited.has("bonus"):
		var fish := _at(_mine.fish)
		draw_circle(fish, 4.5, Cave.OUTLINE)
		draw_circle(fish, 3.0, FISH)
		draw_colored_polygon(PackedVector2Array([fish + Vector2(-2, 0), fish + Vector2(-7, -4),
			fish + Vector2(-7, 4)]), FISH)
