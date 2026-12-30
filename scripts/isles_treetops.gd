class_name IslesTreetops
## The wood over the Pirate Isles: the boughs the lianas are tied to, and the huts
## up in the great trees. Only pictures: the floor of a hut is made by IslesLevel.

const T := Art.TILE
const EDGE := Color("2a170c")
const BARK := Color("8a5326")


## A bough from a to b, with its leaves.
class Bough extends Node2D:
	var _from: Vector2
	var _to: Vector2
	var _art := {}       # a drawing does not keep its textures

	func _init(from: Vector2, to: Vector2) -> void:
		_from = from
		_to = to
		z_index = -11

	func _draw() -> void:
		var clumps := maxi(2, roundi(_from.distance_to(_to) / (1.6 * T)))
		for i in clumps + 1:
			var at := _from.lerp(_to, i / float(clumps)) + Vector2(0, -22 - 8 * (i % 2))
			_picture("jungle/crown_dark" if i % 2 == 0 else "jungle/crown_bright", at, 0.45)
		for layer: Array in [[30.0, EDGE], [21.0, BARK]]:
			draw_line(_from, _to, layer[1], layer[0], true)
			draw_circle(_from, layer[0] / 2.0, layer[1])
			draw_circle(_to, layer[0] / 2.0, layer[1])

	func _picture(path: String, center: Vector2, size: float) -> void:
		if not _art.has(path):
			_art[path] = Art.tex(path)
		var box: Vector2 = _art[path].get_size() * size
		draw_texture_rect(_art[path], Rect2(center - box / 2.0, box), false)


## Boards hung by two ropes. The node is at their left end, on their floor.
class Hung extends Node2D:
	var _wide: float
	var _tops: Array    # how far up each rope goes

	func _init(floor_at: Vector2, wide: float, left_top: float, right_top: float) -> void:
		position = floor_at
		_wide = wide
		_tops = [left_top - floor_at.y, right_top - floor_at.y]
		z_index = -4

	func _ready() -> void:
		add_child(JungleParts.planks(_wide))

	func _draw() -> void:
		for i in 2:
			var x := 12.0 if i == 0 else _wide - 12.0
			draw_line(Vector2(x, 8), Vector2(x, _tops[i]), CastleParts.DARK, 8, true)
			draw_line(Vector2(x, 8), Vector2(x, _tops[i]), CastleParts.ROPE, 3, true)


## A great tree with a deck of planks and a timber house under a tiled roof. The
## node is at the left end of the deck, on its floor. Pieces of the bought packs.
class Hut extends Node2D:
	const LEFT := 14.0      # of the walls, from the end of the deck
	const WIDE := 232.0
	const HIGH := 154.0     # of the walls: two rows of planks
	const EAVES := 30.0     # how far the roof hangs out
	var _wide: float        # of the deck, in pixels
	var _foot: float        # of the trunk, below the deck
	var _high: float        # of the trunk, above it
	var _window: String     # which one it has
	var _art := {}

	func _init(floor_at: Vector2, wide: float, foot: float, high: float, window: String) -> void:
		position = floor_at
		_wide = wide
		_foot = foot - floor_at.y
		_high = high
		_window = window
		z_index = -5

	func _draw() -> void:
		var middle := T * 1.9
		# The trunk, with the leaves of its head.
		_picture("jungle/trunk_2", Rect2(middle - 62, -_high, 124, _high + _foot))
		for leaf: Vector3 in [Vector3(-90, 50, 0.75), Vector3(100, 40, 0.8), Vector3(0, -30, 0.85)]:
			_centred("jungle/crown_dark" if leaf.y > 0 else "jungle/crown_bright",
				Vector2(middle + leaf.x, -_high + leaf.y), leaf.z)
		# Braces that carry the deck, down to the trunk.
		_picture("pirate/hut/brace_left", Rect2(middle - 126, 6, 88, 96))
		_picture("pirate/hut/brace_right", Rect2(middle - 24, 6, 88, 96))
		_house()
		_deck()

	func _house() -> void:
		var right := LEFT + WIDE
		var plank := WIDE / 3.0
		for i in 3:
			for row in 2:
				# Lighter than the door and the timbers, which then stand out.
				draw_texture_rect(_tex("pirate/hut/wall"),
					Rect2(LEFT + i * plank, -HIGH + row * HIGH / 2.0, plank, HIGH / 2.0), false,
					Color(1.3, 1.25, 1.1))
		# Its shade under the eaves.
		draw_rect(Rect2(LEFT, -HIGH, WIDE, 34), Color(0.12, 0.05, 0.02, 0.35))
		var door := _tex("pirate/hut/door").get_size() * (116.0 / _tex("pirate/hut/door").get_height())
		_picture("pirate/hut/door", Rect2(Vector2(LEFT + 24, -door.y + 2), door))
		_centred_tall("pirate/hut/" + _window, Vector2(right - 62, -86), 68)
		# The timbers of its frame.
		for x: float in [LEFT, right]:
			_picture("pirate/hut/post", Rect2(x - 11, -HIGH, 22, HIGH))
		_picture("pirate/hut/beam", Rect2(LEFT - 18, -HIGH - 6, WIDE + 36, 24))
		# The flag stands behind the roof.
		var top := -HIGH - 106.0
		draw_rect(Rect2(LEFT + WIDE / 2 - 4, top - 62, 8, 70), EDGE)
		var flag := _tex("pirate/flag")
		draw_texture_rect(flag, Rect2(LEFT + WIDE / 2 + 3, top - 62, flag.get_width() * 0.36,
			flag.get_height() * 0.36), false)
		# The roof: its two sides, and tiles repeated between them.
		var from := LEFT - EAVES
		var across := WIDE + 2 * EAVES
		var side := 92.0
		var tiles := 2
		var each := (across - 2 * side) / tiles
		_picture("pirate/hut/roof_left", Rect2(from, top, side, 112))
		for i in tiles:
			_picture("pirate/hut/roof_middle", Rect2(from + side + i * each, top, each + 1, 112))
		_picture("pirate/hut/roof_right", Rect2(from + across - side, top, side, 112))
		# A lantern under the eaves, and the rum by the window.
		_centred("mine/lamp", Vector2(right + 12, -HIGH + 44), 0.27)
		_centred_tall("pirate/rum", Vector2(right - 20, -24), 46)

	# The planks of the mine, and leaves hanging from under them.
	func _deck() -> void:
		var tiles := roundi(_wide / T)
		var width := _wide / tiles
		for end: float in [width * 0.55, _wide - width * 0.65]:
			_centred_tall("pirate/hut/leaves", Vector2(end, 24), 36)
		for i in tiles:
			var piece := "mine/wood_center"
			if i == 0:
				piece = "mine/wood_left_edge"
			elif i == tiles - 1:
				piece = "mine/wood_right_edge"
			var size := _tex(piece).get_size()
			draw_texture_rect(_tex(piece), Rect2(i * width, -6, width, size.y * width / size.x), false)

	func _tex(path: String) -> Texture2D:
		if not _art.has(path):
			_art[path] = Art.tex(path)
		return _art[path]

	func _picture(path: String, rect: Rect2) -> void:
		draw_texture_rect(_tex(path), rect, false)

	func _centred(path: String, center: Vector2, size: float) -> void:
		var box := _tex(path).get_size() * size
		_picture(path, Rect2(center - box / 2.0, box))

	# Centred, so many pixels high.
	func _centred_tall(path: String, center: Vector2, tall: float) -> void:
		_centred(path, center, tall / _tex(path).get_height())
