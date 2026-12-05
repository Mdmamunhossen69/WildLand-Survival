extends CharacterBody3D
## Third-person movement: walk, run, jump, crouch and swim.

const CharacterModel = preload("res://scripts/player/character_model.gd")

const WALK_SPEED = 3.5
const RUN_SPEED = 6.5
const CROUCH_SPEED = 1.8
const SWIM_SPEED = 2.4
const JUMP_VELOCITY = 5.5
const GRAVITY = 16.0
const ACCELERATION = 18.0
const STAND_HEIGHT = 1.75
const CROUCH_HEIGHT = 1.15
const SWIM_DEPTH = 1.15   # how far the feet sit below the surface

var world
var controls
var camera_rig
var is_swimming = false
var is_crouching = false

var _capsule = CapsuleShape3D.new()
var _collision = CollisionShape3D.new()
var _model
var _blob = MeshInstance3D.new()


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4
	_capsule.radius = 0.32
	_collision.shape = _capsule
	add_child(_collision)
	_set_height(STAND_HEIGHT)
	_model = CharacterModel.new()
	add_child(_model)
	_model.rotation.y = PI   # face away from the camera at spawn
	_build_contact_shadow()


func model() -> Node3D:
	return _model


func contact_shadow() -> MeshInstance3D:
	return _blob


## Soft dark patch under the feet. It grounds the character even when sun
## shadows are off (Low profile).
func _build_contact_shadow() -> void:
	var gradient = Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0.55))
	gradient.set_color(1, Color(0, 0, 0, 0.0))
	var texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	var material = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = texture
	var quad = PlaneMesh.new()
	quad.size = Vector2(0.9, 0.9)
	quad.material = material
	_blob.mesh = quad
	_blob.top_level = true
	_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blob)


func _place_contact_shadow() -> void:
	var x: float = global_position.x
	var z: float = global_position.z
	var ground: float = world.height_at(x, z)
	var above: float = global_position.y - ground
	_blob.visible = not is_swimming and above < 2.5
	if not _blob.visible:
		return
	var normal: Vector3 = Vector3(
			world.height_at(x - 0.5, z) - world.height_at(x + 0.5, z), 1.0,
			world.height_at(x, z - 0.5) - world.height_at(x, z + 0.5)).normalized()
	var side: Vector3 = normal.cross(Vector3.FORWARD).normalized()
	var size: float = clampf(1.0 - above * 0.3, 0.35, 1.0)
	_blob.global_transform = Transform3D(
			Basis(side, normal, side.cross(normal)).scaled_local(Vector3(size, 1.0, size)),
			Vector3(x, ground + 0.04, z))


func _set_height(height: float) -> void:
	_capsule.height = height
	_collision.position.y = height * 0.5


func _read_move_input() -> Vector2:
	var move: Vector2 = controls.move_vector
	if Input.is_physical_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		move.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		move.y += 1.0
	return move.limit_length(1.0)


func _physics_process(delta: float) -> void:
	var move: Vector2 = _read_move_input()
	var yaw: float = camera_rig.yaw if camera_rig != null else 0.0
	var direction: Vector3 = Vector3(move.x, 0.0, move.y).rotated(Vector3.UP, yaw)

	var ground: float = world.height_at(global_position.x, global_position.z)
	var surface: float = world.water_level_at(global_position.x, global_position.z)
	is_swimming = ground < surface - SWIM_DEPTH and global_position.y < surface - SWIM_DEPTH + 0.35

	var wants_crouch: bool = controls.crouch_active or Input.is_physical_key_pressed(KEY_C)
	var crouch: bool = wants_crouch and not is_swimming
	if crouch != is_crouching:
		is_crouching = crouch
		_set_height(CROUCH_HEIGHT if crouch else STAND_HEIGHT)

	var running: bool = controls.run_active or Input.is_physical_key_pressed(KEY_SHIFT)
	var speed: float = WALK_SPEED
	if is_swimming:
		speed = SWIM_SPEED
	elif is_crouching:
		speed = CROUCH_SPEED
	elif running:
		speed = RUN_SPEED

	velocity.x = move_toward(velocity.x, direction.x * speed, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, ACCELERATION * delta)

	var jump_tapped: bool = controls.consume_jump()
	var wants_jump: bool = jump_tapped or Input.is_physical_key_pressed(KEY_SPACE)
	if is_swimming:
		var target: float = surface - SWIM_DEPTH
		velocity.y = clampf((target - global_position.y) * 4.0, -2.5, 2.5)
	elif is_on_floor():
		if wants_jump:
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()
	_keep_in_world()

	if direction.length() > 0.1:
		var facing: float = atan2(direction.x, direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, facing, minf(1.0, 12.0 * delta))

	var flat_speed: float = Vector2(velocity.x, velocity.z).length()
	_model.animate(delta, flat_speed, is_on_floor(), is_swimming, is_crouching, velocity.y)
	_place_contact_shadow()


func _keep_in_world() -> void:
	var limit: float = world.PLAY_LIMIT
	global_position.x = clampf(global_position.x, -limit, limit)
	global_position.z = clampf(global_position.z, -limit, limit)
	var ground: float = world.height_at(global_position.x, global_position.z)
	if global_position.y < ground - 2.0:
		global_position.y = ground + 0.5
		velocity = Vector3.ZERO
