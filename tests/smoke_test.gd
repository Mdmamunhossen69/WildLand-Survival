extends SceneTree
## Headless gameplay checks. Run:
##   godot --headless --path . -s tests/smoke_test.gd

var _failures = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _test_water(main: Node) -> void:
	var world = main.world
	var player = main.player
	var wet = true
	for point in world.ways.lower:
		if world.height_at(point.x, point.z) > point.y - 0.2:
			wet = false
			print("      dry river bed at ", point)
	_check(wet, "river bed is under water along its whole course")

	var held = true
	var path: PackedVector3Array = world.ways.lower
	for i in range(1, path.size() - 1):
		if path[i].y < 1.5:
			continue
		var along: Vector3 = path[i + 1] - path[i - 1]
		var across: Vector2 = Vector2(-along.z, along.x).normalized() * 6.5
		for side in [1.0, -1.0]:
			var x: float = path[i].x + across.x * side
			var z: float = path[i].z + across.y * side
			if world.height_at(x, z) < path[i].y - 0.05:
				held = false
				print("      river bank too low at ", Vector2(x, z), " level ", path[i].y)
	_check(held, "river banks hold the water")

	_check(world.height_at(53.0, -94.0) - world.height_at(53.0, -86.0) > 5.0,
			"waterfall cliff stands above the pool")
	_check(world.water_level_at(45.0, -80.0) == 6.0, "pool water level")
	player.global_position = Vector3(45.0, 5.6, -80.0)
	player.velocity = Vector3.ZERO
	await _wait(90)
	_check(player.is_swimming, "player swims in the waterfall pool")
	_check(absf(player.global_position.y - 4.85) < 0.3, "player floats at pool level")


func _test_vegetation(main: Node) -> void:
	var vegetation = main.world.vegetation
	print("      trees=%d rocks=%d grass=%d" % [vegetation.tree_positions.size(),
			vegetation.rock_count, vegetation.grass_count])
	_check(vegetation.tree_positions.size() > 600, "forests are planted")
	_check(vegetation.rock_count > 60, "rocks are placed")
	_check(vegetation.grass_count > 8000, "grass is placed")

	await _wait(2)
	var space: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	var solid = 0
	for i in 20:
		var tree: Vector3 = vegetation.tree_positions[i * 7]
		var query = PhysicsRayQueryParameters3D.create(
				tree + Vector3(1.5, 1.6, 0.0), tree + Vector3(-0.1, 1.6, 0.0))
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty() and hit["collider"].is_in_group("trees"):
			solid += 1
	_check(solid >= 15, "tree trunks are solid (%d of 20 rays)" % solid)


func _test_day_cycle(main: Node) -> void:
	var day = main.world.day
	day.set_time(12.0)
	var noon: float = day.sun.light_energy
	day.set_time(0.0)
	var midnight: float = day.sun.light_energy
	_check(noon > 1.0 and midnight < 0.3, "noon is bright and midnight is dark")
	var before: float = day.time_of_day
	await create_timer(0.5).timeout
	_check(day.time_of_day > before, "game time advances")
	day.set_process(false)
	_test_day_is_smooth(day)
	_test_horizon(main)
	day.set_process(true)
	day.set_time(16.6)


## Walks through a whole day in small steps looking for visible jumps.
func _test_day_is_smooth(day: Node) -> void:
	var worst_energy = 0.0
	var worst_color = 0.0
	var lit_flips = 0
	var last = []
	for i in 2401:
		day.set_time(i * 0.01)
		var now = [day.sun.light_energy, day.sun.global_basis.z,
				day.environment.fog_light_color, day.environment.ambient_light_color]
		if not last.is_empty():
			worst_energy = maxf(worst_energy, absf(now[0] - last[0]))
			for c in [2, 3]:
				worst_color = maxf(worst_color, maxf(absf(now[c].r - last[c].r),
						maxf(absf(now[c].g - last[c].g), absf(now[c].b - last[c].b))))
			# The light may only jump round while it is practically off.
			if now[1].angle_to(last[1]) > 0.08 and maxf(now[0], last[0]) > 0.03:
				lit_flips += 1
		last = now
	print("      note day cycle steps: energy %.4f, colour %.4f, lit flips %d" % [
			worst_energy, worst_color, lit_flips])
	_check(worst_energy < 0.03 and worst_color < 0.03, "light and haze change smoothly all day")
	_check(lit_flips == 0, "sun and moon hand over without shadows jumping")
	day.set_time(16.6)


