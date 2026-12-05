extends Node3D
## Orbit camera that follows the target and pulls in when terrain blocks it.

const SENSITIVITY = Vector2(0.0055, 0.0042)
const MIN_PITCH = -1.2
const MAX_PITCH = 0.45
const PIVOT_HEIGHT = 1.5

var target: Node3D
var yaw = 0.0
var pitch = -0.28
var camera = Camera3D.new()

var _arm = SpringArm3D.new()


func _ready() -> void:
	var shape = SphereShape3D.new()
	shape.radius = 0.25
	_arm.shape = shape
	_arm.spring_length = 5.0
	_arm.collision_mask = 1
	add_child(_arm)
	camera.fov = 68.0
	camera.far = 800.0
	_arm.add_child(camera)
	camera.current = true
	if target != null:
		global_position = target.global_position + Vector3(0, PIVOT_HEIGHT, 0)
	_apply_rotation()


func rotate_view(drag: Vector2) -> void:
	yaw = wrapf(yaw - drag.x * SENSITIVITY.x, -PI, PI)
	pitch = clampf(pitch - drag.y * SENSITIVITY.y, MIN_PITCH, MAX_PITCH)
	_apply_rotation()


func set_view(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, MIN_PITCH, MAX_PITCH)
	_apply_rotation()
	if target != null:
		global_position = target.global_position + Vector3(0, PIVOT_HEIGHT, 0)


func _apply_rotation() -> void:
	_arm.rotation = Vector3(pitch, yaw, 0.0)


func _process(delta: float) -> void:
	if target == null:
		return
	var goal: Vector3 = target.global_position + Vector3(0, PIVOT_HEIGHT, 0)
	global_position = global_position.lerp(goal, minf(1.0, 14.0 * delta))
