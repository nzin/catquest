class_name LevelBuilder
## Turns a LevelPlan into nodes: terrain, props and decoration.

const ROWS_BELOW_GROUND := 3
const FLOOR_THICKNESS := 20.0

# In the floating island pictures (art/sky/): where the cat's paws go, and how
# much of each side is grass tufts rather than floor.
const ISLAND_SURFACE := [33.0, 33.0, 22.0]    # pixels from the top
const ISLAND_MARGIN := 0.04                   # of the width


static func build(parent: Node2D, plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> Array[Spider]:
	_build_water(parent, plan)
	_build_terrain(parent, plan)
	_build_colliders(parent, plan)
	_decorate(parent, plan)

	for platform in plan.platforms:
		_build_platform(parent, platform.column, platform.elevation, platform.width)

	for island in plan.sky_islands:
		_build_sky_island(parent, island.column, island.elevation, island.width, island.art)
	_decorate_islands(parent, plan)
	var spiders := _build_spiders(parent, plan)

	for crate in plan.crates:
		_build_crate(parent, crate.x, crate.y)

	for spot in plan.coins:
		var coin := Coin.new()
		coin.position = Vector2((spot.x + 0.5) * Art.TILE, Art.surface_y(spot.y))
		coin.collected.connect(on_coin)
		parent.add_child(coin)

	var chest := Chest.new()
	chest.position = Vector2((plan.chest_column + 0.5) * Art.TILE,
		Art.surface_y(plan.elevation_at(plan.chest_column)))
	chest.opened.connect(on_chest)
	parent.add_child(chest)
	return spiders


# Like the pack's example picture, raised ground is a block sitting on the
# ground below it, with the colour alternating between levels.
static func _build_terrain(parent: Node2D, plan: LevelPlan) -> void:
	for layer in 3:
		var color := "pink" if layer == 1 else "purple"

		for column in plan.width():
			if plan.elevation_at(column) < layer:
				continue

			var left := plan.elevation_at(column - 1) >= layer
			var right := plan.elevation_at(column + 1) >= layer

			var top := "block-top-with-platform-horizontal-repeating"
			if not left:
				top = "block-outer-corner-with-platform-top-left"
			elif not right:
				top = "block-outer-corner-with-platform-top-right"

			var surface := Art.surface_y(layer)
			# Raised blocks are stretched a little so they overlap the grass below.
			var height := Art.TILE if layer == 0 else Art.TILE + 10
			_add_tile(parent, "tiles/%s/%s" % [color, top], column, surface - 4, -10 + layer, height)

			if layer > 0:
				continue

			var body := "fill-texture"
			if not left:
				body = "block-left-edge-vertical"
			elif not right:
				body = "block-right-edge-vertical"
			for row in range(1, ROWS_BELOW_GROUND + 1):
				_add_tile(parent, "tiles/%s/%s" % [color, body], column,
					surface - 4 + row * Art.TILE, -10)


static func _add_tile(parent: Node2D, path: String, column: int, top: float, z: int,
		height := Art.TILE) -> void:
	var tile := Sprite2D.new()
	tile.texture = Art.tex(path)
	tile.centered = false
	tile.position = Vector2(column * Art.TILE, top)
	tile.scale = Vector2(Art.TILE_SCALE, height / 256.0)
	tile.z_index = z
	parent.add_child(tile)


# The base ground is solid. Every floor above it can be jumped through from
# below and left with the Down key, so the cat can also walk underneath. With
# `solid` they are blocks of earth down to the ground, as level 9 draws them.
# Where the level has something under its ground, the ground floor is left out of
# the columns from `hollow.x` to before `hollow.y`, and the walls at both ends
# stop at the ground.
static func _build_colliders(parent: Node2D, plan: LevelPlan, solid := false,
		hollow := Vector2i.ZERO) -> void:
	for layer in 3:
		# One box per run of columns, so the cat never snags on tile seams.
		var start := -1
		for column in plan.width() + 1:
			if column < plan.width() and plan.ground[column] >= layer \
					and (layer > 0 or column < hollow.x or column >= hollow.y):
				if start < 0:
					start = column
				continue
			if start < 0:
				continue

			var height := 3 * Art.TILE if layer == 0 else FLOOR_THICKNESS
			if solid and layer > 0:
				height = Art.TILE
			_add_box(parent, Rect2(start * Art.TILE, Art.surface_y(layer),
				(column - start) * Art.TILE, height), layer > 0 and not solid)
			start = -1

	# Invisible walls at both ends.
	for column in [plan.left_wall_column, plan.right_wall_column]:
		_add_box(parent, Rect2(column * Art.TILE - 10, -600, 20,
			1400.0 if hollow == Vector2i.ZERO else Art.GROUND_Y + 600))


static func _add_box(parent: Node2D, rect: Rect2, floating := false) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = floating
	body.add_child(collision)
	if floating:
		body.add_to_group(Cat.DROPPABLE_GROUP)
	parent.add_child(body)


static func _build_platform(parent: Node2D, column: int, elevation: float, width: int) -> void:
	var surface := Art.surface_y(elevation)
	for i in width:
		var tile := "island-center-repeating"
		if i == 0:
			tile = "island-left-end"
		elif i == width - 1:
			tile = "island-right-end"
		_add_tile(parent, "tiles/purple/%s" % tile, column + i, surface - 4, -5)
	_add_box(parent, Rect2(column * Art.TILE, surface, width * Art.TILE, FLOOR_THICKNESS), true)


static func _build_spiders(parent: Node2D, plan: LevelPlan) -> Array[Spider]:
	var random := RandomNumberGenerator.new()
	random.seed = plan.seed_value ^ 0x5b1d
	var spiders: Array[Spider] = []
	for home in plan.spiders:
		var spider := Spider.create(home.column * Art.TILE, (home.column + home.width) * Art.TILE,
			Art.surface_y(LevelGenerator.BASE), random.randf(), 1.0 if random.randi_range(0, 1) else -1.0)
		parent.add_child(spider)
		spiders.append(spider)
	return spiders


# A floating island: like a platform, it can be jumped onto through its rock
# and left with the Down key.
static func _build_sky_island(parent: Node2D, column: int, elevation: float, width: int, art: int) -> void:
	var surface := Art.surface_y(elevation)
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("sky/island_%d" % art)
	sprite.centered = false
	var floor_width := width * Art.TILE
	var size := floor_width / (sprite.texture.get_width() * (1.0 - 2.0 * ISLAND_MARGIN))
	sprite.scale = Vector2(size, size)
	sprite.position = Vector2(column * Art.TILE - sprite.texture.get_width() * ISLAND_MARGIN * size,
		surface - ISLAND_SURFACE[art - 1] * size)
	sprite.z_index = -6
	parent.add_child(sprite)
	_add_box(parent, Rect2(column * Art.TILE, surface, floor_width, FLOOR_THICKNESS), true)


# Trees, plants and rocks on the islands (not on the small stepping rocks). All
# behind the cat; the trees also behind the island, whose grass hides their foot.
static func _decorate_islands(parent: Node2D, plan: LevelPlan) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = plan.seed_value ^ 0x5ca1e
	# name, number of pictures, scale
	var plants := [["bush", 3, 0.4], ["grass", 3, 0.4], ["rock", 2, 0.6], ["flower", 3, 0.45]]

	for island in plan.sky_islands:
		if island.width < 4:
			continue
		var surface := Art.surface_y(island.elevation)
		if random.randi_range(0, 3) != 0:
			var x: float = (island.column + random.randf_range(1.0, island.width - 1.0)) * Art.TILE
			parent.add_child(Art.standing("sky/tree_%d" % random.randi_range(1, 6),
				Vector2(x, surface + 4), 0.55, -7))
		for i in range(1, island.width):
			if random.randi_range(0, 2) != 0:
				continue
			var plant: Array = plants[random.randi_range(0, plants.size() - 1)]
			var x: float = (island.column + i + random.randf_range(-0.3, 0.3)) * Art.TILE
			parent.add_child(Art.standing("sky/%s_%d" % [plant[0], random.randi_range(1, plant[1])],
				Vector2(x, surface + 6), plant[2], -5))


static func _build_crate(parent: Node2D, column: int, elevation: int) -> void:
	var feet := Vector2((column + 0.5) * Art.TILE, Art.surface_y(elevation))
	parent.add_child(Art.standing("props/crate_01", feet, 0.24, -1))
	_add_box(parent, Rect2(feet.x - 42, feet.y - 80, 84, 80))


static func _build_water(parent: Node2D, plan: LevelPlan, only_in_gaps := false) -> void:
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "flow", "water/water_tile_frame_", 10, 10, true, 1, 2)

	for column in plan.width():
		if only_in_gaps and range(maxi(0, column - 1), mini(plan.width(), column + 2)).all(
				func(c: int) -> bool: return plan.ground[c] != LevelPlan.GAP):
			continue
		var water := AnimatedSprite2D.new()
		water.sprite_frames = frames
		water.animation = "flow"
		water.centered = false
		water.position = Vector2(column * Art.TILE, Art.GROUND_Y + 50)
		water.scale = Vector2(Art.TILE_SCALE, Art.TILE_SCALE)
		water.z_index = -15
		water.autoplay = "flow"
		parent.add_child(water)
		for row in range(1, 3):
			_add_tile(parent, "water/fill", column, Art.GROUND_Y + 50 + row * Art.TILE - 2, -16)