func _test_horizon(main: Node) -> void:
	var horizon = main.world.horizon
	var day = main.world.day
	day.set_time(12.0)
	var noon: Color = horizon.materials[0].get_shader_parameter("ridge_color")
	day.set_time(0.0)
	var midnight: Color = horizon.materials[0].get_shader_parameter("ridge_color")
	day.set_time(16.6)
	var inside: bool = horizon.RINGS[0][0] < main.camera_rig.camera.far
	var outside: bool = horizon.RINGS[1][0] > main.world.PLAY_LIMIT * 2.0
	_check(horizon.get_child_count() == 2 and inside and outside,
			"distant hills sit beyond the island and within view")
	_check(noon.get_luminance() > midnight.get_luminance() + 0.2,
			"distant hills follow the time of day")


func _test_graphics(main: Node) -> void:
	var settings = load("res://scripts/core/graphics_settings.gd")
	var original: int = main.graphics_level
	main.apply_graphics(0)
	_check(not main.world.day.sun.shadow_enabled and root.scaling_3d_scale < 0.75,
			"low profile turns shadows off and lowers resolution")
	main.apply_graphics(2)
	_check(main.world.day.sun.shadow_enabled and root.scaling_3d_scale > 0.95,
			"high profile turns shadows on at full resolution")
	main.pause_menu.graphics_button.pressed.emit()
	_check(main.graphics_level == 0, "graphics button cycles the profile")
	_check(settings.load_level() == 0, "graphics choice is saved")
	_check(main.pause_menu.graphics_button.text == "Graphics: Low", "button shows the profile")
	main.apply_graphics(original)
	settings.save_level(original)


func _test_profiles_reach_every_instance(main: Node) -> void:
	var settings = load("res://scripts/core/graphics_settings.gd")
	var original: int = main.graphics_level
	var groups: Dictionary = main.world.vegetation.groups()
	for level in settings.LEVELS.size():
		var q: Dictionary = settings.LEVELS[level]
		main.apply_graphics(level)
		var wrong = 0
		for instance in groups["grass"]:
			wrong += int(not is_equal_approx(instance.visibility_range_end, q["grass"]))
		for instance in groups["near_trees"] + groups["small"]:
			wrong += int(not is_equal_approx(instance.visibility_range_end, q["trees"]))
		for instance in groups["far_trees"]:
			wrong += int(not is_equal_approx(instance.visibility_range_begin, q["trees"])
					or not is_equal_approx(instance.visibility_range_end, q["far"]))
		var sun: DirectionalLight3D = main.world.day.sun
		wrong += int(sun.shadow_enabled != q["shadows"])
		if q["shadows"]:
			wrong += int(not is_equal_approx(sun.directional_shadow_max_distance,
					q["shadow_distance"]))
		wrong += int(main.world.water_features.mist.emitting != q["mist"])
		wrong += int(not is_equal_approx(root.scaling_3d_scale, q["scale"]))
		_check(wrong == 0 and not groups["grass"].is_empty(),
				"%s profile reaches every setting and instance" % q["name"])
	main.apply_graphics(original)


func _wait_for_benchmark(benchmark: Node) -> void:
	var deadline: int = Time.get_ticks_msec() + 30000
	while benchmark.running and Time.get_ticks_msec() < deadline:
		await process_frame


