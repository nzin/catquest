class_name Cat
extends CharacterBody2D
## The player: sleeps, wakes up, runs, jumps, drops and sits down at the end.
## It can look like a dog instead: same moves and same box, other artwork.

enum Mood { SLEEPING, WAKING, PLAYING, CELEBRATING }

## Physics group of the floors the Down key can drop through.
const DROPPABLE_GROUP := "droppable"
## Physics group of the floors the paws slide on: frozen water.
const ICE_GROUP := "ice"

const MAX_FALL_SPEED := 1200.0
const COYOTE_TIME := 0.1     # jump still works just after a ledge
const JUMP_BUFFER := 0.12    # jump pressed just before landing
# On ice, speed is slow to come and to go. In the air nothing changes.
const ICE_GRIP := 900.0
const ICE_DRAG := 500.0      # with no arrow held: sliding to a stop

# Tune these in the inspector (Cat.tscn) to change how the game feels.
@export var run_speed := 380.0
@export var acceleration := 2600.0
@export var gravity := 2400.0
@export var jump_speed := 950.0     # reaches about 2 tiles high
@export var sleep_seconds := 3.0
@export var blink_seconds := 1.0    # after coming back from a fall

var state := Mood.SLEEPING

var _sleep_left := 0.0
var _coyote_left := 0.0
var _buffer_left := 0.0
var _blink_left := 0.0
var _scratch_left := 0.0
var _dropped: Array = []     # floors being dropped through: [floor, height left from]
var _art_shift := 0.0        # how far left of the middle the body is drawn, in the files
var _paws := Vector2.ZERO    # where it holds on, from the middle of "hang"'s picture
var _upright := 0.0          # what turns that picture on end
var _size := Vector2.ONE      # of the sprite, standing: see load_look
var _duck_size := Vector2.ONE # by how much it shrinks more, ducked: see load_look
var held := false            # inside a cannon
var riding := false          # in a mine cart
var _thrown := false         # by a spring or a cannon, until it lands
var _gliding := false        # thrown far: it keeps its speed sideways

@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	load_look()
	_sprite.animation_finished.connect(_on_animation_finished)
	_face(true)    # the level goes right
	_sprite.play("sleeping")
	_sleep_left = sleep_seconds


## Loads the artwork of the pet picked in the settings.
func load_look() -> void:
	var folder := Settings.pet_folder()
	var frames := SpriteFrames.new()
	if Settings.is_dog():
		Art.add_animation(frames, "sleeping", folder + "/sleeping_", 2, 2, true)
		Art.add_animation(frames, "wake", folder + "/wake_", 10, 9, false)
		Art.add_animation(frames, "idle", folder + "/idle_", 20, 12, true)
		Art.add_animation(frames, "run", folder + "/run_", 8, 14, true)
		Art.add_animation(frames, "jump", folder + "/jump_", 14, 12, false)
		Art.add_animation(frames, "scratch", folder + "/scratch_", 8, 14, false)    # a bark
		Art.add_animation(frames, "sit_down", folder + "/sit_down_", 6, 12, false)
		Art.add_animation(frames, "sitting", folder + "/sitting_", 20, 10, true)
		_size = Vector2(0.25, 0.25)
		_sprite.offset.y = -225
		_art_shift = 42
		# Stretched out in a leap, stood on end: its forepaws up on the rope.
		_add_still(frames, "hang", folder + "/jump_006")
		_paws = Vector2(-290, -17)
		_upright = deg_to_rad(70)
		# Crouched as before a leap: low enough as drawn.
		_add_duck(frames, folder + "/jump_", [1, 2])
		_duck_size = Vector2.ONE
	else:
		Art.add_animation(frames, "sleeping", folder + "/sleeping_", 16, 8, true)
		Art.add_animation(frames, "wake", folder + "/wake_", 10, 9, false)
		Art.add_animation(frames, "idle", folder + "/idle_", 20, 12, true)
		Art.add_animation(frames, "run", folder + "/run_", 8, 14, true)
		Art.add_animation(frames, "jump", folder + "/jump_", 12, 12, false)
		Art.add_animation(frames, "scratch", folder + "/scratch_", 10, 18, false)
		Art.add_animation(frames, "sit_down", folder + "/sit_down_", 5, 10, false)
		Art.add_animation(frames, "sitting", folder + "/sitting_", 20, 10, true)
		_size = Vector2(0.28, 0.28)
		_sprite.offset.y = -232
		_art_shift = 0
		# Up on its hind legs, begging: its paws together round the rope.
		_add_still(frames, "hang", folder + "/hang_000")
		_paws = Vector2(2, -26)
		_upright = 0.0
		# Getting up from its nap, backwards: it lies down, eyes open. Its head
		# is still a little high for the beams, hence the slight shrinking.
		_add_duck(frames, folder + "/wake_", [4, 3, 2])
		_duck_size = Vector2(0.92, 0.85)
	_sprite.scale = _size
	_face(_sprite.flip_h)
	var animation := _sprite.animation
	_sprite.sprite_frames = frames
	if frames.has_animation(animation):
		_sprite.play(animation)


