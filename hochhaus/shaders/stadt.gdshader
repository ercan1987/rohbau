shader_type spatial;
render_mode unshaded, cull_back;
// Häuserzeilen im Hintergrund: Flächen mit Fenstern, die nachts angehen
uniform vec3 tagfarbe : source_color;
uniform vec3 nachtfarbe : source_color;
uniform float nacht = 0.0;
varying vec3 wp;
varying vec3 n;
varying flat vec3 kf;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 9871.7); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = mat3(MODEL_MATRIX) * NORMAL; kf = COLOR.rgb; }
void fragment() {
	vec3 c = mix(tagfarbe, nachtfarbe, nacht) * (n.z > 0.5 ? 1.0 : 0.88);
	if (n.z > 0.5) {
		vec2 g = wp.xy / vec2(1.7, 2.3); vec2 f = fract(g); float w = step(0.28, f.x) * step(f.x, 0.72) * step(0.3, f.y) * step(f.y, 0.78);
		float r = h(floor(g) + floor(kf.r * 50.0 + 0.01));
		c = mix(c, mix(c * 0.86, r > 0.62 ? vec3(1.0, 0.62, 0.22) : nachtfarbe * 0.7, nacht), w * kf.g);
	}
	ALBEDO = c;
}