func _test_benchmark(main: Node) -> void:
	var script = load("res://scripts/core/benchmark.gd")
	var frames = PackedFloat32Array()
	for i in 99:
		frames.append(10.0)
	frames.append(50.0)
	var summary: Dictionary = script.summarise(frames)
	_check(absf(summary["average"] - 96.15) < 0.1 and absf(summary["low"] - 20.0) < 0.1
			and is_equal_approx(summary["worst_ms"], 50.0), "FPS arithmetic is correct")

	var benchmark = main.benchmark
	benchmark.warmup = 0.05
	benchmark.measure = 0.2
	var position: Vector3 = main.player.global_position
	var level: int = main.graphics_level
	var saved_level: int = load("res://scripts/core/graphics_settings.gd").load_level()

	main.pause()
	main.pause_menu.benchmark_button.pressed.emit()
	_check(benchmark.running and not paused and not main.controls.visible,
			"FPS Test button starts the test and hides the controls")
	await _wait_for_benchmark(benchmark)
	_check(not benchmark.running and benchmark.results.size() == 9,
			"test measures 3 views on 3 profiles")
	_check(main.benchmark_panel.report_open() and paused, "report is shown")
	_check(main.player.global_position.distance_to(position) < 0.1
			and main.graphics_level == level and main.world.day.is_processing()
			and load("res://scripts/core/graphics_settings.gd").load_level() == saved_level,
			"position, profile, clock and saved choice are restored")
	_check(FileAccess.file_exists("user://fps_report.txt"), "report file is written")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(main.benchmark_panel.report_open() and not main.pause_menu.visible,
			"report survives switching to another app")
	main.benchmark_panel.close_button.pressed.emit()
	_check(not paused and main.controls.visible and not main.benchmark_panel.report_open(),
			"Close returns to the game")

	main.start_benchmark()
	await _wait(5)
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(not benchmark.running and main.controls.visible and main.graphics_level == level
			and main.player.global_position.distance_to(position) < 1.0,
			"back button cancels the test and restores the game")
	main.start_benchmark()
	await _wait(5)
	main.benchmark_panel.stop_button.pressed.emit()
	_check(not benchmark.running and not paused, "Stop test button works")


func _test_water_materials(main: Node) -> void:
	var materials = main.world.water_materials
	var textured = true
	for name in ["wave_normals", "wave_noise", "terrain_height"]:
		textured = textured and materials.sea.get_shader_parameter(name) != null
	_check(textured, "sea water has its wave and depth textures")
	var map: Image = materials.sea.get_shader_parameter("terrain_height").get_image()
	# Vertex nearest the lake centre (90, 40).
	var depth: float = map.get_pixel(173, 148).r * 36.0 - 12.0
	_check(absf(depth - main.world.height_at(90.0, 40.0)) < 0.3,
			"baked height map matches the lake bed")
	main.world.day.set_time(12.0)
	var noon: Color = materials.sea.get_shader_parameter("sky_color")
	main.world.day.set_time(0.0)
	var midnight: Color = materials.sea.get_shader_parameter("sky_color")
	_check(noon.get_luminance() > midnight.get_luminance() * 3.0,
			"water reflection follows the time of day")
	main.world.day.set_time(16.6)


func _test_ground(main: Node) -> void:
	var world = main.world
	var textured = true
	for name in ["grass", "dirt", "sand", "rock", "variation"]:
		var texture = world.terrain_material().get_shader_parameter(name + "_texture")
		textured = textured and texture != null and texture.get_image().has_mipmaps()
	_check(textured, "ground has its five textures with mipmaps")

	# Count grid points where each material is the strongest.
	var dominant = [0, 0, 0, 0, 0]
	for iz in range(-240, 241, 4):
		for ix in range(-240, 241, 4):
			if world.height_at(ix, iz) < 0.1:
				continue
			var w: Color = world.surface_weights(ix, iz)
			var all = [1.0 - w.r - w.g - w.b - w.a, w.r, w.g, w.b, w.a]
			dominant[all.find(all.max())] += 1
	print("      note ground cover points (grass, dirt, sand, rock, snow): ", dominant)
	_check(dominant.min() > 20, "grass, dirt, sand, rock and snow all appear on the island")

	var z: float = 150.0
	while world.height_at(0.0, z) > 0.8 and z < 250.0:
		z += 1.0
	_check(world.surface_weights(0.0, z).g > 0.5, "the shore is sandy")


