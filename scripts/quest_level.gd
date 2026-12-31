class_name QuestLevel
extends StoryLevel
## Level 12, the Captain's Treasure: a map torn in three, and a ship to go and
## find its pieces. At the wheel the sea chart opens: left and right choose an
## island, up sails there. On an island, the boat at the pier rows back. The
## wreck, the bat grotto and the monkey village each hold a piece; with all three
## the volcano shows on the chart, and back aboard with its chest the level is
## done. The islands are the same in every game (see QuestWreck, QuestGrotto,
## QuestVillage and QuestVolcano). `make quest` starts there.

const T := Art.TILE
const VIEW_Y := 360.0
const SHIP_AT := 0       # columns of the world
const WRECK_AT := 40
const GROTTO_AT := 130
const VILLAGE_AT := 220
const VOLCANO_AT := 310
const END := VOLCANO_AT + QuestVolcano.WIDE + 8
const FADE := 0.4        # seconds to black, and as long back
const DONE_AFTER := 1.2  # seconds aboard with everything before the level is done

var ship: QuestShip
var wreck: QuestWreck
var grotto: QuestGrotto
var village: QuestVillage
var volcano: QuestVolcano
var places: Array[QuestPlace] = []
var here: QuestPlace             # where the cat is
var chart: QuestChart
var deaths := 0
var done := false

var _on_coin: Callable
var _on_chest: Callable
var _greeted := false
var _told_whole := false
var _sailing: QuestPlace         # where to, while the screen fades
var _fade := 0.0                 # seconds left of it
var _veil: ColorRect
var _view_y := VIEW_Y
var _view_target := VIEW_Y
var _view_at := Vector2.ZERO
var _aboard_for := 0.0
var _time := 0.0
var _waves: Node2D
var _fleet: Array[Sprite2D] = []
var _bag: Control                # the pieces and the key, top left
var _message: Label


