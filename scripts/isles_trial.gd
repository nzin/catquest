extends Node2D
## The test of level 11, the Pirate Isles, not yet part of the game. Four islands,
## and to each thing of the pirates' one way only, to be found out:
## - the cutlass, up on the first island's hill: jump;
## - the ship's wheel, on the second island, behind a cliff: go through the gate,
##   walk out on the frozen lagoon, climb the lianas to the hut, take its cannon;
## - the spyglass, in a hut of the third island: up the lianas from the ledge;
## - the hook, on the third island too: only the cart goes there, under the sea,
##   and winter snows its tunnel in;
## - the anchor, by the port: freeze the drifting raft where it can be reached,
##   with the snowflake, in mid-jump.
## With all five, the ship in the port sails, and that is the end of the level.
##
## Lianas, huts and monkeys: in mid-air the cat catches the end of a liana, Space
## jumps off, Down lets go; touching a monkey loses. All of it is one world.
## make isles. R starts again.

signal drowned
signal finished_level

const T := Art.TILE
const VIEW_Y := 360.0

# Columns, in tiles, and heights in tiles above the ground.
const END := 134
const LAGOON := Vector2i(38, 45)    # from, to
const SEA := Vector2i(93, 100)
const STRAIT := Vector2i(61, 68)     # nothing goes over it: the cart goes under
## The land: from, to, height of its top. Between the runs that do not touch, water.
const LANDS := [
	# The first island: flat by the gate and the station, then a hill.
	[0, 22, 0], [22, 25, 1], [25, 28, 2], [28, 31, 3], [31, 34, 2], [34, 36, 1], [36, 38, 0],
	# The second: a cliff to the lagoon, then steps down to the east.
	[45, 49, 6], [49, 50, 5], [50, 51, 4], [51, 52, 3], [52, 58, 2], [58, 59, 1], [59, 61, 0],
	# The third: the other station, a hill and the shore.
	[68, 82, 0], [82, 84, 1], [84, 87, 2], [87, 89, 1], [89, 93, 0],
	# The port's island.
	[100, 104, 0], [104, 106, 1], [106, 110, 2], [110, 112, 1], [112, 116, 0],
]
## The lianas: column and height they are tied at, length, and when in the swing.
const LIANAS := [
	[43.0, 6.6, 4.0, 0.0], [40.8, 7.8, 4.0, 0.0],       # from the ice up to the first hut
	[83.0, 8.8, 3.8, 0.0], [79.8, 9.6, 3.8, PI],       # from the ledge up to the second
	[25.0, 10.6, 3.8, 0.0],                            # in the treetops, for fun
]
## The boughs they hang from: column and height of one end, then of the other.
const BOUGHS := [[39.4, 8.56, 44.2, 5.95], [78.4, 9.95, 84.4, 8.45],
	[11.0, 10.2, 31.4, 10.75]]    # the long one of the treetops
## The huts: their deck, from, to and height. The first is out of reach of the
## hill and its ledge.
const HUTS := [Vector3(35.8, 40.0, 4.4), Vector3(73.4, 77.6, 6.0)]
## The one cannon, on the first hut's deck: column, height, way, speed, lowest and
## highest aim. Every aim clears the cliff.
const CANNONS := [[39.4, 4.4, 1.0, 1400.0, 40.0, 55.0]]
## The monkeys: the stretch each walks, from, to and height.
const MONKEYS := [Vector3(53.4, 56.4, 2), Vector3(73.5, 77.0, 0), Vector3(112.4, 115.6, 0)]
## The treetops over the first island, for coins and fun, leading nowhere else:
## boards hung from the long bough (from, to, height), a swinging platform between
## them and a springboard. Its east end stays well short of the hut.
const HUNG := [Vector3(12.4, 14.4, 4.0), Vector3(20.8, 23.0, 6.0), Vector3(27.4, 29.6, 7.0)]
const SWINGING := {"kind": "swing", "anchor": {"x": 17.6, "y": 10.36}, "length": 5.3,
	"arc": 0.4, "period": 3.6, "phase": 0.0, "w": 2.0}
const BOUNCE := Vector2(22.3, 6.0)
const TREE_COINS := [Vector2(12.9, 4.6), Vector2(13.9, 4.6), Vector2(15.9, 6.3),
	Vector2(17.6, 5.9), Vector2(19.3, 6.3), Vector2(21.3, 6.6), Vector2(22.3, 8.2),
	Vector2(22.3, 9.4), Vector2(22.3, 10.6), Vector2(24.2, 7.0), Vector2(26.2, 7.2),
	Vector2(27.9, 7.6), Vector2(28.5, 8.3), Vector2(29.1, 7.6)]
const HANG := 48.0                  # from the cat's paws up to what it hangs by
const LEAP := Vector2(320, -760)    # off a liana, before the speed of its swing
const SPAWN := 2.5
const STEPS := [Vector3(4.0, 5.8, 1.2), Vector3(12.2, 14.0, 1.2)]    # from, to, height
const PLANKS := Vector3(6.6, 11.4, 2.4)
## Higher floors over the hills: from, to, height.
const LEDGES := [Vector3(29.0, 31.5, 4.5), Vector3(84.5, 86.5, 3.5), Vector3(107.0, 109.0, 3.5)]
const PORT := Vector2i(116, 121)    # the planks out to the ship
const SHIP_AT := 120.6             # its left end
const SAIL_SECONDS := 2.5          # from casting off to the end
const PORT_TOP := 0.22             # of the planks' picture: where one walks
const SHIP_HIGH := 620.0
const DECK := 44.0                 # where one stands aboard, above the planks
const HORIZON := 430.0             # of the sea, far off
# The sand's pictures, 256 px a side: how much of an edge one is left clear.
const SAND_INSET := 72.0
## Palm trees: column and height in tiles.
const PALMS := [Vector2(1.2, 3.6), Vector2(19.6, 4.2), Vector2(33.0, 3.4), Vector2(46.6, 3.6),
	Vector2(71.2, 4.2), Vector2(90.6, 3.6), Vector2(101.2, 4.0), Vector2(113.6, 3.8)]
const GATE := 9.0
const GATE_REACH := 2.1      # above that, one goes over the gate
const MOUTH := 15.5          # the station of the cart, on the first island
const EXIT := MOUTH + IslesRide.LENGTH    # and on the second
## What is to be found: picture, where, and its name.
const TREASURES := [
	["cutlass", Vector2(30.0, 5.3), "the cutlass"],            # first island, on the hill
	["wheel", Vector2(60.0, 1.0), "the ship's wheel"],         # second, past the monkey
	["spyglass", Vector2(74.6, 6.75), "the spyglass"],         # third, in the hut
	["hook", Vector2(70.2, 1.0), "the hook"],                  # third, by the cart's way
	["anchor", Vector2(108.0, 4.4), "the anchor"],             # by the port
]
const BLOSSOM := Vector2(90.5, 1.8)
const FLAKE := Vector2(94.5, 1.7)
const RAFT_WIDE := 2.0
const RAFT_TOP := -0.25
const RAFT_SPEED := 1.5      # tiles per second
const RAFT_EDGE := 0.3       # it turns this far from the shores

