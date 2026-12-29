class_name BlackRiver
extends TrackRide
## The ride on a raft down the river under the mine of level 10, in the dark: the
## way back from the key. The track is the surface of the water. A gap in it is a
## boulder to hop, "=" is rock hanging from the roof and "~" a swarm of bats, both
## to duck under, and "V" a waterfall. It lies in a great cavern of the grid of
## the level, and draws the water and what is on it, across the whole cavern.

const SPEED := CartTrack.FALL_SPEED
const RAFT := 200.0                # its length
const ROCK_HIGH := 46.0            # a boulder, above the water
const ROOF := 5.0 * T              # over the water
const DEEP := Color(0.05, 0.2, 0.33, 0.94)
const FOAM := Color(0.5, 0.86, 1.0, 0.85)
const HANGING := Color(0.62, 0.55, 0.76)    # brighter than the rest: to be seen
const EDGE := Color("150f22")
const SHINE := Color(0.86, 0.95, 1.0, 0.9)

var _raft := Node2D.new()
var _water: Node2D
var _hanging: Node2D
var _darkness: Sprite2D
var _glints: Node2D
var _eye := 0.0          # the height the view follows, smoothed over a waterfall
var _wet := true         # was it on the water a moment ago?
var _kept := {}          # coins already handed to the level: not to be taken again
var _deck: Array[CollisionShape2D] = []    # solid once docked: the raft and its stern
var _west := 0.0         # the walls of the cavern, from this node's origin
var _east := 0.0


func _init(text: String) -> void:
	super(text, SPEED, 90.0, (text.length() - 3) * T)
	seat = 30.0


## The walls of the cavern, in the level: call once the node is placed.
func between(west: float, east: float) -> void:
	_west = west - position.x
	_east = east - position.x


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED    # for the rock of the roof
	super()
	_layer(-20, _draw_cavern)
	_layer(-2, _draw_rocks)
	_build_raft()
	_water = _layer(1, _draw_water)
	_hanging = _layer(3, _draw_hanging)
	_build_deck()
	_build_darkness()
	_glints = _layer(5, _draw_glints)
	_put(Vector2(cart.x, cart.y), 0.0)
	_light()


func board(who: Cat) -> void:
	_eye = track.height(cart.x)
	super(who)
	_light()


func view(half: Vector2) -> Vector2:
	_half_width = half.x
	return position + Vector2(cart.x + _lead, _eye - 150.0)


## At rest against the shore: the cat gets up, on a raft it can stand on.
func dock() -> void:
	release()
	_light()
	for shape in _deck:
		shape.set_deferred("disabled", false)


## The coins taken have been counted: they stay taken.
func bank() -> void:
	for coin in _coins:
		if not coin.visible:
			_kept[coin] = true
	coins_taken = 0


## Back to where it started, for another ride. Coins not banked hang there again.
func again() -> void:
	release()
	state = Run.WAITING
	coins_taken = 0
	_hurt = 0.0
	for shape in _deck:
		shape.set_deferred("disabled", true)
	cart.place(_start)
	for coin in _coins:
		coin.visible = not _kept.has(coin)
	_put(Vector2(cart.x, cart.y), 0.0)
	_light()


## Where it comes to rest, from this node's origin.
func stop_at() -> float:
	return _stop


# The dark only falls on the ride: it is larger than the screen, and would cover
# the mine above.
func _light() -> void:
	_darkness.visible = cat != null
	_glints.visible = cat != null


func _put(at: Vector2, tilt: float) -> void:
	var bob := sin(_time * 4.0) * 3.0 if cart.grounded else 0.0
	_raft.position = at + Vector2(0, -4 + bob).rotated(tilt)
	_raft.rotation = tilt
	if _darkness != null:    # the lantern lights more of what comes than of what has gone
		_darkness.position = at + Vector2(2.6 * T, -110)


func _animate(delta: float) -> void:
	if cat == null:
		return
	_eye = lerpf(_eye, track.height(cart.x), 1.0 - exp(-7.0 * delta))
	_water.queue_redraw()
	_hanging.queue_redraw()
	if cart.grounded and not _wet and cart.fall == 0.0:
		Sound.play("splash", -8)
	_wet = cart.grounded or cart.fall < 900.0    # only a long fall splashes


