class_name JungleLevel
extends StoryLevel
## Level 9, the Jungle and the Mine: builds what JungleGenerator laid out and
## runs it. A home in a hollow tree (JungleHouse) with two locked doors: one key
## is at the far end of the trees, the other deep in the mine.
##
## The mine is in the cliff west of the start: one world, a tube takes the cat from
## the far end of the trees into the cliff, and the camera follows. `area` says
## where it is: "above", in the "mine", or on the cart "ride" out of it. Main asks `hurts`, `fell`,
## `checkpoint`, `spiders`, and for the camera `move_view` and `view_at`.

const T := Art.TILE
const VIEW_Y := 360.0          # the view on the floor
const RIDE_SPEED := 550.0
const LANDED_SECONDS := 0.4    # landed, before the cat hops out
const HOP_SECONDS := 0.45
const DOOR_NEAR := 130.0
const OUTLINE := Color("2a1638")
const SKY_HIGH := Color("78cbe6")
const SKY_LOW := Color("e6fbdc")
const STONE := Color("8d93a8")

var area := "above"
var keys := {"gold": false, "blue": false}
var used := 0                  # keys spent on the doors
var fish := 0                  # golden fish found

var _plan: LevelPlan
var _data: Dictionary          # LevelPlan.jungle
var _on_coin: Callable
var _random := RandomNumberGenerator.new()
var _art := {}                 # what _draw uses, by path: see _tex
var _backdrop: Array = []      # the sky and the far jungle
var _above: Node2D
var _mine: MineCave
var _ride: CartRide

var _springs: Array[CastleParts.Spring] = []
var _buds: Array = []          # the springboards of the floor not there yet
var _boards: Array = []        # every floor of boards, as [x, h, width]
var _trees: Node2D             # what is drawn under them
var _floor: JungleFloor        # the vines, monkeys and temple under them
var _cannons: Array[CastleParts.Cannon] = []
var _ferries: Array[JungleParts.Ferry] = []
var _crumbles: Array[JungleParts.Crumble] = []
var _thorns: Array[JungleParts.Thorns] = []
var _spiders: Array[Spider] = []
var _doors: Array[JungleParts.WoodDoor] = []
var _fish_above: Array[JungleParts.Fish] = []
var _fish_below: JungleParts.Fish
var _east := 0.0               # the face of the cliff, in pixels
var _tube: TreeSlide           # from the trees into the mine
var _face: Node2D              # the rock of the cliff, hiding the mine from outside
var _beyond: Node2D            # the rock past the mine's east wall, under the grass
var _gold_key: JungleParts.Key
var _blue_key: JungleParts.Key

var _map: MineMap
var _all_spiders: Array[Spider] = []    # of the floor, the trees and the mine
var _guarded_spiders: Array[Spider] = []    # those, and the guards of medium
var _hop := -1.0               # seconds into the hop out of the cart, or -1
var _hop_from: Vector2
var _hop_to: Vector2
var _blend := 1.0              # of the view, on its way from one place to another
var _blend_seconds := 1.0
var _blend_from: Vector2
var _lamps: Node2D
var _lit := [false, false]
var _refused := 0.0            # before saying again that a door is locked

var _ride_done := 0.0
var _view_y := VIEW_Y
var _view_target := VIEW_Y
var _key_icons := {}
var _fish_label: Label
var _hint: Label


static func create(plan: LevelPlan, on_coin: Callable, on_chest: Callable) -> JungleLevel:
	var level := JungleLevel.new()
	level._plan = plan
	level._data = plan.jungle
	level._on_coin = on_coin
	level._east = plan.jungle.west * T
	level._random.seed = plan.seed_value ^ 0x70b1
	level.process_physics_priority = 5    # after the cat has moved, before Main
	level.spawn = CastleParts.px(plan.spawn_column + 0.5, 0.0)
	level._build_backdrop()
	level._build_mine()
	level._build_above(on_chest)
	level._build_cliff()
	level._build_hud()
	level._all_spiders.assign(level._spiders + level._mine.spiders)
	level._guarded_spiders.assign(level._all_spiders + level._mine.guard_beasts)
	return level


func _physics_process(delta: float) -> void:
	if cat == null:
		return
	_refused -= delta
	if area == "ride":
		_step_ride(delta)
		return
	_update_area()
	_step_above(delta)
	_step_mine()
	_face.modulate.a = move_toward(_face.modulate.a, 0.0 if area == "mine" else 1.0,
		2.0 * delta)
	_beyond.visible = area == "mine"    # outside it would hide the water of the floor
	_blue_key.step(cat, delta)
	_fish_below.step(cat, delta)


# Past the face of the cliff is the mine: only the tube takes the cat there.
func _update_area() -> void:
	var now := _area_of(cat.position)
	if now != area:
		var from := view_at()
		_enter(now)
		_glide_from(from, 0.8)


func _area_of(at: Vector2) -> String:
	return "mine" if at.x < _east else "above"


func _enter(now: String) -> void:
	if now != area:
		area = now
		Sound.start_music("cave_music" if area == "mine" else "music")
	_map.visible = area == "mine"


# ------------------------------------------------------------- what Main asks

func give(player: Cat) -> void:
	cat = player
	_mine.cat = player
	_floor.cat = player

func spiders() -> Array[Spider]:
	return _guarded_spiders if Settings.is_medium() else _all_spiders


# Nothing on the cart ride can.
func hurts(body: Rect2) -> bool:
	return area != "ride" and (_mine.hurts(body)
		or _thorns.any(func(t: JungleParts.Thorns) -> bool: return t.hurts(body))
		or _floor.hurts(body))


