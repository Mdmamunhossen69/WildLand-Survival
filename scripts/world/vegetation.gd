extends Node3D
## Scatters forests, bushes, rocks, grass and flowers. Instances are grouped
## into chunks so they can be culled and swapped for simpler distant models.

const PlantMeshes = preload("res://scripts/world/plant_meshes.gd")

const TREE_CHUNK = 64.0
const GRASS_CELL = 32.0
const TREE_SPACING = 5.0
const GRASS_TRIES = 260
const AREA = 248.0
const SEED = 777

var world
var tree_positions = PackedVector3Array()
var rock_count = 0
var grass_count = 0
var kind_counts = {}    # instances placed, by kind
var ground_layout = []  # positions in draw order, one list per ground cover batch

var _rng = RandomNumberGenerator.new()
var _forest = FastNoiseLite.new()
var _meadow = FastNoiseLite.new()
var _meshes = {}
var _batches = {}       # [kind, chunk x, chunk z] -> Array of Transform3D
var _near = []
var _far = []
var _small = []
var _grass = []
var _bodies = {}
var _trunk_shape = CylinderShape3D.new()


func _ready() -> void:
	_rng.seed = SEED
	_forest.seed = SEED
	_forest.frequency = 0.012
	_meadow.seed = SEED + 1
	_meadow.frequency = 0.045
	_trunk_shape.radius = 0.3
	_trunk_shape.height = 3.0
	_build_meshes()
	_scatter_trees()
	_scatter_rocks()
	_dress_waterfall()
	_scatter_grass()
	_build_batches()


func _build_meshes() -> void:
	var solid = ShaderMaterial.new()
	solid.shader = load("res://assets/shaders/foliage.gdshader")
	var leaves = ShaderMaterial.new()
	leaves.shader = load("res://assets/shaders/leaves.gdshader")
	leaves.set_shader_parameter("leaf_texture", PlantMeshes.leaf_texture(_rng))

	_meshes["pine_a"] = PlantMeshes.pine(solid, _rng)
	_meshes["pine_b"] = PlantMeshes.pine(solid, _rng)
	_meshes["oak_a"] = PlantMeshes.broadleaf(solid, leaves, _rng)
	_meshes["oak_b"] = PlantMeshes.broadleaf(solid, leaves, _rng)
	_meshes["pine_far"] = PlantMeshes.pine_far(solid, _rng)
	_meshes["oak_far"] = PlantMeshes.broadleaf_far(solid, _rng)
	_meshes["bush"] = PlantMeshes.bush(leaves, _rng)
	_meshes["rock_a"] = PlantMeshes.rock(solid, _rng)
	_meshes["rock_b"] = PlantMeshes.rock(solid, _rng)
	_meshes["grass"] = PlantMeshes.grass(solid, _rng)
	_meshes["flower_yellow"] = PlantMeshes.flowers(solid, Color(0.98, 0.82, 0.18), _rng)
	_meshes["flower_white"] = PlantMeshes.flowers(solid, Color(0.95, 0.93, 0.98), _rng)
	_meshes["flower_red"] = PlantMeshes.flowers(solid, Color(0.88, 0.22, 0.26), _rng)
	_meshes["grass_tall"] = PlantMeshes.tall_grass(solid, _rng)
	_meshes["palm_a"] = PlantMeshes.palm(solid, _rng, true)
	_meshes["palm_b"] = PlantMeshes.palm(solid, _rng, true)
	_meshes["palm_far"] = PlantMeshes.palm(solid, _rng, false)
	_meshes["sapling_pine"] = _meshes["pine_b"]
	_meshes["sapling_oak"] = _meshes["oak_b"]


func _slope(x: float, z: float) -> float:
	var dx: float = world.height_at(x + 1.0, z) - world.height_at(x - 1.0, z)
	var dz: float = world.height_at(x, z + 1.0) - world.height_at(x, z - 1.0)
	return Vector2(dx, dz).length() * 0.5


## Keeps the view from the spawn clearing to the waterfall open.
func _in_view_corridor(p: Vector2) -> bool:
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
			p, world.CLEARING_CENTER, Vector2(45.0, -80.0))
	return p.distance_to(closest) < 6.0


func _add(kind: String, chunk: float, at: Vector3, size: float,
		stretch: float = 1.0) -> void:
	var key = [kind, floori(at.x / chunk), floori(at.z / chunk)]
	if not _batches.has(key):
		_batches[key] = []
	var basis = Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(
			Vector3(size, size * stretch, size))
	_batches[key].append(Transform3D(basis, at))
	kind_counts[kind] = kind_counts.get(kind, 0) + 1


