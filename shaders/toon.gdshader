shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
#include "common.gdshaderinc"
// Figuren und Fahrzeuge in einem Stück. UV.x = Glied, UV.y/UV2 = Drehpunkt.
// Alpha: 1 matt, .85 Glas, .7 Lack, 0 leuchtet
uniform float lsky = 1.0;
uniform float lblk = 0.0;
uniform float glow = 1.0;
uniform float flash = 0.0;
uniform bool near_view = false;
uniform vec4 glied = vec4(0.0);     // Beine, Arme um x
uniform vec4 glied2 = vec4(0.0);    // Arme seitlich, Kopf nicken, Kopf drehen
uniform vec4 glied3 = vec4(0.0);    // Knie links rechts, Ellbogen links rechts
uniform vec4 koerper = vec4(0.0);   // auf und ab, vorlehnen, Oberkörper drehen, Beine drehen
uniform vec2 gesicht = vec2(1.0);   // Augen offen, Mund offen
uniform float rad = 0.0;
uniform float lenk = 0.0;
uniform vec3 lack : source_color = vec3(1.0);
varying vec3 wn;
varying vec4 vc;
mat3 rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 ry(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }
void vertex() {
	int id = int(UV.x + 0.5); vec3 p = vec3(UV.y, UV2.x, UV2.y); mat3 m = mat3(1.0);
	if (id == 1) { m = rx(glied.x); } else if (id == 2) { m = rx(glied.y); }
	else if (id == 3) { m = rx(glied.z) * rz(glied2.x); } else if (id == 4) { m = rx(glied.w) * rz(glied2.y); }
	else if (id == 5) { m = rx(rad); } else if (id == 6) { m = ry(lenk) * rx(rad); } else if (id == 7) { m = ry(rad); }
	else if (id == 8) { m = ry(glied2.w) * rx(glied2.z); }
	vec3 q = VERTEX, nn = NORMAL;
	if (id == 13) { q.y = p.y + (q.y - p.y) * gesicht.x; p = vec3(0.0, 1.17, 0.0); m = ry(glied2.w) * rx(glied2.z); }
	if (id == 14) { q.y = p.y + (q.y - p.y) * gesicht.y; p = vec3(0.0, 1.17, 0.0); m = ry(glied2.w) * rx(glied2.z); }
	if (id == 9 || id == 10) {
		mat3 k = rx(id == 9 ? -glied3.x : -glied3.y); q = k * (q - p) + p; nn = k * nn;
		p = vec3(p.x, 0.60, 0.0); m = rx(id == 9 ? glied.x : glied.y);
	}
	if (id == 11 || id == 12) {
		mat3 k = rx(id == 11 ? glied3.z : glied3.w); if (id == 12) { k = k * rz(-glied2.y); }
		q = k * (q - p) + p; nn = k * nn; p = vec3(p.x, 1.06, 0.0); m = id == 11 ? rx(glied.z) * rz(glied2.x) : rx(glied.w) * rz(glied2.y);
	}
	q = m * (q - p) + p; nn = m * nn;
	if (id == 1 || id == 2 || id == 9 || id == 10) { mat3 b = ry(koerper.w); q = b * q; nn = b * nn; }
	else if (id == 16) { mat3 b = ry(koerper.w * 0.5); q = b * q; nn = b * nn; q.y += koerper.x; }
	else if (id == 3 || id == 4 || id == 8 || id > 10) {
		vec3 w = vec3(0.0, 0.66, 0.0); mat3 b = ry(koerper.z) * rx(-koerper.y); q = b * (q - w) + w; nn = b * nn; q.y += koerper.x;
	}
	VERTEX = q; NORMAL = nn;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); vc = COLOR;
	if (vc.r > 0.98 && vc.g < 0.02 && vc.b > 0.98) { vc.rgb = lack; }
}
void fragment() {
	float f = near_view ? 0.0 : fogf(VERTEX);
	float g = step(vc.a, 0.4) * glow;
	float gl = vc.a > 0.95 || vc.a < 0.4 ? 0.0 : (vc.a > 0.78 ? 0.75 : 0.32);
	vec3 c = mix(vc.rgb, vec3(1.0, 0.35, 0.25), flash);
	float up = 0.74 + 0.26 * wn.y + 0.09 * wn.x;
	vec3 e = c * (ambient(lsky, lblk, 1.0, wn) + 0.03 + (near_view ? vec3(g_head * 0.18) : head(VERTEX, NORMAL))) * up;
	ALBEDO = c * (1.0 - f) * (1.0 - g);
	if (gl > 0.0) {
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); float fr = gl * (0.18 + 0.82 * pow(1.0 - max(dot(-v, normalize(wn)), 0.0), 3.0)) * lsky;
		e = mix(e, himmel(reflect(v, normalize(wn))), fr); ALBEDO *= 1.0 - fr;
	}
	EMISSION = mix(mix(e, c * 1.25, g), g_fog.rgb, f);
}
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * smoothstep(0.55, 0.92, lsky);
}