func fell(at: Vector2) -> bool:    # into the water: there is none in the mine
	return area != "ride" and at.y > Art.GROUND_Y + 60 and at.x > _east


## Where to come back to: the floor at the start of the piece of the trees, the
## side of the mine's room the cat came in by, or the last safe spot of the floor,
## out of the monkeys' reach.
func checkpoint(at: Vector2, current: Vector2) -> Vector2:
	var column := at.x / T
	if cat.riding:    # in the tube
		return current
	if area == "mine":
		return _mine.position + _mine.back    # the side of the room it came in by

	if area == "ride" or _floor.guards(at):
		return current

	var h := (Art.GROUND_Y - at.y) / T
	for entry: Dictionary in _data.entries:
		if absf(h - entry.h) < 0.1 and column > entry.from + 0.3 and column < entry.to - 0.3:
			return CastleParts.px(entry.x, entry.h)
	var level := roundi(h)
	if absf(h - level) > 0.05 or level < 0 or level > 1:
		return current
	var c := floori(column)
	var wide := range(c - 1, c + 2).all(func(i: int) -> bool:
		return _plan.elevation_at(i) >= level)
	var crate := _plan.crates.any(func(k: Vector2i) -> bool: return absi(k.x - c) <= 1)
	var spider: bool = _data.spiders.any(func(s: Array) -> bool:
		return s[1] == level and c >= s[0] - 2 and c <= s[0] + s[2] + 1)
	return CastleParts.px(c + 0.5, level) if wide and not crate and not spider else current


## After a death: the traps are back. Keys, levers and doors stay as they are.
func reset() -> void:
	_tube.reset()
	_floor.reset()
	for cannon in _cannons:
		cannon.reset()
	for crumble in _crumbles:
		crumble.reset()
	for ferry in _ferries:
		ferry.reset()
	_mine.reset()
	if area == "ride":    # off the rails, however: back to the vault
		cat.unride()
		cat.visible = true
		remove_child(_ride)
		_ride.queue_free()
		_park_ride()
		_mine.backdrop.modulate.a = 1.0
		_hint.text = ""
		area = "mine"


func riding_coins() -> int:
	return _ride.coins_taken if area == "ride" else 0


func move_view(delta: float) -> void:
	_blend = minf(1.0, _blend + delta / _blend_seconds)
	if area == "ride":
		return
	if cat.is_on_floor() or _tube.riding:
		_view_target = cat.position.y - 100
	var goal := _within(_view_target)
	_view_y = lerpf(_view_y, goal, 1.0 - exp(-6.0 * delta))
	# A long fall or a high flight must not leave the screen.
	if area == "mine":
		_view_y = clampf(_view_y, cat.position.y - 300, cat.position.y + 220)
	else:
		_view_y = clampf(_view_y, _within(cat.position.y - 240), _within(cat.position.y + 200))


func view_at() -> Vector2:
	if _blend >= 1.0:
		return _view_of_area()
	return _blend_from.lerp(_view_of_area(), smoothstep(0.0, 1.0, _blend))


# The view goes on from `from` to where it now belongs, without a jump.
func _glide_from(from: Vector2, seconds: float) -> void:
	_blend_from = from
	_blend_seconds = seconds
	_blend = 0.0


func _view_of_area() -> Vector2:
	var half := get_viewport_rect().size / 2.0
	if area == "ride":
		return _ride.view(half)
	var x := cat.position.x
	if area == "mine":
		var left := _mine.position.x + half.x - T
		var wide := MineMaze.TILES_WIDE * T
		x = clampf(x, left, maxf(left, _mine.position.x + wide + T - half.x))
	return Vector2(x, _view_y)


func reset_view() -> void:
	if cat != null and area != "ride":    # just put down on a floor
		_enter(_area_of(cat.position))
	_blend = 1.0
	_view_target = cat.position.y - 100 if cat != null else spawn.y - 100
	_view_y = _within(_view_target)


func _within(y: float) -> float:
	if area == "mine":    # from the top of the cliff to the bottom of the mine
		var half := get_viewport_rect().size.y / 2.0 if is_inside_tree() else 360.0
		var top := _mine.position.y + half
		return clampf(y, top, maxf(top, _mine.position.y + _mine.height - half))
	return minf(VIEW_Y, y)


# ---------------------------------------------------------------------- above

func _step_above(delta: float) -> void:
	_floor.step(delta)
	for spring in _springs:
		spring.step(cat, delta)
	for cannon in _cannons:
		cannon.step(cat, delta)
	for ferry in _ferries:
		ferry.step(cat, delta)
	for crumble in _crumbles:
		crumble.step(cat, delta)
	for one in _fish_above:
		one.step(cat, delta)
	_gold_key.step(cat, delta)
	_open_buds()
	_step_doors()
	_step_tube(delta)


# A springboard of the floor, on its board, is only there once the cat has stood
# in its grove.
func _open_buds() -> void:
	for bud: Dictionary in _buds.duplicate():
		var grove: Dictionary = _data.groves[bud.grove]
		if cat.is_on_floor() and cat.position.y < Art.surface_y(3.4) \
				and cat.position.x > grove.left * T and cat.position.x < grove.right * T:
			_buds.erase(bud)
			_add_board([bud.x - 0.8, bud.h, 1.6])
			_trees.queue_redraw()    # for its stilts
			_add_spring({"x": bud.x, "h": bud.h, "kind": "up", "dir": 1})
			Sound.play("life", -8)