const BLEND_SECONDS := 0.8    # for the camera, from walking to riding and back
const DROWN_SECONDS := 0.8
const SAFE_SECONDS := 1.5     # after coming back, no monkey catches
const ROCK := Color(0.45, 0.6, 0.68)    # the mine's, gone blue and wet

var season := SeasonParts.SPRING
var cat: Cat
var riding := false
var ride: IslesRide           # parked at a station, or ridden
var raft: Raft
var found: Array[String] = []    # of TREASURES, their pictures' names
var sailing := 0.0              # seconds since the ship cast off
var lianas: Array[IslesLiana] = []
var swinging: CastleParts.Mover    # in the treetops
var bounce: CastleParts.Spring
var hanging: IslesLiana         # the one the cat hangs from
var monkeys: Array[IslesMonkey] = []
var cannons: Array[CastleParts.Cannon] = []
var coins := 0
var deaths := 0
var done := false

var _shade := 0.0            # 0 spring, 1 winter: of the pictures
var _checkpoint: Vector2
var _sunk := 0.0             # seconds left under the water, or caught
var _caught := false         # by a monkey
var _shot := false           # out of the cannon: it catches at nothing
var _checkpoint_season := SeasonParts.SPRING    # the season it was then
var _safe := 0.0             # seconds left that no monkey catches
var _grip := 0.0             # how far down its liana the cat hangs
var _left: IslesLiana        # the one just let go of
var _left_for := 0.0         # seconds it cannot be caught again
var _last_x := 0.0           # to see the gate being crossed
var _lead := 0.0             # the view looks ahead over the sea
var _view_y := VIEW_Y        # follows up and down, when walking or flying
var _view_target := VIEW_Y
var _blend := 0.0            # 0 the walking view, 1 the riding one
var _ride_view := Vector2.ZERO
var _taken := {}             # where the ride's coins have been had
var _time := 0.0

var _camera: Camera2D
var _ice: SeasonParts.Ice
var _drops: Array[SeasonParts.Drop] = []
var _treasures: Array[Node2D] = []
var _icons: Array[TextureRect] = []
var _ship: Sprite2D
var _soil_art := {}              # the sand's pictures, by name
var _fleet: Array[Sprite2D] = []  # sailing by, far out
var _flash := ""                  # said for a moment
var _flash_left := 0.0
var _winter: Array[CanvasItem] = []    # fade in with winter
var _greenery: Array[CanvasItem] = []  # tinted by it
var _spring_hills: Array[CanvasItem] = []
var _gate: Node2D
var _gate_icons: Array[Node2D] = []    # for spring, for winter
var _waves: Node2D
var _status: Label
var _message: Label


func _ready() -> void:
	process_physics_priority = 10    # after the cat and the cart have moved
	_build_backdrop()
	_build_water()
	_build_ground()
	_build_decor()
	_build_gate()
	_build_tunnel()
	_build_mouth(MOUTH, 1.0)
	_build_mouth(EXIT, -1.0)
	_build_jungle()
	_build_treetops()
	_build_cannons()
	_build_port()
	_build_monkeys()
	_build_things()

	cat = load("res://scenes/Cat.tscn").instantiate()
	cat.sleep_seconds = 0.0
	_checkpoint = _at(SPAWN, 0.0)
	cat.position = _checkpoint
	add_child(cat)
	_last_x = cat.position.x
	_park(1.0)

	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(_camera)
	_follow(0.0)
	_camera.reset_physics_interpolation()

	_build_hud()
	set_season(SeasonParts.SPRING)
	Sound.start_music("music")


## One season for the whole archipelago.
func set_season(now: int) -> void:
	season = now
	_ice.set_season(season)
	raft.set_season(season)
	for drop in _drops:
		drop.set_season(season)
	_gate.queue_redraw()
	# The gate shows what it would bring.
	for i in 2:
		_gate_icons[i].visible = i != season


func _physics_process(delta: float) -> void:
	_time += delta
	if Input.is_action_just_pressed("pause"):
		get_tree().quit()
		return
	if Input.is_action_just_pressed("new_level") \
			or (done and Input.is_action_just_pressed("next_level")):
		get_tree().reload_current_scene()
		return

	_flash_left -= delta
	for liana in lianas:
		liana.step(delta)
	for monkey in monkeys:
		monkey.step(delta)
	for ship in _fleet:
		ship.position.x = fposmod(ship.position.x + float(ship.get_meta("speed")) * delta, 2600.0)
	if sailing > 0.0:
		_sail(delta)
	elif not riding:
		if _sunk > 0:
			_sunk -= delta
			if _sunk <= 0:
				_come_back()
		else:
			_step_land(delta)
	else:
		raft.step(cat, SeasonParts.body_of(cat), delta)
	_step_seasons(delta)
	_follow(delta)
	_waves.queue_redraw()
	_show_texts()


func _step_land(delta: float) -> void:
	_cross_gate()
	var box := SeasonParts.body_of(cat)
	for drop in _drops:
		drop.step(box, delta)
	_ice.step(box, delta)
	raft.step(cat, box, delta)
	_safe -= delta
	bounce.step(cat, delta)
	_work_lianas(delta)
	_take_treasures()
	_work_cannons(delta)
	_remember()
	_board()
	for monkey in monkeys:
		if _safe <= 0 and cat.state == Cat.Mood.PLAYING and monkey.touches(SeasonParts.body_of(cat)):
			_lose_to(monkey)
			return
	if cat.position.y > Art.GROUND_Y + 60:
		cat.hold(cat.position)
		_sunk = DROWN_SECONDS
		deaths += 1
		Sound.play("splash")
		Sound.cry(-4)
		drowned.emit()
		return
	_use_cart()


# Through the gate, from either side, the season turns.
func _cross_gate() -> void:
	var line := GATE * T
	var crossed := (_last_x - line) * (cat.position.x - line) < 0.0 \
		or (cat.position.x == line and _last_x != line)
	_last_x = cat.position.x
	if crossed and cat.position.y > Art.surface_y(GATE_REACH):
		set_season(1 - season)
		Sound.play("gate", -4)


