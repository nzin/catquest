class_name Canopy
extends Node2D
## The way through the tree tops of level 10, far above the ground, made of what
## the groves of level 9 are made of: planks, crumbling planks, a rope conveyor,
## a springboard, a spider, thorns and a cannon. The second rail is at its end,
## and there the way down to the river begins (TreeSlide).
## Places are in columns, and tiles over the floor of the canopy.

const T := Art.TILE
var spiders: Array[Spider] = []
var slide: TreeSlide         # the way down

var _data: Dictionary        # EscapeGenerator's canopy
var _crumbles: Array[JungleParts.Crumble] = []
var _ferry: JungleParts.Ferry
var _spring: CastleParts.Spring
var _cannon: CastleParts.Cannon
var _thorns: JungleParts.Thorns
var _on_coin: Callable
var _art := {}               # what _draw uses, by path: see _tex


func _init(data: Dictionary, on_coin: Callable) -> void:
	_data = data
	_on_coin = on_coin


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 0x70b1
	_layer(-14, _draw_trees)
	_layer(-6, _draw_rope)
	for board: Array in _data.boards:
		var width: float = board[2] * T
		var at := place(board[0], board[1])
		var art := JungleParts.planks(width)
		art.position = at
		art.z_index = -4
		add_child(art)
		var body := CastleParts.box(Rect2(at.x, at.y, width, 20), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)
	for one: Array in _data.crumbles:
		var crumble := JungleParts.Crumble.new({"x": one[0], "h": _h(one[1]), "w": one[2]})
		add_child(crumble)
		_crumbles.append(crumble)
	var ferry: Array = _data.ferry
	_ferry = JungleParts.Ferry.new({"a": ferry[0], "b": ferry[1], "w": ferry[2], "h": _h(ferry[3])})
	add_child(_ferry)
	_spring = CastleParts.Spring.new({"x": _data.spring[0], "h": _h(_data.spring[1]), "kind": "up",
		"dir": 1})
	add_child(_spring)
	_thorns = JungleParts.Thorns.new([_data.thorns[0], _h(_data.thorns[1]), _data.thorns[2]])
	add_child(_thorns)
	_cannon = CastleParts.Cannon.new()
	_cannon.folder = "jungle"
	_cannon.position = place(_data.cannon[0], _data.cannon[1])
	add_child(_cannon)
	var walk: Array = _data.spider
	var spider := Spider.create(walk[0] * T, (walk[0] + walk[2]) * T, place(0, walk[1]).y,
		random.randf(), 1.0)
	add_child(spider)
	spiders.append(spider)
	for one: Array in _data.coins:
		var coin := Coin.new()
		coin.position = place(one[0], one[1])
		coin.collected.connect(_on_coin)
		add_child(coin)
	slide = TreeSlide.new(EscapeGenerator.SLIDE, _on_coin)
	add_child(slide)


## A spot on the canopy: the column, and tiles over its floor.
static func place(column: float, up: float) -> Vector2:
	return Vector2(column * T, (EscapeGenerator.CANOPY - up) * T)


# The same height as the parts of level 9 count it.
static func _h(up: float) -> float:
	return (Art.GROUND_Y - place(0, up).y) / T


func hurts(body: Rect2) -> bool:
	return _thorns.hurts(body)


func step(cat: Cat, delta: float) -> void:
	slide.step(cat, delta)
	if slide.riding:
		return
	for crumble in _crumbles:
		crumble.step(cat, delta)
	_ferry.step(cat, delta)
	_spring.step(cat, delta)
	_cannon.step(cat, delta)


## After a death.
func reset() -> void:
	for crumble in _crumbles:
		crumble.reset()
	_ferry.reset()
	_cannon.reset()
	slide.reset()


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]


# A trunk down to the ground under each floor of boards, with leaves at its head.
func _draw_trees(node: Node2D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 0x7ee
	var trunks: Array[Texture2D] = [_tex("jungle/trunk_1"), _tex("jungle/trunk_2")]
	var leaves: Array[Texture2D] = [_tex("jungle/leaves_dark"), _tex("jungle/leaves_light")]
	var vine := _tex("jungle/vine_straight")
	var ground := EscapeGenerator.GROUND * T
	for board: Array in _data.boards:
		if board[2] < 3:
			continue    # a small ledge above another floor
		var at := place(board[0] + board[2] / 2.0, board[1])
		var trunk := trunks[random.randi_range(0, 1)]
		node.draw_texture_rect(trunk, Rect2(at.x - 80, at.y - 10, 170, ground - at.y + 30), false,
			Color(0.75, 0.74, 0.72, 0.9))
		var cluster := leaves[random.randi_range(0, 1)]
		var size := cluster.get_size() * random.randf_range(0.6, 0.85)
		node.draw_texture_rect(cluster, Rect2(at + Vector2(-size.x / 2, -20), size), false,
			Color(0.85, 0.9, 0.85))
		var hang := vine.get_size() * random.randf_range(0.3, 0.55)
		node.draw_texture_rect(vine, Rect2(at + Vector2(random.randf_range(-1.0, 1.0) * T, 18), hang),
			false, Color(1, 1, 1, 0.9))


# The rope of the conveyor, hung by a vine at either end.
func _draw_rope(node: Node2D) -> void:
	var rope := _tex("jungle/rope")
	var vine := _tex("jungle/vine_straight")
	var y := _ferry.rope_y()
	var x := minf(_ferry.from, _ferry.to) - 0.6 * T
	var end := maxf(_ferry.from, _ferry.to) + _ferry.width + 0.6 * T
	for post: float in [x, end]:
		node.draw_texture_rect(vine, Rect2(post - 24, y - 4.0 * T, 48, 4.0 * T + 16), false)
	while x < end:
		var wide := minf(140.0, end - x)
		node.draw_texture_rect_region(rope, Rect2(x, y - 6, wide, 13),
			Rect2(0, 0, rope.get_width() * wide / 140.0, rope.get_height()))
		x += 140.0
