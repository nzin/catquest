class_name QuestLevel
extends StoryLevel
## Level 12, the Captain's Treasure: a map torn in three and a treasure, over one
## long stretch of sea. The cat starts on the beach of a wreck; a mine cart runs
## from there under the sea and up to the rim of a cenote; from its other rim a
## pedalled flying taxi takes it over to the monkeys' village; the chief lends an airship to the
## professor's island, where the chest is. The level is won as it is taken. The
## islands are the same in every game but for the mazes under them (see
## QuestWreck, QuestCenote, QuestVillage, QuestLab, QuestMaze and QuestFlight).
## `make quest` starts there.

const T := Art.TILE
const VIEW_Y := 360.0
const BLEND_SECONDS := 0.8    # for the camera, from walking to riding and back
const DONE_AFTER := 1.5       # seconds with the chest before the level is done
## The first column of each island: open sea before the first.
const WRECK_AT := 24
const CENOTE_AT := 131
const VILLAGE_AT := 233
const LAB_AT := 360
const END := LAB_AT + QuestLab.WIDE + 8
## Where the cart waits, and the line it rides: down 4 tiles, under the sea, and up
## to the rim of the cenote.
const MOUTH := WRECK_AT + QuestWreck.CART
const CART_FLAT := "----__----====----~~~~----__----"
const CART_DOWN := 8          # cells of each slope
const CART_TILES := 2 * CART_DOWN + 32
## The flights: from and to (column and height), how high over them, the seconds.
const TAXI := [CENOTE_AT + QuestCenote.TAXI, 0.0, VILLAGE_AT + 1.4, 0.0, 4.0, 9.0]
const AIRSHIP := [VILLAGE_AT + QuestVillage.DOCK, 0.0, LAB_AT + 1.8, 0.0, 8.0, 12.0]
## The coins along the taxi's way: how far of it, and how many tiles off it.
const TAXI_COINS := [Vector2(0.28, 0.6), Vector2(0.37, -0.3), Vector2(0.45, -1.2),
	Vector2(0.53, -0.1), Vector2(0.61, 1.1), Vector2(0.69, 0.4), Vector2(0.77, -0.7)]

var wreck: QuestWreck
var cenote: QuestCenote
var village: QuestVillage
var lab: QuestLab
var places: Array[QuestPlace] = []
var here: QuestPlace             # where the cat is
var cart: IslesRide
var riding := false              # in the cart
var taxi: QuestFlight
var airship: QuestFlight         # to the professor's
var flights: Array[QuestFlight] = []
var seed_value := 0
var deaths := 0
var done := false

var _on_coin: Callable
var _on_chest: Callable
var _greeted := false
var _view_y := VIEW_Y
var _view_target := VIEW_Y
var _view_at := Vector2.ZERO
var _ride_view := Vector2.ZERO
var _blend := 0.0                # 0 the walking view, 1 the riding one
var _won_for := 0.0
var _lead := 0.0                 # the view looks ahead, to the dragon
var _time := 0.0
var _waves: Node2D
var _fleet: Array[Sprite2D] = []
var _bag: Control                # the pieces and the like, top left
var _message: Label