func _build_raft() -> void:
	var plank := Art.tex("mine/beam")
	for i in 2:
		var log := Sprite2D.new()
		log.texture = plank
		log.scale = Vector2((RAFT - 36.0 * i) / plank.get_width(), 26.0 / plank.get_height())
		log.position = Vector2(0, -11 + 18 * i)    # the upper one under the paws
		_raft.add_child(log)
	# A lantern on a pole at the stern.
	var pole := Line2D.new()
	pole.points = PackedVector2Array([Vector2(-RAFT / 2.0 + 16, 0), Vector2(-RAFT / 2.0 + 16, -104),
		Vector2(-RAFT / 2.0 + 44, -112)])
	pole.width = 9.0
	pole.default_color = Color("7a5a30")
	_raft.add_child(pole)
	var glow := Sprite2D.new()
	glow.texture = Art.tex("cave/glow")
	glow.scale = Vector2(0.9, 0.9)
	glow.modulate = Color(1.0, 0.82, 0.4, 0.8)
	glow.position = Vector2(-RAFT / 2.0 + 44, -88)
	_raft.add_child(glow)
	var lamp := Sprite2D.new()
	lamp.texture = Art.tex("mine/lamp")
	lamp.scale = Vector2.ONE * (44.0 / lamp.texture.get_height())
	lamp.position = glow.position
	_raft.add_child(lamp)
	_raft.z_index = -1
	add_child(_raft)


func _build_darkness() -> void:
	var colours := Gradient.new()
	colours.offsets = PackedFloat32Array([0.0, 0.17, 0.42, 1.0])
	var night := Color(0.02, 0.015, 0.06)
	colours.colors = PackedColorArray([Color(night, 0.0), Color(night, 0.0),
		Color(night, 0.8), Color(night, 0.92)])
	var texture := GradientTexture2D.new()
	texture.gradient = colours
	texture.width = 512
	texture.height = 512
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_darkness = Sprite2D.new()
	_darkness.texture = texture
	_darkness.scale = Vector2(6.8, 5.6)
	_darkness.z_index = 4
	add_child(_darkness)


# A floor on the raft where it stops, and a rail at its stern: the water drowns.
func _build_deck() -> void:
	var paws := track.height(_stop) - seat
	for body: StaticBody2D in [
			Cave._solid(Rect2(_stop - RAFT / 2.0, paws, RAFT, 20), true),
			Cave._solid(Rect2(_stop - RAFT / 2.0 - 20.0, paws - 2.0 * T, 20, 2.0 * T))]:
		var shape: CollisionShape2D = body.get_child(0)
		shape.disabled = true
		add_child(body)
		_deck.append(shape)


# The roof of the cavern, over the water where it starts.
func _roof(_x: float) -> float:
	return -ROOF


func _draw_cavern(node: Node2D) -> void:
	for i in _crystals().size():
		var place: Vector2 = _crystals()[i]
		var picture := _tex("cave/crystal_%d" % (1 + i % 4))
		var size := picture.get_size() * (84.0 / maxf(picture.get_width(), picture.get_height()))
		node.draw_set_transform(place, PI)
		node.draw_texture_rect(picture, Rect2(Vector2(-size.x / 2.0, -size.y + 12), size), false)
		node.draw_set_transform(Vector2.ZERO)


# Where crystals grow: under the roof, every few tiles.
func _crystals() -> Array[Vector2]:
	var places: Array[Vector2] = []
	var x := 2.0 * T
	var i := 0
	while x < track.end:
		places.append(Vector2(x, _roof(x) - 16.0))
		x += T * [5.0, 3.5, 6.0][i % 3]
		i += 1
	return places


# They shine through the dark, as do the tips of what hangs.
func _draw_glints(node: Node2D) -> void:
	var glow := _tex("cave/glow")
	for place in _crystals():
		node.draw_texture_rect(glow, Rect2(place + Vector2(-60, -24), Vector2(120, 120)), false,
			Color(0.55, 0.75, 1.0, 0.5))
	for beam in track.beams:
		var under := track.height(beam.x) - Cart.BEAM
		var x := beam.x + 48.0
		while x < beam.y + 1.0:
			node.draw_line(Vector2(x + 2, under - 24), Vector2(x, under - 5), SHINE, 3.0, true)
			x += 96.0


