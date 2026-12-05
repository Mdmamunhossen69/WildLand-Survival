extends RefCounted
## River, waterfall pool and upper stream: where they run, how they cut the
## terrain, and the water level at any point.

# Control points as (x, water level, z).
const LOWER_POINTS = [
	Vector3(45.0, 6.0, -74.0), Vector3(56.0, 4.3, -52.0), Vector3(70.0, 2.6, -30.0),
	Vector3(82.0, 1.1, -12.0), Vector3(87.0, 0.15, 0.0), Vector3(89.0, 0.0, 10.0),
]
const LOWER_HALF = 5.0
const LOWER_BANK = 6.0

const POOL_CENTER = Vector2(45.0, -80.0)
const POOL_RADIUS = 8.0
const POOL_BANK = 5.0
const POOL_LEVEL = 6.0

const UPPER_LEVEL = 18.2
const UPPER_HALF = 3.5
const UPPER_BANK = 3.0
const LIP_Z = -90.0
const SOURCE_Z = -112.0
const FALL_X = 45.0
const CLIFF_HEIGHT = 19.4

const LAKE_CENTER = Vector2(90.0, 40.0)
const LAKE_SHORE = 38.0
const BOUNDS = Rect2(15.0, -140.0, 100.0, 180.0)

var lower = PackedVector3Array()
var upper = PackedVector3Array()


func _init() -> void:
	var steps: int = 6
	var last: int = LOWER_POINTS.size() - 1
	for i in last:
		var p0: Vector3 = LOWER_POINTS[maxi(i - 1, 0)]
		var p1: Vector3 = LOWER_POINTS[i]
		var p2: Vector3 = LOWER_POINTS[i + 1]
		var p3: Vector3 = LOWER_POINTS[mini(i + 2, last)]
		for s in steps:
			var t: float = float(s) / steps
			var point: Vector3 = p1.cubic_interpolate(p2, p0, p3, t)
			# Keep the water level strictly downhill.
			point.y = lerpf(p1.y, p2.y, t)
			lower.append(point)
	lower.append(LOWER_POINTS[last])
	upper.append(Vector3(FALL_X, UPPER_LEVEL, SOURCE_Z))
	upper.append(Vector3(FALL_X, UPPER_LEVEL, LIP_Z))


## Returns (horizontal distance, water level) for the closest point on a path.
func _nearest(path: PackedVector3Array, p: Vector2) -> Vector2:
	var best = Vector2(1.0e9, 0.0)
	for i in path.size() - 1:
		var a = Vector2(path[i].x, path[i].z)
		var b = Vector2(path[i + 1].x, path[i + 1].z)
		var ab: Vector2 = b - a
		var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var d: float = p.distance_to(a + ab * t)
		if d < best.x:
			best = Vector2(d, lerpf(path[i].y, path[i + 1].y, t))
	return best


func carve(x: float, z: float, h: float) -> float:
	var p = Vector2(x, z)
	if not BOUNDS.has_point(p):
		return h
	var river: Vector2 = _nearest(lower, p)
	var pool: float = p.distance_to(POOL_CENTER)
	var in_lake: bool = p.distance_to(LAKE_CENTER) < LAKE_SHORE

	var bed: float = 1.0e9
	if river.x < LOWER_HALF:
		bed = lerpf(river.y - 1.0, river.y + 0.5, smoothstep(0.45, 1.0, river.x / LOWER_HALF))
	if pool < POOL_RADIUS:
		var pool_bed: float = lerpf(POOL_LEVEL - 2.0, POOL_LEVEL + 0.5,
				smoothstep(0.55, 1.0, pool / POOL_RADIUS))
		bed = minf(bed, pool_bed)

	if bed < 1.0e8:
		h = minf(h, bed) if in_lake else bed
	elif not in_lake:
		if river.x < LOWER_HALF + LOWER_BANK:
			h = lerpf(river.y + 0.5, h, smoothstep(0.0, 1.0, (river.x - LOWER_HALF) / LOWER_BANK))
		if pool < POOL_RADIUS + POOL_BANK:
			h = lerpf(POOL_LEVEL + 0.5, h, smoothstep(0.0, 1.0, (pool - POOL_RADIUS) / POOL_BANK))

	# Rock shelf that the waterfall drops from.
	var side: float = smoothstep(22.0, 14.0, absf(x - FALL_X))
	var front: float = smoothstep(-88.0, LIP_Z, z)
	var back: float = smoothstep(-134.0, -114.0, z)
	h = lerpf(h, maxf(h, CLIFF_HEIGHT), side * front * back)

	if z <= LIP_Z + 0.1:
		var stream: Vector2 = _nearest(upper, p)
		if stream.x < UPPER_HALF:
			h = lerpf(stream.y - 1.0, stream.y + 0.6, smoothstep(0.45, 1.0, stream.x / UPPER_HALF))
		elif stream.x < UPPER_HALF + UPPER_BANK:
			h = lerpf(stream.y + 0.6, h,
					smoothstep(0.0, 1.0, (stream.x - UPPER_HALF) / UPPER_BANK))
	return h


## Water surface height at a point. The sea and lake are at 0.
func level_at(x: float, z: float) -> float:
	var p = Vector2(x, z)
	if not BOUNDS.has_point(p):
		return 0.0
	if p.distance_to(POOL_CENTER) < POOL_RADIUS * 0.95:
		return POOL_LEVEL
	var river: Vector2 = _nearest(lower, p)
	if river.x < LOWER_HALF * 0.95:
		return river.y
	if z <= LIP_Z and _nearest(upper, p).x < UPPER_HALF * 0.95:
		return UPPER_LEVEL
	return 0.0


## Distance from the edge of the river, pool or stream; negative inside.
func distance_to_edge(x: float, z: float) -> float:
	var p = Vector2(x, z)
	if not BOUNDS.has_point(p):
		return 1000.0
	var d: float = _nearest(lower, p).x - LOWER_HALF
	d = minf(d, p.distance_to(POOL_CENTER) - POOL_RADIUS)
	return minf(d, _nearest(upper, p).x - UPPER_HALF)