## One static body per chunk and kind of obstacle.
func _body_for(at: Vector3, group: String) -> StaticBody3D:
	var key = [group, floori(at.x / TREE_CHUNK), floori(at.z / TREE_CHUNK)]
	if not _bodies.has(key):
		var body = StaticBody3D.new()
		body.collision_layer = 1
		body.add_to_group(group)
		add_child(body)
		_bodies[key] = body
	return _bodies[key]


func _add_collision(at: Vector3, shape: Shape3D, group: String) -> void:
	var body: StaticBody3D = _body_for(at, group)
	var collision = CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	body.add_child(collision)


func _scatter_trees() -> void:
	var steps: int = int(AREA * 2.0 / TREE_SPACING)
	for iz in steps:
		for ix in steps:
			var x: float = -AREA + ix * TREE_SPACING + _rng.randf_range(-1.8, 1.8)
			var z: float = -AREA + iz * TREE_SPACING + _rng.randf_range(-1.8, 1.8)
			var h: float = world.height_at(x, z)
			if h < 1.3 or h > 25.0 or _slope(x, z) > 0.55:
				continue
			var p = Vector2(x, z)
			var from_spawn: float = p.distance_to(world.CLEARING_CENTER)
			if from_spawn < 16.0 or world.ways.distance_to_edge(x, z) < 1.5:
				continue
			if _in_view_corridor(p):
				continue
			var at = Vector3(x, h - 0.15, z)
			# Palms line the outer shores.
			if h < 3.6 and p.length() > 150.0:
				if _rng.randf() < 0.2:
					var palm: String = "palm_a" if _rng.randf() < 0.5 else "palm_b"
					_plant_tree(palm, at, _rng.randf_range(0.75, 1.2))
				continue
			var n: float = _forest.get_noise_2d(x, z)
			var chance: float = 0.8 if n > 0.05 else (0.22 if n > -0.2 else 0.04)
			if from_spawn < 70.0 and from_spawn > 22.0:
				chance = maxf(chance, 0.45)
			if _rng.randf() > chance:
				var extra: float = _rng.randf()
				if extra < 0.1:
					_add("bush", TREE_CHUNK, at, _rng.randf_range(0.6, 1.6))
				elif extra < 0.17:
					var young: String = "sapling_pine" if h > 9.0 else "sapling_oak"
					_add(young, TREE_CHUNK, at, _rng.randf_range(0.22, 0.45))
				continue
			var pine: bool = h > 7.0 + _rng.randf() * 6.0 or _meadow.get_noise_2d(x, z) > 0.2
			var variant: String = "a" if _rng.randf() < 0.5 else "b"
			var kind: String = ("pine_" if pine else "oak_") + variant
			_plant_tree(kind, at, _rng.randf_range(0.65, 1.45))


## A full-size tree: model, position record and a solid trunk.
func _plant_tree(kind: String, at: Vector3, size: float) -> void:
	_add(kind, TREE_CHUNK, at, size, _rng.randf_range(0.85, 1.18))
	tree_positions.append(at)
	_add_collision(at + Vector3(0, 1.5, 0), _trunk_shape, "trees")


func _place_rock(at: Vector3, size: float) -> void:
	_add("rock_a" if _rng.randf() < 0.5 else "rock_b", TREE_CHUNK, at, size)
	rock_count += 1
	if size > 0.9:
		var shape = SphereShape3D.new()
		shape.radius = size * 0.75
		_add_collision(at + Vector3(0, size * 0.2, 0), shape, "rocks")


func _scatter_rocks() -> void:
	var spacing: float = 11.0
	var steps: int = int(AREA * 2.0 / spacing)
	for iz in steps:
		for ix in steps:
			var x: float = -AREA + ix * spacing + _rng.randf_range(-4.0, 4.0)
			var z: float = -AREA + iz * spacing + _rng.randf_range(-4.0, 4.0)
			var h: float = world.height_at(x, z)
			var chance: float = 0.6 if h > 20.0 else 0.2
			if h < 0.3 or _rng.randf() > chance:
				continue
			if Vector2(x, z).distance_to(world.CLEARING_CENTER) < 16.0:
				continue
			if world.ways.distance_to_edge(x, z) < 1.0:
				continue
			_place_rock(Vector3(x, h - 0.2, z), _rng.randf_range(0.35, 1.7))


