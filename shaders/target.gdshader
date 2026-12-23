shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;
// Auswahlrahmen und Risse beim Abbauen
uniform float progress = 0.0;
uniform vec4 edge : source_color = vec4(0.05, 0.06, 0.09, 0.75);
varying vec3 p;
varying vec3 nn;
vec2 h(vec2 q) { return fract(sin(vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3)))) * 43758.5); }
void vertex() { p = VERTEX; nn = NORMAL; }
void fragment() {
	vec3 a = abs(nn);
	vec2 u = (a.y > 0.5 ? p.xz : a.x > 0.5 ? p.zy : p.xy) + 0.5;
	vec2 e = min(u, 1.0 - u);
	float fr = step(min(e.x, e.y), 0.018);
	vec2 q = u * 3.5; vec2 i = floor(q); float d1 = 9.0, d2 = 9.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) { vec2 g = vec2(float(x), float(y)); float d = length(g + h(i + g) - fract(q)); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; } }
	float r = length(u - 0.5) * 1.35;
	float cr = step(d2 - d1, 0.13 * progress) * step(r, progress * 1.15) * step(0.02, progress);
	ALBEDO = mix(edge.rgb, vec3(0.03), cr);
	ALPHA = max(fr * edge.a, cr * 0.8);
}