func _take_treasures() -> void:
	for i in _treasures.size():
		var treasure := _treasures[i]
		if not treasure.visible:
			continue
		var home: float = treasure.get_meta("home")
		treasure.position.y = home + sin(_time * 3.0 + i) * 6.0
		if cat.position.distance_to(treasure.position + Vector2(0, 40)) <= 75:
			treasure.visible = false
			found.append(TREASURES[i][0])
			_icons[i].modulate = Color.WHITE
			var left := TREASURES.size() - found.size()
			_flash = "You found %s!  %s" % [TREASURES[i][2],
				"%d more to find." % left if left > 0 else "That is all: to the ship!"]
			_flash_left = 3.0
			Sound.play("key")


## The names of what is still to be found.
func _missing() -> Array:
	return TREASURES.filter(func(treasure: Array) -> bool: return treasure[0] not in found) \
		.map(func(treasure: Array) -> String: return treasure[2])


# At the end of the planks, with everything: aboard, and away.
func _board() -> void:
	if found.size() < TREASURES.size() or cat.position.x < (PORT.y - 0.6) * T \
			or not cat.is_on_floor() or cat.state != Cat.Mood.PLAYING:
		return
	sailing = 0.001
	cat.ride()
	Sound.play("gate")


func _sail(delta: float) -> void:
	if sailing == 0.0:
		return
	var before := sailing
	sailing += delta
	# Slowly at first, then easing off well before the end of the world.
	if sailing < 6.0:
		_ship.position.x += minf(sailing * 90.0, 170.0) * delta
	cat.position = _ship.position + Vector2(_ship.texture.get_width() * _ship.scale.x * 0.5,
		SHIP_HIGH * 0.72 + sin(_time * 2.2) * 3.0)
	if before < SAIL_SECONDS and sailing >= SAIL_SECONDS:
		done = true
		Sound.victory()
		finished_level.emit()


# Under their huts' roofs the cannons never freeze.
func _work_cannons(delta: float) -> void:
	for cannon in cannons:
		var empty := cannon.loaded == null
		# Only a cat on its paws gets in: a shot is not caught on the way.
		if empty and not cat.is_on_floor():
			continue
		cannon.step(cat, delta)
		if not empty and cannon.loaded == null:
			_shot = true


# Hanging: Space jumps off, further when the swing goes that way, and Down lets
# go. In the air: a liana within reach is caught.
func _work_lianas(delta: float) -> void:
	_left_for -= delta
	if hanging != null:
		var way := Input.get_axis("move_left", "move_right")
		var swing := hanging.velocity()
		var toward := signf(way) if way != 0 else (1.0 if swing.x >= 0 else -1.0)
		_grip = move_toward(_grip, hanging.length, 260.0 * delta)
		_cling(toward > 0)
		if Input.is_action_just_pressed("jump"):
			_let_go(Vector2(toward * LEAP.x + swing.x * 0.6, LEAP.y + minf(swing.y, 0.0) * 0.3))
			Sound.play("jump")
		elif Input.is_action_just_pressed("move_down"):
			_let_go(Vector2.ZERO)
		return
	if cat.is_on_floor():
		_left = null
		_shot = false
		return
	if _shot or cat.held or cat.state != Cat.Mood.PLAYING:
		return
	var hands := cat.position + Vector2(0, -HANG)
	for liana in lianas:
		if liana == _left and _left_for > 0:
			continue
		var grip := liana.grip_at(hands)
		if grip >= 0:
			hanging = liana
			_grip = grip
			_cling(cat.velocity.x >= 0)
			Sound.play("lever", -12)
			return


# By its front paws on the rope, its feet hanging HANG below.
func _cling(right: bool) -> void:
	var paws := hanging.at(_grip)
	cat.cling(paws, paws + Vector2(0, HANG), hanging.rotation, right)


func _let_go(speed: Vector2) -> void:
	_left = hanging
	_left_for = 0.5
	hanging = null
	cat.launch(speed, speed.x != 0)


# The last firm floor away from the monkeys is where to come back to: not the ice,
# nor the raft.
func _remember() -> void:
	if not cat.is_on_floor() or cat.held:
		return
	var column := floori(cat.position.x / T)
	if height_at(column) == LevelPlan.GAP and cat.position.y > Art.GROUND_Y - 40:
		return
	if monkeys.any(func(monkey: IslesMonkey) -> bool: return monkey.guards(cat.position)):
		return
	_checkpoint = cat.position
	_checkpoint_season = season


func _lose_to(monkey: IslesMonkey) -> void:
	hanging = null
	cat.fly(cat.position)
	monkey.gloat(cat.position.x)
	_caught = true
	_sunk = DROWN_SECONDS
	deaths += 1
	Sound.cry(-2)


## The cart is here, within reach: the column of its station, or 0.
func at_mouth() -> float:
	var column := MOUTH if ride.way > 0 else EXIT
	if cat.is_on_floor() and absf(cat.position.x - column * T) < 70 \
			and absf(cat.position.y - Art.GROUND_Y) < 6:
		return column
	return 0.0


func _use_cart() -> void:
	if at_mouth() == 0.0 or season == SeasonParts.WINTER or cat.state != Cat.Mood.PLAYING \
			or not Input.is_action_just_pressed("use"):
		return
	riding = true
	Sound.play("lever")
	ride.board(cat)


# The cart at a station, waiting to go the other way.
func _park(way: float) -> void:
	if ride != null:
		ride.queue_free()
	ride = IslesRide.new(way)
	ride.position = _at(MOUTH if way > 0 else EXIT, 0.0)
	for i in ride.track.coins().size():
		if _taken.has(Vector2i(ride.coin_at(i))):
			ride.counted[i] = true
	ride.finished.connect(_arrive, CONNECT_DEFERRED)
	add_child(ride)


func _arrive() -> void:
	coins += ride.coins_taken
	ride.bank()
	for i: int in ride.counted:
		_taken[Vector2i(ride.coin_at(i))] = true
	ride.release()
	cat.unride()
	riding = false
	_stand(EXIT if ride.way > 0 else MOUTH)
	_park(-ride.way)


# Puts the cat down on the ground of an island.
func _stand(column: float) -> void:
	_checkpoint = _at(column, 0.0)
	_checkpoint_season = season
	cat.respawn(_checkpoint, false)
	_last_x = cat.position.x
	_view_y = VIEW_Y
	_view_target = VIEW_Y


## On the second island, with the cart there: for tools/isles.gd.
func start_east() -> void:
	_stand(EXIT)
	_park(-1.0)
	_follow(0.0)
	_camera.reset_physics_interpolation()


# Back where the cat last stood, in the season it was then: so there is always the
# way it came.
func _come_back() -> void:
	set_season(_checkpoint_season)
	cat.respawn(_checkpoint)
	hanging = null
	_caught = false
	_safe = SAFE_SECONDS
	for cannon in cannons:
		cannon.reset()
	for monkey in monkeys:
		monkey.reset()
	_last_x = cat.position.x
	_view_y = minf(VIEW_Y, _checkpoint.y - 80.0)
	_view_target = _view_y
	_camera.reset_physics_interpolation()


