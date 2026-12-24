shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
uniform float nacht = 0.0;
uniform float sturm = 0.0;
uniform float hoch = 0.0;
varying vec2 u;
void vertex() { u = UV; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	float y = 1.0 - u.y;
	float t = clamp(y * 0.8 + hoch * 0.25, 0.0, 1.0);
	vec3 tag = mix(vec3(0.99, 0.80, 0.62), vec3(0.42, 0.76, 0.86), smoothstep(0.12, 0.62, t));
	tag = mix(tag, vec3(0.20, 0.50, 0.74), smoothstep(0.55, 1.0, t));
	vec3 nac = mix(vec3(0.52, 0.27, 0.45), vec3(0.13, 0.13, 0.33), smoothstep(0.08, 0.6, t));
	nac = mix(nac, vec3(0.06, 0.07, 0.20), smoothstep(0.5, 1.0, t));
	nac = mix(nac, vec3(0.13, 0.16, 0.24), sturm * 0.8);
	vec2 g = u * vec2(90.0, 60.0); vec2 z = floor(g);
	float s = step(0.985, h(z)) * smoothstep(0.32, 0.05, length(fract(g) - 0.5)) * smoothstep(0.35, 0.8, t);
	nac += s * 0.7 * (1.0 - sturm);
	ALBEDO = mix(tag, nac, nacht);
}
