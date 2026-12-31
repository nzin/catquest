class_name QuestShip
extends QuestPlace
## The port of level 12: the cat's own ship, where the level starts and ends. The
## cannon on its deck throws the cat over the water, to the wreck.

const WIDE := 20          # columns: the whole picture of the ship
const DECK := 1.2         # height of its deck
const RAIL := 0.717       # of the picture, from its top: where one walks
const FROM := 5.6         # the deck, in columns
const TO := 14.8
const ARRIVAL := 9.0
const CANNON := 14.0
const COINS := [Vector2(7.0, 1.7), Vector2(8.0, 1.7), Vector2(11.0, 1.7)]

var cannon: CastleParts.Cannon
var _wheel: Sprite2D


func _ready() -> void:
	var picture := Art.tex("quest/ship")
	var size := WIDE * T / picture.get_width()
	var ship := Sprite2D.new()
	ship.texture = picture
	ship.centered = false
	ship.scale = Vector2(size, size)
	ship.position = Vector2(origin * T, Art.surface_y(DECK) - picture.get_height() * size * RAIL)
	ship.z_index = -5
	add_child(ship)
	_floor(FROM, TO, DECK, true)
	_wall(FROM)
	_sea_in_front(-6.0, WIDE + 6.0)
	# The wheel, on its post.
	var post := Node2D.new()
	post.z_index = -2
	var foot := at(7.4, DECK)
	post.draw.connect(func() -> void:
		post.draw_rect(Rect2(foot + Vector2(-9, -58), Vector2(18, 58)), Color("241407"))
		post.draw_rect(Rect2(foot + Vector2(-5, -56), Vector2(10, 56)), Color("8a5a2b")))
	add_child(post)
	_wheel = _sprite("pirate/wheel", foot + Vector2(0, -70), 0.5, -2)
	add_child(Art.standing("pirate/rum", at(6.2, DECK), 0.4, -2))
	cannon = CastleParts.Cannon.new()
	cannon.folder = "jungle"
	cannon.position = at(CANNON, DECK)
	cannon.speed = 1650.0
	cannon.low = 35.0
	cannon.high = 55.0
	add_child(cannon)
	_build_coins()


func coins() -> Array:
	return COINS


func arrival() -> Vector2:
	return at(ARRIVAL, DECK)


func step(delta: float) -> void:
	super(delta)
	var loaded := cannon.loaded
	if loaded != null or cat.is_on_floor():
		cannon.step(cat, delta)


func reset() -> void:
	super()
	cannon.reset()


## The wheel turns a little, as the sea moves it.
func rock(time: float) -> void:
	_wheel.rotation = sin(time * 1.3) * 0.25
