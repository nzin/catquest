class_name CastleBlocks
## The looks of level 9's blocks. Each block is of one material and closed all
## round: black rock, castle stone, or a tower under a tiled roof. The links
## between them are of wood and rope, and hold on to a block at both ends.
##
## Pictures only: what the cat stands on is built elsewhere. Positions are in
## tiles: x to the right, h upwards, at the floor of the block.

const CASTLE_DEPTH := 1.55    # tiles, from the walkway to the foot of the plinth
# Of a rock that floats: its two rows of tiles just meet.
const ROCK_DEPTH := 1.95

const BEHIND := Color(0.62, 0.55, 0.7)    # walls behind the cat


# ----------------------------------------------------------------------- blocks

## Black rock veined with lava. With `root`, it goes down into the sea.
static func rock(parent: Node, x: float, h: float, w: int, root := false) -> void:
	var top := CastleParts.px(x, h) + Vector2(0, -6)
	var bottom := Art.surface_y(CastleGenerator.LAVA - 1.5) if root \
		else top.y + ROCK_DEPTH * Art.TILE
	for i in w:
		var side := _side(i, w)
		var at := top + Vector2(i * Art.TILE, 0)
		_tile(parent, "outer_corner_top_%s" % side if side else "top_edge_0%d" % (1 + i % 2),
			at, -8)
		if root:
			var y: float = at.y + Art.TILE
			while y < bottom:
				_tile(parent, "%s_edge_01" % side if side else "fill_0%d" % (1 + i % 2),
					Vector2(at.x, y), -8)
				y += Art.TILE
		else:
			var low := bottom - Art.TILE * 122.0 / 128.0    # where the outline ends
			_tile(parent, "outer_corner_bottom_%s" % side if side else "bottom_edge_0%d" % (1 + i % 2),
				Vector2(at.x, low), -8, clampf((at.y + Art.TILE - low) / Art.TILE, 0.0, 1.0))


## A stretch of rampart: a walkway on corbels, corner stones and a plinth.
static func castle(parent: Node, x: float, h: float, w: int) -> void:
	var top := CastleParts.px(x, h)
	var plinth := top.y + CASTLE_DEPTH * Art.TILE - Art.TILE * 247.0 / 256.0
	var body := clampf((plinth - top.y - 42.0) / Art.TILE, 0.0, 1.0)
	for i in w:
		var side := _side(i, w)
		var at := Vector2(top.x + i * Art.TILE, top.y)
		if body > 0.0:
			_tile(parent, "wall_outer_wall_end_%s" % side if side else "wall_fill_0%d" % (2 + i % 2),
				at + Vector2(0, 42), -8, 0.0, body)
		_tile(parent, "wall_outer_rampart_%s" % side if side else "wall_rampart_repeating",
			Vector2(at.x, plinth), -7)
	walkway(parent, x, h, w)


## The floor of the castle alone, its corbels rounded off at both ends.
static func walkway(parent: Node, x: float, h: float, w: int) -> void:
	var top := CastleParts.px(x, h)
	for i in w:
		var side := _side(i, w)
		var at := top + Vector2(i * Art.TILE, -53)
		if side:    # the lower part of an end of the high battlement
			_tile(parent, "wall_battlement_outer_top_%s" % side, at, -6, 139.0 / 256.0)
		else:
			_tile(parent, "wall_battlement_low", at, -6)


## A building that stands on a castle block, behind the cat.
static func hall(parent: Node, x: float, h: float, w: int, tall: int) -> void:
	for i in w:
		var side := _side(i, w)
		for row in tall:
			_tile(parent, "wall_outer_wall_end_%s" % side if side else "wall_fill_02",
				CastleParts.px(x + i, h + row + 1), -22, 0.0, 1.0, BEHIND)
		_tile(parent, "wall_battlement_outer_top_%s" % side if side else "wall_battlement_repeating",
			CastleParts.px(x + i, h + tall + 1), -21, 0.0, 1.0, BEHIND)


