shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_disabled;
// Ein Licht für alles. COLOR.a: 1 außen, .75 Schnittkante, .5 innen, .25 Lampe
uniform float nacht = 0.0;
uniform float an = 0.0;
uniform float heb = 0.0;
uniform float sonne = 0.5;
uniform vec3 dunst : source_color = vec3(0.98, 0.86, 0.72);
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
vec3 lin(vec3 c) { return c; }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lp = VERTEX;
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 c = lin(COLOR.rgb);
	float a = COLOR.a;
	bool schnitt = a > 0.65 && a < 0.85;
	bool innen = a > 0.35 && a < 0.65;
	bool lampe = a < 0.35;
	if (schnitt) c *= mix(1.0, 0.72, smoothstep(0.42, 0.5, abs(fract((lp.x + lp.y) * 1.7) - 0.5) * 2.0 - 0.0) );
	vec3 tag = mix(vec3(0.60, 0.50, 0.50), vec3(0.74, 0.76, 0.84), n.y * 0.5 + 0.5);
	vec3 dunkel = mix(vec3(0.22, 0.18, 0.34), vec3(0.32, 0.34, 0.58), n.y * 0.5 + 0.5);
	vec3 amb = mix(tag, dunkel, nacht);
	if (innen) {
		float f = 0.55 + 0.45 * smoothstep(-2.0, 1.6, lp.z);
		vec3 warm = vec3(1.06, 0.86, 0.62) * (0.95 + 0.15 * n.y);
		amb = mix(vec3(0.93, 0.90, 0.91) * f + n.y * 0.08, mix(vec3(0.24, 0.22, 0.42), warm * f, an), nacht);
	}
	if (schnitt) amb = mix(vec3(0.98), vec3(0.72, 0.58, 0.68), nacht);
	if (lampe) amb = mix(vec3(0.95), mix(vec3(0.30, 0.32, 0.50), vec3(1.25, 1.12, 0.9), an), nacht);
	vec3 e = c * amb + heb * vec3(0.16, 0.12, 0.02);
	float d = smoothstep(45.0, 190.0, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO = (innen || lampe) ? c * 0.12 : c;
	EMISSION = mix(e, dunst, d * 0.8);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (d > 0.5) ALBEDO *= 1.0 - d;
}
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * sonne;
}
