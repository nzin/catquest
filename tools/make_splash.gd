extends SceneTree
## Draws art/splash.png, the splash screen: the first picture of the intro, so
## that one goes into the other without a jump. It needs a window: make splash


func _init() -> void:
	_draw_splash.call_deferred()


func _draw_splash() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var intro: Node2D = load("res://scenes/Intro.tscn").instantiate()
	intro.set("still", true)
	viewport.add_child(intro)
	root.add_child(viewport)

	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var error := viewport.get_texture().get_image().save_png("res://art/splash.png")
	print("art/splash.png written" if error == OK else "art/splash.png: error %d" % error)
	quit(0 if error == OK else 1)
