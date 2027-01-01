class_name LionHead
extends Node2D
## The head of the pet on the studio card, moved as the film lion moves, in three
## parts: it looks about quietly; then it ducks, and swings its head all round the
## window as it roars; then it settles down again. The parts come from
## tools/make_portraits.py. The neck is apart from the head, in `body`: the card
## keeps it inside its window, and lets the head lean out.
##
## A cat's head turns: each feature sits somewhere round it, and is drawn where
## that place is seen from. The dog, drawn in profile only, nods and sways.

const ROAR_AT := 2.4    # when the mouth starts to open

# What the head does, as [seconds, value], joined by smooth curves. It is quiet
# up to 2 s, goes all round the window up to 4.6 s, and is quiet again.
# Looking right (1) or left (-1).
const YAW := [[0.0, -0.25], [0.9, -0.3], [1.6, 0.25], [2.0, 0.0],
	[2.35, -0.5], [2.65, -1.0], [3.0, 0.0], [3.35, 1.0], [3.7, 0.8], [4.1, -0.7],
	[4.6, 0.0], [5.4, 0.2], [6.4, 0.15]]
# Chin up (1) or down (-1).
const PITCH := [[0.0, 0.0], [0.9, 0.1], [1.6, -0.05], [2.0, 0.0],
	[2.35, -0.9], [2.65, 0.8], [3.0, 1.0], [3.35, 0.7], [3.7, -0.6], [4.1, -0.5],
	[4.6, 0.0], [5.4, 0.05], [6.4, 0.0]]
# Leaning, in radians, clockwise.
const ROLL := [[0.0, 0.02], [0.9, -0.04], [1.6, 0.05], [2.0, 0.0],
	[2.35, -0.08], [2.65, -0.24], [3.0, 0.0], [3.35, 0.24], [3.7, 0.15], [4.1, -0.15],
	[4.6, 0.0], [5.4, 0.09], [6.4, 0.07]]
# Where it goes in the window, in pixels: sideways, then down.
const SIDE := [[0.0, 0.0], [0.9, -4.0], [1.6, 4.0], [2.0, 0.0],
	[2.35, -20.0], [2.65, -80.0], [3.0, 0.0], [3.35, 80.0], [3.7, 58.0], [4.1, -54.0],
	[4.6, 0.0], [5.4, 3.0], [6.4, 2.0]]
const DROP := [[0.0, 8.0], [0.9, 3.0], [1.6, 6.0], [2.0, 4.0],
	[2.35, 28.0], [2.65, -34.0], [3.0, -66.0], [3.35, -34.0], [3.7, 14.0], [4.1, 16.0],
	[4.6, 4.0], [5.4, 3.0], [6.4, 4.0]]
# How near it comes.
const NEAR := [[0.0, 0.93], [0.9, 0.95], [2.0, 0.94], [2.35, 0.9], [2.65, 1.14],
	[3.0, 1.2], [3.35, 1.14], [3.7, 1.04], [4.1, 0.98], [4.6, 0.96], [6.4, 0.97]]
# How open the mouth is.
const MOUTH := [[ROAR_AT, 0.0], [ROAR_AT + 0.25, 1.0], [ROAR_AT + 0.5, 0.85],
	[ROAR_AT + 0.75, 0.97], [ROAR_AT + 1.15, 0.0]]
# When it blinks, and how long for: the last is slow, as cats do to friends.
const BLINKS := [[1.2, 0.24], [4.95, 0.6]]

const UNIT := 0.48          # pixels of a cat's pictures to a unit of its pack
const TURN := 30.0          # degrees a cat's head turns each way
const COLUMNS := 60         # round the head, to wrap the markings
const NECK_WIDTH := 1.25    # a little of a mane
const FLOOR := 185.0        # under the window: the foot of the neck stays there
const JAW_OPENS := 0.42     # the dog's, in radians

var body := Node2D.new()    # the neck and what it wears, moved along with this

var _folder: String
var _rig: Dictionary
var _neck: Sprite2D
var _skull: Node2D             # all of a cat's head

var _parts := {}            # a cat's: name to sprite, or to [left, right]
var _marks: Node2D
var _marks_picture: Texture2D
var _points := PackedVector2Array()
var _uvs := PackedVector2Array()
var _triangles := PackedInt32Array()

var _layers: Array = []     # the dog's: [sprite, group]
var _pivots := {}
var _maw: Polygon2D         # the dark inside of its mouth


func _init(pet: String) -> void:
	_folder = "portrait/%s" % pet
	_rig = load("res://art/%s/rig.json" % _folder).data
	if pet == "alsatian":
		_build_dog()
	else:
		_build_cat()
	visibility_changed.connect(func() -> void: body.visible = visible)
	pose(0.0)