func _step_doors() -> void:
	if used >= _doors.size():
		return
	var door := _doors[used]
	if absf(cat.position.x - door.position.x) > DOOR_NEAR \
			or absf(cat.position.y - Art.GROUND_Y) > 100:
		return
	var found := int(keys.gold) + int(keys.blue)
	if found > used:
		door.open()
		used += 1
		_show_keys()
	elif _refused <= 0:
		_refused = 4.0
		told.emit("DOOR_NEEDS_KEY")


# The tube takes the cat only with the key of the trees, as there is no way back,
# and no more once the cart has left the mine.
func _step_tube(delta: float) -> void:
	_tube.armed = keys.gold and _ride.state == CartRide.Run.WAITING
	_tube.step(cat, delta)
	if not keys.gold and _refused <= 0 and cat.position.distance_to(_tube.mouth_at()) < 90:
		_refused = 4.0
		told.emit("PIPE_NEEDS_KEY")


# ------------------------------------------------------------------------ moves

# The cat stands at `at`, on a floor.
func _stand(at: Vector2) -> void:
	cat.respawn(at, false)


# The cart waits in the vault, its rails running on under the whole level.
func _park_ride() -> void:
	var at: Vector2 = _mine.position + _data.mine.cart * T - Vector2(0, 18)
	_ride = CartRide.new(RIDE_SPEED, true, _data.spring_at, Art.GROUND_Y - at.y)
	_ride.position = at
	_ride.changed.connect(func() -> void: coins_changed.emit())
	add_child(_ride)


# The cat gets in: the ride begins where the cart stands.
func _start_ride() -> void:
	var from := view_at()
	area = "ride"
	_map.visible = false
	_ride.board(cat)
	_glide_from(from, 0.8)
	_ride_done = 0.0
	_hop = -1.0
	_hint.text = tr("CART_GO")


func _step_ride(delta: float) -> void:
	if _hop >= 0:
		_step_hop(delta)
		return
	if _ride.state != CartRide.Run.WAITING:
		_hint.text = ""
	# What is behind in the mine gives way to what is behind along the tunnel.
	_mine.backdrop.modulate.a = move_toward(_mine.backdrop.modulate.a, 0.0, delta)
	if _ride.state == CartRide.Run.DONE:
		_ride_done += delta
		if _ride_done >= LANDED_SECONDS:
			_hop = 0.0
			_hop_from = cat.position
			_hop_to = Vector2(_ride.to_global(_ride.landing()).x + 1.05 * T, Art.GROUND_Y)
			cat.unride()


# The cat hops out of the cart, towards the hollow tree.
func _step_hop(delta: float) -> void:
	_hop = minf(_hop + delta, HOP_SECONDS)
	var t := _hop / HOP_SECONDS
	cat.fly(_hop_from.lerp(_hop_to, t) + Vector2(0, -90.0 * 4.0 * t * (1.0 - t)))
	if t >= 1.0:
		_leave_ride()


# On foot by the hollow tree. The cart stays where it stopped, and planks are put
# over the hole it came out of.
func _leave_ride() -> void:
	var from := view_at()
	var taken := _ride.coins_taken
	_ride.release()
	area = "above"
	_mine.backdrop.modulate.a = 1.0
	for i in taken:
		_on_coin.call()
	coins_changed.emit()
	var at := CastleParts.px(_data.gate + JungleGenerator.WAY_OUT - 1.5, 0.0)
	var cover := JungleParts.planks(3 * T)
	cover.position = at
	cover.z_index = -4
	_above.add_child(cover)
	_stand(_hop_to)
	_hop = -1.0
	_view_target = cat.position.y - 100
	_view_y = _within(_view_target)
	_glide_from(from, 1.2)
	Sound.start_music("music")
	told.emit("JUNGLE_OUT")


# ----------------------------------------------------------------------- the mine

func _step_mine() -> void:
	var feet := cat.position - _mine.position
	_mine.set_guarded(Settings.is_medium())    # the menu may change it at any time
	if area == "mine":
		_mine.follow(feet)

	var lit := [_mine.pulled(MineMaze.LAMP_WIRES[0]), _mine.pulled(MineMaze.LAMP_WIRES[1])]
	if lit != _lit:
		_lit = lit
		_lamps.queue_redraw()
		if lit[0] and lit[1]:
			_mine.set_gates(MineMaze.VAULT_WIRE, true)
			told.emit("VAULT_OPEN")
		else:
			told.emit("LAMP_ONE")

	if keys.blue and _ride.state == CartRide.Run.WAITING and cat.is_on_floor() \
			and absf(cat.position.x - _ride.position.x) < 50 \
			and absf(feet.y - _data.mine.cart.y * T) < 8:
		_start_ride()


# ----------------------------------------------------------------- keys and fish

func _take_key(colour: String) -> void:
	keys[colour] = true
	_show_keys()
	extra_life.emit()
	told.emit("KEY_FOUND_" + colour.to_upper())


func _take_fish() -> void:
	fish += 1
	_fish_label.text = tr("FISH").format([fish, 3])
	if fish >= 3:
		extra_life.emit()
		told.emit("ALL_FISH")


func _add_fish(parent: Node, at: Vector2) -> JungleParts.Fish:
	var one := JungleParts.Fish.new()
	one.position = at
	one.taken.connect(_take_fish)
	parent.add_child(one)
	return one


func _add_key(parent: Node, colour: String, at: Vector2) -> JungleParts.Key:
	var key := JungleParts.Key.new(colour)
	key.position = at
	key.taken.connect(_take_key.bind(colour))
	parent.add_child(key)
	return key


func _add_coin(parent: Node, at: Vector2) -> void:
	var coin := Coin.new()
	coin.position = at
	coin.collected.connect(_on_coin)
	parent.add_child(coin)


