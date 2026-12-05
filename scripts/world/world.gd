extends Node3D
## Island terrain generated from a fixed seed, split into chunks with two
## levels of detail, plus collision, rivers, vegetation and day cycle.

const DayCycle = preload("res://scripts/environment/day_cycle.gd")
const Waterways = preload("res://scripts/world/waterways.gd")
const WaterFeatures = preload("res://scripts/world/water_features.gd")
const Vegetation = preload("res://scripts/world/vegetation.gd")
const WaterMaterials = preload("res://scripts/world/water_materials.gd")

const WORLD_SIZE = 512.0
const STEP = 2.0
const VERTS = 257            # WORLD_SIZE / STEP + 1
const CHUNK_CELLS = 32       # 64 m per chunk, 8 x 8 chunks
const WATER_LEVEL = 0.0
const PLAY_LIMIT = 250.0
const LOD_DISTANCE = 150.0
const SKIRT_DEPTH = 4.0
const SEED = 20260

const MOUNTAIN_CENTER = Vector2(0.0, -150.0)
const LAKE_CENTER = Vector2(90.0, 40.0)
const CLEARING_CENTER = Vector2(0.0, 30.0)

var heights = PackedFloat32Array()
var ways = Waterways.new()
var water_features
var water_materials
var vegetation
var day
var timings = {}          # build step -> milliseconds
var terrain_chunks = []
var water_planes = []

var _hills = FastNoiseLite.new()
var _ridge = FastNoiseLite.new()
var _detail = FastNoiseLite.new()
var _tint = FastNoiseLite.new()
var _material: StandardMaterial3D


func _ready() -> void:
	_setup_noise()
	_timed("heights", _generate_heights)
	_material = _make_terrain_material()
	_timed("terrain_meshes", _build_chunks)
	_timed("collision", _build_collision)
	_timed("water", _build_all_water)
	_timed("vegetation", _build_vegetation)
	day = DayCycle.new()
	day.sky_changed.connect(water_materials.set_sky)
	add_child(day)


func _timed(step: String, build: Callable) -> void:
	var started: int = Time.get_ticks_msec()
	build.call()
	timings[step] = Time.get_ticks_msec() - started


func _build_all_water() -> void:
	water_materials = WaterMaterials.new(heights, VERTS)
	_build_water()
	water_features = WaterFeatures.new()
	water_features.ways = ways
	water_features.river_material = water_materials.river
	add_child(water_features)


func _build_vegetation() -> void:
	vegetation = Vegetation.new()
	vegetation.world = self
	add_child(vegetation)


## Water surface height at a point: rivers and pool, otherwise sea level.
func water_level_at(x: float, z: float) -> float:
	return ways.level_at(x, z)


func apply_quality(quality: Dictionary) -> void:
	vegetation.apply_quality(quality)
	water_features.mist.emitting = quality["mist"]
	water_features.mist.visible = quality["mist"]
	day.sun.shadow_enabled = quality["shadows"]
	if quality["shadows"]:
		day.sun.directional_shadow_max_distance = quality["shadow_distance"]


func _setup_noise() -> void:
	_hills.seed = SEED
	_hills.frequency = 0.008
	_ridge.seed = SEED + 1
	_ridge.frequency = 0.016
	_detail.seed = SEED + 2
	_detail.frequency = 0.05
	_tint.seed = SEED + 3
	_tint.frequency = 0.03


func _shape_height(x: float, z: float) -> float:
	var p = Vector2(x, z)
	var h: float = 4.0 + _hills.get_noise_2d(x, z) * 6.0

	var m: float = smoothstep(150.0, 0.0, p.distance_to(MOUNTAIN_CENTER))
	var ridge: float = 1.0 - absf(_ridge.get_noise_2d(x, z))
	h += m * m * (30.0 + ridge * 25.0)

	var lake: float = smoothstep(55.0, 20.0, p.distance_to(LAKE_CENTER))
	h = lerpf(h, -5.0, lake)

	var clearing: float = smoothstep(40.0, 12.0, p.distance_to(CLEARING_CENTER))
	h = lerpf(h, 3.0, clearing)

	h += _detail.get_noise_2d(x, z) * 0.6
	h = ways.carve(x, z, h)

	var coast: float = smoothstep(0.72, 0.98, p.length() / (WORLD_SIZE * 0.5))
	return lerpf(h, -9.0, coast)


func _generate_heights() -> void:
	heights.resize(VERTS * VERTS)
	for iz in VERTS:
		for ix in VERTS:
			heights[iz * VERTS + ix] = _shape_height(_coord(ix), _coord(iz))


func _coord(i: int) -> float:
	return float(i) * STEP - WORLD_SIZE * 0.5


func _grid_height(ix: int, iz: int) -> float:
	return heights[clampi(iz, 0, VERTS - 1) * VERTS + clampi(ix, 0, VERTS - 1)]


## Ground height at a world position, using the same triangle split as the mesh.
func height_at(x: float, z: float) -> float:
	var gx: float = clampf((x + WORLD_SIZE * 0.5) / STEP, 0.0, VERTS - 1.001)
	var gz: float = clampf((z + WORLD_SIZE * 0.5) / STEP, 0.0, VERTS - 1.001)
	var ix: int = int(gx)
	var iz: int = int(gz)
	var fx: float = gx - ix
	var fz: float = gz - iz
	var h10: float = _grid_height(ix + 1, iz)
	var h01: float = _grid_height(ix, iz + 1)
	if fx + fz <= 1.0:
		var h00: float = _grid_height(ix, iz)
		return h00 + (h10 - h00) * fx + (h01 - h00) * fz
	var h11: float = _grid_height(ix + 1, iz + 1)
	return h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz)


