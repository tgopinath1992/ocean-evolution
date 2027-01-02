shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A beam of sunlight in the water.
uniform float power = 1.0;
uniform float clock = 0.0;
void fragment() {
	float side = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float w = 0.6 + 0.4 * sin(clock * 0.7 + UV.x * 7.0 + NODE_POSITION_WORLD.x * 2.0);
	ALBEDO = vec3(0.75, 1.0, 0.95);
	ALPHA = side * w * pow(1.0 - UV.y, 1.5) * 0.15 * power;
}
