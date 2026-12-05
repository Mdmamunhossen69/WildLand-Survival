shader_type spatial;
render_mode blend_mix, cull_disabled;

// Sea and lake. Ripples come from two drifting noise normal maps, so there is
// no regular pattern; depth comes from a baked ground height map.
uniform sampler2D wave_normals : filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D terrain_height : filter_linear, repeat_disable;
uniform vec3 shallow_color : source_color = vec3(0.14, 0.50, 0.52);
uniform vec3 deep_color : source_color = vec3(0.02, 0.17, 0.31);
uniform vec3 sky_color : source_color = vec3(0.55, 0.70, 0.90);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 first = texture(wave_normals, p * 0.047 + TIME * vec2(0.011, 0.007)).xy * 2.0 - 1.0;
	vec2 second = texture(wave_normals,
			vec2(-p.y, p.x) * 0.113 + TIME * vec2(-0.013, 0.019)).xy * 2.0 - 1.0;
	// Flatten distant ripples; they would only shimmer.
	float far_fade = smoothstep(25.0, 200.0, length(VERTEX));
	vec2 slope = (first + second) * mix(0.28, 0.04, far_fade);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(slope.x, 1.0, slope.y)), 0.0)).xyz);

	vec2 map_uv = (p + 256.0) / 512.0 * (256.0 / 257.0) + 0.5 / 257.0;
	float ground = texture(terrain_height, map_uv).r * 36.0 - 12.0;
	float depth = max(world_pos.y - ground, 0.0);

	float fresnel = 0.04 + 0.96 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	float mirror = min(fresnel, 0.6);
	float noise = texture(wave_noise, p * 0.09 + TIME * vec2(0.020, -0.015)).r;
	float lap = sin(depth * 8.0 - TIME * 1.6 + noise * 5.0) * 0.5 + 0.5;
	float foam = (1.0 - smoothstep(0.05, 0.75, depth))
			* smoothstep(0.40, 0.90, lap * 0.6 + noise * 0.6);

	vec3 body = mix(shallow_color, deep_color, 1.0 - exp(-depth * 0.45));
	ALBEDO = mix(body * (1.0 - mirror), vec3(0.76, 0.82, 0.84), foam);
	// A cheap stand-in for sky reflection.
	EMISSION = sky_color * mirror * 0.75 * (1.0 - foam);
	ALPHA = clamp(mix(0.35, 0.93, smoothstep(0.0, 2.2, depth)) + mirror * 0.4 + foam * 0.5,
			0.0, 0.96);
	ROUGHNESS = 0.3;
	SPECULAR = 0.2;
}
