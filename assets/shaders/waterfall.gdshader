shader_type spatial;
render_mode blend_mix, cull_disabled;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float broad = value_noise(vec2(UV.x * 12.0, UV.y * 5.0 - TIME * 3.0));
	float fine = value_noise(vec2(UV.x * 30.0, UV.y * 11.0 - TIME * 5.0));
	float streak = clamp(broad * fine * 1.8, 0.0, 1.0);
	float edges = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.6, 0.8, 0.0)).xyz);
	ALBEDO = mix(vec3(0.42, 0.66, 0.74), vec3(1.0), streak);
	ALPHA = edges * clamp(0.5 + broad * 0.5, 0.0, 1.0);
	ROUGHNESS = 0.5;
}
