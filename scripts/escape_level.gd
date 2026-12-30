class_name EscapeLevel
extends StoryLevel
## Level 10, the Last Cart: builds what EscapeGenerator laid out and runs it.
##
## The cat starts where level 9 ended, in the hollow tree. The cart waits in the
## station of the mine under it. It does not go until the two holes of its line are
## filled with the rails found elsewhere, the gate of the tunnel is open and the
## cat has the key of its brake. Under the station (a great hall where the line
## runs on a scaffold) are small rooms joined by pipes (PipeNet). Past the key, a
## pipe goes down to a raft on a river in a cavern (BlackRiver); the cat jumps
## ashore at its end, and into another pipe back up to the hall. `area` says where the cat is: in the
## "station", the deep "mine", on the "surface", in the "canopy", on the "log", in
## the "cart", on the "far" cliff at the end, in a "pipe", "falling" out of one
## onto the raft, or on the "raft".

const T := Art.TILE
const HOP_SECONDS := 0.35
const LANDED_SECONDS := 0.4
const DRAWN_BACK := 0.78      # the view over the gorge
const OUTLINE := Color("2a1638")
const SKY_HIGH := Color("78cbe6")
const SKY_LOW := Color("e6fbdc")
const SPOT_NEAR := 80.0
const ONTO_RAFT := 0.6        # seconds from the pipe down onto the raft
const RAFT_HALF := BlackRiver.RAFT / 2.0
# Where the cat comes back to: column and floor row. In the small rooms it comes
# back to where the pipe set it down.
const CHECKPOINTS := [[6, 12], [12, 12], [18, 12], [26, 12], [34, 9], [81, 12], [87, 24],
	[11, 24], [22, 24], [33, 24], [46, 24], [62, 24], [78, 24], [17, 34], [35, 34], [46, 34],
	[68, 34], [35, 43],
	[11, -10], [17, -10], [30, -10], [42, -10], [46, -14], [57, -14], [72, -14]]

var area := ""
var carried := 0          # rails in the cat's paws
var laid := 0             # holes of the line filled
var has_key := false
var fish := 0

var _plan: LevelPlan
var _data: Dictionary     # LevelPlan.escape
var _on_coin: Callable
var _world: EscapeCave
var _track: CartTrack     # of the river
var _river: Vector2       # where it starts, at the dock
var _log: LogRide
var _old_log: LogRide     # the one left at the landing
var _log_coins := {}       # picked up on the river: no log brings them back
var _cart: EscapeRide
var _raft: BlackRiver
var _pipes: PipeNet
var _arrived := Vector2.ZERO    # where a pipe last set the cat down
var _fall := 0.0           # seconds into the drop onto the raft
var _fall_from: Vector2
var _pieces: Array[RailPiece] = []
var _spots: Array[RailSpot] = []
var _key: JungleParts.Key
var _lift: TreeLift
var _canopy: Canopy
var _spiders: Array[Spider] = []    # of the grid and the canopy
var _freed := false      # has the lever of the lift been pulled?
var _greeted := false
var _fish: Array[JungleParts.Fish] = []
var _water: Node2D
var _scenery: Node2D
var _checklist: Node2D
var _hint: Label
var _fish_label: Label
var _art := {}
var _time := 0.0

var _view_y := 0.0
var _view_target := 0.0
var _blend := 1.0
var _blend_seconds := 1.0
var _blend_from: Vector2
var _hop := -1.0          # seconds into the hop onto or off the log, or -1
var _hop_from: Vector2
var _hop_to: Vector2
var _hop_on := false      # onto it, else off
var _landed := 0.0
var _refused := 0.0       # before saying again that the line is not ready