func _build_hud() -> void:
	var cover := CanvasLayer.new()    # under the HUD of Main, which comes after
	add_child(cover)
	_map = MineMap.create_map(self, _mine, _data.mine)
	_map.visible = false
	cover.add_child(_map)

	var x := 44.0
	for colour: String in ["gold", "blue"]:
		var icon := Sprite2D.new()
		icon.texture = Art.tex("jungle/key_" + colour)
		icon.scale = Vector2(0.45, 0.45)
		icon.position = Vector2(x, 182)
		x += 40
		cover.add_child(icon)
		_key_icons[colour] = icon
	_show_keys()

	_fish_label = Label.new()
	_fish_label.position = Vector2(24, 204)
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


# A key is bright while the cat holds it, and dim once it is in its door.
func _show_keys() -> void:
	var spent := used
	for colour: String in _key_icons:
		var icon: Sprite2D = _key_icons[colour]
		icon.visible = keys[colour]
		icon.modulate.a = 0.35 if keys[colour] and spent > 0 else 1.0
		if keys[colour]:
			spent -= 1


# ---------------------------------------------------------------------- building

func _build_mine() -> void:
	var mine: Dictionary = _data.mine
	var plan := LevelPlan.new()
	plan.seed_value = _plan.seed_value
	plan.cave = mine.cave
	plan.maze = mine.maze
	plan.floors.assign(mine.floors)
	_mine = MineCave.create_mine(plan, _on_coin, true)
	_mine.position = Vector2(0, Art.surface_y(JungleGenerator.MOUTH_H)
		- MineMaze.floor_of(MineMaze.ENTRANCE.y) * T)
	_mine.post_guards(mine.guards)
	_beyond = _mine.build_beyond(Art.GROUND_Y - _mine.position.y, 14 * T)
	_beyond.visible = false
	add_child(_mine)

	_blue_key = _add_key(_mine, "blue", mine.key * T)
	_fish_below = _add_fish(_mine, mine.fish * T)

	# The way out on the right is for the cart only: the cat stops at the face of
	# the cliff.
	_mine.add_child(CastleParts.box(Rect2(_east, (mine.cart.y - CaveMaze.FLOOR) * T,
		20, CaveMaze.FLOOR * T), false))
	_park_ride()

	# The two lamps over the vault gate, one for each lever.
	_lamps = Node2D.new()
	_lamps.z_index = -4
	_lamps.draw.connect(_draw_lamps)
	_mine.add_child(_lamps)


func _draw_lamps() -> void:
	var lamp := _tex("mine/lamp")
	var chain := _tex("mine/chain")
	for i in 2:
		var at: Vector2 = _data.mine.lamps[i] * T
		_lamps.draw_texture_rect(chain, Rect2(at.x - 6, at.y - 90, 12, 90), false)
		if _lit[i]:
			_lamps.draw_circle(at + Vector2(0, 40), 62, Color(1.0, 0.85, 0.35, 0.25))
			_lamps.draw_circle(at + Vector2(0, 40), 34, Color(1.0, 0.9, 0.5, 0.45))
		var size := lamp.get_size() * (80.0 / lamp.get_height())
		_lamps.draw_texture_rect(lamp, Rect2(at - Vector2(size.x / 2, 0), size), false,
			Color.WHITE if _lit[i] else Color(0.35, 0.35, 0.45))


func _build_backdrop() -> void:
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
	_backdrop.append(sky)

	# Hills, vines and trunks, the farthest first and palest.
	for depth: Array in [["jungle/far_1", 0.12, 0.25, 0.55, -103],
			["jungle/far_2", 0.25, 0.4, 0.6, -102], ["jungle/far_3", 0.45, 0.6, 0.8, -101]]:
		var picture := Art.tex(depth[0])
		var layer := Parallax2D.new()
		layer.scroll_scale = Vector2(depth[1], depth[2])
		layer.repeat_size = Vector2(picture.get_width(), 0)
		layer.repeat_times = 5
		layer.z_index = depth[4]
		var sprite := Sprite2D.new()
		sprite.texture = picture
		sprite.centered = false
		sprite.position = Vector2(0, Art.GROUND_Y + 90 - picture.get_height())
		sprite.modulate.a = depth[3]
		layer.add_child(sprite)
		if depth[0] != "jungle/far_1":    # its trunks would stop short in the sky
			# The same again above, mirrored. The top row of pixels is half clear:
			# left out, or it shows as a line where the two meet.
			sprite.region_enabled = true
			sprite.region_filter_clip_enabled = true
			sprite.region_rect = Rect2(0, 1, picture.get_width(), picture.get_height() - 1)
			sprite.position.y += 1
			var above := sprite.duplicate() as Sprite2D
			above.flip_v = true
			above.position.y -= picture.get_height() - 1
			layer.add_child(above)
		add_child(layer)
		_backdrop.append(layer)


