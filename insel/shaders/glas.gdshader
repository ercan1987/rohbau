shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_opaque;
uniform float nacht = 0.0;
uniform bool lose = false;
varying vec3 wn;
void vertex() { wn = lose ? mat3(MODEL_MATRIX) * NORMAL : NORMAL; }
void fragment() {
	float r = pow(1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0), 2.0);
	vec3 n = normalize(wn);
	float g = smoothstep(0.93, 0.98, dot(n, normalize(vec3(0.4, 0.8, 0.45)))) + smoothstep(0.05, 0.0, abs(dot(n, normalize(vec3(0.7, -0.3, 0.6))) - 0.2)) * 0.25;
	ALBEDO = mix(mix(vec3(0.62, 0.93, 0.95), vec3(1.0), r * 0.6 + g), vec3(0.35, 0.45, 0.75), nacht * 0.6);
	ALPHA = clamp(0.20 + r * 0.6 + g * 0.5, 0.0, 0.9);
}
