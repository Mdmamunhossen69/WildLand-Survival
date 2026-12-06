extends Node3D
## Humanoid explorer: one skinned mesh on a 17-bone skeleton, built in code.
## Animation is procedural and tied to ground speed. Faces +Z.

const PlantMeshes = preload("res://scripts/world/plant_meshes.gd")

# name, parent index, rest position in model space
const BONES = [
	["hips", -1, Vector3(0.0, 0.95, 0.0)],
	["spine", 0, Vector3(0.0, 1.08, 0.0)],
	["chest", 1, Vector3(0.0, 1.27, 0.0)],
	["neck", 2, Vector3(0.0, 1.48, 0.0)],
	["head", 3, Vector3(0.0, 1.56, 0.0)],
	["arm_l", 2, Vector3(0.20, 1.42, 0.0)],
	["forearm_l", 5, Vector3(0.23, 1.14, 0.0)],
	["hand_l", 6, Vector3(0.245, 0.89, 0.0)],
	["arm_r", 2, Vector3(-0.20, 1.42, 0.0)],
	["forearm_r", 8, Vector3(-0.23, 1.14, 0.0)],
	["hand_r", 9, Vector3(-0.245, 0.89, 0.0)],
	["thigh_l", 0, Vector3(0.10, 0.93, 0.0)],
	["shin_l", 11, Vector3(0.105, 0.50, 0.0)],
	["foot_l", 12, Vector3(0.11, 0.08, 0.0)],
	["thigh_r", 0, Vector3(-0.10, 0.93, 0.0)],
	["shin_r", 14, Vector3(-0.105, 0.50, 0.0)],
	["foot_r", 15, Vector3(-0.11, 0.08, 0.0)],
]
const THIGH = 0.43
const SHIN = 0.42
const HIP_JOINT = 0.93
const ANKLE = 0.08

const SKIN = Color(0.76, 0.55, 0.40)
const SHIRT = Color(0.30, 0.42, 0.27)
const TROUSERS = Color(0.28, 0.24, 0.20)
const BOOT = Color(0.20, 0.13, 0.08)
const LEATHER = Color(0.46, 0.29, 0.15)
const HAIR = Color(0.11, 0.07, 0.045)
const BEDROLL = Color(0.55, 0.47, 0.30)

var skeleton = Skeleton3D.new()
var mesh_instance = MeshInstance3D.new()

var _angles = PackedFloat32Array()
var _targets = PackedFloat32Array()
var _index = {}
var _phase = 0.0
var _time = 0.0


func _ready() -> void:
	_build_skeleton()
	_build_mesh()
	_angles.resize(BONES.size())
	_targets.resize(BONES.size())


func _build_skeleton() -> void:
	add_child(skeleton)
	for i in BONES.size():
		var bone_name: String = BONES[i][0]
		var parent: int = BONES[i][1]
		var at: Vector3 = BONES[i][2]
		skeleton.add_bone(bone_name)
		_index[bone_name] = i
		if parent >= 0:
			skeleton.set_bone_parent(i, parent)
			var parent_at: Vector3 = BONES[parent][2]
			at -= parent_at
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, at))
	skeleton.reset_bone_poses()


func _vertex(st: SurfaceTool, v: Dictionary) -> void:
	st.set_color(v["color"])
	st.set_normal(v["normal"])
	st.set_bones(v["bones"])
	st.set_weights(v["weights"])
	st.add_vertex(v["at"])


func _triangle(st: SurfaceTool, a: Dictionary, b: Dictionary, c: Dictionary) -> void:
	var face: Vector3 = (c["at"] - a["at"]).cross(b["at"] - a["at"])
	var flip: bool = face.dot(a["normal"] + b["normal"] + c["normal"]) < 0.0
	_vertex(st, a)
	_vertex(st, c if flip else b)
	_vertex(st, b if flip else c)


## Tube through rings. Each ring: [centre, rx, rz, bone, other bone, blend, colour].
func _loft(st: SurfaceTool, rings: Array, sides: int = 10) -> void:
	var built = []
	for ring in rings:
		var centre: Vector3 = ring[0]
		var rx: float = ring[1]
		var rz: float = ring[2]
		var bones = PackedInt32Array([_index[ring[3]], _index[ring[4]], 0, 0])
		var blend: float = ring[5]
		var weights = PackedFloat32Array([1.0 - blend, blend, 0.0, 0.0])
		var points = []
		for k in sides:
			var angle: float = TAU * k / sides
			points.append({
				"at": centre + Vector3(cos(angle) * rx, 0.0, sin(angle) * rz),
				"normal": Vector3(cos(angle) / rx, 0.0, sin(angle) / rz).normalized(),
				"bones": bones, "weights": weights, "color": ring[6],
			})
		built.append(points)
	for i in built.size() - 1:
		for k in sides:
			var n: int = (k + 1) % sides
			_triangle(st, built[i][k], built[i][n], built[i + 1][k])
			_triangle(st, built[i][n], built[i + 1][n], built[i + 1][k])
	# Close both ends.
	for end in [0, built.size() - 1]:
		var away: Vector3 = Vector3.UP
		var other: int = 1 if end == 0 else built.size() - 2
		if rings[end][0].y < rings[other][0].y:
			away = Vector3.DOWN
		var middle: Dictionary = built[end][0].duplicate()
		middle["at"] = rings[end][0]
		middle["normal"] = away
		for k in sides:
			var a: Dictionary = built[end][k].duplicate()
			var b: Dictionary = built[end][(k + 1) % sides].duplicate()
			a["normal"] = away
			b["normal"] = away
			_triangle(st, middle, a, b)