func _step_seasons(delta: float) -> void:
	_shade = move_toward(_shade, float(season), delta / SeasonParts.FADE_SECONDS)
	for item in _winter:
		item.modulate.a = _shade
	for item in _greenery:
		item.modulate = Color.WHITE.lerp(Color(0.72, 0.86, 1.0), _shade)
	# Multiplied, the pinks turn to lavender.
	for item in _spring_hills:
		item.modulate = Color.WHITE.lerp(Color(0.74, 0.9, 1.0), _shade)
	# Under the snow, the waiting cart is not seen.
	if not riding:
		ride.body.modulate.a = 1.0 - _shade


func _follow(delta: float) -> void:
	var half := get_viewport_rect().size / 2.0
	var column := cat.position.x / T
	var ahead := 2.5 * T if not riding and column > BLOSSOM.x - 1.0 and column < SEA.y else 0.0
	_lead = ahead if delta == 0 else lerpf(_lead, ahead, 1.0 - exp(-3.0 * delta))
	if not riding:
		if hanging != null:    # the bough above stays in sight
			_view_target = minf(VIEW_Y, cat.position.y - 80.0)
		# Up to the floor the cat stands on; a flight or a long fall pulls it along.
		if cat.is_on_floor() and not cat.held:
			_view_target = minf(VIEW_Y, cat.position.y - 80.0)
		_view_y = _view_target if delta == 0 else lerpf(_view_y, _view_target, 1.0 - exp(-6.0 * delta))
		_view_y = minf(VIEW_Y, clampf(_view_y, cat.position.y - 240.0, cat.position.y + 220.0))
	var walking := Vector2(clampf(cat.position.x + _lead, half.x, END * T - half.x), _view_y)

	# Riding, the view follows the cart down and up; it eases from one to the other.
	var rolling := riding and ride.state == TrackRide.Run.ROLLING
	if rolling:
		_ride_view = ride.view(half)
	_blend = move_toward(_blend, 1.0 if rolling else 0.0, delta / BLEND_SECONDS)
	_camera.position = walking.lerp(_ride_view, smoothstep(0.0, 1.0, _blend))
	_camera.force_update_scroll()


static func _at(column: float, height: float) -> Vector2:
	return Vector2(column * T, Art.surface_y(height))


# The islands.

func _build_backdrop() -> void:
	Background.build(self, true)
	# No hills and no islands in the air: the sea goes to the horizon.
	for layer in get_children():
		if layer is Parallax2D and layer.z_index in [-104, -102, -101]:
			remove_child(layer)
			layer.free()
	var sky := CanvasLayer.new()
	sky.layer = -9
	var winter_sky := TextureRect.new()
	winter_sky.texture = Art.tex("season/sky")
	winter_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	winter_sky.stretch_mode = TextureRect.STRETCH_SCALE
	winter_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.add_child(winter_sky)
	add_child(sky)
	_winter.append(winter_sky)

	var sea := Parallax2D.new()
	sea.scroll_scale = Vector2(0.15, 0.35)
	sea.repeat_size = Vector2(2600, 0)
	sea.repeat_times = 4
	sea.z_index = -100
	add_child(sea)
	var water := Node2D.new()
	water.draw.connect(func() -> void:
		var near := Color("2b7fbd")
		var far := Color("6fc3e8")
		water.draw_polygon([Vector2(0, HORIZON), Vector2(2600, HORIZON), Vector2(2600, 1700),
			Vector2(0, 1700)], [far, far, near, near])
		water.draw_rect(Rect2(0, HORIZON, 2600, 3), Color(1, 1, 1, 0.7))
		var random := RandomNumberGenerator.new()
		random.seed = 11
		for i in 110:    # glints, longer nearer
			var down := random.randf()
			var at := Vector2(random.randf_range(0, 2540), HORIZON + 10 + down * down * 300)
			water.draw_rect(Rect2(at, Vector2(12 + down * 44, 3)), Color(1, 1, 1, 0.3)))
	sea.add_child(water)
	# Column, size, picture, way.
	for data: Array in [[380.0, 0.55, "ship_far", 1.0], [1250.0, 0.3, "ship_far_black", -1.0],
			[2050.0, 0.42, "ship_far", -1.0]]:
		var ship := Sprite2D.new()
		ship.texture = Art.tex("pirate/" + data[2])
		ship.scale = Vector2.ONE * data[1]
		ship.flip_h = data[3] > 0
		ship.position = Vector2(data[0], HORIZON + 40 * data[1] - ship.texture.get_height() * data[1] * 0.4)
		ship.set_meta("speed", 14.0 * data[1] * data[3])
		sea.add_child(ship)
		_fleet.append(ship)
	_greenery.append(sea)


func _build_water() -> void:
	var plan := LevelPlan.new()
	for column in END:
		plan.ground.append(LevelPlan.GAP if height_at(column) == LevelPlan.GAP else 0)
	LevelBuilder._build_water(self, plan, true)
	_waves = Node2D.new()
	_waves.z_index = -13
	_waves.draw.connect(_draw_waves)
	add_child(_waves)

	_ice = SeasonParts.Ice.new(LAGOON.x, LAGOON.y)
	add_child(_ice)

	var rock := Node2D.new()
	rock.z_index = -12    # behind the soil of the islands, in front of the water
	var picture := Art.tex("mine/rock_center_01")
	rock.draw.connect(func() -> void:
		for i in END + 14:
			for row in 8:
				rock.draw_texture_rect(picture, Rect2((i - 7) * T, 866 + row * T, T, T),
					false, ROCK))
	add_child(rock)


# The open sea is never still: that is why it does not freeze.
func _draw_waves() -> void:
	for stretch: Vector2i in [SEA, STRAIT, Vector2i(PORT.x, END)]:
		var from := stretch.x * T
		var wide := (stretch.y - stretch.x) * T
		for row in 3:
			var x := from + fposmod(_time * (50.0 + 25.0 * row) + row * 70.0, 160.0) - 160.0
			while x < from + wide:
				var middle := x + 40.0
				if middle > from + 30 and middle < from + wide - 30:
					var y := Art.GROUND_Y + 58.0 + row * 26.0 + sin(_time * 3.0 + x * 0.02) * 6.0
					_waves.draw_arc(Vector2(middle, y + 18), 30, PI * 1.2, PI * 1.8, 12,
						Color(1, 1, 1, 0.85 - 0.2 * row), 5.0, true)
				x += 160.0