func _build_above(on_chest: Callable) -> void:
	_above = Node2D.new()
	add_child(_above)
	LevelBuilder._build_water(_above, _plan, true)
	# Over the mine its own rock holds the cat up, open where the hole is.
	LevelBuilder._build_colliders(_above, _plan, true, Vector2i(0, _data.west))
	_layer(-10, _draw_ground)
	_trees = _layer(-14, _draw_trees)
	_decorate()
	for crate in _plan.crates:
		LevelBuilder._build_crate(_above, crate.x, crate.y)

	for d: Array in _data.decks:
		_add_board(d)
	for c: Array in _data.crumbles:
		var crumble := JungleParts.Crumble.new({"x": c[0], "h": c[1], "w": c[2]})
		_above.add_child(crumble)
		_crumbles.append(crumble)
	for patch: Array in _data.thorns:
		var thorns := JungleParts.Thorns.new(patch)
		_above.add_child(thorns)
		_thorns.append(thorns)
	for spring: Dictionary in _data.springs:
		_add_spring(spring)
	_buds = _data.buds.duplicate()
	for data: Dictionary in _data.cannons:
		var cannon := CastleParts.Cannon.new()
		cannon.dir = data.dir
		cannon.folder = "jungle"
		cannon.position = CastleParts.px(data.x, data.h)
		_above.add_child(cannon)
		_cannons.append(cannon)
	for data: Dictionary in _data.ferries:
		var ferry := JungleParts.Ferry.new(data)
		_above.add_child(ferry)
		_ferries.append(ferry)
	_layer(-6, _draw_ropes)
	for walk: Array in _data.spiders:
		var spider := Spider.create(walk[0] * T, (walk[0] + walk[2]) * T,
			Art.surface_y(walk[1]), _random.randf(), 1.0 if _random.randi_range(0, 1) else -1.0)
		_above.add_child(spider)
		_spiders.append(spider)
	for coin: Vector2 in _data.coins:
		_add_coin(_above, CastleParts.px(coin.x, coin.y))
	for at: Vector2 in _data.fish:
		_fish_above.append(_add_fish(_above, CastleParts.px(at.x, at.y)))
	_gold_key = _add_key(_above, "gold", CastleParts.px(_data.key.x, _data.key.y))
	_tube = TreeSlide.new(_data.pipe, _on_coin)
	_tube.post_foot = Art.GROUND_Y
	_tube.post_from = _east
	for column in range(_data.west, _data.gate):
		if _plan.elevation_at(column) == LevelPlan.GAP:
			_tube.wet.append(Vector2(column - 0.4, column + 1.4) * T)
	_above.add_child(_tube)
	_layer(-14, _draw_opening)
	# Faded as one picture, or their trunks would show through their leaves.
	var far := CanvasGroup.new()
	far.z_index = -15
	far.self_modulate.a = 0.65
	_above.add_child(far)
	var trees := Node2D.new()
	trees.draw.connect(_draw_far_trees.bind(trees))
	far.add_child(trees)
	_floor = JungleFloor.new(_data)
	_floor.spilled.connect(func(count: int) -> void: coins_lost.emit(count))
	_floor.told.connect(func(key: String) -> void: told.emit(key))
	_above.add_child(_floor)
	_build_gate(on_chest)
	_build_signs()


# Wooden signs with an arrow painted on: see JungleGenerator._signs.
func _build_signs() -> void:
	var shape := PackedVector2Array([Vector2(-85, -26), Vector2(5, -26), Vector2(5, -60),
		Vector2(85, 0), Vector2(5, 60), Vector2(5, 26), Vector2(-85, 26)])
	for data: Dictionary in _data.signs:
		var post := Art.standing("props/sign_post_dark",
			CastleParts.px(data.column + 0.5, 0.0) + Vector2(0, 4), 0.3, -3)
		_above.add_child(post)
		var arrow := Polygon2D.new()
		arrow.polygon = shape
		arrow.color = Color("ffe28a")
		var outline := Line2D.new()
		outline.points = shape
		outline.closed = true
		outline.width = 12.0
		outline.default_color = Color("2a1638")
		outline.joint_mode = Line2D.LINE_JOINT_ROUND
		arrow.add_child(outline)
		arrow.position = Vector2(0, -86)    # the middle of the board
		if data.up:
			arrow.rotation = -PI / 2.0
			arrow.scale = Vector2(0.9, 0.9)
		post.add_child(arrow)


func _add_board(d: Array) -> void:
	var width: float = d[2] * T
	var at := CastleParts.px(d[0], d[1])
	var art := JungleParts.planks(width)
	art.position = at
	art.z_index = -4
	_above.add_child(art)
	var body := CastleParts.box(Rect2(at.x, at.y, width, 20), true)
	body.add_to_group(Cat.DROPPABLE_GROUP)
	_above.add_child(body)
	_boards.append(d)


func _add_spring(data: Dictionary) -> void:
	var spring := CastleParts.Spring.new(data)
	_above.add_child(spring)
	_springs.append(spring)

# What hides the mine from outside, and a collar where the tube goes in. It fades
# away once the cat is inside.
func _build_cliff() -> void:
	_face = Node2D.new()
	_face.z_index = 5    # over all that is in the mine
	_face.draw.connect(_draw_cliff)
	add_child(_face)
	var corners: Array = _data.pipe.parts[0][1]
	for i in corners.size() - 1:    # where the tube crosses the face
		var a := Vector2(corners[i][0], corners[i][1]) * T
		var b := Vector2(corners[i + 1][0], corners[i + 1][1]) * T
		if a.x >= _east and b.x < _east:
			var collar := Sprite2D.new()
			collar.texture = load("res://art/slide/pipe_collar.svg")
			collar.centered = false
			collar.offset = Vector2(-20, -72)
			collar.position = a.lerp(b, (a.x - _east) / (a.x - b.x)) + Vector2(0, -36)
			collar.rotation = (a - b).angle()
			collar.scale = Vector2(1.5, 1.25)
			_face.add_child(collar)