static func create(plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> EscapeLevel:
	var level := EscapeLevel.new()
	level._plan = plan
	level._data = plan.escape
	level._on_coin = on_coin
	level.process_physics_priority = 5    # after the cat has moved, before Main
	level.spawn = Vector2((EscapeGenerator.START + 0.5) * T, EscapeGenerator.GROUND * T)
	level._river = Vector2(EscapeGenerator.RIVER * T,
		EscapeGenerator.DOCK * T + EscapeGenerator.WATER_BELOW)
	level._track = CartTrack.new(plan.escape.river)
	level._build(on_chest)
	return level


func give(player: Cat) -> void:
	cat = player
	_world.cat = player


func spiders() -> Array[Spider]:
	# A pipe or a fall may take the cat right past one.
	if area in ["pipe", "falling", "raft"]:
		var none: Array[Spider] = []
		return none
	return _spiders


func hurts(body: Rect2) -> bool:
	return area not in ["log", "cart", "falling", "raft", "pipe"] \
		and (_world.hurts(body) or _canopy.hurts(body))


## Into the water: the pools and the river.
func fell(at: Vector2) -> bool:
	if area in ["log", "cart", "falling", "raft", "pipe"] or _hop >= 0 \
			or _canopy.slide.riding or _lift.riding:
		return false
	for pool: Array in _data.pools:
		var water: float = pool[2] * T + EscapeGenerator.WATER_BELOW
		if at.x > pool[0] * T and at.x < pool[1] * T and at.y > water + 20 and at.y < water + 2 * T:
			return true
	var x := at.x - _river.x
	if x > 0 and x < _track.end:
		var water := _water_y(x)
		return at.y > water + 20 and at.y < water + 2 * T
	return false


func checkpoint(at: Vector2, current: Vector2) -> Vector2:
	if area == "far":
		return current
	# In the small rooms, where the pipe set the cat down.
	if at.y <= (EscapeGenerator.HALL_FLOOR + 1) * T:
		_arrived = Vector2.ZERO
	elif _arrived != Vector2.ZERO:
		return _arrived
	for point: Array in CHECKPOINTS:
		var place := Vector2((point[0] + 0.5) * T, point[1] * T)
		if absf(at.x - place.x) < T and absf(at.y - place.y) < 6:
			return place
	return current


## After a death: what moved is back. Levers, rails and the key stay as they are.
## Nothing on a ride kills, but the clock can.
func reset() -> void:
	_world.reset()
	_lift.reset()
	_canopy.reset()
	_pipes.reset()
	_hop = -1.0
	_landed = 0.0
	cat.unride()
	_hint.text = ""
	_checklist.visible = true
	if area in ["log", "raft"]:    # what the cat was carrying on the water is kept
		var ride: TrackRide = _log if area == "log" else _raft
		for i in ride.coins_taken:
			_on_coin.call()
		ride.bank()
		coins_changed.emit()
	# Let go first: a freed node still has this frame, and would move the cat back.
	if area == "log":
		_log.release()
		_log.queue_free()
		_new_log()
	elif area == "cart":
		_cart.release()
		_cart.queue_free()
		_new_cart()
	elif area == "raft":
		_raft.again()
	area = ""


func reset_view() -> void:
	_blend = 1.0
	_view_target = cat.position.y - 100 if cat != null else spawn.y - 100
	_view_y = _within(_view_target)


func move_view(delta: float) -> void:
	_blend = minf(1.0, _blend + delta / _blend_seconds)
	if area in ["log", "cart", "raft", "pipe", "falling"]:
		return
	if cat.is_on_floor() or _lift.riding or _canopy.slide.riding:
		_view_target = cat.position.y - 100
	_view_y = lerpf(_view_y, _within(_view_target), 1.0 - exp(-6.0 * delta))
	# A long fall or a high jump must not leave the screen.
	_view_y = clampf(_view_y, _within(cat.position.y - 260), _within(cat.position.y + 220))


func view_at() -> Vector2:
	if _blend >= 1.0:
		return _view_of_area()
	return _blend_from.lerp(_view_of_area(), smoothstep(0.0, 1.0, _blend))


func view_zoom() -> float:
	return lerpf(1.0, DRAWN_BACK, _cart.openness()) if area == "cart" else 1.0


func riding_coins() -> int:
	if area == "log":
		return _log.coins_taken
	if area == "raft":
		return _raft.coins_taken
	return _cart.coins_taken if area == "cart" else 0


func help_key() -> String:
	return "HELP_ESCAPE"


## Is there still something to come for in this small room? The hub, the pipe to
## the river and the spider's room always show what they are.
func to_do(room: String) -> bool:
	match room:
		"A":
			return not _world.pulled(EscapeGenerator.LIFT_WIRE)
		"B":
			return not _world.pulled(EscapeGenerator.KEY_WIRE)
		"D":
			return _pieces[0].visible
		"E":
			return _fish[0].visible
	return true


## Is all done for the cart to go?
func ready_to_go() -> bool:
	return laid == 2 and _world.pulled(EscapeGenerator.TUNNEL_WIRE) and has_key


# ------------------------------------------------------------------- each moment

func _physics_process(delta: float) -> void:
	_time += delta
	_water.queue_redraw()
	if cat == null:
		return
	_refused -= delta
	if not _greeted and cat.state == Cat.Mood.PLAYING:
		_greeted = true
		told.emit("ESCAPE_START")
	_scenery.queue_redraw()
	_checklist.queue_redraw()
	if _hop >= 0:
		_step_hop(delta)
		return
	match area:
		"log":
			_step_log(delta)
		"cart":
			_step_cart()
		"falling":
			_step_fall(delta)
		"raft":
			_step_raft(delta)
		"pipe":
			_step_pipe(delta)
		"far":
			pass
		_:
			_step_walking(delta)


func _step_walking(delta: float) -> void:
	# The lift and the way down move the cat themselves.
	_lift.step(cat, delta)
	_pipes.step(cat, delta)
	if _pipes.riding():
		_hint.text = ""
		_glide_from(view_at(), 0.3)
		area = "pipe"
		return
	# A shot of the cannon may bring the cat down beyond the rail: the way down must
	# not take it without.
	_canopy.slide.armed = not _pieces[1].visible
	_canopy.step(cat, delta)
	if _world.pulled(EscapeGenerator.LIFT_WIRE) and not _freed:
		_freed = true
		_lift.freed = true
		told.emit("LIFT_FREED")

	var now := "station"
	if cat.position.y < 0:
		now = "canopy"
	elif cat.position.y > (EscapeGenerator.STATION + 1.5) * T:
		now = "mine"
	elif cat.position.y < (EscapeGenerator.EARTH - 1) * T:
		now = "surface"
	_enter(now)

	for piece in _pieces:
		if piece.visible and piece.position.distance_to(cat.position + Vector2(0, -36)) < 62:
			piece.visible = false
			carried += 1
			Sound.play("key")
			told.emit("RAIL_FOUND")
	for spot in _spots:
		_step_spot(spot)
	_key.step(cat, delta)
	for one in _fish:
		one.step(cat, delta)

	# Onto the log, from the end of the dock.
	if area == "surface" and cat.is_on_floor() and cat.state == Cat.Mood.PLAYING \
			and absf(cat.position.y - EscapeGenerator.DOCK * T) < 8 \
			and cat.position.x > _river.x - 34 and cat.position.x < _river.x + 20:
		_hop_onto_log()

	# Into the cart.
	if area == "station" and cat.is_on_floor() and absf(cat.position.x - _cart.position.x) < 56 \
			and absf(cat.position.y - _cart.position.y) < 8:
		if ready_to_go():
			_start_cart()
		elif _refused <= 0:
			_refused = 6.0
			told.emit("LINE_NOT_READY")


func _step_spot(spot: RailSpot) -> void:
	var near := not spot.done and cat.is_on_floor() \
		and absf(cat.position.x - spot.position.x) < SPOT_NEAR + T / 2.0 \
		and absf(cat.position.y - spot.position.y) < 8
	spot.label.visible = near
	if not near:
		return
	spot.label.text = "LAY_HINT" if carried > 0 else "NEED_RAIL"
	if carried > 0 and cat.state == Cat.Mood.PLAYING and Input.is_action_just_pressed("use"):
		carried -= 1
		laid += 1
		spot.done = true
		spot.label.visible = false
		cat.scratch(spot.position.x)
		_cart.lay(spot.cell)
		Sound.play("gate")
		told.emit("LINE_READY" if ready_to_go() else "RAIL_LAID")


func _enter(now: String) -> void:
	if now == area:
		return
	area = now
	Sound.start_music("music" if area in ["surface", "canopy", "log"] else "cave_music")


# ---------------------------------------------------------------------- the log

func _hop_onto_log() -> void:
	_hop_on = true
	_hop = 0.0
	_hop_from = cat.position
	_hop_to = _river + Vector2(_log.cart.x, -_log.seat)


func _step_hop(delta: float) -> void:
	_hop = minf(_hop + delta, HOP_SECONDS)
	var t := _hop / HOP_SECONDS
	cat.fly(_hop_from.lerp(_hop_to, t) + Vector2(0, -90.0 * 4.0 * t * (1.0 - t)))
	if t < 1.0:
		return
	_hop = -1.0
	var from := view_at()
	if _hop_on:
		if _old_log != null:
			_old_log.queue_free()
			_old_log = null
		cat.held = false
		area = "log"
		Sound.start_music("music")
		_log.board(cat)
		_glide_from(from, 0.6)
		_hint.text = tr("LOG_GO")
	else:
		# The log stays at the landing, and another waits at the dock.
		_old_log = _log
		_new_log()
		cat.respawn(_hop_to, false)
		area = "surface"
		_view_target = cat.position.y - 100
		_view_y = _within(_view_target)
		_glide_from(from, 0.9)
		told.emit("LOG_OFF")


func _step_log(delta: float) -> void:
	if _log.state != TrackRide.Run.WAITING:
		_hint.text = ""
	# The golden fish over the rocks can be taken on the way.
	for one in _fish:
		one.step(cat, delta)
	if _log.state != TrackRide.Run.DONE:
		return
	_landed += delta
	if _landed < LANDED_SECONDS:
		return
	_landed = 0.0
	for i in _log.coins_taken:
		_on_coin.call()
	_log.bank()
	_log.release()
	cat.unride()
	_hop_on = false
	_hop = 0.0
	_hop_from = cat.position
	_hop_to = Vector2((EscapeGenerator.LANDING + 0.8) * T, EscapeGenerator.GROUND * T)
	coins_changed.emit()


# ------------------------------------------------------- the pipes and the raft

func _step_pipe(delta: float) -> void:
	_pipes.step(cat, delta)
	if _pipes.riding():
		return
	if _pipes.reached == "river":    # out over the raft
		_raft.again()
		area = "falling"
		_fall = 0.0
		_fall_from = cat.position
		return
	# Shot out, on its own paws.
	if _pipes.reached == "home":
		_raft.again()    # it waits at the start once more
		told.emit("PIPE_HOME")
	_checklist.visible = true
	area = ""
	_view_target = cat.position.y - 100
	_view_y = _within(_view_target)
	_glide_from(cat.position + Vector2(0, -60), 0.6)


# Down from the mouth of the pipe onto the raft.
func _step_fall(delta: float) -> void:
	_fall = minf(_fall + delta, ONTO_RAFT)
	var seat := _raft.position + Vector2(_raft.cart.x, -_raft.seat)
	var t := _fall / ONTO_RAFT
	cat.fly(Vector2(lerpf(_fall_from.x, seat.x, t), lerpf(_fall_from.y, seat.y, t * t)))
	if t < 1.0:
		return
	var from := view_at()
	area = "raft"
	cat.held = false
	_raft.board(cat)
	_glide_from(from, 0.6)
	_checklist.visible = false
	Sound.play("splash")
	_hint.text = tr("RAFT_GO")


func _step_raft(delta: float) -> void:
	if _raft.state != TrackRide.Run.WAITING:
		_hint.text = ""
	if _raft.state != TrackRide.Run.DONE:
		return
	_landed += delta
	if _landed < LANDED_SECONDS:
		return
	# On its paws again, on the raft against the shore.
	_landed = 0.0
	for i in _raft.coins_taken:
		_on_coin.call()
	_raft.bank()
	var from := view_at()
	var at := cat.position
	_raft.dock()
	cat.unride()
	cat.respawn(at, false)
	area = ""
	_checklist.visible = true
	# A death from here on comes back to the shore.
	_arrived = Vector2((EscapeGenerator.SHORE[0] + 1.5) * T, EscapeGenerator.SHORE[1] * T)
	_view_target = at.y - 100
	_view_y = _within(_view_target)
	_glide_from(from, 0.6)
	coins_changed.emit()
	told.emit("RAFT_END")


# --------------------------------------------------------------------- the cart

func _start_cart() -> void:
	var from := view_at()
	area = "cart"
	_cart.board(cat)
	_glide_from(from, 0.8)
	_hint.text = tr("CART_GO")
	_checklist.visible = false


func _step_cart() -> void:
	if _cart.state != TrackRide.Run.WAITING:
		_hint.text = ""
	if _cart.outside():
		Sound.start_music("music")
	if _cart.state != TrackRide.Run.DONE:
		return
	# Out on the far cliff: on its own paws, to the chest.
	var from := view_at()
	var at := _cart.position + Vector2(_cart.cart.x + 1.05 * T, 0)
	for i in _cart.coins_taken:
		_on_coin.call()
	_cart.release()
	cat.unride()
	area = "far"
	coins_changed.emit()
	cat.respawn(at, false)
	_view_target = at.y - 100
	_view_y = _view_target
	_glide_from(from, 1.2)
	told.emit("ESCAPE_OUT")


# ------------------------------------------------------------------- the camera

# The view goes on from `from` to where it now belongs, without a jump.
func _glide_from(from: Vector2, seconds: float) -> void:
	_blend_from = from
	_blend_seconds = seconds
	_blend = 0.0


func _view_of_area() -> Vector2:
	var half := get_viewport_rect().size / 2.0
	if area == "log":
		return _log.view(half)
	if area == "cart":
		return _cart.view(half)
	if area == "raft":
		return _raft.view(half)
	if area == "pipe" or area == "falling":
		return cat.position + Vector2(0, -60)
	var x := cat.position.x
	if area != "far":
		x = clampf(x, half.x, maxf(half.x, EscapeGenerator.WIDE * T - half.x))
	return Vector2(x, _view_y)


func _within(y: float) -> float:
	if area == "far":
		return y
	var half := get_viewport_rect().size.y / 2.0 if is_inside_tree() else 360.0
	return clampf(y, (EscapeGenerator.CANOPY - 12) * T + half, EscapeGenerator.HIGH * T - half)


# --------------------------------------------------------------------- building

func _build(on_chest: Callable) -> void:
	var sky := CanvasLayer.new()
	sky.layer = -10
	var colours := Gradient.new()
	colours.offsets = PackedFloat32Array([0.0, 1.0])
	colours.colors = PackedColorArray([SKY_HIGH, SKY_LOW])
	var gradient := GradientTexture2D.new()
	gradient.gradient = colours
	gradient.fill_from = Vector2(0, 0)
	gradient.fill_to = Vector2(0, 1)
	var fill := TextureRect.new()
	fill.texture = gradient
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.add_child(fill)
	add_child(sky)

	_scenery = _layer(-40, _draw_hills)
	_layer(-13, _draw_scaffold).queue_redraw()
	_world = EscapeCave.create_escape(_plan, _on_coin)
	add_child(_world)
	_build_tree()
	# The water of the pools is behind the cat; the river hides the keel of the log.
	_water = _layer(1, _draw_water)

	# The edges of the map.
	for x: float in [2 * T - 20, (EscapeGenerator.WIDE - 2) * T]:
		add_child(CastleParts.box(Rect2(x, -30 * T, 20, (EscapeGenerator.GROUND + 30) * T), false))

	_new_log()
	_new_cart()
	_build_far_cliff(on_chest)
	_new_raft()
	_pipes = PipeNet.new()
	_pipes.arrived.connect(func(at: Vector2) -> void: _arrived = at)
	add_child(_pipes)
	var cover := CanvasLayer.new()
	add_child(cover)
	cover.add_child(PipeMap.create(self, _pipes))

	for at: Vector2 in _data.rails:
		var piece := RailPiece.new()
		piece.position = at * T
		add_child(piece)
		_pieces.append(piece)
	for column: int in EscapeGenerator.BROKEN:
		var spot := RailSpot.new()
		spot.position = Vector2((column + 1) * T, EscapeGenerator.STATION * T)
		spot.cell = column - EscapeGenerator.CART
		add_child(spot)
		_spots.append(spot)

	_key = JungleParts.Key.new("gold")
	_key.position = _data.key * T
	_key.taken.connect(func() -> void:
		has_key = true
		extra_life.emit()
		told.emit("LINE_READY" if ready_to_go() else "KEY_BRAKE"))
	add_child(_key)

	# Two golden fish to find on foot, and one over the first rocks of the river.
	var places: Array = []
	for at: Vector2 in _data.fish:
		places.append(at * T)
	var rock := _track.gaps[0]
	places.append(_river + Vector2((rock.x + rock.y) / 2.0, _track.height(rock.x) - 195.0))
	for at: Vector2 in places:
		var one := JungleParts.Fish.new()
		one.position = at
		one.taken.connect(_take_fish)
		add_child(one)
		_fish.append(one)

	_sign(Vector2(31.6, EscapeGenerator.STATION), "SIGN_DOWN")
	_sign(Vector2(31.0, EscapeGenerator.DOCK + 2.0), "")
	_sign(Vector2(89.8, EscapeGenerator.GROUND), "SIGN_HATCH")
	_build_winch_house()
	_build_hud()


# The cart waits at the start of its line, the holes not yet filled.
func _new_cart() -> void:
	_cart = EscapeRide.new(_data.line, _data.mouth, _data.far_cliff,
		(EscapeGenerator.WIDE - EscapeGenerator.CART) * T)
	_cart.position = Vector2(EscapeGenerator.CART * T + T / 2.0, EscapeGenerator.STATION * T)
	for i in EscapeGenerator.BROKEN.size():
		var cell: int = EscapeGenerator.BROKEN[i] - EscapeGenerator.CART
		if i >= _spots.size() or not _spots[i].done:
			_cart.missing[cell] = true
			_cart.missing[cell + 1] = true
	_cart.changed.connect(func() -> void: coins_changed.emit())
	add_child(_cart)


func _new_log() -> void:
	_log = LogRide.new(_data.river, 90.0, _track.end - 100.0)
	_log.position = _river
	_log.counted = _log_coins
	_log.changed.connect(func() -> void: coins_changed.emit())
	add_child(_log)


# The raft waits under the map, placed so that the river ends by the foot of the
# pipe home: the water is CartTrack.FALL lower there.
func _new_raft() -> void:
	_raft = BlackRiver.new(_data.black)
	var shore: int = EscapeGenerator.SHORE[0]
	_raft.position = Vector2(shore * T - RAFT_HALF - _raft.stop_at(),
		EscapeGenerator.BLACK_WATER * T)
	_raft.between(3 * T, shore * T)
	_raft.changed.connect(func() -> void: coins_changed.emit())
	add_child(_raft)


# The ground of the far cliff, its chest, and walls so as not to fall off it.
func _build_far_cliff(on_chest: Callable) -> void:
	var at := _cart.position
	var ledge := _cart.landing()
	add_child(CastleParts.box(Rect2(at.x + ledge.x, at.y, ledge.y - ledge.x, 3 * T), false))
	for x: float in [ledge.x, ledge.y - 20]:
		add_child(CastleParts.box(Rect2(at.x + x, at.y - 8 * T, 20, 8 * T), false))
	var chest := Chest.new()
	chest.position = at + Vector2(_cart.track.end + 3.2 * T, 0)
	chest.opened.connect(on_chest)
	add_child(chest)


# A post with words above it, or an arrow where there are none.
func _sign(at: Vector2, text: String) -> void:
	var post := Art.standing("props/sign_post_dark", at * T + Vector2(0, 4), 0.3, -3)
	add_child(post)
	var label := Cave._hint(text if text != "" else "SIGN_DOCK", 0)
	label.position = at * T + Vector2(-200, -176)
	label.visible = true
	add_child(label)


# The hut of the winch at the end of the river: posts and a roof of planks behind
# the lever.
func _build_winch_house() -> void:
	var hut := _layer(-8, func(node: Node2D) -> void:
		var stilt := _tex("mine/stilt")
		var beam := _tex("mine/beam")
		var ground := EscapeGenerator.GROUND * T
		for x: float in [83.4 * T, 85.6 * T]:
			node.draw_texture_rect(stilt, Rect2(x, ground - 2.6 * T, 24, 2.6 * T), false)
		node.draw_texture_rect(beam, Rect2(83.1 * T, ground - 2.85 * T, 3.0 * T, 44), false))
	hut.queue_redraw()


# The hollow tree of level 9, turned to face east, its doors gone and its chest
# open; over it the trunk goes on up to the canopy, with the lift inside.
func _build_tree() -> void:
	var ground := EscapeGenerator.GROUND * T
	var front := EscapeGenerator.HOUSE_FRONT * T
	var house := JungleHouse.new(Vector2(front, ground), front + 5.0 * T, front + 9.5 * T)
	house.scale.x = -1.0
	house.position.x = 2.0 * front
	add_child(house)
	var chest := Art.standing("props/chest_open",
		Vector2(EscapeGenerator.HOUSE_CHEST * T, ground + 4), Chest.ART_SCALE, -7)
	add_child(chest)

	# The shaft: hollow from the head of the tree down to the station.
	var middle := (EscapeGenerator.LIFT + 1.5) * T
	var trunk := _layer(-8, _draw_shaft.bind(middle))
	trunk.queue_redraw()
	var floors: Array[float] = [EscapeGenerator.CANOPY * T, ground, EscapeGenerator.STATION * T]
	_lift = TreeLift.new(floors)
	_lift.position.x = middle
	_lift.z_index = -2    # behind the cat
	add_child(_lift)
	_canopy = Canopy.new(EscapeGenerator.TREES, _on_coin)
	add_child(_canopy)
	_spiders.assign(_world.spiders + _canopy.spiders)


func _draw_shaft(node: Node2D, middle: float) -> void:
	var half := 1.5 * T
	var top: float = (EscapeGenerator.CANOPY - 4) * T
	var bottom: float = EscapeGenerator.HALL_TOP * T
	var bark := Color("8a5326")
	var groove := Color("5e3516")
	var edge := Color("2a170c")
	# Above the house the bark; its pale wood shows inside.
	var neck := (EscapeGenerator.GROUND - 3.0) * T
	node.draw_rect(Rect2(middle - half - 90, top, 2 * half + 180, neck - top), bark)
	node.draw_rect(Rect2(middle - half, top, 2 * half, bottom - top), Color("3b2414"))
	for side: float in [-1.0, 1.0]:
		var x := middle + side * half
		node.draw_line(Vector2(x, top), Vector2(x, bottom), edge, 12.0)
		node.draw_line(Vector2(x + side * 90, top), Vector2(x + side * 90, neck), edge, 11.0)
		for i in 3:
			var line := x + side * (22.0 + 24.0 * i)
			var y: float = top + 40.0 * i
			while y < neck - 200:
				node.draw_line(Vector2(line, y), Vector2(line + side * 4, y + 150), groove, 8.0)
				y += 230.0
	# The crown, where the pulley hangs.
	for leaf: Array in [["jungle/crown_dark", -2.2, -0.5, 2.0], ["jungle/crown_dark", 2.2, -0.5, 2.0],
			["jungle/crown_bright", 0.0, -1.6, 1.6]]:
		var picture := _tex(leaf[0])
		var size: Vector2 = picture.get_size() * float(leaf[3])
		node.draw_texture_rect(picture, Rect2(Vector2(middle + leaf[1] * T,
			top + leaf[2] * T) - size / 2.0, size), false)


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	add_child(node)
	return node


# A drawing does not keep its textures: without this they would be freed, and
# show as white.
func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]