## How the head is, `time` seconds after the card came up, for a window whose
## middle is `at` from this node, and `size` pixels to one of its pictures.
func pose(time: float, at := Vector2.ZERO, size := 1.0) -> void:
	position = at
	scale = Vector2.ONE * size
	body.position = position
	body.scale = scale
	var mouth := _mouth_at(time)
	var blink := _blink_at(time)
	# It shakes a little with its own voice.
	var shake := Vector2(sin(time * 67.0), sin(time * 49.0)) * maxf(0.0, mouth - 0.6) * 2.0
	var move := (Vector2(_curve(SIDE, time), _curve(DROP, time)) + shake) / size
	var near := _curve(NEAR, time)
	var floor_y := (FLOOR - at.y) / size
	if _maw == null:
		_pose_cat(time, move, near, mouth, blink, floor_y)
	else:
		_pose_dog(time, move, near, mouth, blink > 0.5, floor_y)


func _build_cat() -> void:
	_neck = _sprite("neck")
	body.add_child(_neck)
	_skull = Node2D.new()
	add_child(_skull)
	if _rig.fluff != null:
		_add_pair("fluff", "fluff")
	_add_part("base", "base")
	if _rig.marks:
		_marks_picture = Art.tex("%s/marks" % _folder)
		_marks = Node2D.new()
		_marks.draw.connect(_draw_marks)
		_skull.add_child(_marks)
		_build_mesh()
	_add_pair("ear", "ear")
	_add_pair("eye", "eye")
	_add_pair("pupil", "pupil")
	_add_pair("lid", "lid")
	_add_pair("shut", "shut")
	_add_pair("brow", "brow")
	_add_part("mouth", "mouth")
	_parts.mouth.centered = false    # it opens downwards
	_parts.mouth.offset = Vector2(-_parts.mouth.texture.get_width() / 2.0, 0)
	_add_part("muzzle", "muzzle")
	_add_pair("whisker", "whisker")
	if _rig.hair:
		_add_part("hair", "hair")


