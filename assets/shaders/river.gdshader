shader_type spatial;
render_mode blend_mix, cull_disabled;

// UV.x runs across the stream (0..1), UV.y is metres along it.
uniform sampler2D wave_normals : filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 shallow_color : source_color = vec3(0.14, 0.50, 0.52);
uniform vec3 deep_color : source_color = vec3(0.03, 0.24, 0.35);
uniform vec3 sky_color : source_color = vec3(0.55, 0.70, 0.90);

void fragment() {
	vec2 flow = vec2(UV.x * 0.55, UV.y * 0.085 - TIME * 0.17);
	vec2 ripple = texture(wave_normals, flow).xy * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(
			normalize(vec3(ripple.x * 0.22, 1.0, ripple.y * 0.22)), 0.0)).xyz);
	float noise = texture(wave_noise, vec2(UV.x * 0.8, UV.y * 0.11 - TIME * 0.23)).r;
	float edge = clamp(abs(UV.x - 0.5) * 2.0, 0.0, 1.0);
	float foam = smoothstep(0.68, 0.90, noise) * 0.45
			+ smoothstep(0.62, 0.95, edge) * smoothstep(0.42, 0.70, noise) * 0.55;
	float fresnel = 0.04 + 0.96 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	float mirror = min(fresnel, 0.6);
	vec3 body = mix(deep_color, shallow_color, smoothstep(0.25, 1.0, edge));
	ALBEDO = mix(body * (1.0 - mirror), vec3(0.78, 0.84, 0.86), foam);
	EMISSION = sky_color * mirror * 0.75 * (1.0 - foam);
	ALPHA = clamp(mix(0.88, 0.55, edge * edge) + foam * 0.3, 0.0, 0.95);
	ROUGHNESS = 0.3;
	SPECULAR = 0.2;
}