func _water_y(x: float) -> float:
	return _river.y + _track.height(x)


# The scaffold that holds the line up in the great hall: posts down to its floor,
# braced, under the planks of the deck.
func _draw_scaffold(node: Node2D) -> void:
	var stilt := _tex("mine/stilt")
	var brace := _tex("mine/brace")
	var beam := _tex("mine/beam")
	var deck := EscapeGenerator.STATION * T
	var foot := EscapeGenerator.HALL_FLOOR * T
	var shade := Color(0.72, 0.6, 0.5)
	for column in range(4, EscapeGenerator.HALL_EAST - 1, 4):
		# Not down the shaft to the hub.
		if column >= EscapeGenerator.SHAFT - 1 and column < EscapeGenerator.SHAFT + 3:
			continue
		var x := column * T
		node.draw_texture_rect(stilt, Rect2(x, deck + 20, 22, foot - deck - 20), false, shade)
		for level in 3:
			var y := deck + 80 + level * 3.2 * T
			node.draw_set_transform(Vector2(x + 12, y), 0.65 if level % 2 == 0 else -0.0)
			node.draw_texture_rect(brace, Rect2(0, -7, 4.0 * T if level % 2 else 470.0, 14), false,
				shade)
			node.draw_set_transform(Vector2.ZERO)
	for column in range(3, EscapeGenerator.HALL_EAST, 1):
		node.draw_texture_rect(beam, Rect2(column * T, deck + 16, T, 22), false, shade)


