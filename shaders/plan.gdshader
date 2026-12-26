shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled;
// Blauer Bauplan mit Rasterlinien
uniform float rot = 0.0;
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; VERTEX += NORMAL * 0.004; }
void fragment() {
	vec3 a = abs(n);
	vec2 u = a.y > 0.5 ? p.xz : (a.x > 0.5 ? p.zy : p.xy);
	vec2 e = abs(fract(u + 0.5) - 0.5);
	float w = clamp(length(VERTEX) * 0.0022, 0.03, 0.2);
	float l = 1.0 - smoothstep(w * 0.6, w, min(e.x, e.y));
	float s = 0.5 + 0.5 * sin(TIME * 2.4 - p.y * 0.5);
	ALBEDO = mix(mix(vec3(0.10, 0.75, 0.45), vec3(0.9, 0.2, 0.12), rot), vec3(0.95, 1.0, 0.96), l);
	ALPHA = mix(0.26 + 0.12 * s, 0.85, l);
}