## The height of the land at a column, or LevelPlan.GAP over water and outside.
static func height_at(column: int) -> int:
	for land: Array in LANDS:
		if column >= land[0] and column < land[1]:
			return land[2]
	return LevelPlan.GAP


# Sand, grass on the hills, and two layers of stones down below the sea's level.
func _draw_soil(soil: Node2D) -> void:
	for column in END:
		var height := height_at(column)
		if height == LevelPlan.GAP:
			continue
		var x := column * T
		var y := Art.surface_y(height)
		# How many rows of each side show, above the land beside.
		var left := _side(column, -1)
		var right := _side(column, 1)
		for row in range(1, height + 4):
			var edge_left := row < left
			var edge_right := row < right
			var name := "fill"
			if edge_left or edge_right:
				name = "sand_%s_edge" % ("left" if edge_left else "right")
			elif row == height + 1:
				name = "stone_to_sand_fill_variation_01"
			elif row > height + 1:
				name = "stone_fill_variation_0%d" % (1 + (column + row) % 2)
			_piece(soil, name, x, y - 32 + row * T,
				SAND_INSET if edge_left else 0.0, SAND_INSET if edge_right else 0.0)
			# The tiles sit a third of a row high: the last of a side goes down to
			# where the land beside begins.
			var on_left := left > 0 and row == left
			var on_right := right > 0 and row == right
			if on_left or on_right:
				_piece(soil, "sand_%s_edge" % ("left" if on_left else "right"), x, y - 32 + row * T,
					SAND_INSET if on_left else 0.0, SAND_INSET if on_right else 0.0, 0.0, 32.0)

		var cut_left := SAND_INSET if left > 0 else 0.0
		var cut_right := SAND_INSET if right > 0 else 0.0
		if left > 0 or right > 0:
			_piece(soil, "sand_outer_top_%s_sharp" % ("left" if left > 0 else "right"), x, y - 32,
				cut_left, cut_right)
		else:
			_piece(soil, "sand_top", x, y - 32)
		# Grass, up the hills.
		if height == 0:
			continue
		if left > 0:
			_cap(soil, "island_end_left_sand", x, y - 24, cut_left, false)
		elif right > 0:
			_cap(soil, "island_end_right_sand", x, y - 24, cut_right, true)
		else:
			_piece(soil, "sand_top_variation_0%d" % (1 + column % 2), x, y - 24)


# How many rows down a side of a column of land shows.
static func _side(column: int, way: int) -> int:
	var beside := column + way
	if beside < 0 or beside >= END:
		return 0
	var there := height_at(beside)
	var here := height_at(column)
	return here + 4 if there == LevelPlan.GAP else maxi(0, here - there)


# A tile of the ground, a column wide. `left` and `right` of its picture are clear
# at an edge: cut off, so that the sand reaches the side of the column.
func _piece(soil: Node2D, name: String, x: float, top: float, left := 0.0, right := 0.0,
		skip := 0.0, high := T * 1.0) -> void:
	var from := skip * T / 256.0
	var shown := minf(high, T - from)
	soil.draw_texture_rect_region(_soil_art[name], Rect2(x, top + from, T, shown),
		Rect2(left, skip, 256.0 - left - right, shown * 256.0 / T))


# The grass at the end of a hill, over the corner and hanging a little past it.
func _cap(soil: Node2D, name: String, x: float, top: float, inset: float, on_right: bool) -> void:
	var scale := T / (256.0 - inset)
	var from := x if on_right else x - inset * scale
	soil.draw_texture_rect_region(_soil_art[name], Rect2(from, top, 256.0 * scale, 150.0 * T / 256.0),
		Rect2(0, 0, 256, 150))


func _build_ground() -> void:
	# Grassy earth, and the snow of winter that fades in over it.
	# Held on to: a picture drawn and then dropped comes out white.
	for name: String in ["sand_top", "sand_top_variation_01", "sand_top_variation_02", "fill",
			"sand_left_edge", "sand_right_edge", "sand_outer_top_left_sharp",
			"sand_outer_top_right_sharp", "island_end_left_sand", "island_end_right_sand",
			"stone_to_sand_fill_variation_01", "stone_fill_variation_01",
			"stone_fill_variation_02"]:
		_soil_art[name] = Art.tex("pirate/sand/" + name)
	var soil := Node2D.new()
	soil.z_index = -10
	soil.draw.connect(_draw_soil.bind(soil))
	add_child(soil)
	# In winter, snow on the sand: the season's tiles, their brown earth left out.
	var only_snow := Shader.new()
	only_snow.code = "shader_type canvas_item;\nvoid fragment() { if (COLOR.r > COLOR.b * 1.25) { COLOR.a = 0.0; } }"
	var snow := ShaderMaterial.new()
	snow.shader = only_snow
	var winter := Node2D.new()
	for column in END:
		var height := height_at(column)
		if height == LevelPlan.GAP:
			continue
		var top := "block-top-with-platform-horizontal-repeating"
		if _side(column, -1) > 0:
			top = "block-outer-corner-with-platform-top-left"
		elif _side(column, 1) > 0:
			top = "block-outer-corner-with-platform-top-right"
		var cap := Sprite2D.new()
		cap.texture = Art.tex("season/tiles/" + top)
		cap.region_enabled = true
		cap.region_rect = Rect2(0, 0, 256, 200)    # down to the tips of the icicles
		cap.centered = false
		cap.position = Vector2(column * T, Art.surface_y(height) - 22)
		cap.scale = Vector2(Art.TILE_SCALE, Art.TILE_SCALE)
		cap.z_index = -9
		cap.material = snow
		winter.add_child(cap)
	add_child(winter)
	_winter.append(winter)

	for land: Array in LANDS:
		add_child(CastleParts.box(Rect2(land[0] * T, Art.surface_y(land[2]),
			(land[1] - land[0]) * T, (land[2] + 3) * T), false))
	for x in [0, END]:    # invisible walls at both ends
		add_child(CastleParts.box(Rect2(x * T - 10, -2400, 20, 3800), false))

	# The way over the gate.
	for floor_at: Vector3 in STEPS + [PLANKS] + LEDGES:
		var rect := Rect2(floor_at.x * T, Art.surface_y(floor_at.z), (floor_at.y - floor_at.x) * T, 20)
		var boards := JungleParts.planks(rect.size.x)
		boards.position = rect.position
		boards.z_index = -4
		add_child(boards)
		var body := CastleParts.box(rect, true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)