## Walks or runs for a while; returns the largest knee bend and the furthest
## the lower foot strayed from the ground.
func _watch_gait(model: Node3D, frames: int) -> Vector2:
	var knee: float = 0.0
	var error: float = 0.0
	for i in frames:
		await physics_frame
		knee = maxf(knee, model.angle_of("shin_l"))
		var lower: float = minf(model.bone_height("foot_l"), model.bone_height("foot_r"))
		error = maxf(error, absf(lower - 0.08))
	return Vector2(knee, error)


func _test_character(main: Node) -> void:
	var player = main.player
	var controls = main.controls
	var model = player.model()
	_check(model.skeleton.get_bone_count() == 17 and model.mesh_instance.skin != null
			and model.mesh_instance.mesh.get_surface_count() == 1,
			"character is one skinned mesh on 17 bones")

	main.camera_rig.set_view(0.0, -0.28)
	player.global_position = Vector3(0.0, main.world.height_at(0.0, 30.0) + 0.2, 30.0)
	player.velocity = Vector3.ZERO
	await _wait(60)
	var standing_head: float = model.bone_height("head")
	_check(absf(model.bone_height("foot_l") - 0.08) < 0.02
			and absf(model.bone_height("foot_r") - 0.08) < 0.02, "standing: both feet on the ground")
	_check(player.contact_shadow().visible and absf(player.contact_shadow().global_position.y
			- main.world.height_at(0.0, 30.0)) < 0.15, "contact shadow lies on the ground")

	var origin = Vector2(200.0, controls.size.y - 200.0)
	controls.handle_touch(0, origin, true)
	controls.handle_drag(0, origin + Vector2(0, -150), Vector2(0, -150))
	await _wait(20)
	var walk: Vector2 = await _watch_gait(model, 45)
	_check(walk.x > 0.4 and walk.y < 0.02, "walking bends the knees and keeps a foot planted")
	controls.run_active = true
	await _wait(20)
	var run: Vector2 = await _watch_gait(model, 45)
	_check(run.x > walk.x + 0.3 and run.y < 0.02, "running uses a bigger stride")
	controls.run_active = false
	controls.handle_touch(0, origin, false)
	await _wait(40)

	controls.crouch_active = true
	await _wait(40)
	_check(model.bone_height("head") < standing_head - 0.35
			and absf(model.bone_height("foot_l") - 0.08) < 0.02,
			"crouching lowers the body with feet still planted")
	controls.crouch_active = false
	await _wait(40)

	var jump_centre: Vector2 = controls.buttons()["jump"][0]
	controls.handle_touch(2, jump_centre, true)
	controls.handle_touch(2, jump_centre, false)
	await _wait(12)
	_check(model.angle_of("shin_l") > 0.7, "jumping tucks the legs")
	await _wait(60)


func _test_plant_variety(main: Node) -> void:
	var vegetation = main.world.vegetation
	var counts: Dictionary = vegetation.kind_counts
	print("      note plants by kind: ", counts)
	var all_present = true
	for kind in ["pine_a", "oak_a", "palm_a", "sapling_pine", "sapling_oak", "bush",
			"grass", "grass_tall", "flower_yellow", "flower_white", "flower_red"]:
		if counts.get(kind, 0) == 0:
			all_present = false
			print("      note missing plant kind: ", kind)
	_check(all_present, "pine, oak, palm, young trees, bushes, grasses and flowers are planted")

	var settings = load("res://scripts/core/graphics_settings.gd")
	var original: int = main.graphics_level
	var drawn = []
	for level in 3:
		main.apply_graphics(level)
		var total = 0
		for instance in vegetation.groups()["grass"]:
			total += instance.multimesh.visible_instance_count
		drawn.append(total)
	print("      note ground cover instances by profile: ", drawn)
	_check(drawn[0] < drawn[1] and drawn[1] < drawn[2]
			and absf(float(drawn[0]) / drawn[2] - settings.LEVELS[0]["density"]) < 0.08,
			"lower profiles thin the ground cover")

	# What the Low profile keeps must be spread like the whole batch.
	var drift = 0.0
	var measured = 0
	for layout in vegetation.ground_layout:
		if layout.size() < 60:
			continue
		var kept: int = ceili(layout.size() * settings.LEVELS[0]["density"])
		var kept_sum = Vector3.ZERO
		var all_sum = Vector3.ZERO
		for i in layout.size():
			all_sum += layout[i]
			if i < kept:
				kept_sum += layout[i]
		var offset: Vector3 = kept_sum / kept - all_sum / layout.size()
		drift += Vector2(offset.x, offset.z).length()
		measured += 1
	drift /= maxi(measured, 1)
	print("      note thinned ground cover drift: %.2f m over %d batches" % [drift, measured])
	_check(measured > 20 and drift < 2.0, "thinned ground cover stays evenly spread")
	main.apply_graphics(original)


