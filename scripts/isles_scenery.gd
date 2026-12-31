class_name IslesScenery
## What the levels of the pirates' seas are made to look like (11 and 12): the sea
## to the horizon, sand islands, piers, palms and flags. Columns are in tiles,
## counted from the first of the level.

const T := Art.TILE
const HORIZON := 430.0             # of the sea, far off
const PORT_TOP := 0.22             # of the planks' picture: where one walks
const ROCK := Color(0.45, 0.6, 0.68)    # the mine's, gone blue and wet


## The sky, the sea going far off, and the ships sailing by on it: they are given
## back, to be moved along (see sail_by).
static func backdrop(parent: Node2D) -> Array[Sprite2D]:
	var fleet: Array[Sprite2D] = []
	Background.build(parent, true)
	# No hills and no islands in the air: the sea goes to the horizon.
	for layer in parent.get_children():
		if layer is Parallax2D and layer.z_index in [-104, -102, -101]:
			parent.remove_child(layer)
			layer.free()
	var sea := Parallax2D.new()
	sea.scroll_scale = Vector2(0.15, 0.35)
	sea.repeat_size = Vector2(2600, 0)
	sea.repeat_times = 4
	sea.z_index = -100
	parent.add_child(sea)
	var water := Node2D.new()
	water.draw.connect(func() -> void:
		var near := Color("2b7fbd")
		var far := Color("6fc3e8")
		water.draw_polygon([Vector2(0, HORIZON), Vector2(2600, HORIZON), Vector2(2600, 1700),
			Vector2(0, 1700)], [far, far, near, near])
		water.draw_rect(Rect2(0, HORIZON, 2600, 3), Color(1, 1, 1, 0.7))
		var random := RandomNumberGenerator.new()
		random.seed = 11
		for i in 110:    # glints, longer nearer
			var down := random.randf()
			var at := Vector2(random.randf_range(0, 2540), HORIZON + 10 + down * down * 300)
			water.draw_rect(Rect2(at, Vector2(12 + down * 44, 3)), Color(1, 1, 1, 0.3)))
	sea.add_child(water)
	# Column, size, picture, way.
	for data: Array in [[380.0, 0.55, "ship_far", 1.0], [1250.0, 0.3, "ship_far_black", -1.0],
			[2050.0, 0.42, "ship_far", -1.0]]:
		var ship := Sprite2D.new()
		ship.texture = Art.tex("pirate/" + data[2])
		ship.scale = Vector2.ONE * data[1]
		ship.flip_h = data[3] > 0
		ship.position = Vector2(data[0], HORIZON + 40 * data[1] - ship.texture.get_height() * data[1] * 0.4)
		ship.set_meta("speed", 14.0 * data[1] * data[3])
		sea.add_child(ship)
		fleet.append(ship)
	return fleet


static func sail_by(fleet: Array[Sprite2D], delta: float) -> void:
	for ship in fleet:
		ship.position.x = fposmod(ship.position.x + float(ship.get_meta("speed")) * delta, 2600.0)


## Wet rocks far down under everything, over `columns`.
static func rocks(parent: Node2D, columns: int) -> void:
	var rock := Node2D.new()
	rock.z_index = -12    # behind the soil of the islands, in front of the water
	var picture := Art.tex("mine/rock_center_01")
	rock.draw.connect(func() -> void:
		for i in columns + 14:
			for row in 8:
				rock.draw_texture_rect(picture, Rect2((i - 7) * T, 866 + row * T, T, T),
					false, ROCK))
	parent.add_child(rock)


