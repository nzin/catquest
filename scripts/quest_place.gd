class_name QuestPlace
extends Node2D
## A place of level 12: the ship, or an island it sails to. All of them are in one
## world, side by side, and the sea chart takes the cat from one to another: see
## QuestLevel. The node stays at the origin: what it holds is placed in the world.

signal told(key: String)     # something to say on screen
signal aboard                # the cat leaves for its ship
signal piece_found           # its piece of the map

const T := Art.TILE

var cat: Cat
var origin: int      # its first column in the world
var wide: int        # in columns
var crabs: Array[IslesCrab] = []
var rigging := IslesRigging.new()    # what one swings from, there
var found := false       # its piece of the map
var boat := Vector2(-1000, 0)    # left of this column, at this height, one can leave
var _on_coin: Callable
var _time := 0.0


func _init(first: int, columns: int, on_coin: Callable) -> void:
	origin = first
	wide = columns
	_on_coin = on_coin


## A spot of the world, from a column of this place and a height in tiles.
func at(column: float, height: float) -> Vector2:
	return Vector2((origin + column) * T, Art.surface_y(height))


## Where the cat is put down when it comes.
func arrival() -> Vector2:
	return at(1.0, 0.0)


## The view stays between these, in pixels.
func bounds() -> Vector2:
	return Vector2(origin, origin + wide) * T


## A frame of the cat being here and on its own.
func step(delta: float) -> void:
	for crab in crabs:
		crab.step(delta, cat, catchable())
	if at_boat() and cat.state == Cat.Mood.PLAYING and Input.is_action_just_pressed("use"):
		aboard.emit()


func catchable() -> bool:
	return not cat.held and cat.state == Cat.Mood.PLAYING


func at_boat() -> bool:
	return cat.is_on_floor() and absf(cat.position.y - Art.surface_y(boat.y)) < 6 \
		and cat.position.x < at(boat.x, 0.0).x


## Has the cat gone where there is no coming back from: the sea, as a rule?
func fell(spot: Vector2) -> bool:
	return spot.y > Art.GROUND_Y + 60


## The cat has just been put down there.
func arrive() -> void:
	pass


## Draws on the player's bag, from `x`, what is being carried or counted here.
func draw_bag(_bag: Control, _x: float) -> void:
	pass


func hurts(body: Rect2) -> bool:
	for crab in crabs:
		if crab.hits(body):
			crab.gloat()
			told.emit("ISLES_CRAB")
			return true
	return false


## `at` is a floor the cat stands on: is it one to come back to?
func checkpoint(spot: Vector2, current: Vector2) -> Vector2:
	if crabs.any(func(crab: IslesCrab) -> bool: return crab.guards(spot)):
		return current
	return spot


## After a death. What was picked up and opened stays so.
func reset() -> void:
	rigging.reset()
	for crab in crabs:
		crab.reset()


## What to say at the top of the screen, as a key, or nothing.
func hint() -> String:
	if rigging.hanging != null:
		return "ISLES_LIANA"
	return "QUEST_ROW" if at_boat() else ""


## Its coins: columns of this place and heights.
func coins() -> Array:
	return []


func _build_coins() -> void:
	for spot: Vector2 in coins():
		var coin := Coin.new()
		coin.position = at(spot.x, spot.y)
		coin.collected.connect(_on_coin)
		add_child(coin)


func _add_crab(from: float, to: float, height: float, colour: String) -> void:
	var crab := IslesCrab.new((origin + from) * T, (origin + to) * T, Art.surface_y(height), colour)
	add_child(crab)
	crabs.append(crab)


## The place to leave from: left of `spot.x`, at height `spot.y`, with the
## rowing boat drawn up there.
func _moor(spot: Vector2) -> void:
	boat = spot
	var hull := Node2D.new()
	hull.position = at(maxf(spot.x - 1.2, 0.95), spot.y)
	hull.z_index = -2
	hull.draw.connect(func() -> void:
		var dark := Color("3b220f")
		var wood := Color("9a5f2c")
		var outline := PackedVector2Array([Vector2(-84, -46), Vector2(84, -46), Vector2(58, -4),
			Vector2(38, 2), Vector2(-46, 2), Vector2(-66, -8)])
		hull.draw_line(Vector2(-18, -52), Vector2(62, -84), dark, 9.0)    # the oar
		hull.draw_line(Vector2(-18, -52), Vector2(62, -84), Color("c98f4e"), 5.0)
		hull.draw_colored_polygon(outline, wood)
		hull.draw_line(Vector2(-76, -29), Vector2(76, -29), dark, 3.0)
		hull.draw_line(Vector2(-68, -14), Vector2(66, -14), dark, 3.0)
		outline.append(outline[0])
		hull.draw_polyline(outline, dark, 5.0, true)
		hull.draw_rect(Rect2(-90, -54, 180, 11), Color("c98f4e"))
		hull.draw_rect(Rect2(-90, -54, 180, 11), dark, false, 3.0))
	add_child(hull)


