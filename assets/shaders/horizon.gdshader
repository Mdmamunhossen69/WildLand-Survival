shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

// Far hill silhouettes: haze at the foot, a little of the sky's blue above.
uniform vec3 haze_color : source_color = vec3(0.68, 0.76, 0.85);
uniform vec3 ridge_color : source_color = vec3(0.40, 0.52, 0.72);

void fragment() {
	ALBEDO = mix(haze_color, ridge_color, UV.y);
}