func _ellipsoid(st: SurfaceTool, centre: Vector3, radii: Vector3, bone: String,
		color: Color, stacks: int = 7) -> void:
	var rings = []
	for j in stacks + 1:
		var angle: float = lerpf(-1.45, 1.45, float(j) / stacks)
		rings.append([centre + Vector3(0.0, sin(angle) * radii.y, 0.0),
				cos(angle) * radii.x, cos(angle) * radii.z, bone, bone, 0.0, color])
	_loft(st, rings)


## Ring shorthand for a bone or a blend of two.
func _ring(at: Vector3, rx: float, rz: float, color: Color, bone: String,
		other: String = "", blend: float = 0.0) -> Array:
	return [at, rx, rz, bone, bone if other == "" else other, blend, color]


func _torso(st: SurfaceTool) -> void:
	_loft(st, [
		_ring(Vector3(0, 0.87, 0), 0.12, 0.09, TROUSERS, "hips"),
		_ring(Vector3(0, 0.95, 0), 0.158, 0.112, TROUSERS, "hips"),
		_ring(Vector3(0, 0.995, 0), 0.150, 0.108, TROUSERS, "hips"),
		_ring(Vector3(0, 0.995, 0), 0.156, 0.114, LEATHER, "hips"),
		_ring(Vector3(0, 1.04, 0), 0.150, 0.110, LEATHER, "hips"),
		_ring(Vector3(0, 1.04, 0), 0.142, 0.104, SHIRT, "hips", "spine", 0.5),
		_ring(Vector3(0, 1.13, 0), 0.136, 0.100, SHIRT, "spine"),
		_ring(Vector3(0, 1.26, 0), 0.166, 0.114, SHIRT, "spine", "chest", 0.6),
		_ring(Vector3(0, 1.37, 0), 0.188, 0.118, SHIRT, "chest"),
		_ring(Vector3(0, 1.45, 0), 0.168, 0.098, SHIRT, "chest"),
		_ring(Vector3(0, 1.50, 0), 0.070, 0.065, SHIRT, "chest", "neck", 0.4),
	], 14)
	_loft(st, [
		_ring(Vector3(0, 1.47, 0), 0.054, 0.052, SKIN, "chest", "neck", 0.5),
		_ring(Vector3(0, 1.53, 0), 0.048, 0.048, SKIN, "neck"),
		_ring(Vector3(0, 1.59, 0), 0.052, 0.052, SKIN, "neck", "head", 0.7),
	])


func _head(st: SurfaceTool) -> void:
	_ellipsoid(st, Vector3(0, 1.665, 0.006), Vector3(0.102, 0.124, 0.108), "head", SKIN, 9)
	_ellipsoid(st, Vector3(0, 1.665, -0.028), Vector3(0.112, 0.128, 0.098), "head", HAIR, 8)
	_ellipsoid(st, Vector3(0, 1.755, -0.004), Vector3(0.108, 0.052, 0.112), "head", HAIR, 5)
	for side in [-1.0, 1.0]:
		_ellipsoid(st, Vector3(0.037 * side, 1.675, 0.108), Vector3(0.014, 0.010, 0.008),
				"head", HAIR, 3)
		_ellipsoid(st, Vector3(0.104 * side, 1.66, 0.0), Vector3(0.016, 0.030, 0.020),
				"head", SKIN, 3)
	_ellipsoid(st, Vector3(0, 1.645, 0.112), Vector3(0.016, 0.022, 0.018), "head", SKIN, 3)


