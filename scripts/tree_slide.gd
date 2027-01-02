class_name TreeSlide
extends Node2D
## The way down from the tree tops of level 10: pipes and wooden chutes, one after
## the other, to the dock of the river. The cat walks into the mouth of the first
## pipe and is carried to the end; on a chute, Space hops for the coins over
## it. Nothing on the way hurts.

const T := Art.TILE
const PIPE_SPEED := 760.0
const SLOWEST := 380.0
const FASTEST := 900.0
const PULL := 1100.0          # how hard a slope speeds the cat up
const DRAG := 180.0
const HOP := 700.0            # speed off the chute
const GRAVITY := 2400.0
const PIPE_HIGH := 128.0      # of art/slide/pipe_body.svg, the width of its line
const RING_EVERY := 340.0     # a collar on a pipe
const SWELL := 1.3            # how much wider a pipe is where the cat is in it
const GROOVE := Color("5e3516")
const WOOD := Color("e6bd7c")
const EDGE := Color("2a170c")

var riding := false
var armed := false            # does it take the cat? Not before the rail
var travelled := 0.0          # along the whole way, in pixels
var speed := PIPE_SPEED       # in a pipe
var walled := true            # is the way past the mouth shut? Not for the net of pipes
var post_foot: float = EscapeGenerator.GROUND * T    # where its posts stand
var post_from := -INF                                # none to the left of this
var wet: Array[Vector2] = []                         # x from, to: no post stands there

var _parts: Array[Dictionary] = []    # {pipe, points, at, start, long}
var _long := 0.0
var _speed := 0.0
var _hop := 0.0               # how far over the chute
var _rise := 0.0
var _part := 0
var _cat_at := Vector2.ZERO
var _bulge: Line2D            # the swelling of the pipe the cat is in


func _init(data: Dictionary, on_coin: Callable) -> void:
	for part: Array in data.parts:
		var corners: Array = part[1]
		var points := PackedVector2Array()
		for i in corners.size() - 1:
			var from := _px(corners[i])
			var to := _px(corners[i + 1])
			var before := _px(corners[maxi(i - 1, 0)])
			var after := _px(corners[mini(i + 2, corners.size() - 1)])
			for k in 10:
				points.append(from.cubic_interpolate(to, before, after, k / 10.0))
		points.append(_px(corners[-1]))
		var at := PackedFloat32Array([0.0])
		for i in points.size() - 1:
			at.append(at[i] + points[i].distance_to(points[i + 1]))
		_parts.append({"pipe": part[0] == "pipe", "points": points, "at": at, "start": _long,
			"long": at[-1]})
		_long += at[-1]
	for one: Array in data.coins:
		var part: Dictionary = _parts[one[0]]
		var where := _sample(part, part.long * one[1])
		var coin := Coin.new()
		coin.position = where[0] + _over(where[1]) * (36.0 + one[2])
		coin.collected.connect(on_coin)
		add_child(coin)


func _ready() -> void:
	_layer(-13, _draw_posts)
	_layer(-4, _draw_chutes)
	for part in _parts:
		if part.pipe:
			_build_pipe(part)
	_bulge = _pipe_line(PIPE_HIGH * SWELL)    # over the pipes
	_bulge.width_curve = Curve.new()
	for point: Vector2 in [Vector2(0, 1.0 / SWELL), Vector2(0.5, 1), Vector2(1, 1.0 / SWELL)]:
		_bulge.width_curve.add_point(point)
	_bulge.visible = false
	var mouth := mouth_at()
	if not walled:
		return
	# No way past the mouth, on whichever side the pipe goes off.
	var beyond := 60.0 if _parts[0].points[1].x > mouth.x else -80.0
	add_child(CastleParts.box(Rect2(mouth.x + beyond, mouth.y - 2 * T, 20, 2 * T), false))


func _px(corner: Array) -> Vector2:
	return Vector2(corner[0], corner[1]) * T