func _dress_waterfall() -> void:
	# (x, z, size) around the cliff face, pool rim and spring.
	var spots = [
		Vector3(38.0, -88.0, 2.6), Vector3(52.5, -88.0, 2.8), Vector3(33.0, -87.5, 3.0),
		Vector3(58.0, -87.5, 2.7), Vector3(40.5, -90.5, 1.2), Vector3(49.5, -90.5, 1.3),
		Vector3(36.5, -80.0, 1.3), Vector3(54.0, -79.0, 1.1), Vector3(38.5, -73.5, 0.8),
		Vector3(45.0, -114.0, 3.2), Vector3(41.0, -111.0, 1.8), Vector3(49.0, -111.0, 1.9),
	]
	for spot in spots:
		var y: float = world.height_at(spot.x, spot.y) - 0.3
		_place_rock(Vector3(spot.x, y, spot.y), spot.z)
	# Boulders half way up the cliff to break up the stretched terrain.
	for x in [34.0, 38.5, 51.5, 56.0]:
		var middle: float = (world.height_at(x, -91.0) + world.height_at(x, -86.0)) * 0.5
		_place_rock(Vector3(x, middle - 0.5, -89.0), 2.4)


func _scatter_grass() -> void:
	var cells: int = int(AREA * 2.0 / GRASS_CELL)
	for cz in cells:
		for cx in cells:
			for i in GRASS_TRIES:
				var x: float = -AREA + (cx + _rng.randf()) * GRASS_CELL
				var z: float = -AREA + (cz + _rng.randf()) * GRASS_CELL
				var h: float = world.height_at(x, z)
				if h < 1.4 or h > 22.0 or _slope(x, z) > 0.5:
					continue
				if world.ways.distance_to_edge(x, z) < 0.3:
					continue
				var kind: String = "grass"
				var patch: float = _meadow.get_noise_2d(x, z)
				if patch > 0.22 and _rng.randf() < 0.16:
					var hue: float = _forest.get_noise_2d(z, x)
					kind = "flower_yellow" if hue > 0.08 else (
							"flower_white" if hue > -0.12 else "flower_red")
				elif patch < -0.2 and _rng.randf() < 0.35:
					kind = "grass_tall"
				_add(kind, GRASS_CELL, Vector3(x, h, z), _rng.randf_range(0.7, 1.35))
				grass_count += 1


func _build_batches() -> void:
	for key in _batches:
		var kind: String = key[0]
		var transforms: Array = _batches[key]
		var small_cell: bool = kind.begins_with("grass") or kind.begins_with("flower")
		var chunk: float = GRASS_CELL if small_cell else TREE_CHUNK
		if small_cell:
			# Weaker profiles draw only the first part of each list, so the
			# order must be random or whole patches would go bare.
			_shuffle(transforms)
			var layout = PackedVector3Array()
			for t in transforms:
				layout.append(t.origin)
			ground_layout.append(layout)
		var centre = Vector3((key[1] + 0.5) * chunk, 0.0, (key[2] + 0.5) * chunk)
		var height: float = 0.0
		for t in transforms:
			height += t.origin.y
		centre.y = height / transforms.size()
		var instance: MultiMeshInstance3D = _multimesh(_meshes[kind], transforms, centre)
		if small_cell:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_grass.append(instance)
		elif kind.begins_with("pine") or kind.begins_with("oak") or kind.begins_with("palm"):
			_near.append(instance)
			var simple: String = kind.get_slice("_", 0) + "_far"
			var distant: MultiMeshInstance3D = _multimesh(_meshes[simple], transforms, centre)
			distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_far.append(distant)
		else:
			_small.append(instance)
	_batches.clear()


## Shuffles with the world's seed, so every run builds the same map.
func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var held = list[i]
		list[i] = list[j]
		list[j] = held


func _multimesh(mesh: Mesh, transforms: Array, centre: Vector3) -> MultiMeshInstance3D:
	var multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		var t: Transform3D = transforms[i]
		t.origin -= centre
		multimesh.set_instance_transform(i, t)
	var instance = MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.position = centre
	add_child(instance)
	return instance


## Instance lists by kind, for tests and profiling.
func groups() -> Dictionary:
	return {"grass": _grass, "near_trees": _near, "far_trees": _far, "small": _small}


func apply_quality(quality: Dictionary) -> void:
	for instance in _grass:
		instance.visibility_range_end = quality["grass"]
		# Thin the ground cover on weaker profiles.
		var multimesh: MultiMesh = instance.multimesh
		multimesh.visible_instance_count = ceili(multimesh.instance_count * quality["density"])
	for instance in _near:
		instance.visibility_range_end = quality["trees"]
	for instance in _far:
		instance.visibility_range_begin = quality["trees"]
		instance.visibility_range_end = quality["far"]
	for instance in _small:
		instance.visibility_range_end = quality["trees"]
