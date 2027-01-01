class_name MineMole
extends Spider
## A mole of the mine of level 9. Only its mound shows until the cat is near, on
## its floor: then it comes up and throws mud balls along the ground, to be
## jumped. It is dealt with as a spider is: touching it while it is up is deadly,
## as its mud is, and a cat that comes down on it stuns it. The node is at the
## foot of its mound.

enum State { HIDDEN, COMING, UP, THROWING, GOING }

const T := Art.TILE
const NEAR := 8.0 * T          # how far it sees, sideways
const CHANGE := 10.0 / 14.0    # seconds to come up, or to go under
const FIRST := 0.6             # before its first throw
const REST := 1.6              # between two throws
const RELEASE := 0.35          # into the throw, the mud leaves its paw
const THROW := 8.0 / 12.0
const MUD_SPEED := 260.0
const MUD_HEIGHT := 28.0       # of the middle of the ball
const MUD := 18.0              # its radius

var cat_at := Vector2(INF, INF)    # the cat's feet, as the mole counts: see MineCave

var _state := State.HIDDEN
var _time := 0.0               # since the last change of `_state`
var _wait := FIRST
var _thrown := false           # has this throw let go?
var _reach: Vector2            # its mud goes from and to, in pixels
var _mud := AnimatedSprite2D.new()
var _mud_way := 1.0


static func create_mole(x: float, surface: float, reach: Vector2) -> MineMole:
	var mole := MineMole.new()
	mole.body_box = Rect2(-36, -56, 72, 56)
	mole._reach = reach
	mole._place(x, x, surface, 0.0, -1.0)
	mole.half_width = 0.0    # it does not walk: `_place` left it at x
	mole.position.x = x
	return mole


func _ready() -> void:
	super()
	var frames := SpriteFrames.new()
	Art.add_animation(frames, "fly", "guards/mud_ball_", 6, 16, true, 1)
	_mud.sprite_frames = frames
	_mud.scale = Vector2(0.75, 0.75)
	_mud.visible = false
	add_child(_mud)
	_hide()


func _load_frames(frames: SpriteFrames) -> void:
	Art.add_animation(frames, "come", "guards/mole_come_", 10, 14, false)
	Art.add_animation(frames, "move", "guards/mole_idle_", 20, 12, true)
	Art.add_animation(frames, "idle", "guards/mole_idle_", 20, 12, true)
	Art.add_animation(frames, "bite", "guards/mole_throw_", 8, 12, false)
	Art.add_animation(frames, "stunned", "guards/mole_whacked_", 20, 16, true)
	Art.add_animation(frames, "go", "guards/mole_go_", 10, 14, false)
	_sprite.scale = Vector2(0.81, 0.81)


# The artwork faces left.
func _face(direction: float) -> void:
	_direction = direction
	_sprite.flip_h = direction > 0
	_sprite.offset = Vector2(5 * direction, -85)


func _physics_process(delta: float) -> void:
	_fly(delta)
	if _stunned > 0:
		_stunned -= delta
		if _stunned <= 0:
			_go(State.GOING, "go")
		return
	_time += delta
	match _state:
		State.HIDDEN:
			if _sees():
				_face(signf(cat_at.x - position.x))
				_go(State.COMING, "come")
		State.COMING:
			if _time >= CHANGE:
				_wait = FIRST
				_go(State.UP, "idle")
		State.UP:
			if not _sees():
				_go(State.GOING, "go")
				return
			var way := signf(cat_at.x - position.x)
			_face(way)
			# Not point blank, nor at a wall of its room.
			var room := (_reach.y - position.x) if way > 0 else (position.x - _reach.x)
			if _time >= _wait and not _mud.visible and room > 1.5 * T \
					and absf(cat_at.x - position.x) > 1.2 * T:
				_thrown = false
				_go(State.THROWING, "bite")
		State.THROWING:
			if not _thrown and _time >= RELEASE:
				_throw()
			if _time >= THROW:
				_wait = REST
				_go(State.UP, "idle")
		State.GOING:
			if _time >= CHANGE:
				_hide()


# Is the cat near, on its floor or just over it?
func _sees() -> bool:
	var above := position.y - cat_at.y
	return visible and absf(cat_at.x - position.x) < NEAR and above > -8.0 and above < 2.2 * T


func _go(state: State, animation: String) -> void:
	_state = state
	_time = 0.0
	_stars.visible = false
	_sprite.play(animation)


# Under the ground: its mound is all that shows.
func _hide() -> void:
	_state = State.HIDDEN
	_time = 0.0
	_sprite.animation = &"come"
	_sprite.stop()
	_sprite.frame = 0


func _throw() -> void:
	_thrown = true
	_mud_way = _direction
	_mud.position = Vector2(_mud_way * 30.0, -MUD_HEIGHT)
	_mud.flip_h = _mud_way > 0    # it trails behind
	_mud.offset = Vector2(19.0 * -_mud_way, -1)
	_mud.visible = true
	_mud.play("fly")
	_mud.reset_physics_interpolation()


func _fly(delta: float) -> void:
	if not _mud.visible:
		return
	_mud.position.x += _mud_way * MUD_SPEED * delta
	var x := position.x + _mud.position.x
	if x < _reach.x or x > _reach.y or not visible:
		_mud.visible = false


func touches(body: Rect2) -> bool:
	if _mud.visible:
		var centre := _origin() + position + _mud.position
		if centre.clamp(body.position, body.end).distance_to(centre) <= MUD:
			return true
	return _is_up() and super(body)


func stomp(cat: Cat, body: Rect2) -> void:
	if not _is_up():
		return
	super(cat, body)
	_stars.visible = false    # the pictures of it stunned have their own


func calm() -> void:
	super()
	if _state == State.HIDDEN:
		_sprite.process_mode = Node.PROCESS_MODE_INHERIT
		_hide()


## After a death: under the ground again, and no mud in the air.
func reset() -> void:
	_stunned = 0.0
	_mud.visible = false
	_hide()


func _is_up() -> bool:
	return _state in [State.UP, State.THROWING]
