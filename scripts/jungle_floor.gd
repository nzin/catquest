class_name JungleFloor
extends Node2D
## The floor under the trees of level 9, as JungleGenerator laid it out: vines to
## swing on over thorns, monkeys that throw coconuts, and a ruined temple with a
## gate that a button raises for a while. Nothing here can kill, as the cat lands
## here when it falls from the trees: a hit knocks it back and spills coins.

signal spilled(count: int)
signal told(key: String)

const T := Art.TILE
const SPILL := 3            # coins lost at each knock
const TUMBLE := 0.55        # seconds of being knocked back
const SAFE := 1.0           # after it, nothing hits
const TIE_H := 4.8          # where the vines are tied, just under the trees
const VINE := 3.0           # their length, in tiles
const HAND_H := 4.0         # the hand a monkey hangs by
const SHADE := Color(0.72, 0.7, 0.68)    # of what stands behind the cat

var cat: Cat
var rig := IslesRigging.new()    # catching and leaving the vines, as in level 11
var monkeys: Array[IslesMonkey] = []
var gate: Gate
var knocks := 0

var _data: Dictionary
var _button: CastleParts.PushButton
var _hint: Label
var _thorns: Array[JungleParts.Thorns] = []
var _tumbling := -1.0       # seconds into a knock back, or -1
var _from: Vector2
var _to: Vector2
var _safe := 0.0
var _before := 0.0          # where the cat last was, clear of the thorns
var _art := {}


func _init(data: Dictionary) -> void:
	_data = data


func _ready() -> void:
	for patch: Array in _data.briars:
		var thorns := JungleParts.Thorns.new([patch[0], 0.0, patch[1]])
		thorns.z_index = -2
		add_child(thorns)
		_thorns.append(thorns)
	for vine: Array in _data.vines:
		var liana := IslesLiana.new(CastleParts.px(vine[0], TIE_H), VINE * T, vine[1])
		liana.z_index = -5
		add_child(liana)
		rig.lianas.append(liana)
		_leaves(liana.position, 0.5)
	for data: Array in _data.monkeys:
		var hand := CastleParts.px(data[0], HAND_H)
		var monkey := IslesMonkey.new(hand, Vector2(data[1], data[2]) * T, "coconut",
			func(_x: float) -> float: return Art.GROUND_Y)
		monkey.z_index = -1
		add_child(monkey)
		monkeys.append(monkey)
		_leaves(hand, 0.65)
	_build_temple(_data.temple)


# The vines and the monkeys hang from these.
func _leaves(at: Vector2, size: float) -> void:
	var leaves := Sprite2D.new()
	leaves.texture = Art.tex("jungle/leaves_dark")
	leaves.scale = Vector2(size, size)
	leaves.position = at + Vector2(0, -12)
	leaves.z_index = -2    # behind the monkey
	add_child(leaves)


# ----------------------------------------------------------------------- playing

func step(delta: float) -> void:
	rig.step(delta)
	if cat == null:
		return
	if _tumbling >= 0:
		_tumble(delta)
		return
	_safe -= delta
	rig.work(cat, delta)
	_step_temple(delta)

	var x := cat.position.x / T
	if not _data.briars.any(func(p: Array) -> bool: return x > p[0] - 0.4 and x < p[0] + p[1] + 0.4):
		_before = x
	var catchable := _safe <= 0 and not cat.held and rig.hanging == null \
		and cat.state == Cat.Mood.PLAYING
	for monkey in monkeys:
		monkey.step(delta, cat, catchable)
	if catchable:
		_hit()


func _step_temple(delta: float) -> void:
	if not gate.stays:
		_button.step(cat)
	gate.step(cat, delta)
	# Once through, it stays up: the way back is free.
	if not gate.stays and cat.is_on_floor() and cat.position.x > gate.position.x + T \
			and cat.position.x < gate.position.x + 3 * T:
		gate.stays = true
		_button.stick()    # nothing more for it to do
	_hint.visible = not gate.stays and absf(cat.position.x - _button.position.x) < 2.5 * T


