shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Ein einziges Netz: jeder Tropfen kennt seinen Platz (COLOR) und fällt im Kreis rund um die Kamera
uniform float menge = 0.0;
uniform float nacht = 0.0;
uniform float dach = 0.0;
varying float a;
void vertex() {
	vec3 k = CAMERA_POSITION_WORLD; vec3 g = vec3(18.0, 11.0, 18.0); vec3 b = COLOR.rgb * g; b.y -= TIME * (13.0 + COLOR.r * 4.0); b.x += b.y * 0.12;
	vec3 p = mod(b - k, g) - g * 0.5; vec3 zu = normalize(vec3(p.x, 0.0, p.z) + 0.001); vec3 s = vec3(-zu.z, 0.0, zu.x);
	p += s * VERTEX.x + vec3(0.12, 1.0, 0.0) * VERTEX.y; float l = length(p.xz); a = step(COLOR.a, menge) * smoothstep(dach * 7.0 + 0.6, dach * 7.0 + 1.6, l) * smoothstep(9.0, 6.0, l);
	VERTEX = p + k; NORMAL = vec3(0.0, 1.0, 0.0);
	if (a <= 0.0) VERTEX = k + vec3(0.0, -50.0, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() { ALBEDO = mix(vec3(0.86, 0.95, 1.0), vec3(0.45, 0.55, 0.85), nacht); ALPHA = a * 0.5; }
