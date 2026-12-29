class_name Cart
extends RefCounted
## How the mine cart moves over a CartTrack. No nodes here, so that
## tools/cart.gd can try thousands of hops. (x, y) is the bottom of its wheels.
## A missed hop bounces it out of the gap and a beam knocks it down: nothing stops
## it before the end.

const GRAVITY := 2400.0     # these three are the cat's
const JUMP := 950.0
const MAX_FALL := 1200.0
const RISE := JUMP * JUMP / (2.0 * GRAVITY)    # how high a hop goes
const CUT := 0.7            # of the hop, when Space is let go at once
const COYOTE_TIME := 0.1    # a hop still works just after the edge
const JUMP_BUFFER := 0.12   # or pressed just before landing

const WHEELS := 36.0        # either side of the middle: one on the rail is enough
const CATCH := 22.0         # this far under the rail, it still lands on it
const LEDGE := 40.0         # a rail that much lower in one step is a waterfall: it flies
const BOUNCE := 540.0       # what throws it back up, any lower than that
const SLOWED := 0.75        # of its speed, after a miss

const DOWNHILL := 150.0     # how much faster it goes down a slope

# What can be hit: from BOTTOM to TOP above the wheels, HALF either side.
const HALF := 32.0
const BOTTOM := 22.0
const TOP := 130.0          # the cat's ears
const DUCKED_TOP := 88.0
const BEAM := 100.0         # a beam's underside, above the rail
const BEAM_DEPTH := 500.0   # it cannot be hopped over

var track: CartTrack
var cruise: float           # its speed on the flat
var x := 0.0
var y := 0.0
var fall := 0.0             # speed downwards
var speed := 0.0
var grounded := true
var ducked := false
var _coyote := 0.0
var _buffer := 0.0
var _ruffled := -1          # the last ropes run into
var _missed := -1           # the last gap fallen into
var _knocked := -1          # the last beam banged into


func _init(on: CartTrack, cruising: float) -> void:
	track = on
	cruise = cruising
	place(0.0)


## Stands it on the rail at `at`, rolling.
func place(at: float) -> void:
	x = at
	y = track.height(at)
	fall = 0.0
	speed = cruise
	grounded = true
	ducked = false
	_coyote = 0.0
	_buffer = 0.0
	_ruffled = -1
	_missed = -1
	_knocked = -1


## One moment, given the keys: Space just pressed, just let go, and Down held.
## Returns what happened: "jump", "land", "ropes", and the misses: "stumble" in a
## gap and "bonk" on a beam, each once for each; "boing" for a second bounce.
func step(delta: float, jump: bool, let_go: bool, down: bool) -> PackedStringArray:
	var events := PackedStringArray()
	var wanted := cruise + (DOWNHILL if track.downhill(x) else 0.0)
	speed = move_toward(speed, wanted, (300.0 if wanted > speed else 150.0) * delta)
	x += speed * delta
	ducked = down
	var rail := _support()

	if grounded:
		if is_nan(rail) or rail > y + LEDGE:
			grounded = false
			fall = 0.0
		else:
			y = rail

	_coyote = COYOTE_TIME if grounded else _coyote - delta
	_buffer = JUMP_BUFFER if jump else _buffer - delta
	if _buffer > 0 and _coyote > 0:
		fall = -JUMP
		grounded = false
		_buffer = 0.0
		_coyote = 0.0
		events.append("jump")

	if not grounded:
		if let_go and fall < -JUMP * CUT:
			fall = -JUMP * CUT
		fall = minf(fall + GRAVITY * delta, MAX_FALL)
		var next := y + fall * delta
		var lowest := track.height(x) + CATCH
		if not is_nan(rail) and fall >= 0 and next >= rail and y <= rail + CATCH:
			y = rail
			fall = 0.0
			grounded = true
			events.append("land")
		elif fall > 0 and next > lowest:
			y = lowest
			fall = -BOUNCE
			events.append(_fell_in())
		else:
			y = next

	var beam := _under(track.beams)
	if beam >= 0 and beam != _knocked:
		_knocked = beam
		speed *= SLOWED
		events.append("bonk")
	# Once banged, the cat keeps its head down until it is past.
	if _knocked >= 0 and x - HALF < track.beams[_knocked].y \
			and x + HALF > track.beams[_knocked].x:
		ducked = true
		var clear := track.height(track.beams[_knocked].x) - BEAM + DUCKED_TOP
		if y < clear:
			y = clear
			fall = maxf(fall, 0.0)
	var rope := _under(track.ropes)
	if rope >= 0 and rope != _ruffled:
		_ruffled = rope
		events.append("ropes")
	return events


# The rail under the middle, else under a wheel.
func _support() -> float:
	for offset in [0.0, -WHEELS, WHEELS]:
		var rail := track.rail(x + offset)
		if not is_nan(rail):
			return rail
	return NAN


# Thrown out of a gap: the first time, it costs.
func _fell_in() -> String:
	var gap := -1
	for i in track.gaps.size():
		if x + WHEELS > track.gaps[i].x:
			gap = i
	if gap == _missed:
		return "boing"
	_missed = gap
	speed *= SLOWED
	return "stumble"


# Which of these hanging things it is in, or -1.
func _under(hanging: Array[Vector2]) -> int:
	var top := y - (DUCKED_TOP if ducked else TOP)
	for i in hanging.size():
		var stretch := hanging[i]
		if x + HALF > stretch.x and x - HALF < stretch.y:
			var under := track.height(stretch.x) - BEAM
			if top < under and y - BOTTOM > under - BEAM_DEPTH:
				return i
	return -1
