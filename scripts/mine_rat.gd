class_name MineRat
extends Spider
## A rat of the mine of level 9. It walks its floor as a spider does, and is
## dealt with as one, but it is quicker and lower. The node is at its feet.


static func create_rat(left: float, right: float, surface: float, start: float,
		direction: float) -> MineRat:
	var rat := MineRat.new()
	rat.speed = 130.0
	rat.half_width = 68.0
	rat.body_box = Rect2(-44, -46, 88, 46)
	rat.stars_at = Vector2(-38, -64)
	rat._place(left, right, surface, start, direction)
	return rat


func _load_frames(frames: SpriteFrames) -> void:
	Art.add_animation(frames, "move", "guards/rat_walk_", 12, 20, true)
	Art.add_animation(frames, "idle", "guards/rat_idle_", 20, 12, true)
	Art.add_animation(frames, "bite", "guards/rat_bite_", 10, 14, false)
	Art.add_animation(frames, "stunned", "guards/rat_die_", 5, 14, false)    # then stays down
	_sprite.scale = Vector2(0.75, 0.75)


# The artwork faces left.
func _face(direction: float) -> void:
	_sprite.flip_h = direction > 0
	_sprite.offset = Vector2(-5 * direction, -55)