static func _decorate(parent: Node2D, plan: LevelPlan) -> void:
	# Separate random stream: changing decoration never changes the layout.
	var random := RandomNumberGenerator.new()
	random.seed = plan.seed_value ^ 0x5eed
	var greens := ["dark_green", "light_green", "pink"]
	var flowers := ["tulip_red", "tulip_yellow", "tulip_white", "snowdrop_pink", "dogwood_blue"]

	var any := func(options: Array) -> String:
		return options[random.randi_range(0, options.size() - 1)]
	var feet_at := func(column: int, dx: float) -> Vector2:
		return Vector2((column + dx) * Art.TILE, Art.surface_y(plan.elevation_at(column)) + 4)
	var add_tree := func(feet: Vector2, size: float) -> void:
		var color: String = any.call(greens)
		var shape := random.randi_range(1, 3)
		parent.add_child(Art.standing("env/tree_trunk_01", feet, 0.3 * size, -13))
		parent.add_child(Art.standing("env/tree_top_0%d_%s" % [shape, color],
			feet - Vector2(0, 260 * size), 0.26 * size, -12))

	for column in range(1, plan.width() - 1):
		var elevation := plan.elevation_at(column)
		var solid := elevation != LevelPlan.GAP \
			and plan.elevation_at(column - 1) == elevation \
			and plan.elevation_at(column + 1) == elevation
		if not solid or column == plan.chest_column:
			continue

		if column % 7 == 3 and random.randi_range(0, 2) != 0:
			add_tree.call(feet_at.call(column, 0.5), 1.0)

		var roll := random.randf()
		var spot: Vector2 = feet_at.call(column, random.randf())
		if roll < 0.15:
			var bush := random.randi_range(1, 3)
			parent.add_child(Art.standing("env/bush_0%d_%s" % [bush, any.call(greens)], spot, 0.2, -4))
		elif roll < 0.35:
			parent.add_child(Art.standing("env/grass_green_0%d" % random.randi_range(1, 2), spot, 0.25, -3))
		elif roll < 0.50:
			parent.add_child(Art.standing("env/%s" % any.call(flowers), spot, 0.18, -3))
		elif roll < 0.55:
			var rock := "env/rock_bare" if random.randi_range(0, 1) == 0 else "env/rock_grass_top"
			parent.add_child(Art.standing(rock, spot, 0.2, -3))
		elif roll < 0.60:
			parent.add_child(Art.standing("env/fiddle_head_large_green_01", spot, 0.25, -4))

	# Smaller trees on the high platforms.
	for spot in plan.trees:
		add_tree.call(Vector2(spot.x * Art.TILE, Art.surface_y(spot.y) + 4), 0.6)

	parent.add_child(Art.standing("props/sign_post_light_with_paper",
		feet_at.call(plan.spawn_column + 2, 0.5), 0.22, -2))