func _hit() -> void:
	var body := Rect2(cat.position - Vector2(28, 72), Vector2(56, 72))    # as in Cat.tscn
	for i in _thorns.size():
		if _thorns[i].hurts(body):
			# Back to the side it came from.
			var patch: Array = _data.briars[i]
			var back: float = patch[0] - 0.7 if _before < patch[0] + patch[1] / 2.0 \
				else patch[0] + patch[1] + 0.7
			_knock(back * T, "FLOOR_THORNS")
			return
	for monkey in monkeys:
		if monkey.hits(body):
			var way := monkey.ammo.way()
			monkey.ammo.smash()
			_knock(cat.position.x + way * 1.5 * T, "ISLES_COCONUT")
			return


func _knock(to_x: float, key: String) -> void:
	knocks += 1
	_tumbling = 0.0
	_from = cat.position
	_to = Vector2(to_x, Art.GROUND_Y)
	Sound.cry()
	told.emit(key)
	spilled.emit(SPILL)
	for i in SPILL:
		var coin := Sprite2D.new()
		coin.texture = Art.tex("props/gold_coin_01")
		coin.scale = Vector2(0.16, 0.16)
		coin.position = _from + Vector2(0, -50)
		coin.z_index = 3
		add_child(coin)
		var tween := coin.create_tween().set_parallel()
		tween.tween_property(coin, "position", coin.position + Vector2((i - 1) * 110.0, -150), 0.7) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(coin, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN) \
			.set_trans(Tween.TRANS_CUBIC)
		tween.chain().tween_callback(coin.queue_free)


func _tumble(delta: float) -> void:
	_tumbling = minf(_tumbling + delta, TUMBLE)
	var t := _tumbling / TUMBLE
	cat.fly(_from.lerp(_to, t) + Vector2(0, -110.0 * 4.0 * t * (1.0 - t)))
	if t >= 1.0:
		_tumbling = -1.0
		_safe = SAFE
		cat.respawn(_to)    # on its paws, blinking


## After a death in the trees or the mine.
func reset() -> void:
	rig.reset()
	_tumbling = -1.0
	for monkey in monkeys:
		monkey.reset()
	if not gate.stays:
		gate.shut()


# ------------------------------------------------------------------------ temple

func _build_temple(temple: Dictionary) -> void:
	var from: float = temple.from
	# What is left of its walls, then what stands in front of them.
	var walls := Node2D.new()
	walls.z_index = -13
	walls.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	walls.draw.connect(_draw_walls.bind(walls, from))
	add_child(walls)
	var stones := Node2D.new()
	stones.z_index = -9    # over the jungle's ground
	stones.draw.connect(_draw_stones.bind(stones, temple.stones))
	add_child(stones)

	# picture, tiles from its start, height of the foot, tiles high
	for part: Array in [["broken_pillar", 0.9, 0.0, 2.6], ["complete_pillar", 14.6, 0.0, 3.9],
			["complete_pillar", 20.4, 0.0, 3.9], ["broken_pillar", 26.6, 0.0, 2.3],
			["pot_brown", 2.4, 0.0, 0.9], ["pot_green", 3.1, 0.0, 0.7],
			["pot_blue", 13.6, 0.0, 0.8], ["pot_brown", 22.8, 0.0, 0.8]]:
		var texture := Art.tex("temple/" + part[0])
		add_child(Art.standing("temple/" + part[0],
			CastleParts.px(from + part[1], part[2]) + Vector2(0, 6),
			part[3] * T / texture.get_height(), -7))
	for u: float in [15.5, 19.5]:
		var frames := SpriteFrames.new()
		Art.add_animation(frames, "burn", "temple/torch_", 5, 10, true)
		var torch := AnimatedSprite2D.new()
		torch.sprite_frames = frames
		torch.scale = Vector2.ONE * (1.3 * T / frames.get_frame_texture("burn", 0).get_height())
		torch.position = CastleParts.px(from + u, 1.9)
		torch.z_index = -2
		add_child(torch)
		torch.play("burn")

	_button = CastleParts.PushButton.new()
	_button.position = CastleParts.px(temple.button, temple.ledge)
	add_child(_button)
	gate = Gate.new()
	gate.position = CastleParts.px(temple.gate, 0.0)
	add_child(gate)
	_button.pressed.connect(gate.open)
	_hint = Cave._hint("GATE_HINT", 130)
	_hint.visible = false
	_button.add_child(_hint)


