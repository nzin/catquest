class_name CartTrack
## The track of the mine cart ride, drawn in text: one character is one tile.
##
##   -  rail
##   _  no rail: hop over it, or bounce out of it and spill coins
##   =  rail under a beam: duck, or bang into it and spill coins
##   ~  rail under hanging ropes: duck, but a miss only ruffles the cat
##   \  rail going down half a tile
##   /  rail going up half a tile
##   V  a waterfall: the track is FALL lower from the start of this cell, to fly
##      off the edge (the river under the mine of level 10)
##
## Nothing on the ride can kill. Gaps are two tiles or more: one tile is rolled
## over.
##
## Distances are in pixels, from the start of the track; y goes down, and is 0 at
## the start. Before the start the rail is flat; after the end there is none.

const T := 96.0
const SLOPE := 48.0    # what a slope drops or climbs in a tile
const FALL := 3.0 * T  # what a waterfall drops
const FALL_SPEED := 430.0    # of the ride over it: its coins hang along the flight

## The ride is a switchback of LEGS, each made of these pieces. Each leg begins and
## ends with plain rail, so they can be moved about. The ropes come first: they
## teach the duck for free.
const PIECES := {
	"dive": "-----\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\---",
	"hop": "------__--------",
	"gap": "----__--------",
	"ropes": "------~~~~------",
	"beam": "------====------",
	"beams": "---===----===-----",
	"plunge": "---\\\\\\\\\\\\\\\\----",
	"two_gaps": "----__-----__------",
	"hop_duck": "---__------====------",
	"chasm": "----___--------",
	"duck_hop": "---====-----__------==-----",
	"run": "----",
	"boost": "--",
}

## The ride is one long run to the right: out of the vault, down under the whole
## level, to a great spring that throws the cart out of the ground by the hollow
## tree. Each piece begins and ends with plain rail, so they can be moved about.
## The ropes come first: they teach the duck for free. How long the run is depends
## on the map: what is missing is made up with the pieces of EXTRA, then plain
## rail.
const RUN := ["dive", "hop", "gap", "ropes", "beam", "beams", "plunge", "two_gaps",
	"hop_duck", "plunge", "chasm", "duck_hop"]
const EXTRA := ["gap", "beams", "hop", "two_gaps", "ropes", "beam"]
const LAST := "boost"
## The spring is this far short of the end of the rail, in tiles.
const PAST_SPRING := 0.7
## To the spring, when the ride is on its own (`make cart`).
const TRIAL := 250.0

var cells := ""
var end := 0.0       # where the rail stops
var gaps: Array[Vector2] = []       # x: where each begins, y: where it ends
var beams: Array[Vector2] = []
var ropes: Array[Vector2] = []
var falls: Array[Vector2] = []      # x: the edge of a waterfall
var _heights := PackedFloat32Array()    # at the left of each cell, and at the end


static func ride(names: Array) -> CartTrack:
	var text := ""
	for name: String in names:
		text += PIECES[name]
	return CartTrack.new(text)


## The whole ride, its spring `tiles` from where the cart waits.
static func to_spring(tiles := TRIAL) -> CartTrack:
	var names: Array = RUN.duplicate()
	var left := ceili(tiles + PAST_SPRING) - PIECES[LAST].length()
	for name: String in RUN:
		left -= PIECES[name].length()
	assert(left >= 0, "no room for the ride")
	for name: String in EXTRA:
		if PIECES[name].length() <= left:
			names.append(name)
			left -= PIECES[name].length()
	var track := ride(names)
	return CartTrack.new(track.cells + "-".repeat(left) + PIECES[LAST])


## How many coins hang along the ride to a spring `tiles` away.
static func coin_count(tiles := TRIAL) -> int:
	return to_spring(tiles).coins().size()


func _init(text: String) -> void:
	cells = text
	end = text.length() * T
	var y := 0.0
	_heights.append(y)
	for i in text.length():
		if text[i] == "\\":
			y += SLOPE
		elif text[i] == "/":
			y -= SLOPE
		elif text[i] == "V":
			y += FALL
		_heights.append(y)
	gaps = _runs("_")
	beams = _runs("=")
	ropes = _runs("~")
	falls = _runs("V")


## The line the rail follows, also across the gaps.
func height(x: float) -> float:
	if x <= 0:
		return 0.0
	if x >= end:
		return _heights[-1]
	var i := int(x / T)
	if cells[i] == "V":
		return _heights[i + 1]
	return lerpf(_heights[i], _heights[i + 1], x / T - i)


## The top of the rail at x, or NAN where there is none.
func rail(x: float) -> float:
	if x >= end or (x >= 0 and cells[int(x / T)] == "_"):
		return NAN
	return height(x)


func downhill(x: float) -> bool:
	return x >= 0 and x < end and cells[int(x / T)] == "\\"


## Where the coins hang, showing what to do: in an arc over a gap, low under a
## beam, and in a row down the slopes.
func coins() -> Array[Vector2]:
	var places: Array[Vector2] = []
	for gap in gaps:
		var middle := (gap.x + gap.y) / 2.0
		for dx in [-130.0, 0.0, 130.0]:
			var up: float = Cart.RISE * (1.0 - pow(dx / 217.0, 2))
			places.append(Vector2(middle + dx, height(middle + dx) - 70.0 - up))
	for low in beams + ropes:
		var x := low.x + T / 2.0
		while x < low.y:
			places.append(Vector2(x, height(x) - 50.0))
			x += T
	for i in cells.length():
		if cells[i] == "\\" and i % 2 == 0:
			var x := (i + 0.5) * T
			places.append(Vector2(x, height(x) - 70.0))
	for edge in falls:
		for seconds: float in [0.12, 0.25, 0.38]:
			places.append(Vector2(edge.x + FALL_SPEED * seconds,
				height(edge.x - 1.0) - 70.0 + Cart.GRAVITY / 2.0 * seconds * seconds))
	return places


# The stretches of one character in a row.
func _runs(letter: String) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var from := -1
	for i in cells.length() + 1:
		var same := i < cells.length() and cells[i] == letter
		if same and from < 0:
			from = i
		elif not same and from >= 0:
			found.append(Vector2(from, i) * T)
			from = -1
	return found
