shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Sand with soft dunes, and the moving net of light that sun makes through waves.
uniform vec3 sand : source_color = vec3(0.95, 0.85, 0.6);
uniform float sunny = 1.0;
uniform float clock = 0.0;
varying vec2 at;
float net(vec2 p, float t) {
	p += vec2(sin(p.y * 1.3 + t), cos(p.x * 1.1 - t * 0.8)) * 0.35;
	vec2 q = abs(fract(p) - 0.5);
	vec2 r = abs(fract(p * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) + t * 0.05) - 0.5);
	return pow(1.0 - min(min(q.x, q.y), min(r.x, r.y)) * 2.0, 9.0);
}
void vertex() {
	at = VERTEX.xz;
	float far = smoothstep(4.0, 16.0, length(at));
	VERTEX.y += (sin(at.x * 0.7 + 1.0) * cos(at.y * 0.55) * 0.5 + sin(at.x * 0.31 + at.y * 0.43) * 0.9) * (0.12 + far * 0.9);
}
void fragment() {
	float line = sin(at.x * 5.0 + sin(at.y * 1.7) * 1.4 + at.y * 1.5) * 0.5 + 0.5;
	ALBEDO = sand * (0.84 + 0.16 * line);
	EMISSION = vec3(0.75, 1.0, 0.95) * net(at * 0.5, clock * 0.55) * 0.17 * sunny;
}
