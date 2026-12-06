extends RefCounted
## Builds the water materials: shared wave textures and a ground height map
## that lets the sea shader know how deep each point is without a depth pass.

const HEIGHT_MIN = -12.0
const HEIGHT_RANGE = 36.0

var sea = ShaderMaterial.new()
var river = ShaderMaterial.new()


func _init(heights: PackedFloat32Array, verts: int) -> void:
	var normals: NoiseTexture2D = _noise_texture(0.028, true)
	var noise: NoiseTexture2D = _noise_texture(0.045, false)
	sea.shader = load("res://assets/shaders/water.gdshader")
	river.shader = load("res://assets/shaders/river.gdshader")
	for material in [sea, river]:
		material.set_shader_parameter("wave_normals", normals)
		material.set_shader_parameter("wave_noise", noise)
	sea.set_shader_parameter("terrain_height", height_map(heights, verts))


func set_sky(horizon: Color, top: Color) -> void:
	var reflected: Color = horizon.lerp(top, 0.45)
	sea.set_shader_parameter("sky_color", reflected)
	river.set_shader_parameter("sky_color", reflected)


static func _noise_texture(frequency: float, as_normals: bool) -> NoiseTexture2D:
	var noise = FastNoiseLite.new()
	noise.seed = 4021 if as_normals else 977
	noise.frequency = frequency
	var texture = NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.as_normal_map = as_normals
	texture.bump_strength = 5.0
	return texture


static func height_map(heights: PackedFloat32Array, verts: int) -> ImageTexture:
	var data = PackedByteArray()
	data.resize(verts * verts)
	for i in data.size():
		data[i] = clampi(roundi((heights[i] - HEIGHT_MIN) / HEIGHT_RANGE * 255.0), 0, 255)
	return ImageTexture.create_from_image(
			Image.create_from_data(verts, verts, false, Image.FORMAT_R8, data))
