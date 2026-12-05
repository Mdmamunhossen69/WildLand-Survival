extends Node
## Entry point: builds the world, player, camera and UI, and handles pause.

const WorldScene = preload("res://scenes/world/world.tscn")
const PlayerScene = preload("res://scenes/player/player.tscn")
const ControlsScene = preload("res://scenes/ui/touch_controls.tscn")
const CameraRig = preload("res://scripts/player/camera_rig.gd")
const PauseMenu = preload("res://scripts/ui/pause_menu.gd")
const GraphicsSettings = preload("res://scripts/core/graphics_settings.gd")

const SPAWN_XZ = Vector2(0.0, 30.0)

var world
var player
var camera_rig
var controls
var pause_menu
var fps_label: Label
var graphics_level = 1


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
	fps_label.position = Vector2(24, 16)
	ui.add_child(fps_label)

	pause_menu = PauseMenu.new()
	ui.add_child(pause_menu)
	pause_menu.resume_pressed.connect(resume)
	pause_menu.quit_pressed.connect(func(): get_tree().quit())
	pause_menu.graphics_pressed.connect(cycle_graphics)
	apply_graphics(GraphicsSettings.load_level())

	controls.look_dragged.connect(camera_rig.rotate_view)
	controls.pause_requested.connect(pause)


func apply_graphics(level: int) -> void:
	graphics_level = clampi(level, 0, GraphicsSettings.LEVELS.size() - 1)
	var quality: Dictionary = GraphicsSettings.LEVELS[graphics_level]
	get_viewport().scaling_3d_scale = quality["scale"]
	world.apply_quality(quality)
	pause_menu.set_graphics_name(quality["name"])


func cycle_graphics() -> void:
	apply_graphics((graphics_level + 1) % GraphicsSettings.LEVELS.size())
	GraphicsSettings.save_level(graphics_level)


func _process(_delta: float) -> void:
	fps_label.text = "FPS %d" % Engine.get_frames_per_second()


func pause() -> void:
	controls.release_all()
	get_tree().paused = true
	pause_menu.visible = true


func resume() -> void:
	pause_menu.visible = false
	get_tree().paused = false


func _notification(what: int) -> void:
	if pause_menu == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if get_tree().paused:
			resume()
		else:
			pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		if get_tree().paused:
			resume()
		else:
			pause()