## The way in: where the cat stands to be taken.
func mouth_at() -> Vector2:
	return _parts[0].points[0]


## Where the way ends.
func end_at() -> Vector2:
	return _parts[-1].points[-1]


## Is the cat on a chute, where it can hop?
func on_chute() -> bool:
	return riding and not _parts[_part].pipe


func step(cat: Cat, delta: float) -> void:
	if riding:
		_move(cat, delta)
		return
	var mouth := mouth_at()
	if armed and cat.is_on_floor() and not cat.held and not cat.riding \
			and cat.state == Cat.Mood.PLAYING and absf(cat.position.x - mouth.x) < 50 \
			and absf(cat.position.y - mouth.y) < 30:
		take(cat)


## Into the first pipe, wherever the cat is.
func take(cat: Cat) -> void:
	riding = true
	travelled = 0.0
	_speed = SLOWEST
	_hop = 0.0
	_rise = 0.0
	_part = 0
	_cat_at = mouth_at()
	cat.ride()
	cat.visible = false
	Sound.play("bounce", -4)


## After a death.
func reset() -> void:
	riding = false
	_swell()


func _move(cat: Cat, delta: float) -> void:
	var part := _parts[_part]
	var where := _sample(part, travelled - part.start)
	var way: Vector2 = where[1]
	if part.pipe:
		_speed = move_toward(_speed, speed, 1200.0 * speed / PIPE_SPEED * delta)
	else:
		_speed = clampf(_speed + (PULL * way.y - DRAG) * delta, SLOWEST, FASTEST)
	travelled += _speed * delta
	if travelled >= _long:
		_leave(cat)
		return
	while travelled >= _parts[_part].start + _parts[_part].long:
		_part += 1
		Sound.play("bounce", -10)
	part = _parts[_part]
	where = _sample(part, travelled - part.start)
	way = where[1]
	_cat_at = where[0]

	if part.pipe:
		_hop = 0.0
		_rise = 0.0
	else:
		if _hop == 0.0 and Input.is_action_just_pressed("jump"):
			_rise = HOP
			Sound.play("jump", -4)
		if _rise != 0.0:
			_rise -= GRAVITY * delta
			_hop = maxf(0.0, _hop + _rise * delta)
			if _hop == 0.0:
				_rise = 0.0
	cat.visible = not part.pipe
	cat.face(way.x > 0)
	cat.rotation = clampf(way.angle() if way.x > 0 else angle_difference(PI, way.angle()), -0.7, 0.7)
	cat.position = _cat_at + _over(way) * _hop
	_swell()


# Out of the last log, in a little hop.
func _leave(cat: Cat) -> void:
	riding = false
	var end: Vector2 = _parts[-1].points[-1]
	var way: Vector2 = _sample(_parts[-1], _parts[-1].long)[1]
	cat.unride()
	cat.position = end
	cat.launch(Vector2(200.0 * signf(way.x), -250.0), false)
	Sound.play("boom", -8)
	_swell()


# [point, direction] at `along` pixels of a part.
func _sample(part: Dictionary, along: float) -> Array:
	var points: PackedVector2Array = part.points
	var at: PackedFloat32Array = part.at
	var i := clampi(at.bsearch(along) - 1, 0, points.size() - 2)
	var span := maxf(at[i + 1] - at[i], 0.001)
	return [points[i].lerp(points[i + 1], clampf((along - at[i]) / span, 0.0, 1.0)),
		(points[i + 1] - points[i]).normalized()]


# Straight up from a slope.
static func _over(way: Vector2) -> Vector2:
	var up := way.orthogonal()
	return -up if up.y > 0 else up


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


