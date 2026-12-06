extends Node3D
## Visible water for the river, pool, upper stream and waterfall, plus mist.

const Waterways = preload("res://scripts/world/waterways.gd")

var ways
var river_material: Material
var mist: CPUParticles3D


func _ready() -> void:
	_add_mesh(_ribbon(ways.lower, Waterways.LOWER_HALF * 0.95), river_material)
	_add_mesh(_ribbon(ways.upper, Waterways.UPPER_HALF * 0.95), river_material)
	_add_mesh(_disc(), river_material)

	var fall = ShaderMaterial.new()
	fall.shader = load("res://assets/shaders/waterfall.gdshader")
	_add_mesh(_fall_sheet(0.0, 5.0), fall)
	_add_mesh(_fall_sheet(0.35, 3.4), fall)
	_add_mist()


func _add_mesh(mesh: ArrayMesh, material: Material) -> void:
	mesh.surface_set_material(0, material)
	var instance = MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _commit(verts: PackedVector3Array, uvs: PackedVector2Array,
		indices: PackedInt32Array) -> ArrayMesh:
	var normals = PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _ribbon(path: PackedVector3Array, half: float) -> ArrayMesh:
	var verts = PackedVector3Array()
	var uvs = PackedVector2Array()
	var indices = PackedInt32Array()
	var travelled: float = 0.0
	for i in path.size():
		var before: Vector3 = path[maxi(i - 1, 0)]
		var after: Vector3 = path[mini(i + 1, path.size() - 1)]
		var along = Vector3(after.x - before.x, 0.0, after.z - before.z).normalized()
		var across = Vector3(-along.z, 0.0, along.x) * half
		if i > 0:
			travelled += path[i].distance_to(path[i - 1])
		var centre: Vector3 = path[i] + Vector3(0.0, 0.02, 0.0)
		verts.append(centre - across)
		verts.append(centre + across)
		uvs.append(Vector2(0.0, travelled))
		uvs.append(Vector2(1.0, travelled))
	for i in path.size() - 1:
		var a: int = i * 2
		indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	return _commit(verts, uvs, indices)


func _disc() -> ArrayMesh:
	var segments: int = 32
	var centre = Vector3(Waterways.POOL_CENTER.x, Waterways.POOL_LEVEL, Waterways.POOL_CENTER.y)
	var radius: float = Waterways.POOL_RADIUS * 0.95
	var verts = PackedVector3Array([centre])
	# Planar UVs so the pool flows the same way as the stream leaving it.
	var uvs = PackedVector2Array([Vector2(0.5, centre.z)])
	var indices = PackedInt32Array()
	for i in segments + 1:
		var angle: float = TAU * i / segments
		verts.append(centre + Vector3(cos(angle), 0.0, sin(angle)) * radius)
		uvs.append(Vector2(0.5 + cos(angle) * 0.45, centre.z + sin(angle) * radius))
	for i in segments:
		indices.append_array(PackedInt32Array([0, i + 1, i + 2]))
	return _commit(verts, uvs, indices)


func _fall_sheet(offset: float, width: float) -> ArrayMesh:
	var columns: int = 6
	var rows: int = 14
	var verts = PackedVector3Array()
	var uvs = PackedVector2Array()
	var indices = PackedInt32Array()
	for row in rows + 1:
		var t: float = float(row) / rows
		var y: float = lerpf(Waterways.UPPER_LEVEL + 0.02, Waterways.POOL_LEVEL - 0.1, t)
		var z: float = Waterways.LIP_Z + 0.1 + sqrt(t) * 3.0 + offset * t
		var spread: float = width * (1.0 + 0.3 * t)
		for column in columns + 1:
			var u: float = float(column) / columns
			verts.append(Vector3(Waterways.FALL_X + (u - 0.5) * spread, y, z))
			uvs.append(Vector2(u, t + offset))
	for row in rows:
		for column in columns:
			var a: int = row * (columns + 1) + column
			var c: int = a + columns + 1
			indices.append_array(PackedInt32Array([a, a + 1, c, a + 1, c + 1, c]))
	return _commit(verts, uvs, indices)


func _add_mist() -> void:
	var gradient = Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var puff = GradientTexture2D.new()
	puff.gradient = gradient
	puff.width = 64
	puff.height = 64
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)

	var material = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.albedo_texture = puff
	material.albedo_color = Color(0.92, 0.96, 1.0, 0.28)

	var quad = QuadMesh.new()
	quad.size = Vector2(1.8, 1.8)
	quad.material = material

	mist = CPUParticles3D.new()
	mist.mesh = quad
	mist.amount = 28
	mist.lifetime = 2.4
	mist.preprocess = 2.0
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(3.0, 0.1, 0.5)
	mist.direction = Vector3(0.0, 1.0, 0.7)
	mist.spread = 35.0
	mist.initial_velocity_min = 0.5
	mist.initial_velocity_max = 1.6
	mist.gravity = Vector3(0.0, -0.5, 0.0)
	mist.scale_amount_min = 0.7
	mist.scale_amount_max = 1.8
	mist.position = Vector3(Waterways.FALL_X, Waterways.POOL_LEVEL + 0.2, Waterways.LIP_Z + 3.2)
	add_child(mist)
