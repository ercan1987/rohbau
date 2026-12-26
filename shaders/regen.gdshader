shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
global uniform vec4 g_fog : source_color;
uniform float stark = 1.0;
uniform vec3 ort;
varying float a;
void vertex() {
	// Jeder Tropfen hat eigenen Platz (NORMAL.xy) und Phase (UV.y); die Säule wandert mit der Kamera
	vec3 p = VERTEX; vec2 s = NORMAL.xy;
	vec2 q = mod(s * 26.0 - ort.xz, 26.0) - 13.0;
	float y = mod(COLOR.a * 17.0 - TIME * 19.0 - ort.y, 17.0) - 8.5;
	VERTEX = vec3(q.x, y, q.y) + vec3(p.x + p.y * 0.08, p.y, p.z);
	a = step(COLOR.b, stark);
}
void fragment() { ALBEDO = mix(g_fog.rgb, vec3(0.8, 0.87, 0.95), 0.6); ALPHA = 0.34 * a; }
