class_name SeasonParts
## What level 10, the Season Garden, has of its own: the sundial, the season drop,
## what is there in one season only, and the spiders that sleep through winter.
## See docs/level-10-season-garden.md.

enum { SPRING, WINTER }

const T := Art.TILE
const FADE_SECONDS := 0.25    # of the pictures: what is solid changes at once
const OUTLINE := Color("2a1638")
## The blues of the frozen ponds (the ice shader of the Ice Caverns).
const ICE := [Color("2b4f7d"), Color("86b6dc"), Color("effaff")]


## The box of the cat, as in Cat.tscn.
static func body_of(cat: Cat) -> Rect2:
	return Rect2(cat.position - Vector2(28, 72), Vector2(56, 72))


## Something that is there in one season only. It never turns solid where the
## cat is: it waits until the cat has left. Until then, and in the other season,
## a faint outline shows where it will be.
class Seasonal extends Node2D:
	var rect: Rect2    # in the level, in pixels
	var when := WINTER
	var solid := false
	var _wanted := false
	var _shade := 0.0
	var _picture := Node2D.new()
	var _shape := CollisionShape2D.new()

	func _init(where: Rect2, season: int, one_way: bool) -> void:
		rect = where
		when = season
		var body := StaticBody2D.new()
		body.position = rect.get_center()
		_shape.shape = RectangleShape2D.new()
		_shape.shape.size = rect.size
		_shape.one_way_collision = one_way
		_shape.disabled = true
		body.add_child(_shape)
		add_child(body)
		add_child(_picture)

	## The body the cat stands on.
	func body() -> StaticBody2D:
		return get_child(0)

	func set_season(season: int) -> void:
		_wanted = season == when
		if not _wanted:
			_set_solid(false)

	## Every frame, after the cat has moved.
	func step(cat_box: Rect2, delta: float) -> void:
		# A pixel less all round: standing against it is not being inside.
		if _wanted and not solid and not rect.intersects(cat_box.grow(-1)):
			_set_solid(true)
		var shade := move_toward(_shade, 1.0 if solid else 0.0, delta / FADE_SECONDS)
		if shade != _shade:
			_shade = shade
			_picture.modulate.a = shade
			queue_redraw()

	func _ready() -> void:
		_picture.modulate.a = 0.0

	func _set_solid(now: bool) -> void:
		solid = now
		_shape.disabled = not now

	# Where it will be, so that the player can plan.
	func _draw() -> void:
		var ghost := Color(1, 1, 1, 0.45 * (1.0 - _shade))
		if ghost.a > 0:
			draw_rect(rect.grow(-2), ghost, false, 3.0)


## A block of snow: a step to climb on, or a wall in the way.
class Drift extends Seasonal:
	# The snow of an island tile of the pack, above its drips.
	const CAP := Rect2(0, 36, 256, 80)

	func _init(where: Rect2) -> void:
		super(where, WINTER, false)

	# A pile of the snow that caps the winter pack's ledges, one cap on another.
	func _ready() -> void:
		super()
		var count := maxi(2, roundi(rect.size.x / T))
		var width := rect.size.x / count
		var layers := maxi(1, roundi(rect.size.y / 48.0))
		var step := rect.size.y / layers
		for layer in layers:    # from the top: each covers the foot of the one above
			for i in count:
				var tile := "island-center-repeating"
				if i == 0:
					tile = "island-left-end"
				elif i == count - 1:
					tile = "island-right-end"
				var cap := AtlasTexture.new()
				cap.atlas = Art.tex("season/tiles/" + tile)
				cap.region = CAP
				var sprite := Sprite2D.new()
				sprite.texture = cap
				sprite.centered = false
				sprite.position = rect.position + Vector2(i * width, layer * step - 3)
				sprite.scale = Vector2(width / CAP.size.x, (step + 6) / CAP.size.y)
				_picture.add_child(sprite)


