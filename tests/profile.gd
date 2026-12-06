extends SceneTree
## Measures, with a real graphics driver, what each graphics setting changes and
## what each part of the scene costs. Also checks resolution scaling and the
## Copy results button.

const Settings = preload("res://scripts/core/graphics_settings.gd")

# name, player x, player z, camera yaw
const VIEWS = [["spawn", 0.0, 30.0, -0.35], ["forest", -40.0, 20.0, 1.2]]

var _failures = 0
var _main


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame
	await RenderingServer.frame_post_draw


## High profile with nothing hidden.
func _baseline() -> void:
	_main.resume()
	_main.apply_graphics(2)
	for list in _main.world.vegetation.groups().values():
		for instance in list:
			instance.visible = true
	for instance in _main.world.terrain_chunks + _main.world.water_planes:
		instance.visible = true
	_main.world.water_features.visible = true


func _measure(view: String, variant: String) -> Dictionary:
	await _frames(8)
	var primitives: int = RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var calls: int = RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("PROFILE %s %s primitives=%d draw_calls=%d" % [view, variant, primitives, calls])
	return {"primitives": primitives, "calls": calls}


func _hide(group_names: Array) -> void:
	var groups: Dictionary = _main.world.vegetation.groups()
	for group_name in group_names:
		for instance in groups[group_name]:
			instance.visible = false


## Mean brightness step between neighbouring pixels; blur lowers it.
func _sharpness(scale_by: float) -> float:
	root.scaling_3d_scale = scale_by
	await _frames(8)
	var image: Image = root.get_texture().get_image()
	var total: float = 0.0
	for y in range(180, 540, 2):
		for x in range(320, 960):
			total += absf(image.get_pixel(x + 1, y).get_luminance()
					- image.get_pixel(x, y).get_luminance())
	var value: float = total / (180.0 * 640.0)
	print("SHARPNESS scale=%.2f value=%.5f" % [scale_by, value])
	return value


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(30)
	_main.world.day.set_process(false)
	_main.world.day.set_time(14.0)

	for view in VIEWS:
		var ground: float = _main.world.height_at(view[1], view[2])
		_main.player.global_position = Vector3(view[1], ground + 0.2, view[2])
		_main.player.velocity = Vector3.ZERO
		_main.camera_rig.set_view(view[3], -0.15)
		var groups: Dictionary = _main.world.vegetation.groups()
		var low: Dictionary = Settings.LEVELS[0]

		_baseline()
		var high: Dictionary = await _measure(view[0], "high")

		# One Low setting at a time, starting from High.
		_baseline()
		_main.world.day.sun.shadow_enabled = false
		var no_shadows: Dictionary = await _measure(view[0], "low_shadows")
		_baseline()
		for instance in groups["grass"]:
			instance.visibility_range_end = low["grass"]
		var short_grass: Dictionary = await _measure(view[0], "low_grass_range")
		_baseline()
		for instance in groups["near_trees"] + groups["small"]:
			instance.visibility_range_end = low["trees"]
		for instance in groups["far_trees"]:
			instance.visibility_range_begin = low["trees"]
			instance.visibility_range_end = low["far"]
		var short_trees: Dictionary = await _measure(view[0], "low_tree_range")

		# What each part of the scene costs on High.
		_baseline()
		_hide(["grass"])
		await _measure(view[0], "without_grass")
		_baseline()
		_hide(["near_trees", "far_trees"])
		await _measure(view[0], "without_trees")
		_baseline()
		for instance in _main.world.terrain_chunks:
			instance.visible = false
		await _measure(view[0], "without_terrain")
		_baseline()
		for instance in _main.world.water_planes:
			instance.visible = false
		_main.world.water_features.visible = false
		await _measure(view[0], "without_water")

		_check(no_shadows["calls"] < high["calls"], view[0] + ": shadows add draw calls")
		_check(short_grass["primitives"] < high["primitives"],
				view[0] + ": shorter grass range draws fewer triangles")
		_check(short_trees["primitives"] < high["primitives"],
				view[0] + ": shorter tree range draws fewer triangles")

	var memory: Dictionary = load("res://scripts/core/memory_info.gd").read()
	print("MEMORY process=%.0f engine=%.0f video=%.0f MB" % [
			memory["process"], memory["engine"], memory["video"]])
	_check(memory["video"] > 1.0, "video memory is reported by the renderer")

	# What the on-screen interface itself costs.
	_baseline()
	await _frames(8)
	await RenderingServer.frame_post_draw
	var with_hud: int = RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_main.controls.visible = false
	_main.fps_label.visible = false
	await _frames(8)
	await RenderingServer.frame_post_draw
	var without_hud: int = RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_main.controls.visible = true
	_main.fps_label.visible = true
	print("HUD draw_calls=%d" % (with_hud - without_hud))
	_check(with_hud - without_hud <= 10, "the interface costs at most 10 draw calls")

	# Resolution scale, with the 2D interface hidden.
	_baseline()
	_main.controls.visible = false
	_main.fps_label.visible = false
	var full: float = await _sharpness(1.0)
	await _sharpness(Settings.LEVELS[1]["scale"])
	await _sharpness(Settings.LEVELS[0]["scale"])
	var half: float = await _sharpness(0.5)
	_check(full > half * 1.05, "3D resolution scaling changes the rendered image")

	_main.benchmark_panel.show_report("clipboard check")
	_main.benchmark_panel.copy_button.pressed.emit()
	await _frames(3)
	_check(DisplayServer.clipboard_get() == "clipboard check", "Copy results fills the clipboard")

	if _failures == 0:
		print("profile check done")
	quit(1 if _failures > 0 else 0)