func _arm(st: SurfaceTool, side: float, suffix: String) -> void:
	var upper: String = "arm_" + suffix
	var lower: String = "forearm_" + suffix
	var hand: String = "hand_" + suffix
	_loft(st, [
		_ring(Vector3(0.165 * side, 1.455, 0), 0.050, 0.052, SHIRT, "chest", upper, 0.3),
		_ring(Vector3(0.200 * side, 1.420, 0), 0.066, 0.064, SHIRT, "chest", upper, 0.7),
		_ring(Vector3(0.213 * side, 1.340, 0), 0.055, 0.055, SHIRT, upper),
		_ring(Vector3(0.222 * side, 1.230, 0), 0.048, 0.048, SHIRT, upper),
		_ring(Vector3(0.222 * side, 1.230, 0), 0.042, 0.042, SKIN, upper),
		_ring(Vector3(0.229 * side, 1.150, 0), 0.038, 0.038, SKIN, upper, lower, 0.4),
		_ring(Vector3(0.231 * side, 1.120, 0), 0.039, 0.039, SKIN, upper, lower, 0.7),
		_ring(Vector3(0.236 * side, 1.040, 0), 0.040, 0.039, SKIN, lower),
		_ring(Vector3(0.243 * side, 0.920, 0), 0.027, 0.025, SKIN, lower),
		_ring(Vector3(0.245 * side, 0.885, 0), 0.027, 0.024, SKIN, lower, hand, 0.5),
		_ring(Vector3(0.248 * side, 0.840, 0.006), 0.024, 0.042, SKIN, hand),
		_ring(Vector3(0.249 * side, 0.790, 0.008), 0.018, 0.033, SKIN, hand),
		_ring(Vector3(0.249 * side, 0.755, 0.008), 0.010, 0.018, SKIN, hand),
	])


func _leg(st: SurfaceTool, side: float, suffix: String) -> void:
	var thigh: String = "thigh_" + suffix
	var shin: String = "shin_" + suffix
	var foot: String = "foot_" + suffix
	_loft(st, [
		_ring(Vector3(0.082 * side, 0.975, 0), 0.075, 0.088, TROUSERS, "hips"),
		_ring(Vector3(0.095 * side, 0.900, 0), 0.087, 0.094, TROUSERS, "hips", thigh, 0.6),
		_ring(Vector3(0.100 * side, 0.760, 0), 0.075, 0.078, TROUSERS, thigh),
		_ring(Vector3(0.104 * side, 0.570, 0), 0.056, 0.060, TROUSERS, thigh),
		_ring(Vector3(0.105 * side, 0.500, 0), 0.055, 0.060, TROUSERS, thigh, shin, 0.5),
		_ring(Vector3(0.106 * side, 0.430, 0), 0.055, 0.058, TROUSERS, shin),
		_ring(Vector3(0.108 * side, 0.310, -0.006), 0.057, 0.062, TROUSERS, shin),
		_ring(Vector3(0.109 * side, 0.200, 0), 0.047, 0.050, TROUSERS, shin),
		_ring(Vector3(0.109 * side, 0.215, 0), 0.058, 0.062, BOOT, shin),
		_ring(Vector3(0.110 * side, 0.085, 0), 0.053, 0.060, BOOT, shin, foot, 0.6),
		_ring(Vector3(0.110 * side, 0.015, 0), 0.058, 0.068, BOOT, foot),
		_ring(Vector3(0.110 * side, 0.000, 0), 0.050, 0.060, BOOT, foot),
	])
	_ellipsoid(st, Vector3(0.11 * side, 0.040, 0.062), Vector3(0.055, 0.042, 0.108), foot,
			BOOT, 5)


func _gear(st: SurfaceTool) -> void:
	_loft(st, [
		_ring(Vector3(0, 1.07, -0.155), 0.095, 0.045, LEATHER, "spine", "chest", 0.4),
		_ring(Vector3(0, 1.11, -0.170), 0.140, 0.078, LEATHER, "spine", "chest", 0.7),
		_ring(Vector3(0, 1.30, -0.180), 0.150, 0.085, LEATHER, "chest"),
		_ring(Vector3(0, 1.41, -0.165), 0.130, 0.072, LEATHER, "chest"),
		_ring(Vector3(0, 1.45, -0.150), 0.080, 0.040, LEATHER, "chest"),
	], 12)
	_ellipsoid(st, Vector3(0, 1.485, -0.160), Vector3(0.175, 0.052, 0.058), "chest", BEDROLL, 6)
	for side in [-1.0, 1.0]:
		_loft(st, [
			_ring(Vector3(0.095 * side, 1.20, 0.108), 0.020, 0.012, LEATHER, "spine", "chest", 0.4),
			_ring(Vector3(0.105 * side, 1.37, 0.118), 0.022, 0.012, LEATHER, "chest"),
			_ring(Vector3(0.108 * side, 1.47, 0.070), 0.022, 0.014, LEATHER, "chest"),
		], 6)