func _circle_hits_rect(centre: Vector2, radius: float, rect: Rect2) -> bool:
	return centre.distance_to(centre.clamp(rect.position, rect.end)) < radius


## Lists everything that is off screen or on top of something else.
func _layout_problems(main: Node) -> Array:
	var hud = load("res://scripts/ui/hud_layout.gd")
	var controls = main.controls
	var area: Rect2 = controls.safe_area()
	var circles: Dictionary = controls.buttons()
	circles["joystick"] = [hud.joystick_rest(area), controls.STICK_RADIUS]
	var rects: Dictionary = hud.reserved(area)
	rects["stats"] = Rect2(main.fps_label.position, main.fps_label.get_minimum_size())
	var problems = []
	var names: Array = circles.keys()
	for i in names.size():
		var a: Array = circles[names[i]]
		var half = Vector2(a[1], a[1])
		if not area.encloses(Rect2(a[0] - half, half * 2.0)):
			problems.append(names[i] + " is off screen")
		for j in range(i + 1, names.size()):
			var b: Array = circles[names[j]]
			if a[0].distance_to(b[0]) < a[1] + b[1]:
				problems.append(names[i] + " overlaps " + names[j])
		for name in rects:
			if _circle_hits_rect(a[0], a[1], rects[name]):
				problems.append(names[i] + " overlaps " + name)
	var boxes: Array = rects.keys()
	for i in boxes.size():
		if not area.encloses(rects[boxes[i]]):
			problems.append(boxes[i] + " is off screen")
		for j in range(i + 1, boxes.size()):
			if rects[boxes[i]].intersects(rects[boxes[j]]):
				problems.append(boxes[i] + " overlaps " + boxes[j])
	return problems


func _test_hud_layout(main: Node) -> void:
	var hud = load("res://scripts/ui/hud_layout.gd")
	var controls = main.controls
	var original: Vector2 = controls.size
	main.fps_label.text = main.stats_text(120.0, 33.3, 250.0, 999,
			{"process": 1999.0, "video": 999.0})
	var problems = []
	var cases = 0
	# 16:9, the tester's 1612x720 phone, 20:9, 21:9 and a 4:3 tablet.
	for screen in [Vector2(1280, 720), Vector2(1612, 720), Vector2(1600, 720),
			Vector2(1680, 720), Vector2(1280, 960)]:
		for insets in [Vector4.ZERO, Vector4(90, 0, 0, 0), Vector4(0, 0, 90, 24),
				Vector4(60, 30, 60, 30)]:
			main.inset_override = insets
			controls.size = screen
			main.update_layout()
			for problem in _layout_problems(main):
				problems.append("%s %s: %s" % [screen, insets, problem])
			cases += 1
	for problem in problems.slice(0, 8):
		print("      note layout: ", problem)
	_check(cases == 20 and problems.is_empty(),
			"buttons, stats and reserved HUD space fit 20 screen shapes without overlap")

	var converted: Vector4 = hud.insets_from(Rect2i(120, 0, 2280, 1080),
			Vector2i(2400, 1080), Vector2(1600, 720))
	_check(converted.is_equal_approx(Vector4(80, 0, 0, 0)),
			"a notch in screen pixels becomes the right inset")

	main.inset_override = Vector4(90, 0, 90, 24)
	controls.size = Vector2(1280, 720)
	main.update_layout()
	var jump: Vector2 = controls.buttons()["jump"][0]
	controls.consume_jump()
	controls.handle_touch(7, jump, true)
	var pressed: bool = controls.consume_jump()
	controls.handle_touch(7, jump, false)
	_check(is_equal_approx(jump.x, 1280.0 - 90.0 - 130.0) and pressed,
			"buttons move inside the safe area and still respond")

	var menu_height: float = 0.0
	for child in main.pause_menu.get_children():
		if child is CenterContainer:
			menu_height = child.get_child(0).get_combined_minimum_size().y
	_check(menu_height > 300.0 and menu_height < 680.0, "pause menu fits a 720 high screen")

	main.inset_override = null
	controls.size = original
	main.update_layout()


