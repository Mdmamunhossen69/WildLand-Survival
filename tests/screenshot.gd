extends SceneTree
## Renders the game and saves build/screenshot.png. Needs a display, so it
## compiles the shaders that headless runs skip.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 60:
		await process_frame
	main.resume()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var error: int = image.save_png("res://build/screenshot.png")
	if error == OK:
		print("screenshot saved")
	else:
		print("screenshot failed: %d" % error)
	quit(0 if error == OK else 1)
