class_name Art
## Shared sizes and small helpers to place the artwork.

const TILE := 96.0            # one grid cell on screen
const TILE_SCALE := 0.375     # 256 px source tile -> 96 px
const GROUND_Y := 624.0       # screen Y of elevation 0


static func surface_y(elevation: float) -> float:
	return GROUND_Y - elevation * TILE


static func tex(path: String) -> Texture2D:
	return load("res://art/%s.png" % path)


## The pet of the settings, standing, without the empty margin around it.
static func portrait() -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex(Settings.pet_folder() + "/idle_000")
	atlas.region = Rect2(45, 90, 565, 425) if Settings.is_dog() else Rect2(90, 140, 480, 395)
	return atlas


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
