class_name RockGolem
extends Spider
## A golem of rock, in no level yet: kept for a later one. Big and slow, but
## the cat can still jump over it, or stun it from above: what hurts is much smaller
## than the drawing. The node is at its feet.


static func create_golem(left: float, right: float, surface: float, start: float,
		direction: float) -> RockGolem:
	var golem := RockGolem.new()
	golem.speed = 45.0
	golem.half_width = 70.0
	golem.body_box = Rect2(-40, -88, 80, 88)    # under a ledge a tile up
	golem.stars_at = Vector2(-18, -108)
	golem._place(left, right, surface, start, direction)
	return golem


func _load_frames(frames: SpriteFrames) -> void:
	Art.add_animation(frames, "move", "guards/golem_walk_", 12, 10, true)
	Art.add_animation(frames, "idle", "guards/golem_idle_", 20, 12, true)
	Art.add_animation(frames, "bite", "guards/golem_punch_", 10, 14, false)
	Art.add_animation(frames, "stunned", "guards/golem_die_", 5, 12, false)    # then stays down
	_sprite.scale = Vector2(0.9, 0.9)


# The artwork faces left.
func _face(direction: float) -> void:
	_sprite.flip_h = direction > 0
	_sprite.offset = Vector2(8 * direction, -112)