# A pipe along the middle of the cat's way: the picture of its body bent along a
# line, a mouth at each end, collars between.
func _build_pipe(part: Dictionary) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in part.points:
		points.append(point + Vector2(0, -36))
	# The picture has its top on the left of the way the points run.
	if points[-1].x < points[0].x and points[1].x < points[0].x:
		points.reverse()
	_pipe_line(PIPE_HIGH).points = points
	var at := PackedFloat32Array([0.0])
	for i in points.size() - 1:
		at.append(at[i] + points[i].distance_to(points[i + 1]))
	part.line = {"points": points, "at": at}
	part.turned = points[0].distance_to(part.points[0] + Vector2(0, -36)) > 1.0
	var along := RING_EVERY / 2.0 + 60.0
	while along < at[-1] - 150.0:
		var where := _sample({"points": points, "at": at}, along)
		_piece("pipe_collar", where[0], where[1].angle(), Vector2(-20, -72), 1.0)
		along += RING_EVERY
	_piece("pipe_mouth", points[0], (points[1] - points[0]).angle(), Vector2(-70, -80), 1.0)
	_piece("pipe_mouth", points[-1], (points[-1] - points[-2]).angle(), Vector2(-70, -80), -1.0)


func _pipe_line(width: float) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.texture = load("res://art/slide/pipe_body.svg")
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.z_index = -3
	add_child(line)
	return line


# Swells the pipe where the cat is, or not at all on a chute.
func _swell() -> void:
	var part := _parts[_part]
	_bulge.visible = riding and part.pipe
	if not _bulge.visible:
		return
	var along := clampf(travelled - part.start, 50.0, part.long - 50.0)
	if part.turned:
		along = part.long - along
	var points := PackedVector2Array()
	for i in 9:
		points.append(_sample(part.line, along + (i - 4) * 16.0)[0])
	_bulge.points = points


func _piece(path: String, at: Vector2, angle: float, offset: Vector2, flip: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://art/slide/%s.svg" % path)
	sprite.centered = false
	sprite.offset = offset
	sprite.position = at
	sprite.rotation = angle
	sprite.scale.x = flip
	sprite.z_index = -3
	add_child(sprite)


# A post down to the ground every few tiles of chute.
func _draw_posts(node: Node2D) -> void:
	var ground := post_foot
	for part in _parts:
		var along := 1.5 * T
		while along < part.long:
			var at := _dry(part, along)
			if at.y < ground - 2 * T and at.x >= post_from:
				node.draw_line(at, Vector2(at.x, ground), EDGE, 30.0)
				node.draw_line(at, Vector2(at.x, ground), GROOVE, 20.0)
			along += 5.0 * T


# The point of the part nearest to `along` whose post would stand clear of water.
func _dry(part: Dictionary, along: float) -> Vector2:
	for step in 40:
		for way: float in [1.0, -1.0]:
			var at: Vector2 = _sample(part, clampf(along + way * step * 8.0, 0.0, part.long))[0]
			if not wet.any(func(w: Vector2) -> bool: return at.x > w.x and at.x < w.y):
				return at
	return _sample(part, along)[0]


func _draw_chutes(node: Node2D) -> void:
	for part in _parts:
		if not part.pipe:
			_draw_chute(node, part)


# Boards under the feet, with a rim.
func _draw_chute(node: Node2D, part: Dictionary) -> void:
	var points: PackedVector2Array = part.points
	var floor_line := PackedVector2Array()
	for point in points:
		floor_line.append(point + Vector2(0, 14))
	node.draw_polyline(floor_line, EDGE, 40.0, true)
	node.draw_polyline(floor_line, WOOD.darkened(0.2), 28.0, true)
	var rim := PackedVector2Array()
	for point in points:
		rim.append(point + Vector2(0, 4))
	node.draw_polyline(rim, WOOD, 7.0, true)
	var along := 40.0
	while along < part.long:    # the joints of the boards
		var where := _sample(part, along)
		var up := _over(where[1])
		node.draw_line(where[0] + up * -2.0, where[0] + up * -27.0, GROOVE, 6.0, true)
		along += 58.0