# Hills behind the surface, going by at their own pace.
func _draw_hills(node: Node2D) -> void:
	var view := _view_of_area() if cat != null else spawn
	if view.y > (EscapeGenerator.EARTH + 3) * T or area == "cart" or area == "far":
		return
	var half := get_viewport_rect().size / 2.0
	var ground := EscapeGenerator.GROUND * T
	for depth: Array in [["jungle/far_1", 0.85, 0.5, -200.0], ["jungle/far_2", 0.7, 0.6, 40.0],
			["jungle/far_3", 0.5, 0.8, 90.0]]:
		var picture := _tex(depth[0])
		var wide := float(picture.get_width())
		var x := view.x - half.x - 100 - fposmod((view.x - half.x) * (1.0 - depth[1]), wide)
		var top: float = ground + depth[3] - picture.get_height()
		# The top rows of the pictures are more see-through: left out where they are
		# repeated, or they would show as a line between two copies.
		var repeated: bool = depth[0] != "jungle/far_1"
		var skip := 2.0 if repeated else 0.0
		while x < view.x + half.x + 100:
			var shade := Color(1, 1, 1, depth[2])
			node.draw_texture_rect_region(picture, Rect2(x, top + skip, wide,
				picture.get_height() - skip), Rect2(0, skip, wide, picture.get_height() - skip), shade)
			# The same again above, up to the canopy, every other one mirrored, so the
			# trunks go on. (Not the farthest.) Without the strip of ground at the foot
			# of the middle one, which would show as a band across the sky.
			if repeated:
				var tall := picture.get_height() - skip - (60.0 if depth[0] == "jungle/far_2" else 0.0)
				for turn in [1, 2, 3, 4, 5]:
					node.draw_texture_rect_region(picture, Rect2(x, top + skip - turn * tall, wide,
						tall * (-1.0 if turn % 2 == 1 else 1.0)), Rect2(0, skip, wide, tall), shade)
			x += wide