# The cliff as seen from outside: soil over all of the mine that stands above
# the grass, grass on its top and down its face, with ledges, an old door of the
# mine out of reach, a stone head and vines. The places are in tiles: west of the
# face (below zero) and above the grass.
func _draw_cliff() -> void:
	var top := _mine.position.y
	var columns: int = _data.west
	var east := columns * T
	var rows := roundi((Art.GROUND_Y - top) / T)    # above the grass
	var dull := Color(0.86, 0.84, 0.8)    # duller than the floor, so that it stands back
	var soil: Array[Texture2D] = [_tex("jungle/ground_fill"), _tex("jungle/ground_fill_2")]
	for column in range(-12, columns, 2):
		for row in rows + 3:    # to below the screen
			# Under the grass it is the floor's own soil. At the face the grass edge
			# gives the outline.
			var tint := dull if row < rows else Color.WHITE
			var width := 2.0 * T
			if column * T + width >= east and row < rows:
				width = east - column * T - (T - 8.0 if row == 0 else 40.0)
			_face.draw_texture_rect_region(soil[posmod(column / 2 + row, 2)],
				Rect2(column * T, top + row * T, width, T), Rect2(0, 0, width / T * 256, 256), tint)
	# Darker away from the face.
	var near := east - 3 * T
	var far := east - 9 * T
	var shade := Color(0.1, 0.07, 0.02, 0.35)
	_face.draw_polygon([Vector2(far, top), Vector2(near, top), Vector2(near, Art.GROUND_Y),
		Vector2(far, Art.GROUND_Y)], [shade, Color(shade, 0), Color(shade, 0), shade])
	_face.draw_rect(Rect2(-12 * T, top, far + 12 * T, rows * T), shade)

	var tops: Array[Texture2D] = [_tex("jungle/ground_top_1"), _tex("jungle/ground_top_2")]
	for column in range(-12, columns - 1):
		_face.draw_texture_rect_region(tops[posmod(column / 2, 2)],
			Rect2(column * T, top - 40, T, T), Rect2(posmod(column, 2) * 256, 0, 256, 256))
	var edge := _tex("jungle/cliff_edge")
	var y := top + T - 40
	while y < Art.GROUND_Y:
		var part := minf(2 * T, Art.GROUND_Y + 6 - y)
		_face.draw_texture_rect_region(edge, Rect2(east - T + 8, y, T, part),
			Rect2(0, 0, 256, part / T * 256), dull)
		y += 2 * T - 6
	_face.draw_texture_rect(_tex("jungle/cliff_corner"), Rect2(east - T + 8, top - 40, T, T), false, dull)

	_draw_wilds(rows)

	# What is seen from the floor. The stone head, at the foot.
	_on_cliff("jungle/stone_face", Vector2(-2.5, -0.1), 2.5)
	_on_cliff("mine/crystal_purple", Vector2(-4.3, 0.0), 0.7)
	_on_cliff("jungle/bush", Vector2(-3.7, -0.15), 0.85)
	_on_cliff("jungle/bush_2", Vector2(-1.2, -0.15), 0.6)
	_on_cliff("jungle/flower_1", Vector2(-0.75, -0.05), 0.75)
	_on_cliff("jungle/flower_3", Vector2(-4.9, -0.05), 0.65)
	_on_cliff("jungle/ground_leaves", Vector2(-0.45, -0.12), 0.4)
	# Ledges, each with something on it and under it.
	_on_cliff("jungle/vine_down", Vector2(-1.25, 1.15), 1.8)
	_ledge(Vector2(-0.85, 2.75), 0.65)
	_on_cliff("jungle/flower_2", Vector2(-0.55, 3.2), 0.55)
	_on_cliff("jungle/bush_2", Vector2(-1.1, 3.15), 0.5)
	_on_cliff("jungle/vine_down", Vector2(-5.6, 0.2), 1.7)
	_ledge(Vector2(-5.2, 1.7), 0.75)
	_on_cliff("jungle/bush", Vector2(-5.3, 2.2), 0.7)
	# The old door of the mine, on its planks, with a lamp.
	_on_cliff("mine/door", Vector2(-4.2, 3.35), 1.7)
	for i in 3:
		_on_cliff("mine/wood_single_platform", Vector2(-5.1 + i * 0.9, 3.05), 0.35)
	_on_cliff("mine/lamp", Vector2(-2.95, 4.1), 0.6)
	_on_cliff("mine/crystal_blue", Vector2(-0.95, 1.55), 0.45)
	_on_cliff("mine/crystal_orange", Vector2(-1.55, 5.0), 0.55)
	# Under the tube, and vines slung over it all.
	_ledge(Vector2(-1.0, 3.9), 0.6)
	_on_cliff("jungle/vine_sag", Vector2(-3.4, 4.9), 1.15)
	_on_cliff("jungle/vine_down", Vector2(-6.4, 3.0), 2.6)
	_on_cliff("jungle/leaves_dark", Vector2(-6.4, 5.1), 0.9)
	_on_cliff("jungle/leaves_light", Vector2(-0.5, 6.7), 0.8)
	_on_cliff("jungle/leaves_dark", Vector2(-4.5, 5.6), 0.8)    # on its two ends
	_on_cliff("jungle/leaves_light", Vector2(-2.35, 5.65), 0.75)


