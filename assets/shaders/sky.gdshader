shader_type sky;

uniform vec3 top_color : source_color = vec3(0.24, 0.45, 0.76);
uniform vec3 horizon_color : source_color = vec3(0.96, 0.74, 0.52);
uniform vec3 sun_color : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.9, 0.82);
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_direction = vec3(0.0, -1.0, 0.0);
uniform float night = 0.0;
uniform float dusk = 0.0;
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

	// At dawn and dusk the sun's side burns orange and the far side turns violet.
	vec2 flat_sun = normalize(sun_direction.xz + vec2(0.00001));
	float toward = dot(normalize(EYEDIR.xz + vec2(0.00001)), flat_sun) * 0.5 + 0.5;
	float band = dusk * dusk * pow(1.0 - height, 5.0);
	color = mix(color, vec3(1.0, 0.40, 0.14), band * pow(toward, 3.0) * 0.85);
	color = mix(color, vec3(0.40, 0.32, 0.60), band * pow(1.0 - toward, 2.0) * 0.55);

	float facing = max(dot(EYEDIR, sun_direction), 0.0);
	color += sun_color * (pow(facing, 900.0) * 2.5 + pow(facing, 8.0) * 0.22) * (1.0 - night);

	float lunar = max(dot(EYEDIR, moon_direction), 0.0);
	float moon = smoothstep(0.99962, 0.99978, lunar);
	color += vec3(0.80, 0.85, 0.95) * (moon + pow(lunar, 300.0) * 0.12) * night;

	if (EYEDIR.y > 0.02) {
		vec2 uv = EYEDIR.xz / (EYEDIR.y + 0.15) * 1.5 + vec2(cloud_drift, cloud_drift * 0.3);
		float density = clouds(uv);
		float cover = smoothstep(0.49, 0.77, density) * smoothstep(0.02, 0.2, EYEDIR.y);
		float star = step(0.995, hash(floor(EYEDIR.xz / (EYEDIR.y + 0.2) * 170.0)));
		color += vec3(star * night * (1.0 - moon));
		// Thinner cloud towards the sun means this side is lit.
		vec2 near_sun = uv + flat_sun * 0.18;
		float sunward = value_noise(near_sun) * 0.62 + value_noise(near_sun * 2.1) * 0.38;
		float lit = clamp((density - sunward) * 3.0 + 0.6, 0.0, 1.0);
		vec3 cloud = mix(cloud_color * vec3(0.66, 0.70, 0.80), cloud_color, lit);
		color = mix(color, cloud, cover * 0.9);
	}
	COLOR = color;
}