# A drawing does not keep its textures: without this they would show as white.
func _tex(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = Art.tex(path)
	return _art[path]


func _draw_walls(node: Node2D, from: float) -> void:
	var wall := _tex("temple/wall")
	var rubble := _tex("temple/blocks")
	var zoom := wall.get_width() / (6.0 * T)    # the picture is six tiles wide
	# tiles from its start, tiles wide, tiles high
	for part: Array in [[1.0, 6.0, 3.0], [7.0, 6.0, 1.9], [13.0, 9.0, 3.5], [22.0, 2.0, 2.5],
			[24.0, 3.0, 1.6]]:
		var rect := Rect2(CastleParts.px(from + part[0], part[2]), Vector2(part[1], part[2]) * T)
		node.draw_texture_rect_region(wall, rect,
			Rect2(part[0] * T * zoom, 0, rect.size.x * zoom, rect.size.y * zoom), SHADE)
		# Its broken top.
		node.draw_texture_rect(rubble, Rect2(rect.position + Vector2(-8, -44),
			Vector2(rect.size.x * 0.65, 62)), false, SHADE)


# The broken walls to climb over, a tile high.
func _draw_stones(node: Node2D, stones: Array) -> void:
	var blocks := _tex("temple/blocks")
	for stone: Array in stones:
		node.draw_texture_rect(blocks, Rect2(CastleParts.px(stone[0], 1.0) + Vector2(-6, -18),
			Vector2(stone[1] * T + 12, T + 28)), false)


## The temple's gate: a slab of stone in its doorway, that slides up for a while.
class Gate extends Node2D:
	const TALL := 2.5 * Art.TILE    # of the doorway: more than a jump
	const SECONDS := 6.0
	# The frame's picture: the middle of its doorway and the foot of its posts, and
	# how high the doorway is, in its pixels.
	const FOOT := Vector2(341, 847)
	const DOORWAY := 537.0
	const WIDE := 128.0             # of the slab
	var left := 0.0       # seconds it stays up, still
	var stays := false    # up for good
	var lifted := 0.0     # 0 shut, 1 up
	var _slab: Texture2D
	var _shape: CollisionShape2D
	var _label: Label

	func _ready() -> void:
		z_index = -3
		_slab = Art.tex("temple/door")
		var frame := Sprite2D.new()
		frame.texture = Art.tex("temple/door_frame")
		frame.centered = false
		var size := TALL / DOORWAY
		frame.scale = Vector2(size, size)
		frame.position = -FOOT * size
		add_child(frame)
		var body := CastleParts.box(Rect2(-40, -TALL, 80, TALL), false)
		_shape = body.get_child(0)
		add_child(body)
		_label = Label.new()
		_label.add_theme_font_size_override("font_size", 40)
		_label.add_theme_color_override("font_outline_color", CastleParts.DARK)
		_label.add_theme_constant_override("outline_size", 10)
		_label.position = Vector2(-16, -TALL - 120)
		_label.z_index = 8
		add_child(_label)

	func open() -> void:
		if left <= 0 and not stays:
			Sound.play("gate")
		left = SECONDS

	func shut() -> void:
		left = 0.0
		lifted = 0.0
		_place()

	func step(cat: Cat, delta: float) -> void:
		left -= delta
		var want := 1.0 if left > 0 or stays else 0.0
		# Never down on the cat: it waits.
		if want == 0.0 and absf(cat.position.x - position.x) < 80 \
				and cat.position.y > position.y - TALL:
			want = lifted
		if want < lifted and lifted >= 1.0:
			Sound.play("gate", -4)
		lifted = move_toward(lifted, want, delta * 3.0)
		_label.text = str(ceili(left)) if left > 0 and not stays else ""
		_place()

	func _place() -> void:
		_shape.set_deferred("disabled", lifted > 0.6)
		queue_redraw()

	# The dark of the doorway, and what of the slab has not gone up into the lintel.
	func _draw() -> void:
		draw_rect(Rect2(-WIDE / 2, -TALL, WIDE, TALL), Color(0.16, 0.11, 0.05, 0.9))
		var shown := 1.0 - 0.86 * lifted    # its rings stay in sight
		var size := _slab.get_size()
		draw_texture_rect_region(_slab, Rect2(-WIDE / 2, -TALL, WIDE, TALL * shown),
			Rect2(0, size.y * (1.0 - shown), size.x, size.y * shown))