## The waves of a stretch of open sea, from and to in columns, on `art` at `time`.
static func waves(art: Node2D, stretch: Vector2, time: float) -> void:
	var from := stretch.x * T
	var wide := (stretch.y - stretch.x) * T
	for row in 3:
		var x := from + fposmod(time * (50.0 + 25.0 * row) + row * 70.0, 160.0) - 160.0
		while x < from + wide:
			var middle := x + 40.0
			if middle > from + 30 and middle < from + wide - 30:
				var y := Art.GROUND_Y + 58.0 + row * 26.0 + sin(time * 3.0 + x * 0.02) * 6.0
				art.draw_arc(Vector2(middle, y + 18), 30, PI * 1.2, PI * 1.8, 12,
					Color(1, 1, 1, 0.85 - 0.2 * row), 5.0, true)
			x += 160.0


## Planks on posts over the water, to walk on.
static func pier(parent: Node2D, from: float, to: float) -> void:
	var texture := Art.tex("pirate/port")
	var long := (to - from) * T
	var planks := Sprite2D.new()
	planks.texture = texture
	planks.centered = false
	planks.scale = Vector2.ONE * (long / texture.get_width())
	planks.position = Vector2(from * T,
		Art.GROUND_Y - PORT_TOP * planks.scale.y * texture.get_height())
	planks.z_index = -3
	parent.add_child(planks)
	parent.add_child(CastleParts.box(Rect2(from * T, Art.GROUND_Y, long, 24), false))


## A trunk with two crowns of leaves; its foot on the ground.
static func palm(parent: Node2D, foot: Vector2, tall: float) -> void:
	var trunk := Sprite2D.new()
	trunk.texture = Art.tex("jungle/trunk_1")
	var size := tall * T / trunk.texture.get_height()
	trunk.centered = false
	trunk.scale = Vector2(size, size)
	trunk.position = foot + Vector2(0, 10) - Vector2(104.0, trunk.texture.get_height()) * size
	trunk.z_index = -13
	parent.add_child(trunk)
	# The top of the trunk is off to the left of its foot.
	var head := Vector2(trunk.position.x + 64.0 * size, trunk.position.y + 14.0)
	for part: Array in [["palm_2", Vector2(-58, 4), 0.42, true], ["palm_1", Vector2(52, -2), 0.46, false],
			["palm_1", Vector2(-4, -26), 0.38, true]]:
		var leaves := Sprite2D.new()
		leaves.texture = Art.tex("jungle/" + part[0])
		leaves.position = head + part[1]
		leaves.scale = Vector2.ONE * float(part[2])
		leaves.flip_h = part[3]
		leaves.z_index = -12
		parent.add_child(leaves)


## A pole with the skull and bones.
static func flag(parent: Node2D, foot: Vector2) -> void:
	var pole := Node2D.new()
	pole.position = foot
	pole.z_index = -5
	pole.draw.connect(func() -> void:
		pole.draw_rect(Rect2(-6, -170, 12, 176), Color("241407"))
		pole.draw_rect(Rect2(-3, -167, 6, 172), Color("8a5a2b"))
		pole.draw_circle(Vector2(0, -173), 8, Color("f2c230")))
	var cloth := Sprite2D.new()
	cloth.texture = Art.tex("pirate/flag")
	cloth.centered = false
	cloth.position = Vector2(2, -166)
	cloth.scale = Vector2(0.45, 0.45)
	pole.add_child(cloth)
	parent.add_child(pole)


