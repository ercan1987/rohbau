shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// Offenes Meer bis zum Horizont
uniform sampler2DArray rel : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(VERTEX); float k = 1.0 / (1.0 + d * 0.012);
	vec2 r = texture(rel, vec3(wp.xz * 0.11 + TIME * vec2(0.016, 0.011), 54.0)).xy + texture(rel, vec3(wp.zx * 0.031 - TIME * 0.009, 54.0)).xy - 1.0;
	vec3 n = normalize(vec3(r.x * 1.1 * k, 1.0, r.y * 1.1 * k)); vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	float fr = 0.06 + 0.94 * pow(1.0 - max(dot(-v, n), 0.0), 4.0); vec3 rr = reflect(v, n); rr.y = abs(rr.y);
	vec3 tief = mix(vec3(0.02, 0.30, 0.42), vec3(0.01, 0.03, 0.08), g_night) * (0.6 + 0.6 * g_amb.rgb);
	float y = max(rr.y, 0.0); vec3 h = mix(g_fog.rgb, g_top.rgb, pow(smoothstep(0.0, 0.75, y), 0.6)); float s = max(dot(rr, g_sun_dir), 0.0);
	h += g_sun_col.rgb * (pow(s, 220.0) * 2.5 + pow(s, 14.0) * 0.3) * (1.0 - g_night);
	ALBEDO = mix(mix(tief, h, fr), g_fog.rgb, smoothstep(250.0, 1300.0, d) * 0.85);
}