func _sprite(picture: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("%s/%s" % [_folder, picture])
	return sprite


func _add_part(part: String, picture: String) -> void:
	_parts[part] = _sprite(picture)
	_skull.add_child(_parts[part])


func _add_pair(part: String, picture: String) -> void:
	var pair := [_sprite(picture), _sprite(picture)]
	for sprite: Sprite2D in pair:
		_skull.add_child(sprite)
	_parts[part] = pair


func _pose_cat(time: float, move: Vector2, near: float, mouth: float, blink: float,
		floor_y: float) -> void:
	var yaw := _yaw_at(time)
	var late := _yaw_at(time - 0.1)    # what dangles and sticks out follows behind
	var swing := yaw - late
	var pitch := _curve(PITCH, time)

	var pivot := Vector2(0, 300) * UNIT
	_skull.transform = Transform2D(_curve(ROLL, time), Vector2(near, near), 0.0, pivot + move) \
		* Transform2D(0.0, -pivot)
	var top := Vector2(0, 200) * UNIT
	var foot := Vector2(0, 430)
	_neck.transform = _stretch(top, foot, _skull.transform * top,
		Vector2(0, maxf(floor_y, foot.y)), NECK_WIDTH * lerpf(1.0, near, 0.6)) \
		* Transform2D(0.0, Vector2(_rig.neck[0], _rig.neck[1] - 24.0))    # under the chin

	# It squeezes its eyes shut to meow. An eye flattens on its way to a blink.
	var squeezed := mouth > 0.45
	var open := (1.0 - 0.2 * mouth) * (1.0 - blink)
	# Both look the same way, where the head is going.
	var gaze := clampf(0.55 * _curve(YAW, time) \
		+ 1.2 * (_curve(YAW, time + 0.12) - _curve(YAW, time)), -1.0, 1.0)
	# How far a pupil can go and stay inside the white.
	var slack: float = (_parts.eye[0].texture.get_width()
		- _parts.pupil[0].texture.get_width()) / 2.0 * 0.8
	for i in 2:
		var side := -1.0 if i == 0 else 1.0

		if _parts.has("fluff"):
			var tuft := Vector2(-side * _rig.fluff[0], _rig.fluff[1]) * UNIT
			_parts.fluff[i].transform = Transform2D(0.0, Vector2(-side, 1), 0.0,
				tuft + Vector2(25.0 * sin(late), 0) * UNIT)

		var round_ear := deg_to_rad(97.0 * side) + late
		var width := 1.0 - 0.3 * maxf(0.0, -cos(round_ear))
		_parts.ear[i].transform = Transform2D(side * 0.16 * mouth - swing * 0.6,
			Vector2(side * width, 1), 0.0, _seen(97.0 * side, 415, -400, late, pitch))

		var wide := _narrow(24.0 * side, yaw, 0.8)
		var socket := _seen(24.0 * side, 540, -130, yaw, pitch)
		_parts.eye[i].transform = Transform2D(0.0, Vector2(wide, open), 0.0, socket)
		_parts.pupil[i].transform = Transform2D(0.0, Vector2(wide, open), 0.0,
			socket + Vector2(gaze * slack * wide, 5 * open))
		_parts.lid[i].transform = _parts.eye[i].transform    # half closed at rest
		# The line curves up to blink, and down in a squeeze.
		_parts.shut[i].transform = Transform2D(0.0,
			Vector2(side * wide, -1.0 if squeezed else 1.0), 0.0, socket)
		_parts.shut[i].visible = squeezed or open < 0.3
		_parts.eye[i].visible = not _parts.shut[i].visible
		_parts.pupil[i].visible = not _parts.shut[i].visible
		_parts.lid[i].visible = not _parts.shut[i].visible

		_parts.brow[i].transform = Transform2D(side * (0.2 - 0.2 * mouth),
			Vector2(_narrow(33.0 * side, yaw), 1), 0.0,
			_seen(33.0 * side, 500, -335.0 - 15.0 * mouth, yaw, pitch))

		var round_cheek := deg_to_rad(33.0 * side) + yaw
		_parts.whisker[i].transform = Transform2D(-side * 0.14 * mouth + swing * 0.5,
			Vector2(-side * (0.75 + 0.25 * cos(round_cheek)), 1), 0.0,
			_seen(33.0 * side, 747, 150.0 - 15.0 * mouth, yaw, pitch))

	var front := _narrow(0.0, yaw)
	_parts.mouth.visible = mouth > 0.02
	_parts.mouth.transform = Transform2D(0.0,
		Vector2(front * (0.6 + 0.4 * mouth), maxf(mouth, 0.02)), 0.0,
		_seen(0.0, 500, 165, yaw, pitch))
	_parts.muzzle.transform = Transform2D(0.0, Vector2(front, 1), 0.0,
		_seen(0.0, 566, 135.0 - 30.0 * mouth, yaw, pitch))
	if _parts.has("hair"):
		_parts.hair.transform = Transform2D(-swing * 0.8, _seen(0.0, 85, -493, yaw, pitch))

	if _marks != null:
		_bend_mesh(yaw, pitch)
		_marks.queue_redraw()


# Where a place on the head is seen: `around` degrees from the nose, `out` from
# the axis of the neck and `down` from the middle, in the units of the pack.
static func _seen(around: float, out: float, down: float, yaw: float, pitch: float) -> Vector2:
	var angle := deg_to_rad(around) + yaw
	return Vector2(out * sin(angle), down - out * cos(angle) * pitch * 0.2) * UNIT


# How much narrower or wider than from the front a feature there looks.
static func _narrow(around: float, yaw: float, much := 0.6) -> float:
	var from := deg_to_rad(around)
	return lerpf(1.0, clampf(cos(from + yaw) / cos(from), 0.4, 1.15), much)


static func _yaw_at(time: float) -> float:
	return deg_to_rad(TURN) * _curve(YAW, time)


# The markings are a sheet wrapped round the head, bent anew as it turns.
func _build_mesh() -> void:
	var rows: int = _rig.widths.size()
	_points.resize(rows * (COLUMNS + 1))
	for row in rows:
		for column in COLUMNS + 1:
			_uvs.append(Vector2(float(column) / COLUMNS, float(row) / (rows - 1)))
	for row in rows - 1:
		for column in COLUMNS:
			var first := row * (COLUMNS + 1) + column
			var below := first + COLUMNS + 1
			_triangles.append_array([first, first + 1, below + 1, first, below + 1, below])


func _bend_mesh(yaw: float, pitch: float) -> void:
	var rows: int = _rig.widths.size()
	for row in rows:
		var along := float(row) / (rows - 1)
		var down := lerpf(_rig.rows[0], _rig.rows[1], along)
		var half: float = _rig.widths[row]
		var nod := pitch * 0.2 * sin(PI * along)    # not over the outline
		for column in COLUMNS + 1:
			# What goes round the back gathers on the edge, where it takes no room.
			var angle := clampf(TAU * column / COLUMNS - PI + yaw, -PI / 2, PI / 2)
			_points[row * (COLUMNS + 1) + column] = Vector2(half * sin(angle),
				down - half * cos(angle) * nod) * UNIT


func _draw_marks() -> void:
	RenderingServer.canvas_item_add_triangle_array(_marks.get_canvas_item(), _triangles,
		_points, PackedColorArray([Color.WHITE]), _uvs, PackedInt32Array(),
		PackedFloat32Array(), _marks_picture.get_rid())


func _build_dog() -> void:
	for group: String in _rig.pivots:
		_pivots[group] = Vector2(_rig.pivots[group][0], _rig.pivots[group][1])
	for layer: Array in _rig.layers:
		if layer[1] == "jaw":
			_maw = Polygon2D.new()
			_maw.color = Color("4a0f14")
			add_child(_maw)
		var sprite := _sprite(layer[0])
		if layer[1] == "neck":
			body.add_child(sprite)
		else:
			add_child(sprite)
		_layers.append([sprite, layer[1]])


func _pose_dog(time: float, move: Vector2, near: float, mouth: float, blinking: bool,
		floor_y: float) -> void:
	var yaw := _curve(YAW, time)
	var swing := yaw - _curve(YAW, time - 0.1)
	# Its nose goes up clockwise.
	var tilt := _curve(ROLL, time) + 0.2 * _curve(PITCH, time) + 0.08 * yaw
	var head := Transform2D(0.0, move) * _about("skull", tilt, Vector2(near, near))
	var eyes := _about("eyes", 0.0, Vector2(1.0, 1.0 - 0.28 * mouth))
	var top: Vector2 = _pivots.skull
	var foot: Vector2 = _pivots.neck

	for item: Array in _layers:
		var sprite: Sprite2D = item[0]
		var moved := head
		match item[1]:
			"neck":
				moved = _stretch(top, foot, head * top,
					Vector2(foot.x, maxf(floor_y, foot.y)), lerpf(1.0, near, 0.6))
			"ear_back":    # the ears flop behind, and go back to roar
				moved = head * _about("ear_back", -0.2 * mouth - swing * 0.4, Vector2.ONE)
			"ear_top":
				moved = head * _about("ear_top", 0.1 * mouth - swing * 0.4, Vector2.ONE)
			"eyes":
				sprite.visible = not blinking
				moved = head * eyes
			"pupils":
				sprite.visible = not blinking
				moved = head * Transform2D(0.0, Vector2(8.0 * _curve(YAW, time + 0.12), 0)) * eyes
			"lids":
				sprite.visible = blinking
				moved = head * eyes
			"jaw":
				moved = head * _about("jaw", -JAW_OPENS * mouth, Vector2.ONE)
		sprite.transform = moved

	var hinge: Vector2 = _pivots.jaw
	var lip: Vector2 = _pivots.lip - hinge
	_maw.visible = mouth > 0.02
	_maw.polygon = PackedVector2Array([hinge, hinge + lip,
		hinge + lip.rotated(-JAW_OPENS * mouth)])
	_maw.transform = head


# Turning and growing about the pivot of a group of the dog's.
func _about(group: String, angle: float, size: Vector2) -> Transform2D:
	var pivot: Vector2 = _pivots[group]
	return Transform2D(angle, size, 0.0, pivot) * Transform2D(0.0, -pivot)


# Stretches a neck so that its `top` goes with the head and its `foot` stays put.
static func _stretch(top: Vector2, foot: Vector2, top_now: Vector2, foot_now: Vector2,
		wide: float) -> Transform2D:
	var across := Vector2(wide, 0)
	var along := (top_now - foot_now - across * (top.x - foot.x)) / (top.y - foot.y)
	return Transform2D(across, along, foot_now - across * foot.x - along * foot.y)


# How far the lids are down for a blink: down quickly, up a little slower.
static func _blink_at(time: float) -> float:
	for blink: Array in BLINKS:
		var along: float = (time - blink[0]) / blink[1]
		if along > 0.0 and along < 1.0:
			return smoothstep(0.0, 0.35, along) * (1.0 - smoothstep(0.55, 1.0, along))
	return 0.0


static func _mouth_at(time: float) -> float:
	for i in MOUTH.size() - 1:
		if time >= MOUTH[i][0] and time < MOUTH[i + 1][0]:
			return lerpf(MOUTH[i][1], MOUTH[i + 1][1],
				smoothstep(MOUTH[i][0], MOUTH[i + 1][0], time))
	return 0.0


# The value of a track at a time, through its keys without stopping at each.
static func _curve(keys: Array, time: float) -> float:
	var last := keys.size() - 1
	if time <= keys[0][0]:
		return keys[0][1]
	if time >= keys[last][0]:
		return keys[last][1]
	var i := 0
	while time >= keys[i + 1][0]:
		i += 1
	var from: Array = keys[i]
	var to: Array = keys[i + 1]
	var before: Array = keys[maxi(i - 1, 0)]
	var after: Array = keys[mini(i + 2, last)]
	var span: float = to[0] - from[0]
	return cubic_interpolate_in_time(from[1], to[1], before[1], after[1],
		(time - from[0]) / span, span, before[0] - from[0], after[0] - from[0])
