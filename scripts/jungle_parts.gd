class_name JungleParts
## What level 9 has of its own, beside the springs and cannons of the Sky Castle:
## the rope conveyor, crumbling planks, thorns, the keys and the golden fish.

const T := Art.TILE


## Wooden floor boards over `width` pixels, their top at the node.
static func planks(width: float, shade := Color.WHITE) -> Node2D:
	var art := Node2D.new()
	var count := maxi(1, roundi(width / (2.0 * T)))
	var piece := width / count
	for i in count:
		var sprite := Sprite2D.new()
		sprite.texture = Art.tex("jungle/plank")
		sprite.centered = false
		sprite.position = Vector2(i * piece, -5)
		sprite.scale = Vector2(piece / sprite.texture.get_width(), 0.4)
		sprite.modulate = shade
		art.add_child(sprite)
	return art


## The platform of the rope conveyor: it waits, takes the cat across, waits for
## it to get off, and comes back. Its position is its left end, on its floor.
class Ferry extends AnimatableBody2D:
	const SPEED := 3.0 * Art.TILE    # pixels per second
	const PATIENCE := 0.4            # before it sets off
	const ARM := 0.44                # the size of the pulley on its arm
	var from: float    # x of the platform at rest, in pixels
	var to: float      # and at the other end
	var width: float
	var along := 0.0   # 0 at rest, 1 across
	var _held := 0.0

	func _init(ferry: Dictionary) -> void:
		from = ferry.a * Art.TILE
		to = ferry.b * Art.TILE
		width = ferry.w * Art.TILE
		position = Vector2(from, Art.surface_y(ferry.h))

	func _ready() -> void:
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(width, 20)
		shape.position = Vector2(width / 2, 10)
		shape.one_way_collision = true
		add_child(shape)
		add_child(JungleParts.planks(width))
		var pulley := Sprite2D.new()
		pulley.texture = Art.tex("jungle/pulley")
		pulley.scale = Vector2(ARM, ARM)
		# The foot of the arm under the middle of the boards, the wheel on the rope.
		pulley.position = Vector2(width / 2, 34 - pulley.texture.get_height() * ARM / 2)
		pulley.z_index = -1
		add_child(pulley)

	## Where the rope runs.
	func rope_y() -> float:
		return position.y + 34 - Art.tex("jungle/pulley").get_height() * ARM + 24

	func step(cat: Cat, delta: float) -> void:
		var on: bool = cat.is_on_floor() and absf(cat.position.y - position.y) < 4 \
			and cat.position.x > position.x - 16 and cat.position.x < position.x + width + 16
		_held = _held + delta if on else 0.0
		var goal := 1.0 if on and (_held > PATIENCE or along > 0) else 0.0
		along = move_toward(along, goal, delta * SPEED / absf(to - from))
		position.x = lerpf(from, to, along)

	func reset() -> void:
		along = 0.0
		_held = 0.0
		position.x = from


## Boards that give way a moment after the cat lands on them.
class Crumble extends CastleParts.Stone:
	func _ready() -> void:
		position = CastleParts.px(data.x, data.h)
		var width: float = data.w * Art.TILE
		_body = CastleParts.box(Rect2(0, 0, width, 20), true)
		_body.add_to_group(Cat.DROPPABLE_GROUP)
		add_child(_body)
		_picture = JungleParts.planks(width, Color(1.0, 0.62, 0.45))    # dry and split
		add_child(_picture)


## Wooden stakes on a floor: landing on them is deadly. From below they are not:
## a jump from a ledge of the temple passes under the floor they stand on.
class Thorns extends Node2D:
	var width: float

	func _init(patch: Array) -> void:
		position = CastleParts.px(patch[0], patch[1])
		width = patch[2] * Art.TILE

	func _ready() -> void:
		var count := int(width / 26)
		for i in count:
			var stake := Art.standing("jungle/thorn", Vector2((i + 0.5) * width / count,
				6 + (i % 2) * 4), 0.36, 0)
			add_child(stake)

	func hurts(body: Rect2) -> bool:
		return body.end.y <= position.y + 4.0 and body.intersects(Rect2(position + Vector2(8, -36), Vector2(width - 16, 34)))


