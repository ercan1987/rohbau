shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
#include "block.gdshaderinc"
uniform bool fern = false;       // grobes Stadtmodell in der Ferne
uniform int nah[9];              // Bits: Grundstücke, die schon fein geladen sind
uniform float lsun = 1.0;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	vc = COLOR.rgb;
	layer = floor(COLOR.a * 255.0 + 0.5);
	if (fern) {
		int i = int(floor(UV.x + 0.5));
		if (((nah[i / 24] >> (i % 24)) & 1) == 1) { VERTEX = vec3(0.0, -500.0, 0.0); }
	}
}
void fragment() {
	int l = int(layer); vec4 q = par[l];
	vec2 uv = flaeche(wp, wn) * q.x;
	vec4 t = texture(tex, vec3(uv, layer));
	float d = length(VERTEX); float f = fogf(VERTEX);
	vec3 n = wn; float shade = 1.0;
	if (fein > 0.5 && q.w > 0.0 && d < 42.0) {
		vec2 r = (texture(rel, vec3(uv, layer)).xy * 2.0 - 1.0) * (1.0 - smoothstep(20.0, 42.0, d));
		vec3 a = abs(wn); vec3 T = a.y > 0.5 ? vec3(1.0, 0.0, 0.0) : (a.x > 0.5 ? vec3(0.0, 0.0, -sign(wn.x)) : vec3(sign(wn.z), 0.0, 0.0));
		vec3 B = a.y > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
		n = normalize(wn + T * r.x + B * r.y);
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		shade = 1.0 + dot(n - wn, normalize(vec3(0.5, 0.8, 0.35))) * 0.9;
	}
	vec3 alb = t.rgb; vec3 e = alb * (ambient(vc.g, vc.b, vc.r, wn) * shade + head(VERTEX, NORMAL));
	float glanz = q.y;
	if (q.z == 1.0) { e = mix(e, alb * (1.05 + 0.75 * g_night), t.a); }
	else if (q.z == 2.0) {
		glanz *= t.a;
		vec2 cell = floor(uv * vec2(2.0, 1.0)); float pl = floor(dot(wp, abs(wn)) + 0.01);
		float h = hs(vec3(cell, pl + layer)); float an = step(h, 0.40) * smoothstep(0.25 + h, 0.55 + h, g_night * 1.4) * t.a;
		vec3 licht = mix(vec3(1.0, 0.72, 0.36), vec3(0.75, 0.9, 1.0), step(0.32, h)) * (0.55 + 1.1 * fract(h * 57.0));
		e = mix(e, licht * (0.75 + 0.35 * fract(uv.y)), an); glanz *= 1.0 - an * 0.8; alb *= 1.0 - an;
	} else if (q.z == 3.0) {
		vec2 c = floor(wp.xz); float tt = floor(TIME * 2.2); float h = hs(vec3(c, tt));
		vec3 k = 0.5 + 0.5 * cos(6.28318 * (h + vec3(0.0, 0.33, 0.67))); alb = mix(alb, k, t.a); e = mix(e, k * 1.25, t.a * 0.92);
	}
	ALBEDO = alb * (1.0 - f) * mix(0.75, 1.0, vc.r);
	if (fein > 0.5 && glanz > 0.02) {
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 r = reflect(v, n);
		float fr = glanz * (0.28 + 0.72 * pow(1.0 - max(dot(-v, n), 0.0), 4.0)) * smoothstep(0.2, 0.9, vc.g);
		vec3 sp = himmel(r) * (l == 28 || l == 37 ? alb * 1.5 : vec3(1.0));
		e = mix(e, sp, fr); ALBEDO *= 1.0 - fr * 0.7;
	}
	EMISSION = mix(e, g_fog.rgb, f);
}
void light() {
	float m = fern ? 1.0 : smoothstep(0.55, 0.92, vc.g);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * m;
}
