extends RefCounted
## Original low-poly trees, bushes, grass, flowers and rocks built in code.
## Vertex colour alpha stores wind sway. Surface order: solid, then leaves.

const BARK = Color(0.34, 0.23, 0.14)


static func _vertex(st: SurfaceTool, at: Vector3, normal: Vector3, color: Color,
		uv: Vector2) -> void:
	st.set_color(color)
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(at)


## Adds a triangle, winding it so the front faces along the given normals.
static func _tri(st: SurfaceTool, p: Array, n: Array, c: Array, uv: Array) -> void:
	var order = [0, 1, 2]
	var face: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if face.dot(n[0] + n[1] + n[2]) < 0.0:
		order = [0, 2, 1]
	for i in order:
		_vertex(st, p[i], n[i], c[i], uv[i])


static func _flat_uv() -> Array:
	return [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]


static func _trunk(st: SurfaceTool, bottom: Vector3, top: Vector3, r0: float, r1: float) -> void:
	var sides: int = 6
	var color = Color(BARK.r, BARK.g, BARK.b, 0.0)
	for i in sides:
		var a: float = TAU * i / sides
		var b: float = TAU * (i + 1) / sides
		var na = Vector3(cos(a), 0.0, sin(a))
		var nb = Vector3(cos(b), 0.0, sin(b))
		var low_a: Vector3 = bottom + na * r0
		var low_b: Vector3 = bottom + nb * r0
		var high_a: Vector3 = top + na * r1
		var high_b: Vector3 = top + nb * r1
		_tri(st, [low_a, low_b, high_a], [na, nb, na], [color, color, color], _flat_uv())
		_tri(st, [low_b, high_b, high_a], [nb, nb, na], [color, color, color], _flat_uv())


static func _cone(st: SurfaceTool, base_y: float, radius: float, height: float, sides: int,
		color: Color, sway: float, rng: RandomNumberGenerator) -> void:
	var rim = []
	for i in sides:
		var angle: float = TAU * i / sides + rng.randf_range(-0.15, 0.15)
		var reach: float = radius * (rng.randf_range(0.65, 1.15) if i % 2 == 0 else 0.78)
		rim.append(Vector3(cos(angle) * reach, base_y + rng.randf_range(-0.22, 0.12),
				sin(angle) * reach))
	var apex = Vector3(0.0, base_y + height, 0.0)
	var tip = Color(color.r * 1.25, color.g * 1.22, color.b * 1.1, sway * 0.6)
	var edge = Color(color.r, color.g, color.b, sway)
	for i in sides:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % sides]
		var na: Vector3 = Vector3(a.x, radius * 0.8, a.z).normalized()
		var nb: Vector3 = Vector3(b.x, radius * 0.8, b.z).normalized()
		var top_normal: Vector3 = (na + nb + Vector3.UP).normalized()
		_tri(st, [apex, a, b], [top_normal, na, nb], [tip, edge, edge], _flat_uv())


## Octahedron subdivided once and roughened: used for rocks and distant crowns.
static func _blob(st: SurfaceTool, centre: Vector3, radii: Vector3, color: Color,
		jitter: float, rng: RandomNumberGenerator) -> void:
	var axes = [Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.LEFT, Vector3.DOWN,
			Vector3.FORWARD]
	var faces = [[0, 1, 2], [2, 1, 3], [3, 1, 5], [5, 1, 0],
			[2, 4, 0], [3, 4, 2], [5, 4, 3], [0, 4, 5]]
	var cache = {}
	var shaped = func(direction: Vector3) -> Vector3:
		var key: Vector3i = Vector3i((direction * 100.0).round())
		if not cache.has(key):
			var scale_by: float = 1.0 + rng.randf_range(-jitter, jitter)
			cache[key] = centre + direction * radii * scale_by
		return cache[key]
	for face in faces:
		var a: Vector3 = axes[face[0]]
		var b: Vector3 = axes[face[1]]
		var c: Vector3 = axes[face[2]]
		var ab: Vector3 = (a + b).normalized()
		var bc: Vector3 = (b + c).normalized()
		var ca: Vector3 = (c + a).normalized()
		for part in [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]:
			var p0: Vector3 = shaped.call(part[0])
			var p1: Vector3 = shaped.call(part[1])
			var p2: Vector3 = shaped.call(part[2])
			var normal: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
			if normal.dot((p0 + p1 + p2) / 3.0 - centre) < 0.0:
				normal = -normal
			var shade: float = rng.randf_range(0.88, 1.1)
			var tone = Color(color.r * shade, color.g * shade, color.b * shade, color.a)
			_tri(st, [p0, p1, p2], [normal, normal, normal], [tone, tone, tone], _flat_uv())


