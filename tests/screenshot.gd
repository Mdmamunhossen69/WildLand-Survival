extends SceneTree
## Renders several views with a real graphics driver (compiling the shaders),
## saves them in build/ and reports draw cost per graphics profile.

# name, player x, player z, camera yaw, camera pitch, hour
const VIEWS = [
	["spawn", 0.0, 30.0, -0.35, -0.12, 16.6],
	["waterfall", 41.0, -58.0, -0.13, -0.08, 15.5],
	["forest", -40.0, 20.0, 1.2, -0.18, 11.0],
	["night", 0.0, 30.0, -0.35, 0.05, 22.0],
	["lake", 42.0, 40.0, -1.5708, -0.16, 16.6],
	["sea", 0.0, 196.0, 3.1416, -0.12, 16.6],
	["sunset", -170.0, 40.0, 1.9, 0.02, 17.7],
]

var _failures = 0


func _initialize() -> void:
	_run.call_deferred()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	for view in VIEWS:
		var player = main.player
		var ground: float = main.world.height_at(view[1], view[2])
		player.global_position = Vector3(view[1], ground + 0.2, view[2])
		player.velocity = Vector3.ZERO
		main.world.day.set_time(view[5])
		for level in [0, 2, 1]:
			main.resume()
			main.apply_graphics(level)
			main.camera_rig.set_view(view[3], view[4])
			await _frames(12)
			await RenderingServer.frame_post_draw
			var primitives: int = RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			var calls: int = RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("STATS %s level=%d primitives=%d draw_calls=%d" % [
					view[0], level, primitives, calls])
		_save(view[0])
	if _failures == 0:
		print("render check done")
	quit(1 if _failures > 0 else 0)


## Share of the picture that is burnt out to almost pure white.
func _report_clipping(label: String, image: Image) -> void:
	var white: int = 0
	var counted: int = 0
	for y in range(80, image.get_height(), 4):
		for x in range(0, image.get_width(), 4):
			var c: Color = image.get_pixel(x, y)
			counted += 1
			white += int(c.r > 0.93 and c.g > 0.93 and c.b > 0.90)
	print("CLIPPED %s white=%.2f%%" % [label, 100.0 * white / counted])


func _save(label: String) -> void:
	var image: Image = root.get_texture().get_image()
	var error: int = image.save_png("res://build/shot_%s.png" % label)
	_report_clipping(label, image)
	var small: Image = image.duplicate()
	small.resize(64, 36)
	var total: float = 0.0
	var squares: float = 0.0
	for y in 36:
		for x in 64:
			var v: float = small.get_pixel(x, y).get_luminance()
			total += v
			squares += v * v
	var mean: float = total / 2304.0
	var spread: float = sqrt(maxf(0.0, squares / 2304.0 - mean * mean))
	print("IMAGE %s brightness=%.3f contrast=%.3f" % [label, mean, spread])
	if error != OK or spread < 0.01:
		print("FAIL  %s view is blank or could not be saved" % label)
		_failures += 1
