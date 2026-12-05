shader_type spatial;
render_mode blend_mix, cull_disabled;

uniform vec3 deep_color : source_color = vec3(0.05, 0.27, 0.30);
uniform vec3 foam_color : source_color = vec3(0.80, 0.90, 0.92);

void fragment() {
	float flow = UV.y - TIME * 1.8;
	float first = sin(flow * 2.1 + sin(UV.x * 9.0) * 1.3) * 0.5 + 0.5;
	float second = sin(flow * 3.7 - UV.x * 13.0) * 0.5 + 0.5;
	float edge = abs(UV.x - 0.5) * 2.0;
	float foam = smoothstep(0.80, 1.0, first * second) * 0.7
			+ smoothstep(0.65, 0.90, edge) * first * 0.5;
	vec3 ripple = normalize(vec3((first - 0.5) * 0.22, 1.0, (second - 0.5) * 0.22));
	NORMAL = normalize((VIEW_MATRIX * vec4(ripple, 0.0)).xyz);
	ALBEDO = mix(deep_color, foam_color, clamp(foam, 0.0, 1.0));
	ALPHA = 0.84;
	ROUGHNESS = 0.12;
}