static func _add_still(frames: SpriteFrames, anim: String, path: String) -> void:
	frames.add_animation(anim)
	frames.add_frame(anim, Art.tex(path))


# The frames from upright to flat, for crouch().
static func _add_duck(frames: SpriteFrames, prefix: String, numbers: Array) -> void:
	frames.add_animation("duck")
	frames.set_animation_loop_mode("duck", SpriteFrames.LOOP_NONE)
	for number: int in numbers:
		frames.add_frame("duck", Art.tex("%s%03d" % [prefix, number]))


func celebrate() -> void:
	state = Mood.CELEBRATING
	_face(true)


## Claws at something, such as a lever, standing still for a moment.
func scratch(at_x: float) -> void:
	_scratch_left = 0.55
	velocity.x = 0.0
	_face(at_x >= position.x)
	_sprite.play("scratch")


## Goes out of sight, such as into the barrel of a cannon, until launched.
func hold(at: Vector2) -> void:
	_straighten()
	held = true
	position = at
	velocity = Vector2.ZERO
	visible = false


## Thrown into the air. With `far`, it flies on until the player steers against it.
func launch(speed: Vector2, far: bool) -> void:
	_straighten()
	held = false
	visible = true
	velocity = speed
	_thrown = true
	_gliding = far
	_coyote_left = 0.0
	_buffer_left = 0.0
	if speed.x != 0:
		_face(speed.x > 0)
	reset_physics_interpolation()


## Sits in a mine cart, which moves it from then on.
func ride() -> void:
	riding = true
	velocity = Vector2.ZERO
	_face(true)
	_sprite.play("sitting")


## Out of the cart, on its own four paws again.
func unride() -> void:
	riding = false
	rotation = 0.0
	crouch(0.0)
	_sprite.modulate = Color.WHITE


## Holds on by its front paws, which are at `paws`, the rest of it hanging below
## and leaning as much as `lean`: from a liana. Its feet count as at `feet`.
func cling(paws: Vector2, feet: Vector2, lean: float, right: bool) -> void:
	held = true
	visible = true
	position = feet
	velocity = Vector2.ZERO
	_face(right)
	_sprite.animation = &"hang"
	_sprite.pause()
	var grip := Vector2(-_paws.x if right else _paws.x, _paws.y) + _sprite.offset
	_sprite.rotation = lean + (-_upright if right else _upright)
	_sprite.position = paws - feet - (grip * _sprite.scale).rotated(_sprite.rotation)


# The picture back where it belongs, after hanging.
func _straighten() -> void:
	_sprite.position = Vector2.ZERO
	_sprite.rotation = 0.0


## Carried through the air, in sight, such as by the great cannon.
func fly(at: Vector2) -> void:
	_straighten()
	held = true
	visible = true
	position = at
	velocity = Vector2.ZERO
	_sprite.animation = &"jump"
	_sprite.pause()
	_sprite.frame = 6


## Ducking down in the cart or on the raft: from 0, upright, to 1.
func crouch(amount: float) -> void:
	_sprite.scale = _size * Vector2.ONE.lerp(_duck_size, amount)
	if amount > 0.2:
		var count := _sprite.sprite_frames.get_frame_count("duck")
		_sprite.animation = &"duck"
		_sprite.pause()
		_sprite.frame = mini(int(amount * count), count - 1)
	elif _sprite.animation == &"duck":
		_sprite.play("sitting" if riding else "idle")


## Back on solid ground, blinking for a moment if it has just died.
func respawn(at: Vector2, blink := true) -> void:
	_restore_floors(true)
	_straighten()
	held = false
	visible = true
	_thrown = false
	_gliding = false
	position = at
	velocity = Vector2.ZERO
	reset_physics_interpolation()

	_blink_left = blink_seconds if blink else 0.0
	_sprite.modulate = Color.WHITE
	_scratch_left = 0.0
	_coyote_left = 0.0
	_buffer_left = 0.0
	_face(true)
	_sprite.play("idle")


## One moment of the blinking, given how long it still lasts.
func show_blink(time_left: float) -> void:
	var faded := time_left > 0 and int(time_left / 0.125) % 2 == 1
	_sprite.modulate = Color(1, 1, 1, 0.2 if faded else 1.0)