func _draw_water(node: Node2D) -> void:
	var frames: Array[Texture2D] = []
	for i in 10:
		frames.append(_tex("water/water_tile_frame_%02d" % (i + 1)))
	var picture := frames[int(_time * 10.0) % 10]
	var deep := Color(0.12, 0.5, 0.75, 0.82)
	for pool: Array in _data.pools:
		var top: float = pool[2] * T + EscapeGenerator.WATER_BELOW
		for column in range(pool[0], pool[1]):
			node.draw_texture_rect(picture, Rect2(column * T, top - 12, T, 60), false,
				Color(1, 1, 1, 0.85))
		node.draw_rect(Rect2(pool[0] * T, top + 46, (pool[1] - pool[0]) * T,
			(pool[2] + 2) * T - top - 46), deep)
	# The river, sloping down its rapids.
	var x := 0.0
	while x < _track.end - 1.0:
		var step := T / 2.0
		var from := _river + Vector2(x, _track.height(x))
		var to := _river + Vector2(x + step, _track.height(x + step))
		var bed_from := (floorf((from.y) / T) + 1.0) * T
		var bed := maxf(bed_from, (floorf(to.y / T) + 1.0) * T)
		node.draw_polygon(PackedVector2Array([from, to, Vector2(to.x, bed), Vector2(from.x, bed)]),
			PackedColorArray([deep, deep, deep, deep]))
		var foam := Color(0.85, 0.97, 1.0, 0.9)
		node.draw_line(from, to, foam, 7.0)
		if to.y > from.y:    # white water on the rapids, running
			var at := fposmod(_time * 2.0 + x / T, 1.0)
			node.draw_circle(from.lerp(to, at) + Vector2(0, 4), 9.0, Color(1, 1, 1, 0.7))
		else:
			var ripple := from + Vector2(fposmod(_time * 60.0 + x * 1.7, step), 14 + fposmod(x, 17.0))
			node.draw_line(ripple, ripple + Vector2(22, 0), Color(1, 1, 1, 0.35), 4.0)
		x += step


