shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(0.8, 0.95, 1.0);
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float spot = pow(max(dot(NORMAL, normalize(vec3(-0.45, 0.6, 0.65))), 0.0), 40.0);
	ALBEDO = mix(color, vec3(1.0), spot);
	ALPHA = clamp(0.1 + edge * 0.75 + spot, 0.0, 0.95);
}
