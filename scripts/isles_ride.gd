class_name IslesRide
extends TrackRide
## The cart between the two islands: it rolls down into the rock, under the sea,
## and up again, in the same world as the walking. It goes either way: going back
## it is the same ride in a mirror. It is the cart and its coins only; the tunnel
## and the rails are drawn by IslesTunnel.

const SPEED := 550.0
const SLOPE_CELLS := 12    # to go 6 tiles down, or up
## Between the two slopes: two gaps, a beam and hanging ropes.
const FLAT := "----__----====----~~~~----__----====----"
const LENGTH := SLOPE_CELLS * 2 + 40    # tiles from one station to the other
const STATION_CLEAR := 90.0    # in pixels below the ground

var way := 1.0             # 1: eastwards, -1: back
var body: Node2D           # the cart itself
var _wheels: Array[Sprite2D] = []
var _turned := 0.0


## The track in the order it is ridden. The last two cells are past the station.
static func text(toward: float) -> String:
	var flat := FLAT if toward > 0 else FLAT.reverse()
	return "\\".repeat(SLOPE_CELLS) + flat + "/".repeat(SLOPE_CELLS) + "--"


## `rails` and `tiles`, for another line: see level 12.
func _init(toward: float, rails := "", tiles := LENGTH) -> void:
	way = toward
	super(text(toward) if rails.is_empty() else rails, SPEED, 0.0, tiles * T)
	seat = 30.0
	scale.x = toward    # the track, the coins and the cart, mirrored


func _ready() -> void:
	# No coins hang at the stations, where the cat walks and could not take them.
	var places := track.coins()
	for i in places.size():
		if places[i].y < STATION_CLEAR:
			counted[i] = true
	super()
	body = CartRide.cart_picture()
	add_child(body)
	for i in [1, 2]:
		_wheels.append(body.get_child(i))
	body.position = Vector2(cart.x, cart.y)
	_park(true)


func board(who: Cat) -> void:
	super(who)
	_park(false)
	who.face(way > 0)


func release() -> void:
	super()
	_park(true)


## Where the camera should be while riding.
func view(half: Vector2) -> Vector2:
	var at := super(half)
	at.x = position.x + way * (at.x - position.x)
	return at


## A coin of the track, in the level.
func coin_at(i: int) -> Vector2:
	var place: Vector2 = track.coins()[i]
	return position + Vector2(way * place.x, place.y)


# Waiting, it stands behind the cat who walks by; ridden, in front of its legs.
func _park(parked: bool) -> void:
	body.z_index = -2 if parked else 2


func _place(delta: float) -> void:
	super(delta)
	if way < 0:
		cat.position.x = 2.0 * position.x - cat.position.x
		cat.rotation = -cat.rotation


func _put(at: Vector2, tilt: float) -> void:
	body.position = at
	body.rotation = tilt
	for wheel in _wheels:
		wheel.rotation = _turned / 20.0


func _animate(delta: float) -> void:
	if state == Run.ROLLING:
		_turned += cart.speed * delta