## Eight tiles wide: a floor below, another `rise` higher, walls round the climb
## between them and a red roof, to tell it from afar.
static func tower(parent: Node, x: float, h: float, rise: float) -> void:
	var walls := Color(0.55, 0.49, 0.66)
	var tall := rise + 3.0
	for i in 6:
		var side := _side(i, 6)
		for row in ceili(tall):
			var share := minf(tall - row, 1.0)    # the highest one is cut to fit
			_tile(parent, "wall_outer_wall_end_%s" % side if side else "wall_fill_02",
				CastleParts.px(x + 1 + i, h + row + share) - Vector2(0, (1.0 - share) * Art.TILE),
				-20, 1.0 - share, 1.0, walls)
	var roof := Art.tex("castle/roof")
	var size := 6.6 * Art.TILE / (roof.get_width() * 518.0 / 586.0)
	_picture(parent, "roof", CastleParts.px(x + 4.0, h + tall) - Vector2(0, roof.get_height() * size * 0.42),
		Vector2(size, size), -19)
	for spot: Vector2 in [Vector2(2.6, 2.6), Vector2(4.9, rise + 2.4)]:
		window(parent, x + spot.x, h + spot.y)
	castle(parent, x, h, 8)
	walkway(parent, x, h + rise, 8)


static func window(parent: Node, x: float, h: float) -> void:
	_fit(parent, "window", CastleParts.px(x, h), Vector2(52, 88), -18)


static func banner(parent: Node, x: float, h: float) -> void:
	_fit(parent, "banner", CastleParts.px(x, h), Vector2(68, 126), -18, Color(0.85, 0.8, 0.85))


static func door(parent: Node, x: float, h: float) -> void:
	_fit(parent, "door", CastleParts.px(x, h) - Vector2(110, 212), Vector2(220, 212), -12)


# ------------------------------------------------------------------------ links

## A wooden post standing on a floor.
static func post(parent: Node, x: float, h: float, tall: float) -> void:
	var size := Vector2(0.3, tall * Art.TILE / 493.0)
	_picture(parent, "post", CastleParts.px(x, h + tall / 2.0), size, -4)


static func beam(parent: Node, x0: float, x1: float, h: float) -> void:
	var sprite := _picture(parent, "post", CastleParts.px((x0 + x1) / 2.0, h),
		Vector2(0.26, ((x1 - x0) * Art.TILE + 16) / 493.0), -4)
	sprite.rotation = PI / 2


## Two posts and a beam from one to the other, for a pulley or a swing to hang
## from.
static func gantry(parent: Node, x0: float, x1: float, h: float, tall: float) -> void:
	post(parent, x0, h, tall + 0.15)
	post(parent, x1, h, tall + 0.15)
	beam(parent, x0, x1, h + tall)


## The posts and rope rail of a wooden bridge.
static func handrail(parent: Node, x0: float, x1: float, h: float) -> void:
	for x: float in [x0, x1]:
		post(parent, x, h, 1.1)
	var from := CastleParts.px(x0, h + 1.0)
	var to := CastleParts.px(x1, h + 1.0)
	var points := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		points.append(from.lerp(to, t) + Vector2(0, 34.0 * 4.0 * t * (1.0 - t)))
	rope(parent, points)


## The ropes a board hangs by, from under the block above.
static func hangers(parent: Node, x: float, h: float, w: float, from_h: float) -> void:
	for end: float in [x + 0.12, x + w - 0.12]:
		rope(parent, PackedVector2Array([CastleParts.px(end, from_h), CastleParts.px(end, h)]))


static func rope(parent: Node, points: PackedVector2Array) -> void:
	for strand: Array in [[CastleParts.DARK, 7.0], [CastleParts.ROPE, 3.0]]:
		var line := Line2D.new()
		line.points = points
		line.default_color = strand[0]
		line.width = strand[1]
		line.z_index = -4
		parent.add_child(line)


# ----------------------------------------------------------------------- pieces

static func _side(i: int, w: int) -> String:
	if i == 0:
		return "left"
	return "right" if i == w - 1 else ""


# A tile with its top left corner at `at`, of which the part between `from` and
# `to` shows (0 the top, 1 the bottom).
static func _tile(parent: Node, name: String, at: Vector2, z: int, from := 0.0, to := 1.0,
		shade := Color.WHITE) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("castle/" + name)
	var full := sprite.texture.get_size()
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, full.y * from, full.x, full.y * (to - from))
	sprite.position = at + Vector2(0, Art.TILE * from)
	sprite.scale = Vector2(Art.TILE, Art.TILE) / full
	sprite.z_index = z
	sprite.modulate = shade
	parent.add_child(sprite)


static func _fit(parent: Node, name: String, at: Vector2, size: Vector2, z: int,
		shade := Color.WHITE) -> void:
	var sprite := _picture(parent, name, at, Vector2.ONE, z)
	sprite.centered = false
	sprite.scale = size / sprite.texture.get_size()
	sprite.modulate = shade


static func _picture(parent: Node, name: String, at: Vector2, size: Vector2, z: int) -> Sprite2D:
	var sprite := CastleParts.picture(name, at, 1.0, z)
	sprite.scale = size
	parent.add_child(sprite)
	return sprite