static func _leaf_cards(st: SurfaceTool, centre: Vector3, radii: Vector3, count: int,
		card: float, color: Color, sway: float, rng: RandomNumberGenerator) -> void:
	var uvs = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in count:
		var direction = Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.8, 1),
				rng.randf_range(-1, 1)).normalized()
		var at: Vector3 = centre + direction * radii * rng.randf_range(0.45, 1.0)
		var right: Vector3 = direction.cross(Vector3.UP).normalized()
		if right.length() < 0.5:
			right = Vector3.RIGHT
		right = right.rotated(direction, rng.randf_range(-0.8, 0.8))
		var up: Vector3 = right.cross(direction).normalized()
		var half: float = card * rng.randf_range(0.4, 0.6)
		var corners = [at - right * half + up * half, at + right * half + up * half,
				at + right * half - up * half, at - right * half - up * half]
		var normal: Vector3 = (direction + Vector3.UP * 0.6).normalized()
		var shade: float = rng.randf_range(0.8, 1.15) * (1.0 + direction.y * 0.18)
		var tone = Color(color.r * shade, color.g * shade, color.b * shade, sway)
		var n = [normal, normal, normal]
		var c = [tone, tone, tone]
		_tri(st, [corners[0], corners[1], corners[2]], n, c, [uvs[0], uvs[1], uvs[2]])
		_tri(st, [corners[0], corners[2], corners[3]], n, c, [uvs[0], uvs[2], uvs[3]])


static func _begin() -> SurfaceTool:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _finish(st: SurfaceTool, material: Material, mesh: ArrayMesh = null) -> ArrayMesh:
	st.set_material(material)
	return st.commit(mesh)


