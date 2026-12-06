extends Node
## On-device FPS test: visits three views on every graphics profile, records
## frame times, then puts the game back exactly as it was.

signal progressed(text: String)
signal finished(report: String)
signal cancelled

const GraphicsSettings = preload("res://scripts/core/graphics_settings.gd")
const MemoryInfo = preload("res://scripts/core/memory_info.gd")

# name, player x, player z, camera yaw
const VIEWS = [
	["spawn", 0.0, 30.0, -0.35],
	["waterfall", 41.0, -58.0, -0.13],
	["forest", -40.0, 20.0, 1.2],
]
const PITCH = -0.15
const TEST_HOUR = 14.0
const REPORT_PATH = "user://fps_report.txt"

var main
var running = false
var warmup = 1.5
var measure = 4.0
var results = []

var _steps = []
var _index = 0
var _elapsed = 0.0
var _last_usec = 0
var _frames = PackedFloat32Array()
var _draw_calls = 0
var _primitives = 0
var _saved = {}


## Average FPS, "1% low" FPS and the slowest frame, from frame times in ms.
static func summarise(frame_ms: PackedFloat32Array) -> Dictionary:
	if frame_ms.is_empty():
		return {"average": 0.0, "low": 0.0, "worst_ms": 0.0}
	var sorted: PackedFloat32Array = frame_ms.duplicate()
	sorted.sort()
	var total: float = 0.0
	for value in sorted:
		total += value
	var slow_count: int = maxi(1, ceili(sorted.size() * 0.01))
	var slow_total: float = 0.0
	for i in slow_count:
		slow_total += sorted[sorted.size() - 1 - i]
	return {
		"average": sorted.size() * 1000.0 / maxf(total, 0.001),
		"low": slow_count * 1000.0 / maxf(slow_total, 0.001),
		"worst_ms": sorted[sorted.size() - 1],
	}


func start() -> void:
	if running:
		return
	_saved = {
		"position": main.player.global_position,
		"yaw": main.camera_rig.yaw,
		"pitch": main.camera_rig.pitch,
		"level": main.graphics_level,
		"hour": main.world.day.time_of_day,
	}
	_steps.clear()
	for level in GraphicsSettings.LEVELS.size():
		for view in VIEWS:
			_steps.append([level, view])
	results.clear()
	main.world.day.set_process(false)
	main.world.day.set_time(TEST_HOUR)
	running = true
	_index = 0
	_begin_step()


func cancel() -> void:
	if not running:
		return
	running = false
	_restore()
	cancelled.emit()


func _begin_step() -> void:
	var level: int = _steps[_index][0]
	var view: Array = _steps[_index][1]
	main.apply_graphics(level)
	var ground: float = main.world.height_at(view[1], view[2])
	main.player.global_position = Vector3(view[1], ground + 0.2, view[2])
	main.player.velocity = Vector3.ZERO
	main.camera_rig.set_view(view[3], PITCH)
	_elapsed = 0.0
	_frames.clear()
	_draw_calls = 0
	_primitives = 0
	_last_usec = Time.get_ticks_usec()
	progressed.emit("FPS test %d/%d: %s, %s" % [_index + 1, _steps.size(),
			GraphicsSettings.LEVELS[level]["name"], view[0]])


func _process(_delta: float) -> void:
	if not running:
		return
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _last_usec) / 1000.0
	_last_usec = now
	_elapsed += frame_ms / 1000.0
	var view: Array = _steps[_index][1]
	main.camera_rig.set_view(view[3] + sin(_elapsed * 0.9) * 0.7, PITCH)
	if _elapsed < warmup:
		return
	_frames.append(frame_ms)
	_draw_calls = maxi(_draw_calls, RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_primitives = maxi(_primitives, RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if _elapsed < warmup + measure:
		return

	var summary: Dictionary = summarise(_frames)
	summary["level"] = GraphicsSettings.LEVELS[_steps[_index][0]]["name"]
	summary["view"] = view[0]
	summary["draw_calls"] = _draw_calls
	summary["primitives"] = _primitives
	summary["memory"] = MemoryInfo.read()
	results.append(summary)
	_index += 1
	if _index < _steps.size():
		_begin_step()
		return
	running = false
	_restore()
	var report: String = _format_report()
	var file: FileAccess = FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(report)
	finished.emit(report)


func _restore() -> void:
	main.apply_graphics(_saved["level"])
	main.player.global_position = _saved["position"]
	main.player.velocity = Vector3.ZERO
	main.camera_rig.set_view(_saved["yaw"], _saved["pitch"])
	main.world.day.set_time(_saved["hour"])
	main.world.day.set_process(true)


func _format_report() -> String:
	var screen: Vector2i = DisplayServer.screen_get_size()
	var lines = PackedStringArray([
		"WildLand FPS report, version %s" % ProjectSettings.get_setting(
				"application/config/version"),
		"Device: %s" % OS.get_model_name(),
		"System: %s %s, %d CPU threads" % [OS.get_name(), OS.get_version(),
				OS.get_processor_count()],
		"GPU: %s" % RenderingServer.get_video_adapter_name(),
		"Screen: %dx%d at %d Hz (FPS cannot exceed the refresh rate)" % [screen.x, screen.y,
				roundi(DisplayServer.screen_get_refresh_rate())],
		"World build (ms): %s" % str(main.world.timings),
		"",
		"profile / view: average FPS, 1% low, worst frame, draw calls, triangles, RAM, video",
	])
	for r in results:
		lines.append("%s / %s: %.1f, %.1f, %.0f ms, %d, %d, %s, %s" % [r["level"], r["view"],
				r["average"], r["low"], r["worst_ms"], r["draw_calls"], r["primitives"],
				MemoryInfo.text(r["memory"]["process"]), MemoryInfo.text(r["memory"]["video"])])
	return "\n".join(lines)
