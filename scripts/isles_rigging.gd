class_name IslesRigging
extends RefCounted
## Catching and leaving the lianas of levels 11 and 12: in mid-air the cat catches
## the end of one, Space jumps off, further when the swing goes that way, and Down
## lets go.

const HANG := 48.0                  # from the cat's paws up to what it hangs by
const LEAP := Vector2(320, -760)    # off a liana, before the speed of its swing

var lianas: Array[IslesLiana] = []
var hanging: IslesLiana    # the one the cat hangs from
var grip := 0.0            # how far down its liana the cat hangs
var shot := false          # out of a cannon: it catches at nothing till it lands
var _left: IslesLiana      # the one just let go of
var _left_for := 0.0       # seconds it cannot be caught again


func step(delta: float) -> void:
	for liana in lianas:
		liana.step(delta)


## The cat's part, while it is on its own.
func work(cat: Cat, delta: float) -> void:
	_left_for -= delta
	if hanging != null:
		var way := Input.get_axis("move_left", "move_right")
		var swing := hanging.velocity()
		var toward := signf(way) if way != 0 else (1.0 if swing.x >= 0 else -1.0)
		grip = move_toward(grip, hanging.length, 260.0 * delta)
		cling(cat, toward > 0)
		if Input.is_action_just_pressed("jump"):
			_let_go(cat, Vector2(toward * LEAP.x + swing.x * 0.6, LEAP.y + minf(swing.y, 0.0) * 0.3))
			Sound.play("jump")
		elif Input.is_action_just_pressed("move_down"):
			_let_go(cat, Vector2.ZERO)
		return
	if cat.is_on_floor():
		_left = null
		shot = false
		return
	if shot or cat.held or cat.state != Cat.Mood.PLAYING:
		return
	var hands := cat.position + Vector2(0, -HANG)
	for liana in lianas:
		if liana == _left and _left_for > 0:
			continue
		var caught := liana.grip_at(hands)
		if caught >= 0:
			hanging = liana
			grip = caught
			cling(cat, cat.velocity.x >= 0)
			Sound.play("lever", -12)
			return


## By its front paws on the rope, its feet hanging HANG below.
func cling(cat: Cat, right: bool) -> void:
	var paws := hanging.at(grip)
	cat.cling(paws, paws + Vector2(0, HANG), hanging.rotation, right)


func reset() -> void:
	hanging = null
	shot = false


func _let_go(cat: Cat, speed: Vector2) -> void:
	_left = hanging
	_left_for = 0.5
	hanging = null
	cat.launch(speed, speed.x != 0)