static func pine(solid: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_trunk(st, Vector3.ZERO, Vector3(0, 3.0, 0), 0.24, 0.12)
	var green = Color(0.10, 0.25, 0.13)
	for k in 5:
		_cone(st, 1.5 + k * 1.05, 2.15 - k * 0.37, 1.8, 11, green, 0.05 + k * 0.045, rng)
	return _finish(st, solid)


static func pine_far(solid: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_cone(st, 1.4, 1.8, 6.0, 7, Color(0.10, 0.25, 0.13), 0.0, rng)
	return _finish(st, solid)


static func broadleaf(solid: Material, leaves: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var wood: SurfaceTool = _begin()
	_trunk(wood, Vector3.ZERO, Vector3(0, 3.0, 0), 0.28, 0.16)
	_trunk(wood, Vector3(0, 2.2, 0), Vector3(1.0, 3.8, 0.3), 0.12, 0.05)
	_trunk(wood, Vector3(0, 2.5, 0), Vector3(-0.8, 4.0, -0.5), 0.11, 0.05)
	var mesh: ArrayMesh = _finish(wood, solid)
	var crown: SurfaceTool = _begin()
	_leaf_cards(crown, Vector3(0, 4.3, 0), Vector3(2.2, 1.7, 2.2), 34, 1.9,
			Color(0.34, 0.52, 0.17), 0.14, rng)
	return _finish(crown, leaves, mesh)


## A leaning trunk with drooping fronds, for warm shores.
static func palm(solid: Material, rng: RandomNumberGenerator, detailed: bool) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	var segments: int = 5 if detailed else 2
	var last = Vector3.ZERO
	for i in segments:
		var t: float = float(i + 1) / segments
		var next = Vector3(1.1 * t * t, 5.6 * t, 0.0)
		_trunk(st, last, next, lerpf(0.24, 0.13, t - 1.0 / segments), lerpf(0.24, 0.13, t))
		last = next
	var fronds: int = 9 if detailed else 5
	var steps: int = 5 if detailed else 2
	var up = [Vector3.UP, Vector3.UP, Vector3.UP]
	for f in fronds:
		var angle: float = TAU * f / fronds + rng.randf_range(-0.2, 0.2)
		var out = Vector3(cos(angle), 0.0, sin(angle))
		var across = Vector3(-out.z, 0.0, out.x)
		var reach: float = rng.randf_range(2.3, 3.0)
		var rise: float = rng.randf_range(0.5, 1.3)
		var left = []
		var middle = []
		var right = []
		var colors = []
		for i in steps + 1:
			var s: float = float(i) / steps
			var spine: Vector3 = last + out * reach * s + Vector3.UP * (rise * s - 1.7 * s * s)
			# Alternating widths give the ragged leaflet outline.
			var width: float = (0.52 if i % 2 == 1 else 0.36) * (1.0 - s * 0.85)
			middle.append(spine)
			left.append(spine - across * width - Vector3.UP * width * 0.35)
			right.append(spine + across * width - Vector3.UP * width * 0.35)
			colors.append(Color(0.17 + 0.12 * s, 0.37 + 0.14 * s, 0.10, 0.06 + 0.18 * s))
		for i in steps:
			var c: Color = colors[i]
			var d: Color = colors[i + 1]
			for edge in [left, right]:
				_tri(st, [middle[i], edge[i], edge[i + 1]], up, [c, c, d], _flat_uv())
				_tri(st, [middle[i], edge[i + 1], middle[i + 1]], up, [c, d, d], _flat_uv())
	return _finish(st, solid)


static func broadleaf_far(solid: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_trunk(st, Vector3.ZERO, Vector3(0, 3.0, 0), 0.28, 0.2)
	_blob(st, Vector3(0, 4.3, 0), Vector3(2.1, 1.7, 2.1), Color(0.25, 0.41, 0.13, 0.0), 0.2, rng)
	return _finish(st, solid)


static func bush(leaves: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_leaf_cards(st, Vector3(0, 0.45, 0), Vector3(0.7, 0.45, 0.7), 14, 0.8,
			Color(0.27, 0.44, 0.15), 0.05, rng)
	return _finish(st, leaves)


static func rock(solid: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_blob(st, Vector3(0, 0.25, 0), Vector3(1.0, 0.75, 0.9), Color(0.43, 0.41, 0.38, 0.0),
			0.3, rng)
	return _finish(st, solid)


static func _blades(st: SurfaceTool, count: int, rng: RandomNumberGenerator,
		height: float = 1.0) -> void:
	var root = Color(0.19, 0.33, 0.09, 0.0)
	var up = [Vector3.UP, Vector3.UP, Vector3.UP]
	for i in count:
		var base = Vector3(rng.randf_range(-0.28, 0.28), -0.03, rng.randf_range(-0.28, 0.28))
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0.0, TAU)) * 0.035
		var tip: Vector3 = base + Vector3(rng.randf_range(-0.18, 0.18),
				rng.randf_range(0.3, 0.62) * height, rng.randf_range(-0.18, 0.18))
		var light = Color(rng.randf_range(0.40, 0.55), rng.randf_range(0.56, 0.66), 0.19, 0.22)
		_tri(st, [base - side, base + side, tip], up, [root, root, light], _flat_uv())


static func grass(solid: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_blades(st, 9, rng)
	return _finish(st, solid)


static func tall_grass(solid: Material, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_blades(st, 12, rng, 1.8)
	return _finish(st, solid)


## One clump with several petal colours, so that all flowers share a draw call.
static func flowers(solid: Material, petals: Array, rng: RandomNumberGenerator) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_blades(st, 4, rng)
	var up = [Vector3.UP, Vector3.UP, Vector3.UP]
	for i in petals.size() * 2:
		var petal: Color = petals[i % petals.size()]
		var color = Color(petal.r, petal.g, petal.b, 0.18)
		var colors = [color, color, color]
		var at = Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(0.28, 0.45),
				rng.randf_range(-0.22, 0.22))
		var r: float = 0.055
		_tri(st, [at + Vector3(-r, 0, 0), at + Vector3(0, 0.02, -r), at + Vector3(r, 0, 0)],
				up, colors, _flat_uv())
		_tri(st, [at + Vector3(-r, 0, 0), at + Vector3(r, 0, 0), at + Vector3(0, 0.02, r)],
				up, colors, _flat_uv())
	return _finish(st, solid)


## A cluster of small leaves on a transparent background.
static func leaf_texture(rng: RandomNumberGenerator) -> ImageTexture:
	var image: Image = Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.8, 0.84, 0.72, 0.0))
	for i in 70:
		var centre: Vector2 = Vector2.from_angle(rng.randf_range(0.0, TAU)) \
				* sqrt(rng.randf()) * 50.0 + Vector2(64, 64)
		var axis: Vector2 = Vector2.from_angle(rng.randf_range(0.0, TAU))
		var shade: float = rng.randf_range(0.72, 1.0)
		for y in range(int(centre.y) - 12, int(centre.y) + 13):
			for x in range(int(centre.x) - 12, int(centre.x) + 13):
				var d = Vector2(x, y) - centre
				var along: float = d.dot(axis) / 11.0
				var across: float = d.dot(axis.orthogonal()) / 5.5
				if along * along + across * across <= 1.0 and x >= 0 and y >= 0 \
						and x < 128 and y < 128:
					var vein: float = 1.12 if absf(across) < 0.12 else 1.0
					var v: float = minf(1.0, shade * vein)
					image.set_pixel(x, y, Color(v, v, v * 0.92, 1.0))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
