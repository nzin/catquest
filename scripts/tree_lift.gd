class_name TreeLift
extends Node2D
## The lift in the hollow tree of level 10: boards on a rope that stop in the
## canopy, in the house and in the station of the mine. It comes to whichever stop
## the cat stands on; there, Up and Down send it, with the cat, to the next one.
## The way up to the canopy is stuck until `freed`. At the house and in the canopy
## a trapdoor closes the shaft, so the cat is seen to have a floor there when the
## boards are elsewhere; it slides into the trunk to let them through. The node is
## in the middle of the shaft, at y = 0 of the level.

enum { CANOPY, HOUSE, STATION }

const T := Art.TILE
const SPEED := 6.0 * T
const WIDE := 3.0 * T
const NEAR := 1.4 * T      # of the middle, to use it
const HATCH_SHADE := Color(0.82, 0.74, 0.68)    # darker than the boards of the lift
const HATCH_NEAR := 1.6 * T    # the boards this close, a trapdoor opens
const HATCH_SECONDS := 0.12

var stops: Array[float] = []    # the floor of each, in pixels, top first
var freed := false              # may it go up to the canopy?
var riding := false             # is the cat on it?
var height: float               # of its boards now

var _goal: float
var _moving := false
var _label := Cave._hint("", 150)
var _boards: Node2D
var _rope: Texture2D
var _hatches: Array[Dictionary] = []    # {at, leaves: two, shut: 1 closed, 0 open}


func _init(floors: Array[float]) -> void:
	stops = floors
	height = stops[HOUSE]
	_goal = height


func _ready() -> void:
	_rope = Art.tex("mine/chain")
	for stop in [CANOPY, HOUSE]:
		_hatches.append(_hatch(stops[stop]))
	_boards = JungleParts.planks(WIDE)
	_boards.position = Vector2(-WIDE / 2.0, height)
	add_child(_boards)
	add_child(_label)
	# A floor at the stops above the mine, over the open shaft, that Down does not
	# drop through: Down sends the lift.
	for stop in [CANOPY, HOUSE]:
		add_child(CastleParts.box(Rect2(-WIDE / 2.0, stops[stop], WIDE, 20), true))


func step(cat: Cat, delta: float) -> void:
	_slide_hatches(delta)
	if _moving:
		_move(cat, delta)
		return
	var stop := _stop_of(cat)
	_label.visible = stop >= 0
	if stop < 0:
		return
	if absf(height - stops[stop]) > 1.0:    # called
		_goal = stops[stop]
		_moving = true
		_label.visible = false
		return
	_label.position.y = stops[stop] - 150
	_label.text = ["LIFT_CANOPY", "LIFT_HOUSE" if freed else "LIFT_STUCK", "LIFT_STATION"][stop]
	if cat.state != Cat.Mood.PLAYING:
		return
	var way := 0
	if Input.is_action_just_pressed("use"):
		way = -1
	elif Input.is_action_just_pressed("move_down"):
		way = 1
	var next := stop + way
	if way == 0 or next < 0 or next > STATION or (next == CANOPY and not freed):
		return
	_goal = stops[next]
	_moving = true
	riding = true
	_label.visible = false
	cat.ride()
	Sound.play("gate")


## After a death: the lift waits where it is; it comes when the cat is there.
func reset() -> void:
	riding = false
	_moving = false
	_slide_hatches(HATCH_SECONDS)


# Two leaves of planks across the shaft, one from each side of the trunk.
func _hatch(at: float) -> Dictionary:
	var leaves: Array[Node2D] = []
	for side: float in [-1.0, 1.0]:
		var leaf := JungleParts.planks(WIDE / 2.0, HATCH_SHADE)
		leaf.position = Vector2(side * WIDE / 2.0, at)
		leaf.scale.x = -side
		add_child(leaf)
		leaves.append(leaf)
	return {"at": at, "leaves": leaves, "shut": 1.0}


# Open for the boards going by, or leaving with the cat or for another stop. They
# stay shut under a cat that has only called the lift to it.
func _slide_hatches(delta: float) -> void:
	for hatch in _hatches:
		var open: bool = _moving and absf(height - hatch.at) < HATCH_NEAR \
			and (riding or _goal != hatch.at)
		hatch.shut = move_toward(hatch.shut, 0.0 if open else 1.0, delta / HATCH_SECONDS)
		for i in 2:
			var leaf: Node2D = hatch.leaves[i]
			leaf.visible = hatch.shut > 0.0
			leaf.scale.x = (1.0 if i == 0 else -1.0) * hatch.shut


# The stop the cat stands on, by the shaft, or -1.
func _stop_of(cat: Cat) -> int:
	if not cat.is_on_floor() or absf(cat.position.x - position.x) > NEAR:
		return -1
	for i in stops.size():
		if absf(cat.position.y - stops[i]) < 8:
			return i
	return -1


func _move(cat: Cat, delta: float) -> void:
	height = move_toward(height, _goal, SPEED * delta)
	_boards.position.y = height
	queue_redraw()
	if riding:
		cat.position = Vector2(move_toward(cat.position.x, position.x, 200.0 * delta), height)
	if height != _goal:
		return
	_moving = false
	Sound.play("land")
	if riding:
		riding = false
		cat.unride()
		cat.respawn(Vector2(cat.position.x, height), false)


# The braces under the trapdoors, and the rope from the pulley at the head of the
# tree.
func _draw() -> void:
	for stop in [CANOPY, HOUSE]:
		for side: float in [-1.0, 1.0]:
			var wall := Vector2(side * (WIDE / 2.0 - 5), stops[stop])
			var foot := wall + Vector2(0, 66)
			var tip := wall + Vector2(-side * 56, 14)
			draw_line(foot, tip, Color("2a170c"), 18.0, true)
			draw_line(foot, tip, Color("8a5326"), 9.0, true)
	var head: float = stops[CANOPY] - 3.2 * T
	var y := head
	while y < height - 2.2 * T:
		var long := minf(158.0, height - 2.2 * T - y)
		draw_texture_rect_region(_rope, Rect2(-12, y, 24, long),
			Rect2(0, 0, _rope.get_width(), _rope.get_height() * long / 158.0))
		y += 158.0
	for x: float in [-WIDE / 2.0 + 10, WIDE / 2.0 - 10]:
		draw_line(Vector2(0, height - 2.2 * T), Vector2(x, height), Color("2a170c"), 7.0, true)
		draw_line(Vector2(0, height - 2.2 * T), Vector2(x, height), CastleParts.ROPE, 3.0, true)
	# The wheel it runs on.
	draw_circle(Vector2(0, head), 34.0, Color("2a170c"))
	draw_circle(Vector2(0, head), 27.0, CastleParts.ROPE.darkened(0.25))
	draw_circle(Vector2(0, head), 9.0, Color("2a170c"))