func _build_mesh() -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_torso(st)
	_head(st)
	_arm(st, 1.0, "l")
	_arm(st, -1.0, "r")
	_leg(st, 1.0, "l")
	_leg(st, -1.0, "r")
	_gear(st)
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.85
	st.set_material(material)
	mesh_instance.mesh = st.commit()
	skeleton.add_child(mesh_instance)
	mesh_instance.skin = skeleton.create_skin_from_rest_transforms()
	mesh_instance.skeleton = NodePath("..")


func _aim(bone: String, angle: float) -> void:
	_targets[_index[bone]] = angle


func angle_of(bone: String) -> float:
	return _angles[_index[bone]]


## Height of a bone above the character's origin, from the current pose.
func bone_height(bone: String) -> float:
	return skeleton.get_bone_global_pose(_index[bone]).origin.y


func animate(delta: float, speed: float, on_floor: bool, swimming: bool, crouching: bool,
		rise: float = 0.0) -> void:
	_time += delta
	_targets.fill(0.0)
	var amount: float = clampf(speed / 3.5, 0.0, 1.0)
	var run: float = smoothstep(3.7, 6.2, speed)
	# One full cycle (two steps) per stride length keeps feet in time with the ground.
	if swimming:
		_phase += delta * (3.0 + speed * 1.5)
	elif on_floor and speed > 0.15:
		_phase += delta * TAU * speed / lerpf(1.5, 2.5, run)
	var swing: float = sin(_phase)
	var tilt: float = 0.0
	var lift: float = 0.0

	if swimming:
		var moving: bool = speed > 0.5
		tilt = 1.15 if moving else 0.25
		lift = 0.7 if moving else 0.0
		_aim("neck", -0.5 if moving else -0.1)
		for pair in [["l", 1.0], ["r", -1.0]]:
			_aim("arm_" + pair[0], -1.9 + swing * 1.1 * pair[1])
			_aim("forearm_" + pair[0], -0.5)
			_aim("thigh_" + pair[0], sin(_phase * 1.8) * 0.35 * pair[1])
			_aim("shin_" + pair[0], 0.3)
	elif not on_floor:
		var rising: bool = rise > 0.5
		_aim("thigh_l", -0.75 if rising else -0.30)
		_aim("shin_l", 1.20 if rising else 0.45)
		_aim("thigh_r", -0.20 if rising else -0.15)
		_aim("shin_r", 0.65 if rising else 0.30)
		_aim("arm_l", -2.2 if rising else -1.1)
		_aim("arm_r", -1.7 if rising else -1.0)
		_aim("forearm_l", -0.4)
		_aim("forearm_r", -0.4)
		_aim("spine", 0.10)
	else:
		for pair in [["l", 1.0], ["r", -1.0]]:
			var side: float = pair[1]
			var thigh: float = -swing * side * (0.48 + 0.34 * run) * amount
			var knee: float = maxf(0.0, cos(_phase) * side) * (0.80 + 0.85 * run) * amount + 0.04
			var arm: float = swing * side * (0.38 + 0.45 * run) * amount
			var elbow: float = -(0.18 + 1.20 * run * amount)
			if crouching:
				thigh = -1.15 + thigh * 0.45
				knee = 1.85 + knee * 0.25
				arm = arm * 0.5 - 0.35
				elbow = -0.65
			_aim("thigh_" + pair[0], thigh)
			_aim("shin_" + pair[0], knee)
			_aim("foot_" + pair[0], -(thigh + knee))
			_aim("arm_" + pair[0], arm)
			_aim("forearm_" + pair[0], elbow)
		_aim("spine", 0.55 if crouching else 0.04 * amount + 0.18 * run)
		_aim("neck", -0.35 if crouching else -0.08 * run)
		_aim("chest", sin(_time * 1.8) * 0.018 * (1.0 - amount))

	_apply_pose(delta, on_floor and not swimming)
	var blend: float = minf(1.0, 10.0 * delta)
	rotation.x = lerpf(rotation.x, tilt, blend)
	position.y = lerpf(position.y, lift, blend)


func _apply_pose(delta: float, grounded: bool) -> void:
	var blend: float = minf(1.0, 16.0 * delta)
	for i in BONES.size():
		_angles[i] = lerpf(_angles[i], _targets[i], blend)
		skeleton.set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, _angles[i]))
	# Drop or raise the hips so the lower foot rests on the ground.
	var offset: float = 0.0
	if grounded:
		var lowest: float = 10.0
		for suffix in ["l", "r"]:
			var thigh: float = angle_of("thigh_" + suffix)
			var knee: float = angle_of("shin_" + suffix)
			lowest = minf(lowest, HIP_JOINT - THIGH * cos(thigh) - SHIN * cos(thigh + knee))
		offset = ANKLE - lowest
	var rest: Vector3 = BONES[0][2]
	skeleton.set_bone_pose_position(0, rest + Vector3(0.0, offset, 0.0))
