shader_type sky;

uniform vec3 top_color : source_color = vec3(0.24, 0.45, 0.76);
uniform vec3 horizon_color : source_color = vec3(0.96, 0.74, 0.52);
uniform vec3 sun_color : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.9, 0.82);
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;
uniform float cloud_drift = 0.0;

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

float clouds(vec2 p) {
	return value_noise(p) * 0.52 + value_noise(p * 2.1) * 0.27
			+ value_noise(p * 4.3) * 0.14 + value_noise(p * 8.9) * 0.07;
}

void sky() {
	float height = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 color = mix(horizon_color, top_color, pow(height, 0.55));
	float facing = max(dot(EYEDIR, sun_direction), 0.0);
	color += sun_color * (pow(facing, 900.0) * 2.5 + pow(facing, 8.0) * 0.22) * (1.0 - night);
	if (EYEDIR.y > 0.02) {
		vec2 uv = EYEDIR.xz / (EYEDIR.y + 0.15) * 1.5 + vec2(cloud_drift, cloud_drift * 0.3);
		float cover = smoothstep(0.50, 0.76, clouds(uv)) * smoothstep(0.02, 0.2, EYEDIR.y);
		float star = step(0.995, hash(floor(EYEDIR.xz / (EYEDIR.y + 0.2) * 170.0)));
		color += vec3(star * night);
		color = mix(color, cloud_color, cover * 0.9);
	}
	COLOR = color;
}