func _test_memory(main: Node) -> void:
	var memory: Dictionary = load("res://scripts/core/memory_info.gd").read()
	print("      note memory MB: process %.0f, engine %.0f" % [
			memory["process"], memory["engine"]])
	_check(memory["process"] > 30.0 and memory["engine"] > 5.0,
			"process and engine memory can be measured")


func _run() -> void:
	var started: int = Time.get_ticks_msec()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	print("      world built in %d ms" % (Time.get_ticks_msec() - started))
	print("      build steps (ms): ", main.world.timings)
	await _wait(90)
	var world = main.world
	var player = main.player
	var controls = main.controls
	# Headless windows have no real size, so fix one for the touch layout.
	controls.set_anchors_preset(Control.PRESET_TOP_LEFT)
	controls.size = Vector2(1280, 720)

	_check(world.height_at(0.0, -150.0) > 25.0, "mountain is high")
	_check(world.height_at(90.0, 40.0) < -2.0, "lake is below water level")
	_check(world.height_at(250.0, 250.0) < 0.0, "map edge is sea")
	_check(player.is_on_floor(), "player lands on terrain")

	# Joystick: push straight up and expect movement towards -Z.
	var start: Vector3 = player.global_position
	var origin = Vector2(200.0, controls.size.y - 200.0)
	controls.handle_touch(0, origin, true)
	controls.handle_drag(0, origin + Vector2(0, -150), Vector2(0, -150))
	await _wait(60)
	_check(start.z - player.global_position.z > 2.0, "joystick walks forward")
	var walked: float = start.z - player.global_position.z

	var run_centre: Vector2 = controls.buttons()["run"][0]
	controls.handle_touch(1, run_centre, true)
	controls.handle_touch(1, run_centre, false)
	var before_run: float = player.global_position.z
	await _wait(60)
	_check(before_run - player.global_position.z > walked, "run is faster than walk")
	controls.handle_touch(0, origin, false)
	controls.run_active = false
	await _wait(40)

	var floor_y: float = player.global_position.y
	var jump_centre: Vector2 = controls.buttons()["jump"][0]
	controls.handle_touch(2, jump_centre, true)
	await _wait(12)
	_check(player.global_position.y > floor_y + 0.4, "jump button jumps")
	controls.handle_touch(2, jump_centre, false)
	await _wait(60)

	var yaw: float = main.camera_rig.yaw
	var look = Vector2(controls.size.x * 0.6, controls.size.y * 0.3)
	controls.handle_touch(3, look, true)
	controls.handle_drag(3, look + Vector2(100, 0), Vector2(100, 0))
	controls.handle_touch(3, look, false)
	_check(absf(main.camera_rig.yaw - yaw) > 0.2, "dragging rotates the camera")

	controls.crouch_active = true
	await _wait(10)
	_check(player.is_crouching, "crouch engages")
	controls.crouch_active = false

	player.global_position = Vector3(90.0, -0.5, 40.0)
	player.velocity = Vector3.ZERO
	await _wait(90)
	_check(player.is_swimming, "player swims in the lake")
	_check(absf(player.global_position.y + 1.15) < 0.3, "player floats at the surface")

	main.pause()
	_check(paused and main.pause_menu.visible, "pause works")
	main.resume()
	_check(not paused and not main.pause_menu.visible, "resume works")

	await _test_water(main)
	await _test_vegetation(main)
	await _test_day_cycle(main)
	_test_graphics(main)
	_test_profiles_reach_every_instance(main)
	await _test_benchmark(main)
	_test_water_materials(main)
	_test_ground(main)
	await _test_character(main)
	_test_plant_variety(main)
	_test_hud_layout(main)
	_test_memory(main)

	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
