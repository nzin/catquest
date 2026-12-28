class_name LogRide
extends TrackRide
## The ride on a log down the river of level 10. The track is the surface of the
## water, and a gap in it is a boulder to hop: nothing to duck under here. The water
## itself is drawn by the level.

const SPEED := 360.0
const LENGTH := 200.0    # of the log
const ROCK_HIGH := 46.0  # above the water

var _log: Sprite2D


func _init(text: String, start: float, stop: float) -> void:
	super(text, SPEED, start, stop)
	seat = 30.0


func _ready() -> void:
	super()
	_log = Sprite2D.new()
	_log.texture = Art.tex("jungle/log")
	var size := LENGTH / _log.texture.get_width()
	_log.scale = Vector2(size, size)
	_log.z_index = -1
	add_child(_log)
	_layer(-2, _draw_rocks)
	_put(Vector2(cart.x, cart.y), 0.0)


func _put(at: Vector2, tilt: float) -> void:
	var bob := sin(_time * 4.0) * 3.0 if cart.grounded else 0.0
	_log.position = at + Vector2(0, -6 + bob).rotated(tilt)
	_log.rotation = tilt


func _animate(_delta: float) -> void:
	if cat == null and _log != null:
		_put(Vector2(cart.x, cart.y), 0.0)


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
				water + 40.0 - tall, across, tall), false, Color(0.72, 0.76, 0.8))

