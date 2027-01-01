class_name CastleParts
## What moves in the Sky Castle: platforms, springs, the cannon, the lever and the
## drawbridge, the button and the portcullis, saws, stones and balls of fire.

const DARK := Color("2a1638")
const ROPE := Color("c9a86a")


static func px(x: float, h: float) -> Vector2:
	return Vector2(x * Art.TILE, Art.surface_y(h))


static func picture(name: String, at: Vector2, size: float, z := 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("castle/" + name)
	sprite.scale = Vector2(size, size)
	sprite.position = at
	sprite.z_index = z
	return sprite


static func box(rect: Rect2, one_way: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = rect.size
	shape.one_way_collision = one_way
	body.add_child(shape)
	return body


## A wooden platform that slides between two places, or swings on its chain. It
## carries the cat. Its position is its left end, on its floor.
class Mover extends AnimatableBody2D:
	var data: Dictionary
	var width: float    # in pixels
	var time := 0.0
	var _chain: Node2D

	func _init(mover: Dictionary) -> void:
		data = mover
		width = mover.w * Art.TILE
		# Before it enters the tree: afterwards it would only move at the next step.
		position = place(0.0)

	func _ready() -> void:
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(width, 20)
		shape.position = Vector2(width / 2, 10)
		shape.one_way_collision = true
		add_child(shape)
		var plank := CastleParts.picture("plank", Vector2(width / 2, 18), 1.0, -1)
		plank.scale = Vector2(width / plank.texture.get_width(), 0.5)
		add_child(plank)
		# The rope and the pulley do not move with the platform.
		_chain = Node2D.new()
		_chain.z_index = -3
		_chain.draw.connect(_draw_chain)
		get_parent().add_child.call_deferred(_chain)

	## Where it is at a given time.
	func place(at: float) -> Vector2:
		if data.kind == "swing":
			var angle: float = data.arc * sin(TAU * (at / data.period + data.phase))
			var centre: Vector2 = CastleParts.px(data.anchor.x, data.anchor.y) \
				+ Vector2(sin(angle), cos(angle)) * data.length * Art.TILE
			return centre - Vector2(width / 2, 0)
		# There and back, waiting a moment at both ends.
		var there := 1.0 - absf(2.0 * fposmod(at / data.period + data.phase, 1.0) - 1.0)
		var along := clampf(there * 1.3 - 0.15, 0.0, 1.0)
		return CastleParts.px(data.a.x, data.a.y).lerp(CastleParts.px(data.b.x, data.b.y), along)

	func _physics_process(delta: float) -> void:
		time += delta
		position = place(time)
		if _chain != null:
			_chain.queue_redraw()

	func _draw_chain() -> void:
		var here := place(time)
		if data.kind == "swing":
			var anchor: Vector2 = CastleParts.px(data.anchor.x, data.anchor.y)
			for end in [8.0, width - 8.0]:
				_rope(anchor, here + Vector2(end, 4))
			_chain.draw_circle(anchor, 12, CastleParts.DARK)
			_chain.draw_circle(anchor, 7, CastleParts.ROPE)
			return

		var a := CastleParts.px(data.a.x, data.a.y)
		var b := CastleParts.px(data.b.x, data.b.y)
		var high := minf(a.y, b.y) - 2.2 * Art.TILE
		if absf(a.x - b.x) > 1:    # a rail above, the pulley running along it
			var left := Vector2(minf(a.x, b.x) + width / 2, high)
			var right := Vector2(maxf(a.x, b.x) + width / 2, high)
			_rope(left, right)
			for end in [left, right]:
				_chain.draw_circle(end, 9, CastleParts.DARK)
		var wheel := Vector2(here.x + width / 2, high)
		for end in [8.0, width - 8.0]:
			_rope(wheel, here + Vector2(end, 4))
		_chain.draw_circle(wheel, 15, CastleParts.DARK)
		_chain.draw_circle(wheel, 10, CastleParts.ROPE)
		_chain.draw_circle(wheel, 3, CastleParts.DARK)

	func _rope(from: Vector2, to: Vector2) -> void:
		_chain.draw_line(from, to, CastleParts.DARK, 6, true)
		_chain.draw_line(from, to, CastleParts.ROPE, 2, true)


## Red ones throw the cat straight up, blue ones far ahead.
class Spring extends Node2D:
	const UP := Vector2(0, -1550)     # about 5 tiles up
	const FAR := Vector2(700, -1300)  # about 8 tiles ahead
	var data: Dictionary
	var _sprite: Sprite2D
	var _sprung := 0.0

	func _init(spring: Dictionary) -> void:
		data = spring

	func _ready() -> void:
		position = CastleParts.px(data.x, data.h)
		_sprite = CastleParts.picture("spring_%s_1" % data.kind, Vector2.ZERO, 0.38)
		_sprite.flip_h = data.get("dir", 1) < 0
		add_child(_sprite)
		_show(1)

	func step(cat: Cat, delta: float) -> void:
		if _sprung > 0:
			_sprung -= delta
			if _sprung <= 0:
				_show(1)
		var feet := cat.position - position
		if absf(feet.x) < 50 and feet.y > -40 and feet.y < 6 and cat.velocity.y >= 0:
			var way := Vector2(data.get("dir", 1), 1)
			cat.launch(UP if data.kind == "up" else FAR * way, data.kind == "far")
			Sound.play("bounce")
			_sprung = 0.25
			_show(3)

	func _show(frame: int) -> void:
		_sprite.texture = Art.tex("castle/spring_%s_%d" % [data.kind, frame])
		_sprite.position.y = -_sprite.texture.get_height() * _sprite.scale.y / 2


## The cat hops in, the barrel swings, Space fires it where the barrel points.
class Cannon extends Node2D:
	# The highest shot stays under the next row of islands, 4.5 tiles up.
	const SPEED := 1650.0
	const LOW := 10.0      # degrees above the floor: too low falls short
	const HIGH := 45.0
	const PERIOD := 2.4    # there and back
	var loaded: Cat
	var angle := LOW       # in degrees
	var _barrel: Node2D
	var _label: Label
	var _time := 0.0
	var _rest := 0.0       # just fired: not to be caught again at once
	var dir := 1.0         # -1: it fires to the left
	var folder := "castle"    # of its pictures
	var speed := SPEED
	var low := LOW
	var high := HIGH

	func _ready() -> void:
		_barrel = Node2D.new()
		_barrel.position = Vector2(0, -66)
		var tube := Sprite2D.new()
		tube.texture = Art.tex(folder + "/cannon_barrel")
		tube.scale = Vector2.ONE * (154.0 / tube.texture.get_width())
		tube.position = Vector2(22, 0)
		_barrel.add_child(tube)
		_barrel.scale.x = dir
		add_child(_barrel)
		var base := Sprite2D.new()
		base.texture = Art.tex(folder + "/cannon_base")
		base.scale = Vector2.ONE * (132.0 / base.texture.get_width())
		base.flip_h = dir < 0
		base.position.y = -base.texture.get_height() * base.scale.y / 2
		add_child(base)
		_label = Cave._hint("CANNON_HINT", 190)
		add_child(_label)
		z_index = 2    # the cat goes in behind it
		_aim()

	## Where the cat flies off from.
	func muzzle() -> Vector2:
		return position + _barrel.position + _aimed() * 90

	func _aimed() -> Vector2:
		return Vector2.from_angle(deg_to_rad(-angle)) * Vector2(dir, 1)

	func step(cat: Cat, delta: float) -> void:
		_rest -= delta
		if loaded == null:
			# From its own floor only: not out of a jump on the row below.
			var near := absf(cat.position.x - position.x) < 55 and absf(cat.position.y - position.y) < 40
			if near and _rest <= 0 and cat.state == Cat.Mood.PLAYING:
				loaded = cat
				_time = 0.0
				cat.hold(position + _barrel.position)
				Sound.play("lever")
		else:
			_time += delta
			if Input.is_action_just_pressed("jump") and _time > 0.2:
				loaded = null
				_rest = 1.0
				cat.position = muzzle()
				cat.launch(_aimed() * speed, true)
				Sound.play("boom")
		_label.visible = loaded != null
		_aim()

	func _aim() -> void:
		var there := 0.7 if loaded == null else 1.0 - absf(2.0 * fposmod(_time / PERIOD, 1.0) - 1.0)
		angle = lerpf(low, high, there)
		_barrel.rotation = deg_to_rad(-angle) * dir

	func reset() -> void:
		loaded = null
		_rest = 0.0


## Up, when standing by it, pulls it: for good.
class Lever extends Node2D:
	signal pulled
	var done := false
	var _sprite: Sprite2D
	var _label: Label

	func _ready() -> void:
		_sprite = Art.standing("cave/lever_off", Vector2(0, 2), 0.48, -1)
		add_child(_sprite)
		_label = Cave._hint("LEVER_HINT", 130)
		add_child(_label)

	func step(cat: Cat) -> void:
		var near := absf(cat.position.x - position.x) < 60 and absf(cat.position.y - position.y) < 8
		_label.visible = near and not done
		if near and not done and cat.state == Cat.Mood.PLAYING and Input.is_action_just_pressed("use"):
			done = true
			cat.scratch(position.x)
			Sound.play("lever")
			_sprite.texture = Art.tex("cave/lever_on")
			pulled.emit()


## A plank hinged on the far side of the gap: up, it is a wall, down, a bridge.
class Drawbridge extends Node2D:
	const FALL_TIME := 1.2
	var data: Dictionary
	var down := false     # all the way: it can be walked on
	var _open := 0.0      # 0 up, 1 down
	var _falling := false
	var _wall: StaticBody2D
	var _deck: StaticBody2D
	var _plank: Sprite2D
	var _length: float

	func _init(bridge: Dictionary) -> void:
		data = bridge

	func _ready() -> void:
		_length = data.w * Art.TILE
		position = CastleParts.px(data.x + data.w, data.h)    # the hinge
		_plank = CastleParts.picture("plank", Vector2.ZERO, 1.0, -2)
		_plank.scale = Vector2(_length / _plank.texture.get_width(), 0.55)
		add_child(_plank)
		_wall = CastleParts.box(Rect2(-24, -_length, 30, _length), false)
		add_child(_wall)
		_deck = CastleParts.box(Rect2(-_length, 0, _length, 22), false)
		_deck.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(_deck)
		_place()

	func lower() -> void:
		_falling = true
		Sound.play("gate")

	func step(delta: float) -> void:
		if not _falling:
			return
		_open = minf(_open + delta / FALL_TIME, 1.0)
		_place()
		if _open >= 1.0:
			_falling = false
			down = true
			_wall.process_mode = Node.PROCESS_MODE_DISABLED
			_deck.process_mode = Node.PROCESS_MODE_INHERIT
			Sound.play("land")

	# The end of the plank, from the hinge.
	func _tip() -> Vector2:
		return Vector2.from_angle(deg_to_rad(lerpf(270.0, 180.0, _open * _open))) * _length

	func _place() -> void:
		_plank.position = _tip() / 2 + Vector2(0, 16 * _open)
		_plank.rotation = _tip().angle() + PI
		queue_redraw()

	func _draw() -> void:
		var post := Vector2(0, -data.w * Art.TILE - 30)    # where the chain hangs from
		draw_rect(Rect2(-4, post.y, 22, -post.y), Color("4a5578"))
		draw_line(post, _tip() * 0.92, CastleParts.DARK, 8, true)
		draw_line(post, _tip() * 0.92, Color("9aa8c8"), 3, true)


## Stepping on it raises the portcullis, for a few seconds.
class PushButton extends Node2D:
	signal pressed
	var _sprite: Sprite2D
	var _down := false

	func _ready() -> void:
		_sprite = CastleParts.picture("button_up", Vector2.ZERO, 0.3, -1)
		add_child(_sprite)
		_show()

	func step(cat: Cat) -> void:
		var on := absf(cat.position.x - position.x) < 44 and absf(cat.position.y - position.y) < 8
		if on != _down:
			_down = on
			_show()
			if on:
				pressed.emit()

	## Down for good: it is not stepped on any more.
	func stick() -> void:
		_down = true
		_show()

	func _show() -> void:
		_sprite.texture = Art.tex("castle/button_down" if _down else "castle/button_up")
		_sprite.position.y = -_sprite.texture.get_height() * _sprite.scale.y / 2


## The bars of a gate, sliding up inside a stone archway. The wall around it is
## the castle's to build.
class Portcullis extends Node2D:
	const TALL := 3 * Art.TILE
	const WIDE := 115.0    # of the opening
	# The inside of the arch in assets/, in its pixels: where the bars show.
	const ARCH := [Vector2(83, 408), Vector2(83, 190), Vector2(100, 162), Vector2(120, 144),
		Vector2(150, 125), Vector2(190, 107), Vector2(236.5, 91), Vector2(283, 107),
		Vector2(323, 125), Vector2(353, 144), Vector2(373, 163), Vector2(390, 190),
		Vector2(390, 408)]
	const INNER := 307.0      # how wide the inside is, there
	const SPRING := 220.0     # below this line the sides run straight down
	var seconds: float    # how long it stays up
	var left := 0.0       # of them, still
	var stays := false    # up for good
	var lifted := 0.0     # 0 shut, 1 up
	var _opening := PackedVector2Array()
	var _bars: Texture2D
	var _body: StaticBody2D
	var _label: Label

	func _init(time: float) -> void:
		seconds = time

	func _ready() -> void:
		z_index = -3
		_bars = Art.tex("castle/portcullis")
		# The arch keeps its shape; only its straight sides are fitted to the height.
		var size := WIDE / INNER
		var bend := (SPRING - 91.0) * size    # from the point of the arch down to them
		var stretch := (TALL - bend) / (408.0 - SPRING)
		for point: Vector2 in ARCH:
			var y := -TALL + (point.y - 91.0) * size if point.y <= SPRING \
				else -TALL + bend + (point.y - SPRING) * stretch
			_opening.append(Vector2((point.x - 236.5) * size, y))
		_arch(Rect2(0, 0, 470, SPRING), Vector2(-236.5 * size, -TALL - 91.0 * size),
			Vector2(size, size))
		_arch(Rect2(0, SPRING, 470, 416 - SPRING), Vector2(-236.5 * size, -TALL + bend),
			Vector2(size, stretch))
		_body = CastleParts.box(Rect2(-45, -TALL, 90, TALL), false)
		add_child(_body)
		_label = Label.new()
		_label.add_theme_font_size_override("font_size", 40)
		_label.add_theme_color_override("font_outline_color", CastleParts.DARK)
		_label.add_theme_constant_override("outline_size", 10)
		_label.position = Vector2(-16, -TALL - 90)
		_label.z_index = 8
		add_child(_label)
		_place()

	func _arch(part: Rect2, at: Vector2, size: Vector2) -> void:
		var sprite := Sprite2D.new()
		sprite.texture = Art.tex("castle/arch")
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_rect = part
		sprite.position = at
		sprite.scale = size
		add_child(sprite)

	## Up for good, as by a lever.
	func raise_for_good() -> void:
		stays = true
		Sound.play("gate")

	func open() -> void:
		if left <= 0:
			Sound.play("gate")
		left = seconds

	func step(cat: Cat, delta: float) -> void:
		left -= delta
		var want := 1.0 if left > 0 or stays else 0.0
		# Never down on the cat: it waits.
		if want == 0.0 and absf(cat.position.x - position.x) < 80 \
				and cat.position.y > position.y - TALL and cat.position.y < position.y + 10:
			want = lifted
		if want < lifted and lifted >= 1.0:
			Sound.play("gate", -4)
		lifted = move_toward(lifted, want, delta * 3.0)
		_label.text = str(ceili(left)) if left > 0 else ""
		_place()

	func shut() -> void:
		left = 0.0
		lifted = 0.0
		_place()

	func _place() -> void:
		_body.position.y = -TALL / 2 - lifted * TALL
		queue_redraw()

	# The dark of the passage, and what of the bars has not gone up into the wall.
	func _draw() -> void:
		draw_colored_polygon(_opening, Color(0.09, 0.04, 0.13, 0.8))
		# Open, their tips stay in sight under the arch.
		var bars := Rect2(-WIDE / 2, -TALL - lifted * TALL * 0.8, WIDE, TALL)
		var shown := PackedVector2Array([bars.position, Vector2(bars.end.x, bars.position.y),
			bars.end, Vector2(bars.position.x, bars.end.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(_opening, shown):
			var uvs := PackedVector2Array()
			for point in piece:
				uvs.append((point - bars.position) / bars.size)
			draw_colored_polygon(piece, Color(1.5, 1.35, 1.25), uvs, _bars)


## A saw running along a slot in the floor, its upper half showing.
class Saw extends Node2D:
	var data: Dictionary
	var time := 0.0
	var _blade: Sprite2D

	func _init(saw: Dictionary) -> void:
		data = saw

	func _ready() -> void:
		var track := CastleParts.picture("saw_track", Vector2.ZERO, 1.0, 0)
		track.position = CastleParts.px((data.x0 + data.x1) / 2.0, data.h) + Vector2(0, 5)
		track.scale = Vector2((data.x1 - data.x0 + 0.8) * Art.TILE / track.texture.get_width(), 0.4)
		get_parent().add_child.call_deferred(track)
		_blade = CastleParts.picture("saw", Vector2.ZERO, 0.34, -1)
		add_child(_blade)
		_move(0.0)

	func _physics_process(delta: float) -> void:
		_move(delta)

	func _move(delta: float) -> void:
		time += delta
		var there := 1.0 - absf(2.0 * fposmod(time / data.period + data.phase, 1.0) - 1.0)
		position = CastleParts.px(lerpf(data.x0, data.x1, there), data.h)
		_blade.rotation += delta * 12.0

	func hurts(body: Rect2) -> bool:
		return body.intersects(Rect2(position + Vector2(-34, -40), Vector2(68, 36)))


## A stone in the air that falls a moment after the cat lands on it.
class Stone extends Node2D:
	const HOLDS := 0.55
	const BACK_AFTER := 3.0
	var data: Dictionary
	var _body: StaticBody2D
	var _picture: Node2D
	var _held := 0.0     # counting down once stepped on
	var _gone := 0.0

	func _init(stone: Dictionary) -> void:
		data = stone

	func _ready() -> void:
		position = CastleParts.px(data.x, data.h)
		var width: float = data.w * Art.TILE
		_body = CastleParts.box(Rect2(0, 0, width, 20), true)
		add_child(_body)
		_picture = Node2D.new()
		if data.get("wood", false):    # a few boards of a bridge
			var boards := CastleParts.picture("plank", Vector2(width / 2, 16), 1.0)
			boards.scale = Vector2(width * 0.96 / boards.texture.get_width(), 0.45)
			boards.modulate = Color(1.0, 0.75, 0.6)    # charred: not to be trusted
			_picture.add_child(boards)
		for i in (0 if data.get("wood", false) else 2):
			var half := CastleParts.picture("platform_%s_end" % ["left", "right"][i],
				Vector2(width * (0.25 + 0.5 * i), 24), 1.0)
			half.scale = Vector2(width / 2 / half.texture.get_width(), 0.55)
			half.modulate = Color(1.35, 0.95, 0.8)    # warmer: not to be trusted
			_picture.add_child(half)
		add_child(_picture)

	func step(cat: Cat, delta: float) -> void:
		if _gone > 0:
			_gone -= delta
			if _gone <= 0:
				reset()
			return
		var on: bool = cat.is_on_floor() and absf(cat.position.y - position.y) < 4 \
			and cat.position.x > position.x - 20 and cat.position.x < position.x + data.w * Art.TILE + 20
		if on and _held <= 0:
			_held = HOLDS
			Sound.play("crumble")
		if _held > 0:
			_held -= delta
			_picture.position = Vector2(randf_range(-3, 3), randf_range(-2, 2))
			if _held <= 0:
				_gone = BACK_AFTER
				_body.process_mode = Node.PROCESS_MODE_DISABLED
				_picture.visible = false

	func reset() -> void:
		_held = 0.0
		_gone = 0.0
		_picture.visible = true
		_picture.position = Vector2.ZERO
		_body.process_mode = Node.PROCESS_MODE_INHERIT


## Leaps out of the lava on a fixed beat.
class FireBall extends Node2D:
	const PERIOD := 2.6
	const AIRBORNE := 1.5
	var data: Dictionary
	var time := 0.0
	var _sprite: AnimatedSprite2D

	func _init(ball: Dictionary) -> void:
		data = ball

	func _ready() -> void:
		var frames := SpriteFrames.new()
		Art.add_animation(frames, "burn", "castle/fire_", 4, 12, true, 1, 1)
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = frames
		_sprite.scale = Vector2(0.55, 0.55)
		_sprite.play("burn")
		add_child(_sprite)
		z_index = 3
		_move()

	func _physics_process(delta: float) -> void:
		time += delta
		_move()

	func _move() -> void:
		var t := fposmod(time + data.phase * PERIOD, PERIOD) / AIRBORNE
		visible = t < 1.0
		var low := Art.surface_y(data.bottom)
		var high := Art.surface_y(data.top)
		position = Vector2(data.x * Art.TILE, lerpf(low, high, 4.0 * t * (1.0 - t)))
		_sprite.flip_v = t > 0.5

	func hurts(body: Rect2) -> bool:
		return visible and body.grow(24).has_point(position)