func _physics_process(delta: float) -> void:
	if held or riding:
		return
	_scratch_left -= delta
	var playing := state == Mood.PLAYING and _scratch_left <= 0

	if state == Mood.SLEEPING:
		_sleep_left -= delta
		var poked := Input.is_action_just_pressed("jump") \
			or Input.is_action_just_pressed("move_left") \
			or Input.is_action_just_pressed("move_right")
		if _sleep_left <= 0 or poked:
			state = Mood.WAKING
			_sprite.play("wake")
			Sound.cry()

	if _blink_left > 0:
		_blink_left -= delta
		show_blink(_blink_left)

	var direction := Input.get_axis("move_left", "move_right") if playing else 0.0

	# Thrown far, only steering against the flight, or catching up, changes it.
	var keeps := _gliding and (direction == 0 or (direction * velocity.x > 0
		and absf(velocity.x) > run_speed))
	if not keeps:
		var rate := acceleration
		# Once at the chest the claws dig in.
		if state == Mood.PLAYING and is_on_floor() and _on_ice():
			rate = ICE_GRIP if direction != 0 else ICE_DRAG
		velocity.x = move_toward(velocity.x, direction * run_speed, rate * delta)
	velocity.y = minf(velocity.y + gravity * delta, MAX_FALL_SPEED)

	_coyote_left = COYOTE_TIME if is_on_floor() else _coyote_left - delta
	_buffer_left = JUMP_BUFFER if playing and Input.is_action_just_pressed("jump") \
		else _buffer_left - delta

	# Not in the frame a cannon or a spring throws it: its own jump would replace the throw.
	if playing and not _thrown and _buffer_left > 0 and _coyote_left > 0:
		velocity.y = -jump_speed
		_buffer_left = 0.0
		_coyote_left = 0.0
		Sound.play("jump", -4)

	# Short tap = small hop, long press = full jump.
	if not _thrown and Input.is_action_just_released("jump") and velocity.y < -jump_speed * 0.45:
		velocity.y = -jump_speed * 0.45

	if playing and is_on_floor() and Input.is_action_just_pressed("move_down") and _drop_down():
		velocity.y = maxf(velocity.y, 100.0)

	var was_airborne := not is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if _thrown and (is_on_floor() or is_on_wall()):
		_thrown = false
		_gliding = false
	if was_airborne and is_on_floor() and fall_speed > 300:
		Sound.play("land", -3)
	_restore_floors(false)

	if playing:
		_animate(direction)
	elif state == Mood.CELEBRATING and is_on_floor() \
			and _sprite.animation != &"sit_down" and _sprite.animation != &"sitting":
		_sprite.play("sit_down")    # wait for the landing before sitting


## Turns to the right or the left, such as when the mine cart does.
func face(right: bool) -> void:
	_face(right)


# The artwork faces left: it is flipped to face right.
func _face(right: bool) -> void:
	_sprite.flip_h = right
	_sprite.offset.x = -_art_shift if right else _art_shift


# Is a floor of the last move made of ice?
func _on_ice() -> bool:
	for i in get_slide_collision_count():
		var floor_body := get_slide_collision(i).get_collider() as Node
		if floor_body != null and floor_body.is_in_group(ICE_GROUP):
			return true
	return false


# Stops colliding with the floor under the paws. False on the base ground.
func _drop_down() -> bool:
	var dropped := false
	for i in get_slide_collision_count():
		var floor_body := get_slide_collision(i).get_collider() as PhysicsBody2D
		if floor_body != null and floor_body.is_in_group(DROPPABLE_GROUP):
			add_collision_exception_with(floor_body)
			_dropped.append([floor_body, position.y])
			dropped = true
	if dropped:
		_coyote_left = 0.0    # no jumping out of thin air
	return dropped


# A floor is solid again once the whole cat is below it.
func _restore_floors(all: bool) -> void:
	for i in range(_dropped.size() - 1, -1, -1):
		if not all and position.y < _dropped[i][1] + 93:
			continue
		remove_collision_exception_with(_dropped[i][0])
		_dropped.remove_at(i)


func _animate(direction: float) -> void:
	if direction != 0:
		_face(direction > 0)

	if not is_on_floor():
		# Pick the jump pose from the vertical speed rather than from time.
		_sprite.animation = &"jump"
		_sprite.pause()
		if velocity.y < -400:
			_sprite.frame = 5
		elif velocity.y < 100:
			_sprite.frame = 6
		elif velocity.y < 500:
			_sprite.frame = 8
		else:
			_sprite.frame = 9
	else:
		_sprite.play("run" if absf(velocity.x) > 20 else "idle")


func _on_animation_finished() -> void:
	if _sprite.animation == &"wake":
		state = Mood.PLAYING
		_sprite.play("idle")
	elif _sprite.animation == &"sit_down":
		_sprite.play("sitting")