func _build_decor() -> void:
	# Behind, smaller and in shade: column, picture, size.
	var far := [[4, "palm_2", 0.45], [19, "rock_head", 0.4], [24, "palm_1", 0.6], [27, "crown_dark", 0.7],
		[30, "palm_2", 0.7], [33, "stone_face", 0.45], [46, "crown_dark", 0.6], [49, "palm_1", 0.55],
		[53, "crown_bright", 0.75], [56, "palm_2", 0.5], [72, "palm_1", 0.6],
		[77, "crown_dark", 0.6], [83, "palm_2", 0.6], [86, "crown_bright", 0.7], [91, "rock_head", 0.35],
		[103, "palm_1", 0.55], [108, "crown_dark", 0.75], [112, "palm_2", 0.6]]
	for thing: Array in far:
		_plant("jungle/" + thing[1], thing[0] + 0.5, thing[2], -14, Color(0.6, 0.72, 0.8))
	# In front, on the ground.
	var near := [[1, "palm_1", 0.55, -12], [3, "bush", 0.45, -3], [11, "flower_1", 0.4, -3],
		[13, "palm_2", 0.5, -12], [23, "bush_2", 0.45, -3], [29, "palm_1", 0.55, -12],
		[32, "flower_2", 0.45, -3], [35, "rock_3", 0.5, -3], [47, "bush", 0.4, -3],
		[54, "palm_2", 0.6, -12], [56, "flower_3", 0.4, -3], [69, "palm_2", 0.5, -12], [74, "bush_2", 0.4, -3],
		[82, "bush", 0.45, -3], [85, "palm_1", 0.6, -12], [89, "rock_4", 0.5, -3],
		[101, "palm_2", 0.5, -12], [105, "flower_1", 0.4, -3], [112, "stone_face", 0.45, -11]]
	for thing: Array in near:
		_plant("jungle/" + thing[1], thing[0] + 0.5, thing[2], thing[3], Color.WHITE)
	for thing: Array in [[1, "wheel_old", 0.4], [6, "rum", 0.4], [36, "anchor_old", 0.5],
			[58, "rum", 0.4], [70, "anchor_old", 0.4], [91, "wheel_old", 0.4], [103, "rum", 0.4],
			[114, "anchor_old", 0.45]]:
		_plant("pirate/" + thing[1], thing[0] + 0.5, thing[2], -3, Color.WHITE)
	for palm: Vector2 in PALMS:
		_palm(palm.x, palm.y)
	for spot: Vector2 in [Vector2(0.4, 0.0), Vector2(26.0, 2.0), Vector2(45.5, 6.0),
			Vector2(110.6, 1.0)]:
		_flag(_at(spot.x, spot.y))


# A trunk with two crowns of leaves; its foot on the ground.
func _palm(column: float, tall: float) -> void:
	var foot := _at(column, height_at(floori(column))) + Vector2(0, 10)
	var trunk := Sprite2D.new()
	trunk.texture = Art.tex("jungle/trunk_1")
	var size := tall * T / trunk.texture.get_height()
	trunk.centered = false
	trunk.scale = Vector2(size, size)
	trunk.position = foot - Vector2(104.0, trunk.texture.get_height()) * size
	trunk.z_index = -13
	add_child(trunk)
	_greenery.append(trunk)
	# The top of the trunk is off to the left of its foot.
	var head := Vector2(trunk.position.x + 64.0 * size, trunk.position.y + 14.0)
	for part: Array in [["palm_2", Vector2(-58, 4), 0.42, true], ["palm_1", Vector2(52, -2), 0.46, false],
			["palm_1", Vector2(-4, -26), 0.38, true]]:
		var leaves := Sprite2D.new()
		leaves.texture = Art.tex("jungle/" + part[0])
		leaves.position = head + part[1]
		leaves.scale = Vector2.ONE * float(part[2])
		leaves.flip_h = part[3]
		leaves.z_index = -12
		add_child(leaves)
		_greenery.append(leaves)


func _build_monkeys() -> void:
	for stretch: Vector3 in MONKEYS:
		var monkey := IslesMonkey.new(stretch.x * T, stretch.y * T, Art.surface_y(stretch.z))
		monkey.z_index = -1
		add_child(monkey)
		monkeys.append(monkey)


# A pole with the skull and bones.
func _flag(foot: Vector2) -> void:
	var pole := Node2D.new()
	pole.position = foot
	pole.z_index = -5
	pole.draw.connect(func() -> void:
		pole.draw_rect(Rect2(-6, -170, 12, 176), Color("241407"))
		pole.draw_rect(Rect2(-3, -167, 6, 172), Color("8a5a2b"))
		pole.draw_circle(Vector2(0, -173), 8, Color("f2c230")))
	var flag := Sprite2D.new()
	flag.texture = Art.tex("pirate/flag")
	flag.centered = false
	flag.position = Vector2(2, -166)
	flag.scale = Vector2(0.45, 0.45)
	pole.add_child(flag)
	add_child(pole)


func _plant(path: String, column: float, size: float, z: int, shade: Color) -> void:
	var height := height_at(floori(column))
	var sprite := Art.standing(path, _at(column, height) + Vector2(0, 6), size, z)
	sprite.self_modulate = shade
	add_child(sprite)
	_greenery.append(sprite)


# The playground up in the trees: two trunks bear its bough, boards hang from it
# on ropes, one platform swings, and a springboard throws one up to the coins.
func _build_treetops() -> void:
	var bough: Array = BOUGHS.back()
	for end in [0, 2]:
		var trunk := Sprite2D.new()
		trunk.texture = Art.tex("jungle/trunk_2")
		var high: float = (bough[end + 1] + 0.2) * T
		trunk.position = Vector2(bough[end] * T, Art.GROUND_Y + 10 - high / 2.0)
		trunk.scale = Vector2(0.5, high / trunk.texture.get_height())
		trunk.z_index = -14
		add_child(trunk)
		_greenery.append(trunk)
	for data: Vector3 in HUNG:
		var wide := (data.y - data.x) * T
		var at := _at(data.x, data.z)
		var tops := []
		for x: float in [data.x, data.y]:
			tops.append(Art.surface_y(remap(x, bough[0], bough[2], bough[1], bough[3])))
		add_child(IslesTreetops.Hung.new(at, wide, tops[0], tops[1]))
		var body := CastleParts.box(Rect2(at.x, at.y, wide, 20), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)
	swinging = CastleParts.Mover.new(SWINGING)
	add_child(swinging)
	bounce = CastleParts.Spring.new({"x": BOUNCE.x, "h": BOUNCE.y, "kind": "up"})
	add_child(bounce)