## Boards to stand on, from one column to another. Solid ones cannot be gone
## through from below, nor dropped through.
func _floor(from: float, to: float, height: float, solid := false) -> void:
	var rect := Rect2(at(from, height), Vector2((to - from) * T, 20))
	var boards := JungleParts.planks(rect.size.x)
	boards.position = rect.position
	boards.z_index = -3
	add_child(boards)
	var body := CastleParts.box(rect, not solid)
	if not solid:
		body.add_to_group(Cat.DROPPABLE_GROUP)
	add_child(body)


## A wall nothing passes, over all the height of the world.
func _wall(column: float) -> void:
	add_child(CastleParts.box(Rect2((origin + column) * T - 10, -2400, 20, 3800), false))


func _sprite(path: String, spot: Vector2, size: float, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex(path)
	sprite.position = spot
	sprite.scale = Vector2(size, size)
	sprite.z_index = z
	add_child(sprite)
	return sprite


## Sea in front of the hull of a ship, from one column to another: it floats in it.
func _sea_in_front(from: float, to: float) -> void:
	var water := Node2D.new()
	water.z_index = -1
	var left := (origin + from) * T
	var right := (origin + to) * T
	water.draw.connect(func() -> void:
		var top := Art.GROUND_Y + 66.0
		var near := Color(0.13, 0.42, 0.62, 0.94)
		var far := Color(0.27, 0.64, 0.82, 0.9)
		water.draw_polygon([Vector2(left, top), Vector2(right, top), Vector2(right, top + 900),
			Vector2(left, top + 900)], [far, far, near, near])
		water.draw_rect(Rect2(left, top, right - left, 4), Color(1, 1, 1, 0.75)))
	add_child(water)


## Something to be picked up, glowing and bobbing (see _bob).
func _treasure(spot: Vector2, z := 1) -> Node2D:
	var treasure := Node2D.new()
	treasure.position = at(spot.x, spot.y)
	treasure.set_meta("home", treasure.position.y)
	var glow := Sprite2D.new()
	glow.texture = Art.tex("cave/glow")
	glow.scale = Vector2(0.95, 0.95)
	glow.modulate = Color(1.0, 0.95, 0.6, 0.7)
	treasure.add_child(glow)
	treasure.z_index = z
	add_child(treasure)
	return treasure


func _reaches(treasure: Node2D) -> bool:
	return treasure.visible and cat.position.distance_to(treasure.position + Vector2(0, 40)) <= 75


# The island's own clock, for those that move things about.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PHYSICS_PROCESS:
		_time += get_physics_process_delta_time()


func _bob(treasure: Node2D) -> void:
	var home: float = treasure.get_meta("home")
	treasure.position.y = home + sin(_time * 3.0) * 6.0


## The piece of the map of this island, waiting to be taken.
func _map_piece(spot: Vector2, part: int) -> Node2D:
	var treasure := _treasure(spot)
	var piece := Node2D.new()
	piece.draw.connect(func() -> void:
		QuestChart.draw_piece(piece, part, Rect2(-34, -40, 68, 80), true))
	treasure.add_child(piece)
	return treasure


func _take_piece(treasure: Node2D) -> void:
	treasure.visible = false
	found = true
	piece_found.emit()
	Sound.play("chest")


## A picture drawn small in the bag, `high` pixels, its middle at `spot`.
static func _icon(bag: Control, picture: Texture2D, spot: Vector2, high: float) -> void:
	var shown := picture.get_size() * (high / picture.get_height())
	bag.draw_texture_rect(picture, Rect2(spot - shown / 2.0, shown), false)