## A key, bobbing in the air until the cat touches it.
class Key extends Node2D:
	signal taken
	var _sprite := Sprite2D.new()
	var _time := 0.0

	func _init(colour: String) -> void:
		_sprite.texture = Art.tex("jungle/key_" + colour)
		_sprite.scale = Vector2(0.62, 0.62)

	func _ready() -> void:
		var glow := Sprite2D.new()
		glow.texture = Art.tex("cave/glow")
		glow.scale = Vector2(0.75, 0.75)
		glow.modulate = Color(1.0, 0.95, 0.6, 0.6)
		add_child(glow)
		add_child(_sprite)
		z_index = 2

	func step(cat: Cat, delta: float) -> void:
		if not visible:
			return
		_time += delta
		_sprite.position.y = sin(_time * 3.0) * 6.0
		var feet := cat.position - (get_parent() as Node2D).position    # the mine is under the grass
		if (feet + Vector2(0, -36)).distance_to(position) < 60:
			visible = false
			Sound.play("key")
			taken.emit()


## One of the three golden fish.
class Fish extends Node2D:
	signal taken
	const GOLD := Color("ffd23f")
	const EDGE := Color("2a1638")
	var _time := 0.0

	func _ready() -> void:
		z_index = 2

	func step(cat: Cat, delta: float) -> void:
		if not visible:
			return
		_time += delta
		queue_redraw()
		var feet := cat.position - (get_parent() as Node2D).position    # the mine is under the grass
		if (feet + Vector2(0, -36)).distance_to(position) < 60:
			visible = false
			Sound.play("life")
			taken.emit()

	func _draw() -> void:
		draw_set_transform(Vector2(0, sin(_time * 3.0) * 6.0), sin(_time * 2.0) * 0.1)
		var tail := PackedVector2Array([Vector2(-18, 0), Vector2(-40, -18), Vector2(-34, 0),
			Vector2(-40, 18)])
		var body := PackedVector2Array()
		for i in 24:
			body.append(Vector2.from_angle(i * TAU / 24) * Vector2(28, 17) + Vector2(2, 0))
		for shape: PackedVector2Array in [tail, body]:
			draw_colored_polygon(shape, GOLD)
			draw_polyline(shape + PackedVector2Array([shape[0]]), EDGE, 4.0, true)
		draw_arc(Vector2(8, 0), 15, -1.1, 1.1, 10, Color("e69a1f"), 3.0, true)
		draw_circle(Vector2(18, -4), 5.0, Color.WHITE)
		draw_circle(Vector2(19, -4), 3.0, EDGE)


## A door of the castle, in wood like that of the Ice Caverns (Cave.Door): shut
## until `open`, then swung back against the wall.
class WoodDoor extends Node2D:
	const TALL := 3 * Art.TILE
	var _sprite := Sprite2D.new()
	var _body: StaticBody2D

	func _ready() -> void:
		_show("cave/door_side")
		add_child(_sprite)
		_body = CastleParts.box(Rect2(-45, -TALL, 90, TALL), false)
		add_child(_body)

	func open() -> void:
		Sound.play("gate")
		_body.get_child(0).set_deferred("disabled", true)
		_show("cave/door_open")
		# Behind the cat, hinged on the right of the doorway.
		_sprite.position.x = _sprite.texture.get_width() * _sprite.scale.x / 2.0 - 30
		_sprite.modulate = Color(0.6, 0.65, 0.8)
		_sprite.z_index = -3

	# The pictures of the door are as high as it is, standing on the floor.
	func _show(path: String) -> void:
		_sprite.texture = Art.tex(path)
		var size := TALL / _sprite.texture.get_height()
		_sprite.scale = Vector2(size, size)
		_sprite.position.y = -TALL / 2.0
