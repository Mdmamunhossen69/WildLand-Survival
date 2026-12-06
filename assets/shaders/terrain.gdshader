shader_type spatial;
render_mode specular_disabled;

// Vertex colour holds material weights: r dirt, g sand, b rock, a snow.
// Whatever is left over is grass.
uniform sampler2D grass_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D variation_texture : filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = NORMAL;
}

void fragment() {
	vec4 weight = COLOR;
	float grass_weight = clamp(1.0 - (weight.r + weight.g + weight.b + weight.a), 0.0, 1.0);
	float broad = texture(variation_texture, world_pos.xz * 0.007).r;

	vec3 grass = texture(grass_texture, world_pos.xz * 0.23).rgb
			* mix(vec3(0.76, 0.90, 0.80), vec3(1.25, 1.10, 0.80), smoothstep(0.3, 0.7, broad));
	vec3 dirt = texture(dirt_texture, world_pos.xz * 0.21).rgb;
	vec3 sand = texture(sand_texture, world_pos.xz * 0.19).rgb;
	// Project rock from the side so cliffs do not stretch.
	vec3 n = normalize(world_normal);
	float side = smoothstep(-0.2, 0.2, abs(n.x) - abs(n.z));
	vec3 rock = mix(texture(rock_texture, world_pos.xy * 0.11).rgb,
			texture(rock_texture, world_pos.zy * 0.11).rgb, side);
	vec3 snow = vec3(0.60, 0.66, 0.76) * (0.90 + 0.2 * broad);

	// Brighter detail shows through first, giving ragged natural edges.
	float a = pow(grass_weight * (0.45 + grass.g), 2.5);
	float b = pow(weight.r * (0.45 + dirt.r), 2.5);
	float c = pow(weight.g * (0.45 + sand.r * 0.7), 2.5);
	float d = pow(weight.b * (0.45 + rock.r * 1.4), 2.5);
	float e = pow(weight.a * 1.15, 2.5);
	vec3 ground = (grass * a + dirt * b + sand * c + rock * d + snow * e)
			/ max(a + b + c + d + e, 0.0001);

	// Wet ground along the water line of the sea and lake.
	ALBEDO = ground * mix(0.62, 1.0, smoothstep(0.05, 0.65, world_pos.y));
	ROUGHNESS = 0.96;
}