# The rest of the cliff, higher and farther from the face: seen from the tube.
func _draw_wilds(rows: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = _plan.seed_value ^ 0xc11f
	var columns: int = _data.west
	for x in range(-7, -columns - 12, -4):
		for h in range(0, rows - 1, 3):
			if x > -8 and h < 6:
				continue    # the part seen from the floor, placed by hand
			var at := Vector2(x + random.randf_range(-1.0, 1.0), h + random.randf_range(0.0, 1.0))
			match random.randi_range(0, 4):
				0:
					_ledge(at, random.randf_range(0.6, 0.8))
					_on_cliff("jungle/bush_2", at + Vector2(0.2, 0.45), 0.5)
				1:
					var hang := random.randf_range(1.6, 2.6)
					_on_cliff("jungle/vine_down", at, hang)
					_on_cliff("jungle/leaves_dark", at + Vector2(0, hang - 0.45), 0.8)
				2:
					_on_cliff("jungle/vine_sag", at, 1.1)
				3:
					_on_cliff("mine/crystal_%s" % ["blue", "orange", "purple"][random.randi_range(0, 2)],
						at, random.randf_range(0.4, 0.65))
				_:
					_on_cliff("jungle/leaves_light", at, random.randf_range(0.6, 0.9))
	for x in range(-2, -columns - 12, -3):    # what grows on the top
		var plant: String = ["jungle/bush", "jungle/plant", "jungle/flower_2"][posmod(x, 3)]
		_on_cliff(plant, Vector2(x + random.randf_range(-0.8, 0.8), rows - 0.1),
			random.randf_range(0.6, 0.9))


# A picture on the cliff's face, `tall` tiles high, the middle of its foot at `at`.
func _on_cliff(picture: String, at: Vector2, tall: float, tint := Color.WHITE) -> void:
	var texture := _tex(picture)
	var size := texture.get_size() * (tall * T / texture.get_height())
	var foot := Vector2((_data.west + at.x) * T, Art.GROUND_Y - at.y * T)
	_face.draw_texture_rect(texture, Rect2(foot - Vector2(size.x / 2, size.y), size), false, tint)


# A rock that sticks out, with its shadow.
func _ledge(at: Vector2, tall: float) -> void:
	_on_cliff("jungle/rock_4", at - Vector2(0.08, 0.18), tall, Color(0, 0, 0, 0.35))
	_on_cliff("jungle/rock_4", at, tall)


func _build_gate(on_chest: Callable) -> void:
	var gate: float = _data.gate
	_above.add_child(JungleHouse.new(CastleParts.px(gate + JungleGenerator.DOOR_1, 0),
		(gate + JungleGenerator.DOOR_2) * T, (gate + JungleGenerator.CHEST) * T))

	# The giant tree of the springboard to the first grove.
	var tree: float = (gate + JungleGenerator.GIANT_SPRING) * T
	for part: Array in [["jungle/trunk_2", Vector2(tree - 20, Art.GROUND_Y + 6), 0.82, -11],
			["jungle/leaves_dark", Vector2(tree - 110, Art.surface_y(4.1)), 0.9, -10],
			["jungle/leaves_light", Vector2(tree + 90, Art.surface_y(3.7)), 0.7, -10]]:
		_above.add_child(Art.standing(part[0], part[1], part[2], part[3]))

	for x: float in [JungleGenerator.DOOR_1, JungleGenerator.DOOR_2]:
		var door := JungleParts.WoodDoor.new()
		door.position = CastleParts.px(gate + x, 0)
		_above.add_child(door)
		_doors.append(door)
		# No way over: the wall goes on up out of reach.
		_above.add_child(CastleParts.box(Rect2(door.position.x - 45, Art.surface_y(20), 90,
			17 * T), false))

	var chest := Chest.new()
	chest.position = CastleParts.px(gate + JungleGenerator.CHEST, 0)
	chest.opened.connect(on_chest)
	_above.add_child(chest)


func _layer(z: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = z
	node.draw.connect(painter.bind(node))
	_above.add_child(node)
	return node


# A drawing does not keep its textures: without this they would be freed, and
# show as white.
func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]


# The ground: blocks of the jungle pack, two tiles to a picture.
func _draw_ground(node: Node2D) -> void:
	var tops: Array[Texture2D] = [_tex("jungle/ground_top_1"), _tex("jungle/ground_top_2")]
	var fill := _tex("jungle/ground_fill")
	for column in range(_data.west, _plan.width()):
		var h := _plan.elevation_at(column)
		if h == LevelPlan.GAP:
			continue
		# The temple's broken walls have their own stones: plain ground below.
		if _data.temple.stones.any(func(s: Array) -> bool:
				return column >= s[0] and column < s[0] + s[1]):
			h = 0
		var x := column * T
		var y := Art.surface_y(h)
		var half := Rect2((column % 2) * 256.0, 0, 256, 256)
		for row in range(1, h + 5):
			node.draw_texture_rect_region(fill, Rect2(x, y + row * T - 10, T, T), half)
		node.draw_texture_rect_region(tops[(column / 2) % 2], Rect2(x, y - 10, T, T), half)


# Under the trees: a trunk and leaves below each floor where a piece begins,
# and leaves here and there. No hanging vines for show: they would look like
# those to catch.
func _draw_trees(node: Node2D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = _plan.seed_value ^ 0x7ee
	var trunks: Array[Texture2D] = [_tex("jungle/trunk_1"), _tex("jungle/trunk_2")]
	var leaves: Array[Texture2D] = [_tex("jungle/leaves_dark"), _tex("jungle/leaves_light")]
	for entry: Dictionary in _data.entries:
		var top := Art.surface_y(entry.h)
		var trunk := trunks[random.randi_range(0, 1)]
		var size := trunk.get_size() * ((Art.GROUND_Y - top + 30) / trunk.get_height())
		var x: float = entry.x * T
		node.draw_texture_rect(trunk, Rect2(Vector2(x - size.x * 0.55, top - 10), size), false,
			Color(0.82, 0.8, 0.78))
	var stilt := _tex("mine/stilt")
	for d: Array in _boards:
		if d[1] < JungleGenerator.BUD_H + 1.0:    # a low board over the floor
			for part: float in [0.2, 0.8]:
				var x: float = (d[0] + d[2] * part) * T
				var foot := Art.surface_y(_plan.elevation_at(floori(x / T))) + 8
				node.draw_texture_rect(stilt, Rect2(x - 11, Art.surface_y(d[1]) + 14, 22,
					foot - Art.surface_y(d[1]) - 14), false)
			continue
		var at := CastleParts.px(d[0] + d[2] / 2.0, d[1])
		var cluster := leaves[random.randi_range(0, 1)]
		var size := cluster.get_size() * random.randf_range(0.45, 0.7)
		node.draw_texture_rect(cluster, Rect2(at + Vector2(-size.x / 2, -20), size), false,
			Color(0.85, 0.9, 0.85))


# The trees of the opening: scenery between the tube's posts, clear of the water,
# and short of the tube. Others, behind and paler, fill the sky.
func _draw_opening(node: Node2D) -> void:
	var leaves: Array[Texture2D] = [_tex("jungle/leaves_dark"), _tex("jungle/leaves_light")]
	# tiles from the cliff, tiles high, which trunk and leaves
	for tree: Array in [[1.4, 3.6, 0], [11.7, 4.8, 1], [22.5, 4.5, 0]]:
		_draw_tree(node, (_data.west + tree[0]) * T, Art.surface_y(tree[1]),
			_tex("jungle/trunk_%d" % (tree[2] + 1)), leaves[tree[2]], 0.7,
			Color(0.85, 0.88, 0.85))


func _draw_far_trees(node: Node2D) -> void:
	# tiles from the cliff, tiles high
	for tree: Array in [[5.8, 3.6], [18.3, 4.2], [29.0, 4.0]]:
		_draw_tree(node, (_data.west + tree[0]) * T, Art.surface_y(tree[1]),
			_tex("jungle/trunk_1"), _tex("jungle/leaves_dark"), 0.55, Color(0.75, 0.85, 0.85))


# A trunk from the floor up to `top`, thinnest at `x`, and leaves around its head.
func _draw_tree(node: Node2D, x: float, top: float, trunk: Texture2D, leaves: Texture2D,
		scale_of_leaves: float, tint: Color) -> void:
	var wide := 1.6 * T * scale_of_leaves + 0.3 * T
	node.draw_texture_rect(trunk, Rect2(x - wide * 0.3, top, wide, Art.GROUND_Y + 20 - top),
		false, tint)
	var size := leaves.get_size() * scale_of_leaves
	node.draw_texture_rect(leaves, Rect2(Vector2(x - size.x * 0.55, top - size.y * 0.4), size),
		false, tint)


func _draw_ropes(node: Node2D) -> void:
	var rope := _tex("jungle/rope")
	for ferry in _ferries:
		var y := ferry.rope_y()
		var x := minf(ferry.from, ferry.to) - 0.6 * T
		var end := maxf(ferry.from, ferry.to) + ferry.width + 0.6 * T
		var piece := 140.0
		for post: float in [x, end]:
			_draw_post(node, post, y - 30, Art.surface_y(JungleGenerator.BASE_H) + 10)
		while x < end:
			var wide := minf(piece, end - x)
			node.draw_texture_rect_region(rope, Rect2(x, y - 6, wide, 13),
				Rect2(0, 0, rope.get_width() * wide / piece, rope.get_height()))
			x += piece


# A post with a rope's coil at its head, its foot at `foot`: the plain wood
# below the coil is drawn as long as needed.
func _draw_post(node: Node2D, x: float, head: float, foot: float) -> void:
	var post := _tex("mine/post_2")
	var size := post.get_size()
	var coil := 0.6    # of the picture, from the top
	var tall := 118.0 * coil
	node.draw_texture_rect_region(post, Rect2(x - 22, head, 44, tall),
		Rect2(0, 0, size.x, size.y * coil))
	node.draw_texture_rect_region(post, Rect2(x - 22, head + tall, 44, foot - head - tall),
		Rect2(0, size.y * coil, size.x, size.y * (1.0 - coil)))


# Rocks, bushes and flowers on the floor. All behind the cat.
func _decorate() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = _plan.seed_value ^ 0x5eed
	# picture, scale
	var plants := [["jungle/bush", 0.6], ["jungle/bush_2", 0.45], ["jungle/plant", 0.55],
		["jungle/ground_leaves", 0.6], ["jungle/flower_1", 0.28], ["jungle/flower_2", 0.28],
		["jungle/flower_3", 0.28], ["jungle/rock_7", 0.45], ["jungle/rock_9", 0.4],
		["jungle/rock_5", 0.35], ["jungle/log", 0.45]]
	var way_out: float = _data.gate + JungleGenerator.WAY_OUT
	for column in range(_data.west + 1, _data.gate + 8):
		var h := _plan.elevation_at(column)
		if h == LevelPlan.GAP or _plan.elevation_at(column - 1) != h \
				or _plan.elevation_at(column + 1) != h:
			continue
		var crate := _plan.crates.any(func(k: Vector2i) -> bool:
			return absi(k.x - column) <= 1)
		var bare: bool = absf(column - way_out) > 2 and not _data.blocked.any(
			func(b: Array) -> bool: return column > b[0] and column < b[1])
		if random.randf() < 0.5 and bare and not crate:
			var plant: Array = plants[random.randi_range(0, plants.size() - 1)]
			_above.add_child(Art.standing(plant[0], Vector2((column + random.randf()) * T,
				Art.surface_y(h) + 8), plant[1], -7))
		if column % 13 == 5 and h == 0 and column < _data.gate - 6 and bare:
			var stone := Art.standing("jungle/rock_head" if random.randi_range(0, 2) == 0
				else "jungle/rock_%d" % [2, 3][random.randi_range(0, 1)],
				Vector2(column * T, Art.GROUND_Y + 10), 0.5, -12)
			stone.modulate = Color(0.8, 0.85, 0.85)
			_above.add_child(stone)
