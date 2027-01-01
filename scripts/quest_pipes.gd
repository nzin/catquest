class_name QuestPipes
extends Node2D
## The travel pipes of the professor's island, like those of level 10 (PipeNet):
## a cat that jumps onto a mouth is carried along the pipe and shot out of its
## spout. All its way shows, through the earth and the rooms, so that one can see
## where it goes.

const T := Art.TILE
const SPEED := 1700.0
const LONGEST := 3.5          # seconds a trip takes, at most
const MOUTH_WIDE := 112.0
const MOUTH_HIGH := 96.0      # a row: it is jumped onto
const NEAR := 56.0            # of the middle of a mouth, and the cat goes in
const BELOW := 120.0          # where the cat comes out, under the end of a spout
const DIM := Color(0.6, 0.58, 0.68)
const SEEN := 0               # its pipe is 3 under: over the rooms walls, under what is in them
const SHOT := 200.0           # sideways, out of a spout

var reached := ""             # the last pipe taken
var _pipes: Array[Dictionary] = []    # {id, slide, mouth, out, way, needs}
var _current: Dictionary = {}
var _body: Cat
var _layer := 0


## A pipe from a mouth standing on the floor at `foot`, round the corners `by`
## (spots of the world), to a spout at `spout`; the cat comes out going `way`.
## With `needs`, the pipe takes no one till it says true.
func add(id: String, foot: Vector2, by: Array, spout: Vector2, way: float, needs := Callable()) -> void:
	var corners: Array = [foot + Vector2(0, 10)]    # its own mouth is then just under ours
	corners.append_array(by)
	corners.append(spout)
	var tiles: Array = corners.map(func(corner: Vector2) -> Array: return [corner.x / T, corner.y / T])
	var rounded := PipeNet._rounded(tiles)
	var long := 0.0
	for i in rounded.size() - 1:
		long += Vector2(rounded[i][0], rounded[i][1]).distance_to(Vector2(rounded[i + 1][0], rounded[i + 1][1])) * T
	var slide := TreeSlide.new({"parts": [["pipe", rounded]], "coins": []}, Callable())
	slide.speed = maxf(SPEED, long / LONGEST)
	slide.walled = false
	slide.post_foot = -1.0e9    # no posts under them
	slide.z_index = SEEN
	slide.modulate = DIM
	add_child(slide)
	add_child(CastleParts.box(Rect2(foot.x - MOUTH_WIDE / 2.0, foot.y - MOUTH_HIGH, MOUTH_WIDE, MOUTH_HIGH),
		false))
	_mouth_art(foot + Vector2(0, -26), 1.0)
	_mouth_art(spout + Vector2(0, -36), -1.0)
	_pipes.append({"id": id, "slide": slide, "mouth": foot + Vector2(0, -MOUTH_HIGH),
		"out": spout + Vector2(0, BELOW), "way": way, "needs": needs})


func _mouth_art(place: Vector2, flip: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://art/slide/pipe_mouth.svg")
	sprite.centered = false
	sprite.offset = Vector2(-70, -80)
	sprite.position = place
	sprite.rotation = PI / 2.0
	sprite.scale.x = flip
	sprite.z_index = -2
	add_child(sprite)


## Is this spot on top of a mouth, where one must not be put back down?
func on_mouth(spot: Vector2) -> bool:
	return _pipes.any(func(pipe: Dictionary) -> bool:
		return absf(spot.x - pipe.mouth.x) < NEAR + 16.0 and absf(spot.y - pipe.mouth.y) < 8.0)


## Is a mouth close by?
func near(spot: Vector2) -> bool:
	return _pipes.any(func(pipe: Dictionary) -> bool:
		return _open(pipe) and absf(spot.x - pipe.mouth.x) < 3.0 * T \
			and absf(spot.y - pipe.mouth.y - MOUTH_HIGH) < 30.0)


## Where one stands to be taken by a pipe.
func mouth_of(id: String) -> Vector2:
	for pipe in _pipes:
		if pipe.id == id:
			return pipe.mouth
	return Vector2.ZERO


func riding() -> bool:
	return not _current.is_empty()


func step(cat: Cat, delta: float) -> void:
	if riding():
		var slide: TreeSlide = _current.slide
		slide.step(cat, delta)
		if not slide.riding:
			_shoot(cat)
		return
	if not cat.is_on_floor() or cat.held or cat.riding or cat.state != Cat.Mood.PLAYING:
		return
	for pipe in _pipes:
		if _open(pipe) and absf(cat.position.x - pipe.mouth.x) < NEAR and absf(cat.position.y - pipe.mouth.y) < 8:
			_take(pipe, cat)
			return


func _open(pipe: Dictionary) -> bool:
	return not pipe.needs.is_valid() or pipe.needs.call()


## After a death, or when the clock runs out on the way.
func reset() -> void:
	if riding():
		var slide: TreeSlide = _current.slide
		slide.reset()
		slide.z_index = SEEN
		slide.modulate = DIM
		_body.collision_layer = _layer
	_current = {}


func _take(pipe: Dictionary, cat: Cat) -> void:
	_current = pipe
	var slide: TreeSlide = pipe.slide
	slide.z_index = 5    # over everything, to be followed
	slide.modulate = Color.WHITE
	slide.take(cat)
	# Nothing on the way is touched through the wall of the pipe.
	_body = cat
	_layer = cat.collision_layer
	cat.collision_layer = 0


func _shoot(cat: Cat) -> void:
	var slide: TreeSlide = _current.slide
	slide.z_index = SEEN
	slide.modulate = DIM
	cat.position = _current.out
	cat.collision_layer = _layer
	cat.reset_physics_interpolation()
	cat.launch(Vector2(SHOT * _current.way, 60.0), false)
	reached = _current.id
	_current = {}
