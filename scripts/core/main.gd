extends Node
## Entry point: builds the world, player, camera and UI, and handles pause.

const WorldScene = preload("res://scenes/world/world.tscn")
const PlayerScene = preload("res://scenes/player/player.tscn")
const ControlsScene = preload("res://scenes/ui/touch_controls.tscn")
const CameraRig = preload("res://scripts/player/camera_rig.gd")
const PauseMenu = preload("res://scripts/ui/pause_menu.gd")
const GraphicsSettings = preload("res://scripts/core/graphics_settings.gd")
const Benchmark = preload("res://scripts/core/benchmark.gd")
const BenchmarkPanel = preload("res://scripts/ui/benchmark_panel.gd")
const HudLayout = preload("res://scripts/ui/hud_layout.gd")
const MemoryInfo = preload("res://scripts/core/memory_info.gd")

const SPAWN_XZ = Vector2(0.0, 30.0)

var world
var player
var camera_rig
var controls
var pause_menu
var fps_label: Label
var graphics_level = 1
var benchmark
var benchmark_panel
var inset_override = null    # lets tests pretend the screen has a notch

var _stats_time = 0.0
var _stats_frames = 0
var _stats_worst = 0.0
var _last_usec = 0


func _ready() -> void:
	# Main keeps running while paused so the back button can resume.
	process_mode = Node.PROCESS_MODE_ALWAYS

	world = WorldScene.instantiate()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)

	var ui = CanvasLayer.new()
	add_child(ui)
	controls = ControlsScene.instantiate()
	controls.process_mode = Node.PROCESS_MODE_PAUSABLE
	ui.add_child(controls)

	player = PlayerScene.instantiate()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.world = world
	player.controls = controls
	var ground: float = world.height_at(SPAWN_XZ.x, SPAWN_XZ.y)
	player.position = Vector3(SPAWN_XZ.x, ground + 0.2, SPAWN_XZ.y)
	add_child(player)

	camera_rig = CameraRig.new()
	camera_rig.process_mode = Node.PROCESS_MODE_PAUSABLE
	camera_rig.target = player
	add_child(camera_rig)
	player.camera_rig = camera_rig

	fps_label = Label.new()
	fps_label.add_theme_font_size_override("font_size", 18)
	fps_label.add_theme_constant_override("outline_size", 6)
	fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	fps_label.text = version_text()
	ui.add_child(fps_label)

	pause_menu = PauseMenu.new()
	ui.add_child(pause_menu)
	pause_menu.resume_pressed.connect(resume)
	pause_menu.quit_pressed.connect(func(): get_tree().quit())
	pause_menu.graphics_pressed.connect(cycle_graphics)
	apply_graphics(GraphicsSettings.load_level())

	benchmark = Benchmark.new()
	benchmark.process_mode = Node.PROCESS_MODE_PAUSABLE
	benchmark.main = self
	add_child(benchmark)
	benchmark_panel = BenchmarkPanel.new()
	ui.add_child(benchmark_panel)
	pause_menu.benchmark_pressed.connect(start_benchmark)
	benchmark.progressed.connect(benchmark_panel.show_progress)
	benchmark.finished.connect(_on_benchmark_finished)
	benchmark.cancelled.connect(_on_benchmark_cancelled)
	benchmark_panel.stop_pressed.connect(benchmark.cancel)
	benchmark_panel.close_pressed.connect(close_report)

	controls.look_dragged.connect(camera_rig.rotate_view)
	controls.pause_requested.connect(pause)
	controls.resized.connect(update_layout)
	update_layout()


## Keeps the interface clear of notches and rounded corners.
func update_layout() -> void:
	var insets: Vector4 = HudLayout.device_insets(controls.size) \
			if inset_override == null else inset_override
	controls.set_insets(insets)
	fps_label.position = HudLayout.stats_position(controls.safe_area())
	benchmark_panel.set_insets(insets)


func apply_graphics(level: int) -> void:
	graphics_level = clampi(level, 0, GraphicsSettings.LEVELS.size() - 1)
	var quality: Dictionary = GraphicsSettings.LEVELS[graphics_level]
	get_viewport().scaling_3d_scale = quality["scale"]
	world.apply_quality(quality)
	pause_menu.set_graphics_name(quality["name"])


func cycle_graphics() -> void:
	apply_graphics((graphics_level + 1) % GraphicsSettings.LEVELS.size())
	GraphicsSettings.save_level(graphics_level)


func start_benchmark() -> void:
	pause_menu.visible = false
	controls.release_all()
	controls.visible = false
	controls.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = false
	benchmark.start()


func _restore_controls() -> void:
	controls.visible = true
	controls.process_mode = Node.PROCESS_MODE_PAUSABLE


func _on_benchmark_finished(report: String) -> void:
	_restore_controls()
	get_tree().paused = true
	benchmark_panel.show_report(report)


func _on_benchmark_cancelled() -> void:
	_restore_controls()
	benchmark_panel.hide_all()


func close_report() -> void:
	benchmark_panel.hide_all()
	get_tree().paused = false


## On-screen stats, refreshed twice a second.
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _last_usec) / 1000.0 if _last_usec > 0 else 0.0
	_last_usec = now
	_stats_time += frame_ms / 1000.0
	_stats_frames += 1
	_stats_worst = maxf(_stats_worst, frame_ms)
	if _stats_time < 0.5:
		return
	var memory: Dictionary = MemoryInfo.read()
	fps_label.text = stats_text(Engine.get_frames_per_second(),
			_stats_time * 1000.0 / _stats_frames, _stats_worst,
			RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), memory)
	# A phone turned the other way round moves its notch without resizing.
	update_layout()
	_stats_time = 0.0
	_stats_frames = 0
	_stats_worst = 0.0


func stats_text(fps: float, frame_ms: float, worst_ms: float, calls: int,
		memory: Dictionary) -> String:
	return "%s  |  %s  |  FPS %d  |  %.1f ms (worst %.0f)\n%d draw calls  |  RAM %s  |  video %s" % [
			version_text(), GraphicsSettings.LEVELS[graphics_level]["name"], fps, frame_ms,
			worst_ms, calls, MemoryInfo.text(memory["process"]),
			MemoryInfo.text(memory["video"])]


## Back / Esc: stop a running test, close its report, or toggle pause.
func _go_back() -> void:
	if benchmark.running:
		benchmark.cancel()
	elif benchmark_panel.report_open():
		close_report()
	elif get_tree().paused:
		resume()
	else:
		pause()


## Shown on screen so that a screenshot always identifies its build.
func version_text() -> String:
	return "v%s" % ProjectSettings.get_setting("application/config/version")


func pause() -> void:
	controls.release_all()
	get_tree().paused = true
	pause_menu.visible = true


func resume() -> void:
	pause_menu.visible = false
	get_tree().paused = false


func _notification(what: int) -> void:
	if benchmark_panel == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Leaving the app spoils a running test. An open report stays open,
		# so its text can be pasted elsewhere and read again.
		benchmark.cancel()
		if not benchmark_panel.report_open():
			pause()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		_go_back()