static func create(_plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> QuestLevel:
	var level := QuestLevel.new()
	level._on_coin = on_coin
	level._on_chest = on_chest
	level.process_physics_priority = 5    # after the cat has moved, before Main
	level.spawn = Vector2((SHIP_AT + QuestShip.ARRIVAL) * T, Art.surface_y(QuestShip.DECK))
	return level


## What Main has to know: there is nothing to draw up, but coins to count.
static func layout(seed_value: int, level: int) -> LevelPlan:
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	plan.quest = true
	plan.coins.append_array(QuestShip.COINS + QuestWreck.COINS + QuestGrotto.COINS
		+ QuestVillage.COINS + QuestVolcano.COINS)
	return plan


func _ready() -> void:
	_fleet = IslesScenery.backdrop(self)
	_build_water()
	ship = QuestShip.new(SHIP_AT, QuestShip.WIDE, _on_coin)
	wreck = QuestWreck.new(WRECK_AT, QuestWreck.WIDE, _on_coin)
	grotto = QuestGrotto.new(GROTTO_AT, QuestGrotto.WIDE, _on_coin)
	village = QuestVillage.new(VILLAGE_AT, QuestVillage.WIDE, _on_coin)
	volcano = QuestVolcano.new(VOLCANO_AT, QuestVolcano.WIDE, _on_coin)
	places = [ship, wreck, grotto, village, volcano]
	for place in places:
		add_child(place)
		place.told.connect(func(key: String) -> void: told.emit(key))
		place.aboard.connect(_sail.bind(ship))
		place.piece_found.connect(_show_pieces)
	here = ship
	_build_hud()


func give(player: Cat) -> void:
	cat = player
	for place in places:
		place.cat = player


func help_key() -> String:
	return "HELP_QUEST"


## Every piece there is to find is in the bag: nothing can be lost any more.
func clock_stopped() -> bool:
	return done


## Are the three pieces of the map aboard?
func map_whole() -> bool:
	return wreck.found and grotto.found and village.found


func _islands() -> Array[Dictionary]:
	return [
		{"name": "QUEST_WRECK", "place": wreck, "spot": Vector2(135, 200), "art": "quest/chart_wreck",
			"ready": true, "found": wreck.found},
		{"name": "QUEST_GROTTO", "place": grotto, "spot": Vector2(345, 290), "art": "cave/bat_000",
			"ready": true, "found": grotto.found},
		{"name": "QUEST_VILLAGE", "place": village, "spot": Vector2(560, 175), "art": "quest/chief_000",
			"ready": true, "found": village.found},
		{"name": "QUEST_VOLCANO", "place": volcano, "spot": Vector2(760, 280), "art": "quest/volcano",
			"ready": map_whole(), "found": false},
	]


func _physics_process(delta: float) -> void:
	_time += delta
	IslesScenery.sail_by(_fleet, delta)
	ship.rock(_time)
	if cat != null:
		_waves.queue_redraw()
	if cat == null:
		return
	if not _greeted and cat.state == Cat.Mood.PLAYING:
		_greeted = true
		told.emit("QUEST_START")
	if _sailing != null:
		_step_sail(delta)
	elif chart.visible:
		_step_chart()
	else:
		here.step(delta)
		if here == ship:
			_step_aboard(delta)
	_show_texts()


func _step_aboard(delta: float) -> void:
	if done or cat.state != Cat.Mood.PLAYING:
		return
	if volcano.carrying:
		_aboard_for += delta
		if _aboard_for >= DONE_AFTER and cat.is_on_floor():
			done = true
			_on_chest.call()
		return
	if ship.at_helm() and Input.is_action_just_pressed("use"):
		chart.visible = true
		chart.islands = _islands()
		chart.refresh()
		cat.held = true
		cat.velocity = Vector2.ZERO
		Sound.play("lever")


func _step_chart() -> void:
	var move := int(Input.is_action_just_pressed("move_right")) \
		- int(Input.is_action_just_pressed("move_left"))
	if move != 0:
		chart.selected = posmod(chart.selected + move, chart.islands.size())
		chart.refresh()
		Sound.play("lever", -8)
	if Input.is_action_just_pressed("move_down"):
		_close_chart()
	elif Input.is_action_just_pressed("use") or Input.is_action_just_pressed("jump"):
		var island: Dictionary = chart.islands[chart.selected]
		if island.ready:
			_close_chart()
			_sail(island.place)
		else:
			told.emit("QUEST_NEEDS_MAP")


func _close_chart() -> void:
	chart.visible = false
	cat.held = false


# The screen goes black, the cat is over there, and it comes back.
func _sail(to: QuestPlace) -> void:
	_sailing = to
	_fade = 2 * FADE
	cat.held = true
	cat.velocity = Vector2.ZERO
	Sound.play("gate")


func _step_sail(delta: float) -> void:
	var before := _fade
	_fade -= delta
	if before > FADE and _fade <= FADE:
		here = _sailing
		cat.respawn(here.arrival(), false)
		cat.held = true
		here.arrive()
		reset_view()
		_greet()
	_veil.color.a = clampf(1.0 - absf(_fade - FADE) / FADE, 0.0, 1.0)
	if _fade <= 0:
		_sailing = null
		_veil.color.a = 0.0
		cat.held = false


# A word on coming somewhere.
func _greet() -> void:
	if here == wreck and not wreck.found:
		told.emit("QUEST_ARRIVE_WRECK")
	elif here == grotto and not grotto.found:
		told.emit("QUEST_ARRIVE_GROTTO")
	elif here == village and not village.found:
		told.emit("QUEST_ARRIVE_VILLAGE")
	elif here == volcano:
		told.emit("QUEST_ARRIVE_VOLCANO")
	elif here == ship and map_whole() and not volcano.carrying and not _told_whole:
		_told_whole = true
		told.emit("QUEST_MAP_WHOLE")


func checkpoint(at: Vector2, current: Vector2) -> Vector2:
	return current if _sailing != null else here.checkpoint(at, current)


## Into the sea.
func fell(at: Vector2) -> bool:
	if _sailing != null or not here.fell(at):
		return false
	deaths += 1
	return true


func hurts(body: Rect2) -> bool:
	if _sailing != null or cat.state != Cat.Mood.PLAYING or not here.hurts(body):
		return false
	deaths += 1
	return true


func reset() -> void:
	chart.visible = false
	_sailing = null
	_veil.color.a = 0.0
	here.reset()


func reset_view() -> void:
	if cat == null:
		return
	_view_target = minf(VIEW_Y, cat.position.y - 80.0)
	_view_y = _view_target
	move_view(0.0)


func view_at() -> Vector2:
	return _view_at


## Up to the floor the cat stands on; a flight or a long fall pulls it along. With
## no time passed, the view is put where it belongs at once.
func move_view(delta: float) -> void:
	var half := get_viewport_rect().size.x / 2.0
	var bounds := here.bounds()
	if rigging_cat() or (cat.is_on_floor() and not cat.held):
		_view_target = minf(VIEW_Y, cat.position.y - 80.0)
	_view_y = _view_target if delta == 0 else lerpf(_view_y, _view_target, 1.0 - exp(-6.0 * delta))
	_view_y = minf(VIEW_Y, clampf(_view_y, cat.position.y - 240.0, cat.position.y + 220.0))
	var x := (bounds.x + bounds.y) / 2.0 if bounds.y - bounds.x <= 2 * half \
		else clampf(cat.position.x, bounds.x + half, bounds.y - half)
	_view_at = Vector2(x, _view_y)


## Is the cat hanging from a rope?
func rigging_cat() -> bool:
	return here.rigging.hanging != null


func _build_water() -> void:
	var plan := LevelPlan.new()
	for column in END:
		plan.ground.append(LevelPlan.GAP)
	LevelBuilder._build_water(self, plan, true)
	_waves = Node2D.new()
	_waves.z_index = -13
	_waves.draw.connect(func() -> void:
		# Only around where the cat is: the world is wide.
		IslesScenery.waves(_waves, Vector2(here.origin - 10, here.origin + here.wide + 10), _time))
	add_child(_waves)
	IslesScenery.rocks(self, END)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_bag = Control.new()
	_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag.draw.connect(func() -> void:
		for i in 3:
			QuestChart.draw_piece(_bag, i, Rect2(i * 56, 0, 46, 54), [wreck, grotto, village][i].found)
		here.draw_bag(_bag, 176.0))
	layer.add_child(_bag)
	_message = IslesLevel._label("", 30)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 118
	layer.add_child(_message)
	chart = QuestChart.new(_islands())
	chart.visible = false
	layer.add_child(chart)
	_veil = ColorRect.new()
	_veil.color = Color(0.02, 0.05, 0.1, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_veil)


func _show_pieces() -> void:
	_bag.queue_redraw()


func _show_texts() -> void:
	# Under the coins, and under the lives when there are some.
	_bag.position = Vector2(20, 164 if Settings.is_medium() else 76)
	_bag.visible = not done and not chart.visible
	_bag.queue_redraw()
	var key := "" if done or chart.visible or _sailing != null else here.hint()
	_message.text = "" if key.is_empty() else tr(key)