## The water of a pond, frozen: a floor, and a slippery one.
class Ice extends Seasonal:
	func _init(from: float, to: float) -> void:
		super(Rect2(from * T, Art.GROUND_Y, (to - from) * T, 20), WINTER, true)
		body().add_to_group(Cat.ICE_GROUP)

	func _ready() -> void:
		super()
		var look := ShaderMaterial.new()
		look.shader = load("res://scripts/ice_rock.gdshader")
		look.set_shader_parameter("dark", ICE[0])
		look.set_shader_parameter("mid", ICE[1])
		look.set_shader_parameter("light", ICE[2])
		# The ledge of the cave pack, in ice.
		var count := maxi(2, roundi(rect.size.x / T))
		var width := rect.size.x / count
		for i in count:
			var piece := "platform-short"
			if i == 0:
				piece = "platform-left-edge"
			elif i == count - 1:
				piece = "platform-right-edge"
			var sprite := Sprite2D.new()
			sprite.texture = Art.tex("cave/" + piece)
			sprite.material = look
			sprite.centered = false
			sprite.position = rect.position + Vector2(i * width, -4)
			sprite.scale = Vector2(width / sprite.texture.get_width(), 0.4)
			_picture.add_child(sprite)


## A vine across the air: a floor of spring, left by the Down key.
class Vine extends Seasonal:
	const SIZE := 0.34

	func _init(where: Rect2) -> void:
		super(where, SPRING, true)
		body().add_to_group(Cat.DROPPABLE_GROUP)

	func _ready() -> void:
		super()
		# The pack's hanging vine, laid flat, end to end.
		var art := Art.tex("jungle/vine_straight")
		var length := art.get_height() * SIZE
		var count := maxi(1, ceili(rect.size.x / length))
		for i in count:
			var sprite := Sprite2D.new()
			sprite.texture = art
			sprite.rotation = PI / 2.0
			sprite.scale = Vector2(SIZE, rect.size.x / count / art.get_height())
			sprite.position = rect.position + Vector2((i + 0.5) * rect.size.x / count, 8)
			_picture.add_child(sprite)


## Stands on the ground or on a floor: Up, and the cat scratches it, changing the
## season. A pillar of the winter pack's stones, with a dial drawn on top: no pack
## has a sundial.
class Sundial extends Node2D:
	signal turned
	var great := false
	var _season := SPRING
	var _used := false
	var _label: Label
	var _face := Node2D.new()

	func _init(is_great := false) -> void:
		great = is_great

	func _ready() -> void:
		z_index = -1
		var size := 1.4 if great else 1.0
		for i in 2:
			var stone := Sprite2D.new()
			stone.texture = Art.tex("season/stone")
			stone.scale = Vector2(34, 58) * size / stone.texture.get_size()
			stone.position = Vector2(0, -28 - i * 56) * size
			add_child(stone)
		_face.position = Vector2(0, -146) * size
		_face.scale = Vector2(size, size)
		_face.draw.connect(_draw_face)
		add_child(_face)

		_label = Label.new()
		_label.text = tr("SUNDIAL_HINT")
		_label.add_theme_font_size_override("font_size", 20)
		_label.add_theme_color_override("font_outline_color", OUTLINE)
		_label.add_theme_constant_override("outline_size", 6)
		_label.anchor_left = 0.5
		_label.position = Vector2(-150, -225 * size)
		_label.custom_minimum_size.x = 300
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.visible = false
		add_child(_label)

	func set_season(season: int) -> void:
		_season = season
		_face.queue_redraw()

	## The cat is on the floor beside it.
	func near(cat: Cat) -> bool:
		return cat.is_on_floor() and absf(cat.position.x - position.x) < 60 \
			and absf(cat.position.y - position.y) < 8

	## The great one is scratched once: spring comes back for good.
	func step(cat: Cat) -> void:
		var beside := near(cat) and not (great and _used)
		_label.visible = beside
		if beside and cat.state == Cat.Mood.PLAYING and Input.is_action_just_pressed("use"):
			_used = true
			cat.scratch(position.x)
			Sound.play("lever")
			turned.emit()

	func _draw_face() -> void:
		var dial := Color("ffd23f") if great else Color("ffe9a8")
		if _season == WINTER:
			dial = Color("bfe3ff")
		_face.draw_circle(Vector2.ZERO, 38, dial)
		_face.draw_arc(Vector2.ZERO, 38, 0, TAU, 32, OUTLINE, 4.0, true)
		for i in 8:
			var way := Vector2.from_angle(i * TAU / 8.0)
			_face.draw_line(way * 28, way * 34, OUTLINE, 3.0, true)
		# The shadow points one way in spring, the other in winter.
		var hand := Vector2(22, -15) if _season == SPRING else Vector2(-22, -15)
		_face.draw_line(Vector2.ZERO, hand, OUTLINE, 6.0, true)


