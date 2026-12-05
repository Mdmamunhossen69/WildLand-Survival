shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D leaf_texture : filter_linear_mipmap;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)),
				COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.7 + world_pos.x * 0.31 + world_pos.z * 0.23)
			+ 0.4 * sin(TIME * 3.3 + world_pos.z * 0.7);
	VERTEX.x += wind * COLOR.a * 0.22;
	VERTEX.z += wind * COLOR.a * 0.10;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec4 leaf = texture(leaf_texture, UV);
	ALBEDO = COLOR.rgb * leaf.rgb;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.95;
}
