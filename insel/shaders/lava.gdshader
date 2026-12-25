shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float kalt = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float r(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = vec2(UV.x * 2.2, UV.y * 1.3 - TIME * 0.7 * (1.0 - kalt));
	float n = r(u * 2.0) * 0.6 + r(u * 4.5 + 3.0) * 0.4;
	vec3 c = mix(vec3(0.86, 0.20, 0.13), vec3(1.0, 0.62, 0.16), smoothstep(0.35, 0.62, n)); c = mix(c, vec3(1.0, 0.92, 0.55), smoothstep(0.66, 0.8, n));
	ALBEDO = mix(c, vec3(0.30, 0.23, 0.34) * (0.8 + n * 0.4), kalt);
}
