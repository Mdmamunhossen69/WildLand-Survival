extends Node3D
## Day and night: moves the sun and moon, and tints sky, haze and ambient light.

signal sky_changed(horizon: Color, top: Color)

const DAY_LENGTH = 960.0       # real seconds for 24 game hours
const UPDATE_INTERVAL = 0.25
# Sun height at which the one light passes from sun to moon.
const HANDOVER = -0.05

var time_of_day = 16.6
var sun = DirectionalLight3D.new()
var environment = Environment.new()

var _sky_material = ShaderMaterial.new()
var _since_update = 0.0
var _drift = 0.0


func _ready() -> void:
	_sky_material.shader = load("res://assets/shaders/sky.gdshader")
	var sky = Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32

	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.95
	environment.fog_enabled = true
	environment.fog_density = 0.0022
	environment.fog_sky_affect = 0.12

	var world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.3
	add_child(sun)
	_apply()


func set_time(hours: float) -> void:
	time_of_day = fposmod(hours, 24.0)
	_apply()


func _process(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta * 24.0 / DAY_LENGTH, 24.0)
	_drift += delta * 0.006
	_since_update += delta
	if _since_update >= UPDATE_INTERVAL:
		_apply()


func _apply() -> void:
	_since_update = 0.0
	var angle: float = (time_of_day - 6.0) / 24.0 * TAU
	var elevation: float = sin(angle)
	var to_sun: Vector3 = Vector3(cos(angle), elevation * 0.85, 0.4).normalized()
	var day: float = smoothstep(-0.18, 0.25, elevation)
	var golden: float = smoothstep(-0.18, 0.02, elevation) * (
			1.0 - smoothstep(0.12, 0.6, elevation))
	var sunlight: Color = Color(1.0, 0.96, 0.90).lerp(Color(1.0, 0.62, 0.32), golden)

	# Sun and moon share one light. Each fades to nothing at the handover, so
	# the direction can switch without shadows or brightness jumping.
	var moon_direction: Vector3 = Vector3(-to_sun.x, -to_sun.y, 0.4).normalized()
	var is_day: bool = elevation > HANDOVER
	var light_from: Vector3 = to_sun if is_day else moon_direction
	sun.basis = Basis.looking_at(-light_from, Vector3.UP)
	if is_day:
		sun.light_color = sunlight
		sun.light_energy = 1.08 * smoothstep(HANDOVER, 0.25, elevation)
	else:
		sun.light_color = Color(0.55, 0.66, 0.95)
		sun.light_energy = 0.22 * smoothstep(-HANDOVER, 0.22, -elevation)

	var horizon: Color = Color(0.05, 0.07, 0.15).lerp(Color(0.68, 0.80, 0.92), day)
	horizon = horizon.lerp(Color(0.98, 0.64, 0.42), golden * 0.85)
	var top: Color = Color(0.01, 0.02, 0.06).lerp(Color(0.20, 0.45, 0.82), day)
	top = top.lerp(Color(0.24, 0.28, 0.55), golden * 0.5)
	environment.ambient_light_color = Color(0.20, 0.27, 0.45).lerp(Color(0.62, 0.70, 0.84), day)
	environment.ambient_light_energy = 0.58
	# Distant land fades towards blue by day and towards the sky's glow at dusk.
	var haze: Color = horizon.lerp(Color(0.50, 0.64, 0.82), 0.45 * day * (1.0 - golden))
	environment.fog_light_color = haze
	environment.fog_sun_scatter = 0.18 * golden

	_sky_material.set_shader_parameter("top_color", top)
	_sky_material.set_shader_parameter("horizon_color", horizon)
	_sky_material.set_shader_parameter("sun_color", sunlight)
	_sky_material.set_shader_parameter("cloud_color",
			Color(0.09, 0.11, 0.18).lerp(Color(0.97, 0.97, 0.98), day).lerp(
			Color(1.0, 0.72, 0.58), golden * 0.7))
	_sky_material.set_shader_parameter("sun_direction", to_sun)
	_sky_material.set_shader_parameter("moon_direction", moon_direction)
	_sky_material.set_shader_parameter("night", 1.0 - day)
	_sky_material.set_shader_parameter("dusk", golden)
	_sky_material.set_shader_parameter("cloud_drift", _drift)
	sky_changed.emit(horizon, top)
