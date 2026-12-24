class_name Art
## Shared sizes and small helpers to place the artwork.

const TILE := 96.0            # one grid cell on screen
const TILE_SCALE := 0.375     # 256 px source tile -> 96 px
const GROUND_Y := 624.0       # screen Y of elevation 0


static func surface_y(elevation: float) -> float:
	return GROUND_Y - elevation * TILE


static func tex(path: String) -> Texture2D:
	return load("res://art/%s.png" % path)


## A sprite standing on `feet` (bottom centre).
static func standing(path: String, feet: Vector2, size: float, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = tex(path)
	sprite.scale = Vector2(size, size)
	sprite.position = feet - Vector2(0, sprite.texture.get_height() * size / 2.0)
	sprite.z_index = z
	return sprite


## Looping or one shot animation from numbered files.
static func add_animation(frames: SpriteFrames, anim: String, prefix: String,
		count: int, fps: float, loop: bool, first := 0, digits := 3) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop_mode(anim,
		SpriteFrames.LOOP_LINEAR if loop else SpriteFrames.LOOP_NONE)
	for i in count:
		frames.add_frame(anim, tex("%s%0*d" % [prefix, digits, first + i]))