# The boughs with their lianas, and the huts.
func _build_jungle() -> void:
	for data: Array in BOUGHS:
		var bough := IslesTreetops.Bough.new(_at(data[0], data[1]), _at(data[2], data[3]))
		add_child(bough)
		_greenery.append(bough)
	for i in HUTS.size():
		var data: Vector3 = HUTS[i]
		var wide := (data.y - data.x) * T
		var hut := IslesTreetops.Hut.new(_at(data.x, data.z), wide, Art.GROUND_Y + 90, 4.2 * T,
			["window_round", "window_square"][i])
		add_child(hut)
		_greenery.append(hut)
		var body := CastleParts.box(Rect2(data.x * T, Art.surface_y(data.z), wide, 20), true)
		body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(body)
	for data: Array in LIANAS:
		var liana := IslesLiana.new(_at(data[0], data[1]), data[2] * T, data[3])
		liana.z_index = -6
		add_child(liana)
		lianas.append(liana)
		_greenery.append(liana)


func _build_cannons() -> void:
	for data: Array in CANNONS:
		var cannon := CastleParts.Cannon.new()
		cannon.folder = "jungle"
		cannon.position = _at(data[0], data[1])
		cannon.dir = data[2]
		cannon.speed = data[3]
		cannon.low = data[4]
		cannon.high = data[5]
		add_child(cannon)
		cannons.append(cannon)


# Planks on posts out over the water, the ship at their end, and till everything
# is found nothing past them.
func _build_port() -> void:
	var texture := Art.tex("pirate/port")
	var long := (PORT.y - PORT.x) * T
	var planks := Sprite2D.new()
	planks.texture = texture
	planks.centered = false
	planks.scale = Vector2.ONE * (long / texture.get_width())
	planks.position = Vector2(PORT.x * T, Art.GROUND_Y - PORT_TOP * planks.scale.y * texture.get_height())
	planks.z_index = -3
	add_child(planks)
	add_child(CastleParts.box(Rect2(PORT.x * T, Art.GROUND_Y, long, 24), false))
	add_child(CastleParts.box(Rect2(PORT.y * T + 12, -600, 20, Art.GROUND_Y + 600), false))

	_ship = Sprite2D.new()
	_ship.texture = Art.tex("pirate/ship")
	_ship.centered = false
	_ship.flip_h = true    # its bow to the open sea
	_ship.scale = Vector2.ONE * (SHIP_HIGH / _ship.texture.get_height())
	# Its rail, 0.72 down the picture, at the height of the deck.
	_ship.position = Vector2(SHIP_AT * T, Art.GROUND_Y - DECK - SHIP_HIGH * 0.72)
	_ship.z_index = -4
	add_child(_ship)


func _build_tunnel() -> void:
	var tunnel := IslesTunnel.new(CartTrack.new(IslesRide.text(1.0)))
	tunnel.position = _at(MOUTH, 0.0)
	add_child(tunnel)


# Two posts and a beam, a veil of the other season between them and its sign.
func _build_gate() -> void:
	_gate = Node2D.new()
	_gate.position = _at(GATE, 0.0)
	_gate.z_index = -2
	_gate.draw.connect(func() -> void:
		var other := Color(0.6, 0.82, 1.0, 0.4) if season == SeasonParts.SPRING \
			else Color(1.0, 0.6, 0.8, 0.4)
		_gate.draw_rect(Rect2(-40, -176, 80, 176), other))
	add_child(_gate)
	for x: float in [-52.0, 28.0]:
		var post := Sprite2D.new()
		post.texture = Art.tex("mine/stilt")
		post.centered = false
		post.position = Vector2(x, -186)
		post.scale = Vector2(24, 186) / post.texture.get_size()
		_gate.add_child(post)
	var beam := Sprite2D.new()
	beam.texture = Art.tex("mine/beam")
	beam.centered = false
	beam.position = Vector2(-66, -200)
	beam.scale = Vector2(132, 30) / beam.texture.get_size()
	_gate.add_child(beam)
	for brings in [SeasonParts.SPRING, SeasonParts.WINTER]:
		# A drop that is never touched: only its picture.
		var icon := SeasonParts.Drop.new(brings)
		icon.position = Vector2(0, -135)
		icon.scale = Vector2(0.75, 0.75)
		_gate.add_child(icon)
		_gate_icons.append(icon)


# A station of the cart: timbers, boards over the open cutting that goes down
# from it (`way` 1: to the east), and the snow that shuts it in winter.
func _build_mouth(column: float, way: float) -> void:
	var foot := _at(column, 0.0)
	var boards := JungleParts.planks(3.8 * T)
	boards.position = foot + Vector2((0.6 if way > 0 else -4.4) * T, 0)
	boards.z_index = -3
	add_child(boards)
	for part: Array in [["mine/stilt", Rect2(-84, -160, 22, 160)],
			["mine/stilt", Rect2(62, -160, 22, 160)], ["mine/beam", Rect2(-100, -184, 200, 34)]]:
		var sprite := Sprite2D.new()
		sprite.texture = Art.tex(part[0])
		sprite.centered = false
		var rect: Rect2 = part[1]
		sprite.position = foot + rect.position
		sprite.scale = rect.size / sprite.texture.get_size()
		sprite.z_index = -6
		add_child(sprite)
	var snow := Node2D.new()
	snow.z_index = -4
	# One mound, drifted up to the lintel.
	var mound := Art.standing("season/snow_hill", Vector2.ZERO, 1.0, 0)
	var picture := mound.texture.get_size()
	mound.scale = Vector2(210, 165) / picture
	mound.position = foot + Vector2(0, 8 - 165 / 2.0)
	snow.add_child(mound)
	add_child(snow)
	_winter.append(snow)


