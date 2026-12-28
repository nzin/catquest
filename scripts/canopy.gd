class_name Canopy
extends Node2D
## The way through the tree tops of level 10, far above the ground, made of what
## the groves of level 9 are made of: planks, crumbling planks, a rope conveyor,
## a springboard, a spider, thorns and a cannon. The second rail is at its end,
## and there a great cannon that flies the cat down to the dock of the river.
## Places are in columns, and tiles over the floor of the canopy.

const T := Art.TILE
const LONG_SECONDS := 3.6    # in the air, out of the great cannon
const OUTLINE := Color("2a1638")

var spiders: Array[Spider] = []
var flying := false
var armed := false           # does the great cannon take the cat? Not before the rail

var _data: Dictionary        # EscapeGenerator's canopy
var _crumbles: Array[JungleParts.Crumble] = []
var _ferry: JungleParts.Ferry
var _spring: CastleParts.Spring
var _cannon: CastleParts.Cannon
var _thorns: JungleParts.Thorns
var _great: Node2D
var _great_hint: Label
var _loaded := false         # the cat is in the great cannon
var _flight := 0.0
var _art := {}               # what _draw uses, by path: see _tex


func _init(data: Dictionary) -> void:
	_data = data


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
	_build_great_cannon()


## A spot on the canopy: the column, and tiles over its floor.
static func place(column: float, up: float) -> Vector2:
	return Vector2(column * T, (EscapeGenerator.CANOPY - up) * T)


# The same height as the parts of level 9 count it.
static func _h(up: float) -> float:
	return (Art.GROUND_Y - place(0, up).y) / T


func hurts(body: Rect2) -> bool:
	return _thorns.hurts(body)


func step(cat: Cat, delta: float) -> void:
	if flying:
		_fly(cat, delta)
		return
	for crumble in _crumbles:
		crumble.step(cat, delta)
	_ferry.step(cat, delta)
	_spring.step(cat, delta)
	_cannon.step(cat, delta)
	if _loaded:
		if Input.is_action_just_pressed("jump"):
			_loaded = false
			_great_hint.visible = false
			flying = true
			_flight = 0.0
			Sound.play("boom")
	elif armed and absf(cat.position.x - _great.position.x) < 60 \
			and absf(cat.position.y - _great.position.y) < 40 \
			and not cat.held and cat.state == Cat.Mood.PLAYING and cat.is_on_floor():
		_loaded = true
		_great_hint.visible = true
		cat.hold(_great.position + Vector2(0, -90))
		Sound.play("lever")


## After a death.
func reset() -> void:
	for crumble in _crumbles:
		crumble.reset()
	_ferry.reset()
	_cannon.reset()
	_loaded = false
	_great_hint.visible = false
	flying = false


# A shot no cannon could make, along a set path, down to the dock.
func _fly(cat: Cat, delta: float) -> void:
	_flight = minf(_flight + delta, LONG_SECONDS)
	var t := _flight / LONG_SECONDS
	var from := _great.position + Vector2(0, -90)
	var to := Vector2(_data.landing * T, EscapeGenerator.DOCK * T)
	cat.fly(from.lerp(to, t) + Vector2(0, -5.0 * T * 4.0 * t * (1.0 - t)))
	cat.rotation = lerpf(0.5, -0.5, t)
	if t >= 1.0:
		flying = false
		cat.rotation = 0.0
		cat.launch(Vector2(0, 100), false)
		Sound.play("land")


# It points back the way the cat came, and up.
func _build_great_cannon() -> void:
	_great = Node2D.new()
	_great.position = place(_data.great[0], _data.great[1])
	_great.z_index = 2
	var barrel := Sprite2D.new()
	barrel.texture = Art.tex("jungle/cannon_barrel")
	barrel.scale = Vector2.ONE * (230.0 / barrel.texture.get_width())
	barrel.scale.x *= -1.0
	barrel.position = Vector2(-38, -128)
	barrel.rotation = deg_to_rad(38)
	_great.add_child(barrel)
	var base := Sprite2D.new()
	base.texture = Art.tex("jungle/cannon_base")
	base.scale = Vector2.ONE * (196.0 / base.texture.get_width())
	base.flip_h = true
	base.position.y = -base.texture.get_height() * base.scale.y / 2
	_great.add_child(base)
	_great_hint = Cave._hint("CANNON_HINT", 250)
	_great.add_child(_great_hint)
	add_child(_great)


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