func _draw_water(node: Node2D) -> void:
	var step := T / 2.0
	var x := _west
	var bed := track.height(track.end) + 3.0 * T
	while x < _east:    # up to the shore
		var next := minf(x + step, _east)
		var from := Vector2(x, track.height(x + 0.5))
		var to := Vector2(next, track.height(next - 0.5))
		node.draw_polygon(PackedVector2Array([from, to, Vector2(to.x, bed), Vector2(from.x, bed)]),
			PackedColorArray([DEEP, DEEP, DEEP, DEEP]))
		node.draw_line(from, to, FOAM, 6.0)
		var ripple := from + Vector2(fposmod(_time * 80.0 + x * 1.7, step), 16 + fposmod(x, 23.0))
		node.draw_line(ripple, ripple + Vector2(24, 0), Color(0.7, 0.9, 1.0, 0.3), 4.0)
		x += step
	for edge in track.falls:    # the white water going over
		var high := track.height(edge.x - 1.0)
		var low := track.height(edge.x + 1.0)
		node.draw_rect(Rect2(edge.x - 14, high, 62, low - high + 10), Color(0.45, 0.78, 0.98, 0.8))
		for i in 7:
			var at := fposmod(_time * 1.6 + i * 0.29, 1.0)
			var streak := Vector2(edge.x - 8 + i * 9.0, lerpf(high, low - 46.0, at))
			node.draw_line(streak, streak + Vector2(0, 46), Color(1, 1, 1, 0.75), 5.0)
		for i in 5:
			var at := fposmod(_time * 2.2 + i * 0.41, 1.0)
			node.draw_circle(Vector2(edge.x - 6 + i * 16.0, low - 22.0 * at), 13.0 * (1.0 - at) + 3.0,
				Color(1, 1, 1, 0.8))


# Boulders in the gaps, standing out of the water.
func _draw_rocks(node: Node2D) -> void:
	var rocks: Array[Texture2D] = [_tex("mine/boulder_2"), _tex("mine/boulder_3"),
		_tex("mine/boulder_4")]
	for gap in track.gaps:
		var water := track.height(gap.x)
		var wide := gap.y - gap.x
		for i in 3:
			var picture := rocks[i]
			var across: float = wide * [0.55, 0.7, 0.45][i]
			var high := picture.get_height() * across / picture.get_width()
			var tall := minf(high, ROCK_HIGH + 40.0 - 8.0 * i)
			node.draw_texture_rect(picture, Rect2(gap.x + wide * float([0.0, 0.2, 0.55][i]),
				water + 40.0 - tall, across, tall), false, Color(0.8, 0.82, 0.95))


# Rock from the roof down to the height to duck under, and the bats.
func _draw_hanging(node: Node2D) -> void:
	var rock := _tex("mine/rock_center_01")
	for beam in track.beams:
		var under := track.height(beam.x) - Cart.BEAM
		var roof := _roof(beam.x) - 24.0
		var down := func(part: float) -> float: return lerpf(roof, under - 62.0, part)
		var body := PackedVector2Array([Vector2(beam.x - 70, roof), Vector2(beam.y + 62, roof),
			Vector2(beam.y + 14, down.call(0.3)), Vector2(beam.y + 34, down.call(0.55)),
			Vector2(beam.y + 4, down.call(1.0)), Vector2(beam.x - 4, down.call(1.0)),
			Vector2(beam.x - 30, down.call(0.7)), Vector2(beam.x - 12, down.call(0.4))])
		var uvs := PackedVector2Array()
		var colours := PackedColorArray()
		for point in body:
			uvs.append(point / 192.0)
			colours.append(HANGING.darkened(0.45) if point.y <= roof else HANGING)
		node.draw_polygon(body, colours, uvs, rock)
		var rim := body.slice(1)
		rim.append(body[0])
		node.draw_polyline(rim, EDGE, 6.0, true)
		var x := beam.x
		var i := 0
		while x < beam.y - 1.0:    # the stalagmites of the pack, upside down
			var wide := minf(96.0, beam.y - x)
			var picture := _tex("cave/rock_%d" % (1 + i % 3))
			var high := 100.0 - 6.0 * (i % 2)
			node.draw_set_transform(Vector2(x + wide / 2.0, under), PI)
			node.draw_texture_rect(picture, Rect2(-wide * 0.7, 0, wide * 1.4, high), false,
				Color(1.35, 1.3, 1.5))
			node.draw_set_transform(Vector2.ZERO)
			x += wide
			i += 1
	for swarm in track.ropes:
		var under := track.height(swarm.x) - Cart.BEAM
		var x := swarm.x + 30.0
		var i := 0
		while x < swarm.y:
			var frame := int(_time * 14.0 + i * 3) % 8
			var picture := _tex("cave/bat_00%d" % frame)
			var size := picture.get_size() * (104.0 / picture.get_width())
			var at := Vector2(x + sin(_time * 3.0 + i) * 14.0,
				under - size.y / 2.0 - 6.0 - 74.0 * (i % 3) + sin(_time * 7.0 + i * 2.0) * 6.0)
			node.draw_texture_rect(picture, Rect2(at - size / 2.0, size), false)
			x += 46.0
			i += 1