static func create(_plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> QuestLevel:
	var level := QuestLevel.new()
	level._on_coin = on_coin
	level._on_chest = on_chest
	level.process_physics_priority = 5    # after the cat has moved, before Main
	level.seed_value = _plan.seed_value
	level.spawn = _spot(WRECK_AT + 5.0, 0.0)
	return level


## What Main has to know: there is nothing to draw up, but coins to count.
static func layout(seed_value: int, level: int) -> LevelPlan:
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	plan.quest = true
	plan.coins.append_array(QuestWreck.COINS + QuestCenote.COINS + QuestVillage.coins_of(seed_value)
		+ QuestLab.coins_of(seed_value))
	for place in CartTrack.new(_rails()).coins():
		if _rideable(place):
			plan.coins.append((_spot(MOUTH, 0.0) + place) / T)
	for coin in _taxi_coins():
		plan.coins.append(coin / T)
	return plan


static func _spot(column: float, height: float) -> Vector2:
	return Vector2(column * T, Art.surface_y(height))


static func _rails() -> String:
	return "\\".repeat(CART_DOWN) + CART_FLAT + "/".repeat(CART_DOWN) + "--"


# A coin of the line that the cart goes by: not at its two ends.
static func _rideable(place: Vector2) -> bool:
	return place.y >= IslesRide.STATION_CLEAR and place.x < (CART_TILES - 1) * T


static func _taxi_coins() -> Array[Vector2]:
	var coins: Array[Vector2] = []
	var from := _spot(TAXI[0], TAXI[1])
	var to := _spot(TAXI[2], TAXI[3])
	for data: Vector2 in TAXI_COINS:
		coins.append(QuestFlight.spot(from, to, TAXI[4] * T, data.x)
			+ Vector2(0, data.y * T * QuestFlight.sway(data.x) - 36.0))
	return coins


func _ready() -> void:
	_fleet = IslesScenery.backdrop(self)
	_build_water()
	wreck = QuestWreck.new(WRECK_AT, QuestWreck.WIDE, _on_coin)
	cenote = QuestCenote.new(CENOTE_AT, QuestCenote.WIDE, _on_coin)
	village = QuestVillage.new(VILLAGE_AT, QuestVillage.WIDE, _on_coin)
	lab = QuestLab.new(LAB_AT, QuestLab.WIDE, _on_coin)
	places = [wreck, cenote, village, lab]
	for place in places:
		place.seed_value = seed_value
		add_child(place)
		place.told.connect(func(key: String) -> void: told.emit(key))
		place.piece_found.connect(_show_pieces)
	cenote.piece_found.connect(func() -> void: taxi.call_up())
	village.piece_found.connect(func() -> void: airship.call_up())
	here = wreck
	_build_cart()
	taxi = _flight("taxi", TAXI)
	airship = _flight("airship", AIRSHIP)
	for coin in _taxi_coins():
		var picked := Coin.new()
		picked.position = coin
		picked.collected.connect(_on_coin)
		add_child(picked)
	_build_hud()


func give(player: Cat) -> void:
	cat = player
	for place in places:
		place.cat = player


func help_key() -> String:
	return "HELP_QUEST"


func riding_coins() -> int:
	return cart.coins_taken if riding else 0


## The treasure is had: nothing can be lost any more.
func clock_stopped() -> bool:
	return done or lab.carrying


## Are the three pieces of the map had?
func map_whole() -> bool:
	return wreck.found and cenote.found and village.found


## In the air, in one of the rides.
func flying() -> bool:
	return flights.any(func(flight: QuestFlight) -> bool: return flight.state == QuestFlight.Run.FLYING)


## The cart is there, and the cat by it.
func at_cart() -> bool:
	return not riding and cart.state == TrackRide.Run.WAITING and cat.is_on_floor() \
		and absf(cat.position.x - MOUTH * T) < 70 and absf(cat.position.y - Art.GROUND_Y) < 6


func _physics_process(delta: float) -> void:
	_time += delta
	IslesScenery.sail_by(_fleet, delta)
	_waves.queue_redraw()
	if cat == null:
		return
	if not _greeted and cat.state == Cat.Mood.PLAYING:
		_greeted = true
		told.emit("QUEST_START")
	if not riding and not flying():
		if cat.is_on_floor():
			_come_to(_place_at(cat.position.x))
		here.step(delta)
		_use_rides()
		_step_won(delta)
	_show_texts()


# The island a spot of the world belongs to.
func _place_at(x: float) -> QuestPlace:
	var column := x / T
	if column < CENOTE_AT - 8:
		return wreck
	if column < VILLAGE_AT - 8:
		return cenote
	return village if column < LAB_AT - 8 else lab


func _come_to(place: QuestPlace) -> void:
	if place == here:
		return
	here = place
	here.arrive()
	if here == wreck and not wreck.found:
		told.emit("QUEST_ARRIVE_WRECK")
	elif here == cenote and not cenote.found:
		told.emit("QUEST_ARRIVE_GROTTO")
	elif here == village and not village.found:
		told.emit("QUEST_ARRIVE_VILLAGE")
	elif here == lab and not lab.carrying:
		told.emit("QUEST_ARRIVE_LAB")


func _use_rides() -> void:
	if cat.state != Cat.Mood.PLAYING or not Input.is_action_just_pressed("use"):
		return
	if at_cart():
		riding = true
		Sound.play("lever")
		cart.board(cat)
		return
	for flight in flights:
		if flight.within_reach(cat):
			flight.board(cat)
			Sound.play("gate")


func _step_won(delta: float) -> void:
	if done or not lab.carrying or cat.state != Cat.Mood.PLAYING:
		return
	_won_for += delta
	if _won_for >= DONE_AFTER and cat.is_on_floor():
		done = true
		_on_chest.call()


func _flight(kind: String, data: Array) -> QuestFlight:
	var flight := QuestFlight.new(kind, _spot(data[0], data[1]), _spot(data[2], data[3]), data[4],
		data[5])
	add_child(flight)
	flight.arrived.connect(_land.bind(flight))
	flights.append(flight)
	return flight


# Out of a ride through the air.
func _land(flight: QuestFlight) -> void:
	cat.respawn(flight.to, false)
	_come_to(_place_at(flight.to.x))
	_view_target = minf(here.lowest_view(), cat.position.y - 80.0)
	_view_y = _view_target


func _build_cart() -> void:
	if cart != null:
		cart.queue_free()
	cart = IslesRide.new(1.0, _rails(), CART_TILES)
	cart.position = _spot(MOUTH, 0.0)
	var places_of := cart.track.coins()
	for i in places_of.size():
		if not _rideable(places_of[i]):
			cart.counted[i] = true
	cart.finished.connect(_arrive, CONNECT_DEFERRED)
	cart.changed.connect(func() -> void: coins_changed.emit())
	add_child(cart)


func _arrive() -> void:
	_bank()
	cart.release()
	cat.unride()
	riding = false
	cat.respawn(cenote.arrival(), false)
	_come_to(cenote)
	_view_target = minf(cenote.lowest_view(), cat.position.y - 80.0)
	_view_y = _view_target


# The coins of the ride are the cat's.
func _bank() -> void:
	var taken := cart.coins_taken
	cart.bank()
	for i in taken:
		_on_coin.call()
	coins_changed.emit()


## For tools/quest.gd: the cart, back at its station.
func park_cart() -> void:
	if riding:
		cart.release()
		cat.unride()
		riding = false
	_build_cart()


# After a death, the cat is put on an island where it stood; should the last such
# spot be on the island it came from, where one comes to this one.
func checkpoint(at: Vector2, current: Vector2) -> Vector2:
	if riding or flying() or here.travelling() or cat.held or _place_at(at.x) != here:
		return current
	var spot := here.checkpoint(at, current)
	if spot == at and not _footing(at):
		return current
	return spot if _place_at(spot.x) == here else here.arrival()


# Is there floor under both sides of the cat? At the brink of a ledge it still
# counts as standing there, but put back, it would fall, again and again.
func _footing(at: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	for side: float in [-30.0, 30.0]:
		var ray := PhysicsRayQueryParameters2D.create(at + Vector2(side, -6), at + Vector2(side, 16),
			cat.collision_mask)
		if space.intersect_ray(ray).is_empty():
			return false
	return true


## Into the water, or the lava.
func fell(at: Vector2) -> bool:
	if riding or flying() or cat.riding or here.travelling() or not here.fell(at):
		return false
	deaths += 1
	return true


func hurts(body: Rect2) -> bool:
	if riding or flying() or here.travelling() or cat.state != Cat.Mood.PLAYING or not here.hurts(body):
		return false
	deaths += 1
	return true


func reset() -> void:
	if riding:    # the clock ran out on the way: what was picked up is kept
		_bank()
		park_cart()
	for flight in flights:
		flight.reset()
	here.reset()


func reset_view() -> void:
	if cat == null:
		return
	_view_target = minf(here.lowest_view(), cat.position.y - 80.0)
	_view_y = _view_target
	_blend = 0.0
	move_view(0.0)


func view_at() -> Vector2:
	return _view_at


## Walking, up and down to the floor the cat stands on; a flight or a long fall
## pulls it along. Riding, it goes with the ride, and eases from one to the other.
## With no time passed, it is put where it belongs at once.
func move_view(delta: float) -> void:
	var half := get_viewport_rect().size / 2.0
	var lowest := here.lowest_view()
	var piped := here.travelling()    # down a pipe, wherever it goes
	var rides := piped or flying() or (riding and cart.state == TrackRide.Run.ROLLING)
	if piped:
		_view_target = cat.position.y - 80.0
		_view_y = _view_target
	if not rides:
		if here.rigging.hanging != null or (cat.is_on_floor() and not cat.held):
			_view_target = minf(lowest, cat.position.y - 80.0)
		_view_y = _view_target if delta == 0 else lerpf(_view_y, _view_target, 1.0 - exp(-6.0 * delta))
		_view_y = minf(lowest, clampf(_view_y, cat.position.y - 240.0, cat.position.y + 220.0))
	_lead = here.view_lead() if delta == 0 else lerpf(_lead, here.view_lead(), 1.0 - exp(-3.0 * delta))
	var walking := Vector2(clampf(cat.position.x + _lead, half.x, END * T - half.x), _view_y)
	if riding and rides:
		_ride_view = cart.view(half)
	elif rides:
		_ride_view = Vector2(clampf(cat.position.x, half.x, END * T - half.x), cat.position.y - 80.0)
	_blend = move_toward(_blend, 1.0 if rides else 0.0, delta / BLEND_SECONDS)
	_view_at = walking.lerp(_ride_view, smoothstep(0.0, 1.0, _blend))


func _build_water() -> void:
	var plan := LevelPlan.new()
	for column in END:
		plan.ground.append(LevelPlan.GAP)
	LevelBuilder._build_water(self, plan, true)
	_waves = Node2D.new()
	_waves.z_index = -13
	_waves.draw.connect(func() -> void:
		# Only around the view: the world is wide.
		var column := _view_at.x / T
		IslesScenery.waves(_waves, Vector2(floorf(column) - 12, floorf(column) + 12), _time))
	add_child(_waves)
	IslesScenery.rocks(self, END)
	add_child(IslesTunnel.new(CartTrack.new(_rails())))
	var tunnel := get_child(-1) as IslesTunnel
	tunnel.position = _spot(MOUTH, 0.0)
	# The two ends of the line: a frame of timber.
	for column: int in [MOUTH, MOUTH + CART_TILES]:
		for part: Array in [["mine/stilt", Rect2(-84, -160, 22, 160)],
				["mine/stilt", Rect2(62, -160, 22, 160)], ["mine/beam", Rect2(-100, -184, 200, 34)]]:
			var sprite := Sprite2D.new()
			sprite.texture = Art.tex(part[0])
			sprite.centered = false
			var rect: Rect2 = part[1]
			sprite.position = _spot(column, 0.0) + rect.position
			sprite.scale = rect.size / sprite.texture.get_size()
			sprite.z_index = -6
			add_child(sprite)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_bag = Control.new()
	_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag.draw.connect(func() -> void:
		for i in 3:
			QuestMap.draw_piece(_bag, i, Rect2(i * 56, 0, 46, 54), [wreck, cenote, village][i].found)
		here.draw_bag(_bag, 176.0))
	layer.add_child(_bag)
	_message = IslesLevel._label("", 30)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 118
	layer.add_child(_message)


func _show_pieces() -> void:
	_bag.queue_redraw()


func _show_texts() -> void:
	# Under the coins, and under the lives when there are some.
	_bag.position = Vector2(20, 164 if Settings.is_medium() else 76)
	_bag.visible = not done
	_bag.queue_redraw()
	var key := ""
	if done:
		key = ""    # Main says the level is won
	elif riding:
		key = "ISLES_GO" if cart.state == TrackRide.Run.WAITING else ""
	elif taxi.state == QuestFlight.Run.FLYING:
		key = "QUEST_STEER"
	elif at_cart():
		key = "ISLES_CART"
	elif taxi.within_reach(cat):
		key = "QUEST_TAXI"
	elif airship.within_reach(cat):
		key = "QUEST_AIRSHIP"
	elif not flying():
		key = here.hint()
	_message.text = "" if key.is_empty() else tr(key)