## The ground of sand islands: grassy on the hills, stones deep down.
class Sand extends Node2D:
	const INSET := 72.0    # of a picture 256 px a side: how much of an edge is left clear
	var _lands: Array      # from, to, height of its top; between those apart, water
	var _end: int          # columns drawn
	var _art := {}         # held on to: a picture drawn and then dropped comes out white

	func _init(lands: Array, end: int) -> void:
		_lands = lands
		_end = end
		z_index = -10

	func _ready() -> void:
		for name: String in ["sand_top", "sand_top_variation_01", "sand_top_variation_02", "fill",
				"sand_left_edge", "sand_right_edge", "sand_outer_top_left_sharp",
				"sand_outer_top_right_sharp", "island_end_left_sand", "island_end_right_sand",
				"stone_to_sand_fill_variation_01", "stone_fill_variation_01",
				"stone_fill_variation_02"]:
			_art[name] = Art.tex("pirate/sand/" + name)
		for land: Array in _lands:
			add_child(CastleParts.box(Rect2(land[0] * T, Art.surface_y(land[2]),
				(land[1] - land[0]) * T, (land[2] + 3) * T), false))

	## The height of the land at a column, or LevelPlan.GAP over water and outside.
	static func height(lands: Array, column: int) -> int:
		for land: Array in lands:
			if column >= land[0] and column < land[1]:
				return land[2]
		return LevelPlan.GAP

	# Sand, grass on the hills, and two layers of stones down below the sea's level.
	func _draw() -> void:
		for column in _end:
			var here := height(_lands, column)
			if here == LevelPlan.GAP:
				continue
			var x := column * T
			var y := Art.surface_y(here)
			# How many rows of each side show, above the land beside.
			var left := _side(column, -1)
			var right := _side(column, 1)
			for row in range(1, here + 4):
				var edge_left := row < left
				var edge_right := row < right
				var name := "fill"
				if edge_left or edge_right:
					name = "sand_%s_edge" % ("left" if edge_left else "right")
				elif row == here + 1:
					name = "stone_to_sand_fill_variation_01"
				elif row > here + 1:
					name = "stone_fill_variation_0%d" % (1 + (column + row) % 2)
				_piece(name, x, y - 32 + row * T,
					INSET if edge_left else 0.0, INSET if edge_right else 0.0)
				# The tiles sit a third of a row high: the last of a side goes down to
				# where the land beside begins.
				var on_left := left > 0 and row == left
				var on_right := right > 0 and row == right
				if on_left or on_right:
					_piece("sand_%s_edge" % ("left" if on_left else "right"), x, y - 32 + row * T,
						INSET if on_left else 0.0, INSET if on_right else 0.0, 0.0, 32.0)

			var cut_left := INSET if left > 0 else 0.0
			var cut_right := INSET if right > 0 else 0.0
			if left > 0 or right > 0:
				_piece("sand_outer_top_%s_sharp" % ("left" if left > 0 else "right"), x, y - 32,
					cut_left, cut_right)
			else:
				_piece("sand_top", x, y - 32)
			# Grass, up the hills.
			if here == 0:
				continue
			if left > 0:
				_cap("island_end_left_sand", x, y - 24, cut_left, false)
			elif right > 0:
				_cap("island_end_right_sand", x, y - 24, cut_right, true)
			else:
				_piece("sand_top_variation_0%d" % (1 + column % 2), x, y - 24)

	# How many rows down a side of a column of land shows.
	func _side(column: int, way: int) -> int:
		var beside := column + way
		if beside < 0 or beside >= _end:
			return 0
		var there := height(_lands, beside)
		var here := height(_lands, column)
		return here + 4 if there == LevelPlan.GAP else maxi(0, here - there)

	# A tile of the ground, a column wide. `left` and `right` of its picture are clear
	# at an edge: cut off, so that the sand reaches the side of the column.
	func _piece(name: String, x: float, top: float, left := 0.0, right := 0.0,
			skip := 0.0, high := T * 1.0) -> void:
		var from := skip * T / 256.0
		var shown := minf(high, T - from)
		draw_texture_rect_region(_art[name], Rect2(x, top + from, T, shown),
			Rect2(left, skip, 256.0 - left - right, shown * 256.0 / T))

	# The grass at the end of a hill, over the corner and hanging a little past it.
	func _cap(name: String, x: float, top: float, inset: float, on_right: bool) -> void:
		var wide := T / (256.0 - inset)
		var from := x if on_right else x - inset * wide
		draw_texture_rect_region(_art[name], Rect2(from, top, 256.0 * wide, 150.0 * T / 256.0),
			Rect2(0, 0, 256, 150))
