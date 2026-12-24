class_name Coin
extends Area2D
## A spinning gold coin that disappears when the cat touches it.

signal collected

static var _frames: SpriteFrames
var _taken := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2    # the cat

	if _frames == null:
		_frames = SpriteFrames.new()
		Art.add_animation(_frames, "spin", "props/gold_coin_", 4, 8, true, 1, 2)

	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = _frames
	sprite.scale = Vector2(0.16, 0.16)
	add_child(sprite)
	sprite.play("spin")

	var circle := CircleShape2D.new()
	circle.radius = 22
	var shape := CollisionShape2D.new()
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body is Cat:
		return
	_taken = true
	Sound.play("coin", -5)
	collected.emit()

	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position", position + Vector2(0, -60), 0.25)
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(queue_free)