func _normal_at(ix: int, iz: int) -> Vector3:
	var dx: float = _grid_height(ix - 1, iz) - _grid_height(ix + 1, iz)
	var dz: float = _grid_height(ix, iz - 1) - _grid_height(ix, iz + 1)
	return Vector3(dx, 2.0 * STEP, dz).normalized()


func _color_at(ix: int, iz: int) -> Color:
	var h: float = _grid_height(ix, iz)
	var up: float = _normal_at(ix, iz).y
	var t: float = _tint.get_noise_2d(_coord(ix), _coord(iz)) * 0.5 + 0.5
	var color: Color = Color(0.20, 0.36, 0.11).lerp(Color(0.42, 0.55, 0.18), t)
	color = color.lerp(Color(0.80, 0.71, 0.48), smoothstep(1.8, 0.8, h))
	color = color.lerp(Color(0.42, 0.38, 0.34), smoothstep(0.84, 0.70, up))
	color = color.lerp(Color(0.93, 0.95, 0.98), smoothstep(27.0, 34.0, h + t * 4.0))
	var bank: float = smoothstep(2.5, 0.0, ways.distance_to_edge(_coord(ix), _coord(iz)))
	color = color.lerp(Color(0.50, 0.46, 0.37), bank * 0.85)
	if h < water_level_at(_coord(ix), _coord(iz)) - 0.5:
		color = color.lerp(Color(0.20, 0.26, 0.20), 0.6)
	return color


func _make_terrain_material() -> StandardMaterial3D:
	var noise = FastNoiseLite.new()
	noise.seed = SEED + 4
	noise.frequency = 0.04
	var ramp = Gradient.new()
	ramp.set_color(0, Color(0.72, 0.72, 0.72))
	ramp.set_color(1, Color(1, 1, 1))
	var texture = NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp

	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = texture
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3(0.12, 0.12, 0.12)
	material.roughness = 0.95
	return material


func _build_chunks() -> void:
	var chunks: int = (VERTS - 1) / CHUNK_CELLS
	var half: float = CHUNK_CELLS * STEP * 0.5
	for cz in chunks:
		for cx in chunks:
			var x0: int = cx * CHUNK_CELLS
			var z0: int = cz * CHUNK_CELLS
			var center = Vector3(_coord(x0) + half, 0.0, _coord(z0) + half)

			var near = MeshInstance3D.new()
			near.mesh = _build_chunk_mesh(x0, z0, 1, center)
			near.position = center
			near.visibility_range_end = LOD_DISTANCE
			near.visibility_range_end_margin = 5.0
			add_child(near)
			terrain_chunks.append(near)

			var far = MeshInstance3D.new()
			far.mesh = _build_chunk_mesh(x0, z0, 4, center)
			far.position = center
			far.visibility_range_begin = LOD_DISTANCE
			far.visibility_range_begin_margin = 5.0
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(far)
			terrain_chunks.append(far)


func _build_chunk_mesh(x0: int, z0: int, stride: int, center: Vector3) -> ArrayMesh:
	var side: int = CHUNK_CELLS / stride + 1
	var verts = PackedVector3Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()

	for j in side:
		for i in side:
			var ix: int = x0 + i * stride
			var iz: int = z0 + j * stride
			verts.append(Vector3(_coord(ix), _grid_height(ix, iz), _coord(iz)) - center)
			normals.append(_normal_at(ix, iz))
			colors.append(_color_at(ix, iz))

	for j in side - 1:
		for i in side - 1:
			var a: int = j * side + i
			var b: int = a + 1
			var c: int = a + side
			var d: int = c + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))

	# Skirts hide the cracks between neighbouring detail levels.
	var edges = [[], [], [], []]
	for i in side:
		edges[0].append(i)
		edges[1].append((side - 1) * side + i)
		edges[2].append(i * side)
		edges[3].append(i * side + side - 1)
	for edge in edges:
		var base: int = verts.size()
		for index in edge:
			verts.append(verts[index] + Vector3(0.0, -SKIRT_DEPTH, 0.0))
			normals.append(normals[index])
			colors.append(colors[index])
		for k in edge.size() - 1:
			var a: int = edge[k]
			var b: int = edge[k + 1]
			var c: int = base + k
			var d: int = base + k + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c, a, c, b, b, c, d]))

	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	return mesh


func _build_collision() -> void:
	# HeightMapShape3D uses 1 unit spacing, so scale uniformly by STEP.
	var data = PackedFloat32Array()
	data.resize(heights.size())
	for i in heights.size():
		data[i] = heights[i] / STEP
	var shape = HeightMapShape3D.new()
	shape.map_width = VERTS
	shape.map_depth = VERTS
	shape.map_data = data
	var collision = CollisionShape3D.new()
	collision.shape = shape
	collision.scale = Vector3(STEP, STEP, STEP)
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.add_child(collision)
	add_child(body)


func _build_water() -> void:
	_add_plane(WATER_LEVEL, water_materials.sea)

	var seabed = StandardMaterial3D.new()
	seabed.albedo_color = Color(0.05, 0.12, 0.14)
	_add_plane(-10.0, seabed)


func _add_plane(y: float, material: Material) -> void:
	var plane = PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	plane.material = material
	var instance = MeshInstance3D.new()
	instance.mesh = plane
	instance.position.y = y
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	water_planes.append(instance)
