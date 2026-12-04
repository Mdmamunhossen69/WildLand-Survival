shader_type spatial;
render_mode blend_mix, cull_disabled;

uniform vec3 deep_color : source_color = vec3(0.03, 0.20, 0.28);
uniform vec3 horizon_color : source_color = vec3(0.35, 0.62, 0.66);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = world_pos.x * 0.55 + world_pos.z * 0.21 + TIME * 1.4;
	float b = world_pos.z * 0.63 - world_pos.x * 0.17 + TIME * 1.1;
	vec3 world_normal = normalize(vec3(cos(a) * 0.07, 1.0, cos(b) * 0.07));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_normal, 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_color, horizon_color, fresnel);
	ALPHA = mix(0.72, 0.95, fresnel);
	ROUGHNESS = 0.12;
	METALLIC = 0.1;
}
