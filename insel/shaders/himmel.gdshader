shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float nacht = 0.0;
uniform float regen = 0.0;
varying vec3 r;
void vertex() { r = VERTEX; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec3 d = normalize(r); float y = d.y;
	vec3 t = mix(vec3(0.98, 0.80, 0.72), vec3(0.60, 0.82, 0.90), smoothstep(0.02, 0.38, y)); t = mix(t, vec3(0.30, 0.60, 0.82), smoothstep(0.35, 0.95, y));
	vec3 n = mix(vec3(0.42, 0.30, 0.52), vec3(0.14, 0.15, 0.36), smoothstep(0.0, 0.4, y)); n = mix(n, vec3(0.06, 0.08, 0.22), smoothstep(0.35, 1.0, y));
	float s = dot(d, normalize(vec3(0.55, 0.62, 0.45)));
	t = mix(t, vec3(1.0, 0.96, 0.84), smoothstep(0.9925, 0.9945, s)); t += max(0.0, s - 0.8) * 0.35 * vec3(1.0, 0.8, 0.6);
	n = mix(n, vec3(0.96, 0.94, 0.86), smoothstep(0.9945, 0.996, s));
	// Runde Wolken aus Kugeln
	vec2 q = d.xz / max(0.08, y + 0.12) * 1.1 + TIME * 0.006; vec2 i = floor(q); float w = 0.0;
	for (int a = -1; a <= 1; a++) for (int b = -1; b <= 1; b++) { vec2 z = i + vec2(float(a), float(b)); float k = h(z); if (k > 0.62) { vec2 m = z + 0.5 + (vec2(h(z + 3.1), h(z + 7.7)) - 0.5) * 0.4; for (int j = 0; j < 4; j++) { vec2 o = m + vec2(float(j) * 0.17 - 0.25, sin(float(j) * 2.0 + k * 9.0) * 0.07); w = max(w, smoothstep(0.0, 0.02, (0.17 + 0.05 * sin(float(j) * 3.0 + k * 20.0)) - length(q - o))); } } }
	w *= smoothstep(0.04, 0.16, y); t = mix(t, vec3(1.0, 0.96, 0.93), w * 0.85); n = mix(n, vec3(0.30, 0.28, 0.50), w * 0.5);
	vec2 g = vec2(atan(d.x, d.z) * 40.0, y * 60.0); float st = step(0.982, h(floor(g))) * smoothstep(0.3, 0.05, length(fract(g) - 0.5)) * smoothstep(0.08, 0.3, y); n += st * (1.0 - w) * 0.8;
	vec3 gr = mix(vec3(0.80, 0.78, 0.82), vec3(0.56, 0.62, 0.72), smoothstep(0.0, 0.5, y)) + w * 0.06; t = mix(t, gr, regen * 0.85);
	ALBEDO = mix(t, n, nacht);
}
