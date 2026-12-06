extends Node3D
## Scenery only: two rings of distant hills around the camera that give the
## view depth beyond the island. They cannot be reached.

const SEGMENTS = 144
const FOOT = -16.0
# radius, peak height, share of the darker ridge colour
const RINGS = [[640.0, 100.0, 0.45], [560.0, 48.0, 0.75]]

var materials = []


func _ready() -> void:
	var noise = FastNoiseLite.new()
	noise.seed = 4242
	noise.frequency = 1.0
	for i in RINGS.size():
		var material = ShaderMaterial.new()
		material.shader = load("res://assets/shaders/horizon.gdshader")
		materials.append(material)
		var instance = MeshInstance3D.new()
		instance.mesh = _ring(RINGS[i][0], RINGS[i][1], noise, i * 37.0)
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)


## Sampling the noise on a circle makes the skyline join up with itself.
func _ring(radius: float, peak: float, noise: FastNoiseLite, offset: float) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns = []
	for i in SEGMENTS:
		var angle: float = TAU * i / SEGMENTS
		var around = Vector2(cos(angle), sin(angle))
		var broad: float = noise.get_noise_2d(offset + around.x * 2.2, around.y * 2.2)
		var fine: float = noise.get_noise_2d(offset + around.x * 9.0, around.y * 9.0)
		# Negative stretches leave open sea between the hills.
		var height: float = maxf(0.0, broad * 1.8 + fine * 0.5 + 0.15) * peak
		var out = Vector3(around.x * radius, 0.0, around.y * radius)
		columns.append([out + Vector3(0, FOOT, 0), out + Vector3(0, height * 0.35, 0),
				out + Vector3(0, height, 0)])
	var shades = [0.0, 0.8, 1.0]
	for i in SEGMENTS:
		var a: Array = columns[i]
		var b: Array = columns[(i + 1) % SEGMENTS]
		for level in 2:
			var low = Vector2(0.0, shades[level])
			var high = Vector2(0.0, shades[level + 1])
			for corner in [[a[level], low], [b[level], low], [b[level + 1], high],
					[a[level], low], [b[level + 1], high], [a[level + 1], high]]:
				st.set_uv(corner[1])
				st.add_vertex(corner[0])
	return st.commit()


func set_sky(haze: Color, top: Color) -> void:
	for i in materials.size():
		materials[i].set_shader_parameter("haze_color", haze)
		materials[i].set_shader_parameter("ridge_color", haze.lerp(top, RINGS[i][2]))


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_position = Vector3(camera.global_position.x, 0.0, camera.global_position.z)