# ------------------------------------------------------------------ the screen

func _build_hud() -> void:
	var cover := CanvasLayer.new()    # under the HUD of Main, which comes after
	add_child(cover)
	_checklist = Node2D.new()
	_checklist.position = Vector2(24, 176)
	_checklist.draw.connect(_draw_checklist)
	cover.add_child(_checklist)

	_fish_label = Label.new()
	_fish_label.position = Vector2(24, 218)
	_style(_fish_label, 22)
	cover.add_child(_fish_label)

	_hint = Label.new()
	_style(_hint, 36)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.anchor_right = 1.0
	_hint.offset_top = 110
	_hint.offset_bottom = 170
	cover.add_child(_hint)


static func _style(label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", size / 4)


# The four jobs: two rails, the lever of the gate, the key. Each bright and ticked
# once done; a rail in the cat's paws is bright but not ticked.
func _draw_checklist() -> void:
	var rail := _tex("mine/rail_1")
	var lever := _tex("cave/lever_on")
	var key := _tex("jungle/key_gold")
	var pulled := _world.pulled(EscapeGenerator.TUNNEL_WIRE)
	var jobs := [[rail, laid > 0, laid + carried > 0], [rail, laid > 1, laid + carried > 1],
		[lever, pulled, pulled], [key, has_key, has_key]]
	for i in jobs.size():
		var at := Vector2(i * 62.0, 0)
		var job: Array = jobs[i]
		_checklist.draw_circle(at + Vector2(24, 8), 29, Color(0.95, 0.9, 0.8, 0.35))
		_checklist.draw_arc(at + Vector2(24, 8), 29, 0.0, TAU, 32, OUTLINE, 4.0, true)
		var picture: Texture2D = job[0]
		var size := picture.get_size() * (52.0 / maxf(picture.get_width(), picture.get_height()))
		_checklist.draw_texture_rect(picture, Rect2(at + Vector2(24, 8) - size / 2.0, size), false,
			Color.WHITE if job[2] else Color(0.3, 0.3, 0.4, 0.9))
		if job[1]:
			_checklist.draw_polyline(PackedVector2Array([at + Vector2(24, 22), at + Vector2(34, 33),
				at + Vector2(52, 8)]), Color("4fd67a"), 7.0, true)


func _take_fish() -> void:
	fish += 1
	_fish_label.text = tr("FISH").format([fish, 3])
	if fish >= 3:
		extra_life.emit()
		told.emit("ALL_FISH")


# ----------------------------------------------------------------------- pieces

## A length of rail to carry to the line.
class RailPiece extends Node2D:
	var _time := 0.0
	var _rail := Sprite2D.new()

	func _ready() -> void:
		z_index = 2
		var glow := Sprite2D.new()
		glow.texture = Art.tex("cave/glow")
		glow.scale = Vector2(0.8, 0.8)
		glow.modulate = Color(0.8, 0.95, 1.0, 0.7)
		add_child(glow)
		_rail.texture = Art.tex("mine/rail_1")
		_rail.scale = Vector2.ONE * (76.0 / _rail.texture.get_width())
		add_child(_rail)

	func _physics_process(delta: float) -> void:
		_time += delta
		_rail.position.y = sin(_time * 3.0) * 6.0


## A hole of the line: what it says when the cat stands by it.
class RailSpot extends Node2D:
	var cell := 0
	var done := false
	var label := Cave._hint("LAY_HINT", 120)

	func _ready() -> void:
		add_child(label)
