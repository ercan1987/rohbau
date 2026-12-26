shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, depth_draw_never, shadows_disabled;
#include "block.gdshaderinc"
uniform float wasser = 54.0;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; vc = COLOR.rgb; layer = floor(COLOR.a * 255.0 + 0.5); }
void fragment() {
	int l = int(layer); vec4 q = par[l]; bool w = layer == wasser;
	vec2 uv = flaeche(wp, wn) * q.x + (w ? vec2(TIME * 0.02, TIME * 0.013) : vec2(0.0));
	vec4 t = texture(tex, vec3(uv, layer));
	vec3 n = wn;
	if (w && fein > 0.5) { vec2 r = texture(rel, vec3(uv, layer)).xy + texture(rel, vec3(uv.yx * 0.73 - TIME * 0.017, layer)).xy - 1.0; n = normalize(wn + vec3(r.x, 0.0, r.y) * 0.6); }
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); float fr = q.y * (0.15 + 0.85 * pow(1.0 - abs(dot(v, n)), 4.0)) * smoothstep(0.2, 0.9, vc.g);
	float f = fogf(VERTEX);
	ALBEDO = t.rgb * (1.0 - f) * (1.0 - fr);
	ALPHA = mix(max(t.a, fr), 1.0, f * f);
	vec3 rr = reflect(v, n); rr.y = abs(rr.y);
	EMISSION = mix(mix(t.rgb * (ambient(vc.g, vc.b, vc.r, wn) + head(VERTEX, NORMAL)), himmel(rr), fr), g_fog.rgb, f);
}
void light() {
	float m = smoothstep(0.55, 0.92, vc.g);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * m;
}
