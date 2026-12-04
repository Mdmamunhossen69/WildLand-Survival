extends Node3D
## Fixed late-afternoon sky, sun and haze. The day/night cycle replaces this
## in a later milestone.


func _ready() -> void:
	var sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.24, 0.45, 0.76)
	sky_material.sky_horizon_color = Color(0.96, 0.74, 0.52)
	sky_material.ground_horizon_color = Color(0.80, 0.66, 0.52)
	sky_material.ground_bottom_color = Color(0.16, 0.18, 0.18)
	var sky = Sky.new()
	sky.sky_material = sky_material

	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.82, 0.72, 0.64)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.15

	var world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32.0, 48.0, 0.0)
	sun.light_color = Color(1.0, 0.87, 0.68)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
