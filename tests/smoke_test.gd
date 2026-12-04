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


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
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

	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