func _build_things() -> void:
	raft = Raft.new()
	add_child(raft)

	for brings: Array in [[SeasonParts.SPRING, BLOSSOM], [SeasonParts.WINTER, FLAKE]]:
		var drop := SeasonParts.Drop.new(brings[0])
		var spot: Vector2 = brings[1]
		drop.position = _at(spot.x, spot.y)
		drop.touched.connect(func(now: int) -> void:
			set_season(now)
			Sound.play("shatter" if now == SeasonParts.WINTER else "life", -8))
		add_child(drop)
		_drops.append(drop)

	for which: Array in TREASURES:
		var treasure := Node2D.new()
		var spot: Vector2 = which[1]
		treasure.position = _at(spot.x, spot.y)
		treasure.set_meta("home", treasure.position.y)
		var glow := Sprite2D.new()
		glow.texture = Art.tex("cave/glow")
		glow.scale = Vector2(0.95, 0.95)
		glow.modulate = Color(1.0, 0.95, 0.6, 0.7)
		treasure.add_child(glow)
		var picture := Sprite2D.new()
		picture.texture = Art.tex("pirate/" + which[0])
		picture.scale = Vector2.ONE * (76.0 / maxf(picture.texture.get_width(), picture.texture.get_height()))
		treasure.add_child(picture)
		treasure.z_index = 1
		add_child(treasure)
		_treasures.append(treasure)

	for spot: Vector2 in [Vector2(4.6, 1.7), Vector2(5.3, 1.7), Vector2(8.0, 2.9),
			Vector2(9.0, 2.9), Vector2(10.0, 2.9), Vector2(23.0, 1.5), Vector2(26.0, 2.5),
			Vector2(29.5, 5.0), Vector2(30.5, 5.0), Vector2(40.0, 0.5), Vector2(41.5, 0.5),
			Vector2(43.0, 0.5), Vector2(36.8, 4.9), Vector2(46.5, 6.5), Vector2(47.5, 6.5),
			Vector2(54.9, 3.4), Vector2(58.5, 1.5), Vector2(73.0, 0.5), Vector2(76.6, 6.6),
			Vector2(85.0, 4.0), Vector2(86.0, 4.0), Vector2(101.0, 0.5), Vector2(102.0, 0.5),
			Vector2(107.5, 4.0), Vector2(108.5, 4.0)] + TREE_COINS:
		var coin := Coin.new()
		coin.position = _at(spot.x, spot.y)
		coin.collected.connect(func() -> void: coins += 1)
		add_child(coin)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var help := _label("Arrows: run    Space: jump, jump off a liana, fire    Up: take the cart    "
		+ "Down: drop or let go    R: again    Esc: quit", 20)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -36
	layer.add_child(help)
	_status = _label("", 28)
	_status.position = Vector2(20, 14)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	layer.add_child(_status)
	# The five things: dark until found.
	for i in TREASURES.size():
		var icon := TextureRect.new()
		icon.texture = Art.tex("pirate/" + TREASURES[i][0])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(20 + i * 62, 56)
		icon.size = Vector2(52, 52)
		icon.modulate = Color(0.08, 0.12, 0.25, 0.6)
		layer.add_child(icon)
		_icons.append(icon)
	_message = _label("", 30)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 118
	layer.add_child(_message)


static func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color("1b2f55"))
	label.add_theme_constant_override("outline_size", 8)
	return label


func _show_texts() -> void:
	var carried := ride.coins_taken if riding else 0
	_status.text = "%s    Coins %d" % [
		"Winter" if season == SeasonParts.WINTER else "Spring", coins + carried]
	var text := ""
	if done:
		text = "You sail away with the treasure!  Enter or R: again"
	elif sailing > 0.0:
		text = "Anchors aweigh!"
	elif _caught:
		text = "A monkey got you!"
	elif hanging != null:
		text = "Space: jump off    Down: let go"
	elif riding:
		if ride.state == TrackRide.Run.WAITING:
			text = "Space: go!    Then Space to hop, Down to duck"
	elif at_mouth() != 0.0:
		if season == SeasonParts.WINTER:
			text = "Snowed in. The tunnel is open in spring."
		else:
			text = "Up: take the cart"
	elif not _missing().is_empty() and cat.position.x > (PORT.x + 1) * T:
		text = "The ship cannot sail yet.\nStill to find: %s." % ", ".join(_missing())
	elif _flash_left > 0.0:
		text = _flash
	_message.text = text


## A raft of planks on a log, adrift on the open sea. Loose, it gives way under
## the cat; winter holds it fast where it is.
class Raft extends Node2D:
	var x := 0.0            # its left end, in pixels
	var solid := false
	var _way := 1.0
	var _wanted := false
	var _dip := 0.0         # seconds left of going under
	var _shade := 0.0
	var _shape := CollisionShape2D.new()
	var _picture := Node2D.new()
	var _ice := Node2D.new()

	func _ready() -> void:
		z_index = -2
		x = (SEA.x + RAFT_EDGE) * T
		var wide := RAFT_WIDE * T
		var body := StaticBody2D.new()
		_shape.shape = RectangleShape2D.new()
		_shape.shape.size = Vector2(wide, 20)
		_shape.position = Vector2(wide / 2, 10)
		_shape.one_way_collision = true
		_shape.disabled = true
		body.add_child(_shape)
		add_child(body)

		var log_art := Sprite2D.new()
		log_art.texture = Art.tex("jungle/log")
		log_art.centered = false
		log_art.position = Vector2(-8, 2)
		log_art.scale = Vector2(wide + 16, 62) / log_art.texture.get_size()
		_picture.add_child(log_art)
		_picture.add_child(JungleParts.planks(wide))
		add_child(_picture)

		# The collar of ice that grips it, from the cave pack's ledge.
		var look := ShaderMaterial.new()
		look.shader = load("res://scripts/ice_rock.gdshader")
		look.set_shader_parameter("dark", SeasonParts.ICE[0])
		look.set_shader_parameter("mid", SeasonParts.ICE[1])
		look.set_shader_parameter("light", SeasonParts.ICE[2])
		for i in 3:
			var piece: String = ["platform-left-edge", "platform-short", "platform-right-edge"][i]
			var sprite := Sprite2D.new()
			sprite.texture = Art.tex("cave/" + piece)
			sprite.material = look
			sprite.centered = false
			sprite.position = Vector2(-22 + i * (wide + 44) / 3.0, 22)
			sprite.scale = Vector2((wide + 44) / 3.0 / sprite.texture.get_width(), 0.3)
			_ice.add_child(sprite)
		_ice.modulate.a = 0.0
		add_child(_ice)
		position = Vector2(x, Art.surface_y(RAFT_TOP))

	func set_season(season: int) -> void:
		_wanted = season == SeasonParts.WINTER
		if not _wanted:
			solid = false
			_shape.disabled = true

	## How far it is from the near shore, in tiles.
	func along() -> float:
		return x / T - SEA.x

	## The way it drifts: 1 away from the near shore, -1 back.
	func way() -> float:
		return _way

	func step(cat: Cat, cat_box: Rect2, delta: float) -> void:
		var rect := Rect2(x, Art.surface_y(RAFT_TOP), RAFT_WIDE * T, 20)
		if not _wanted:
			x += _way * RAFT_SPEED * T * delta
			var near := (SEA.x + RAFT_EDGE) * T
			var far := (SEA.y - RAFT_EDGE - RAFT_WIDE) * T
			if x <= near or x >= far:
				x = clampf(x, near, far)
				_way = -_way
			# Stepped on while loose: it goes under.
			if _dip <= 0 and cat.velocity.y > 0 and rect.intersects(cat_box):
				_dip = 0.6
				Sound.play("splash", -10)
		elif not solid and not rect.intersects(cat_box.grow(-1)):
			# Never solid where the cat is.
			solid = true
			_shape.disabled = false
		_dip = maxf(0.0, _dip - delta)
		position = Vector2(x, Art.surface_y(RAFT_TOP))
		_picture.position.y = sin(_dip / 0.6 * PI) * 44.0
		_shade = move_toward(_shade, 1.0 if solid else 0.0, delta / SeasonParts.FADE_SECONDS)
		_ice.modulate.a = _shade
