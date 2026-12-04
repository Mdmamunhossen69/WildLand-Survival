extends Node3D
## Placeholder explorer built from primitive meshes, animated in code.
## It is meant to be swapped for a rigged model later. Faces +Z.

var _body = Node3D.new()
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _phase = 0.0


func _ready() -> void:
	var skin = _material(Color(0.78, 0.57, 0.42))
	var shirt = _material(Color(0.28, 0.40, 0.24))
	var trousers = _material(Color(0.25, 0.21, 0.18))
	var leather = _material(Color(0.45, 0.28, 0.14))
	var hair = _material(Color(0.12, 0.08, 0.05))

	add_child(_body)
	_capsule(_body, 0.24, 0.72, Vector3(0, 1.17, 0), shirt)
	_sphere(_body, 0.17, Vector3(0, 1.68, 0), skin)
	_sphere(_body, 0.18, Vector3(0, 1.74, -0.04), hair)
	_box(_body, Vector3(0.34, 0.44, 0.20), Vector3(0, 1.22, -0.30), leather)

	_left_leg = _limb(Vector3(-0.13, 0.86, 0), 0.11, 0.86, trousers)
	_right_leg = _limb(Vector3(0.13, 0.86, 0), 0.11, 0.86, trousers)
	_left_arm = _limb(Vector3(-0.32, 1.45, 0), 0.075, 0.66, skin)
	_right_arm = _limb(Vector3(0.32, 1.45, 0), 0.075, 0.66, skin)


func animate(delta: float, speed: float, on_floor: bool, swimming: bool, crouching: bool) -> void:
	_phase += delta * (2.0 + speed * 1.8)
	var swing: float = sin(_phase) * clampf(speed / 6.5, 0.0, 1.0) * 1.1
	var legs: float = swing
	var left_arm: float = -swing * 0.8
	var right_arm: float = swing * 0.8
	var lean: float = clampf(speed / 6.5, 0.0, 1.0) * 0.18
	var height: float = 0.0

	if swimming:
		lean = 1.15 if speed > 0.5 else 0.25
		legs = sin(_phase * 1.6) * 0.4
		left_arm = -1.6 + sin(_phase) * 1.2
		right_arm = -1.6 - sin(_phase) * 1.2
	elif not on_floor:
		legs = 0.5
		left_arm = -1.8
		right_arm = -1.8
	elif crouching:
		lean = 0.55
		height = -0.32
		legs = swing * 0.6

	var blend: float = minf(1.0, 12.0 * delta)
	# Lift the model while swimming forward so the head stays above water.
	var lift: float = 0.7 if swimming and speed > 0.5 else 0.0
	position.y = lerpf(position.y, lift, blend)
	_body.position.y = lerpf(_body.position.y, height, blend)
	_body.rotation.x = lerpf(_body.rotation.x, lean * 0.6, blend)
	rotation.x = lerpf(rotation.x, lean * 0.4, blend)
	_left_leg.rotation.x = lerpf(_left_leg.rotation.x, legs, blend)
	_right_leg.rotation.x = lerpf(_right_leg.rotation.x, -legs, blend)
	_left_arm.rotation.x = lerpf(_left_arm.rotation.x, left_arm, blend)
	_right_arm.rotation.x = lerpf(_right_arm.rotation.x, right_arm, blend)


func _limb(pivot_at: Vector3, radius: float, length: float, material: Material) -> Node3D:
	var pivot = Node3D.new()
	pivot.position = pivot_at
	# Arms ride with the torso; legs stay under the hips.
	if pivot_at.y > 1.0:
		_body.add_child(pivot)
	else:
		add_child(pivot)
	_capsule(pivot, radius, length, Vector3(0, -length * 0.5, 0), material)
	return pivot


func _material(color: Color) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _capsule(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> void:
	var mesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	_add(parent, mesh, at, material)


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material) -> void:
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	_add(parent, mesh, at, material)


func _box(parent: Node3D, box_size: Vector3, at: Vector3, material: Material) -> void:
	var mesh = BoxMesh.new()
	mesh.size = box_size
	_add(parent, mesh, at, material)


func _add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, material: Material) -> void:
	mesh.material = material
	var instance = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
