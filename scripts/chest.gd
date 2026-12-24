class_name Chest
extends Area2D
## The goal of the level. Opens when the cat reaches it.

signal opened

const ART_SCALE := 0.5

var _sprite: Sprite2D
var _open := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2    # the cat

	_sprite = Art.standing("props/chest_closed", Vector2.ZERO, ART_SCALE, 0)
	add_child(_sprite)
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(20, 600)
	var shape := CollisionShape2D.new()
	# In front of the chest, so the cat stops beside it, and tall, so it cannot
	# be jumped over.
	shape.position = Vector2(-80, -300)
	shape.shape = rectangle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _open or not body is Cat:
		return
	_open = true

	# The open picture is taller: keep its bottom on the ground.
	_sprite.texture = Art.tex("props/chest_open")
	_sprite.position = Vector2(0, -_sprite.texture.get_height() * ART_SCALE / 2.0)

	Sound.play("chest")
	_burst()
	opened.emit()


func _burst() -> void:
	for i in 7:
		var coin := Sprite2D.new()
		coin.texture = Art.tex("props/gold_coin_01")
		coin.scale = Vector2(0.13, 0.13)
		coin.position = Vector2(0, -60)
		coin.z_index = 2
		add_child(coin)

		var target := Vector2((i - 3) * 38, -180 + absi(i - 3) * 22)
		var tween := coin.create_tween()
		tween.tween_interval(i * 0.05)
		tween.tween_property(coin, "position", target, 0.45) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(coin, "modulate:a", 0.0, 0.6).set_delay(0.3)
		tween.tween_callback(coin.queue_free)