## Floats in the air: touching it brings its season, even in mid-jump. A
## snowflake of the cave pack's crystals, or a flower of the spring pack.
class Drop extends Node2D:
	signal touched(season: int)
	const HALF := 36.0
	var season := WINTER
	var _now := SPRING
	var _time := 0.0
	var _art := Node2D.new()

	func _init(brings: int) -> void:
		season = brings

	func _ready() -> void:
		z_index = 1
		var glow := Sprite2D.new()
		glow.texture = Art.tex("cave/glow")
		glow.scale = Vector2(0.55, 0.55)
		glow.modulate = Color(0.55, 0.75, 1.0) if season == WINTER else Color(1.0, 0.65, 0.8)
		_art.add_child(glow)
		if season == WINTER:
			for i in 6:
				var arm := Sprite2D.new()
				arm.texture = Art.tex("cave/shard_2")
				arm.scale = Vector2(13, 34) / arm.texture.get_size()
				arm.rotation = i * PI / 3.0
				arm.position = Vector2.UP.rotated(arm.rotation) * 17.0
				_art.add_child(arm)
		else:
			var flower := AtlasTexture.new()
			flower.atlas = Art.tex("season/blossom_flower")
			flower.region = Rect2(126, 64, 96, 106)
			var sprite := Sprite2D.new()
			sprite.texture = flower
			sprite.scale = Vector2(0.7, 0.7)
			_art.add_child(sprite)
		add_child(_art)

	func set_season(now: int) -> void:
		_now = now
		# Nothing to do then: smaller rather than faint, to keep its colour.
		_art.scale = Vector2.ONE * (0.65 if _now == season else 1.0)
		_art.modulate.a = 0.8 if _now == season else 1.0

	func step(cat_box: Rect2, delta: float) -> void:
		_time += delta
		_art.position.y = sin(_time * 3.0) * 5.0
		if _now != season and Rect2(position - Vector2(HALF, HALF),
				Vector2(HALF, HALF) * 2).intersects(cat_box):
			touched.emit(season)


## A spider of spring. In winter it sleeps under a mound of snow, and it does not
## wake while the cat is on top of it.
class Sleeper extends Node2D:
	var spider: Spider
	var awake := true
	var _wanted := true
	var _mound: Sprite2D
	var _snore := Label.new()
	var _where: Rect2    # all the spider walks

	func _init(left: float, width: float, surface: float) -> void:
		spider = Spider.create(left, left + width, surface, 0.5, 1.0)
		_where = Rect2(left, surface - 54, width, 54)
		add_child(spider)
		_mound = Art.standing("season/snow_hill", Vector2(left + width / 2.0, surface + 3),
			130.0 / 300.0, 1)
		_mound.scale.y *= 1.6
		_mound.position.y = surface - 16
		_mound.visible = false
		add_child(_mound)
		_snore.text = "z z"
		_snore.add_theme_font_size_override("font_size", 22)
		_snore.add_theme_color_override("font_outline_color", OUTLINE)
		_snore.add_theme_constant_override("outline_size", 6)
		_snore.position = Vector2(left + width / 2.0 + 14, surface - 74)
		_snore.visible = false
		add_child(_snore)

	func set_season(season: int) -> void:
		_wanted = season == SPRING
		if not _wanted:
			_sleep(true)

	func step(cat_box: Rect2) -> void:
		if _wanted and not awake and not _where.intersects(cat_box):
			_sleep(false)

	func kills(body: Rect2) -> bool:
		return awake and spider.touches(body)

	func _sleep(asleep: bool) -> void:
		awake = not asleep
		spider.visible = awake
		spider.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
		_mound.visible = asleep
		_snore.visible = asleep
