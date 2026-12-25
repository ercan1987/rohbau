shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_disabled;
// Weiche Knete-Landschaft. COLOR.a = Nische, UV.x = Leuchten, UV.y = Art (0 Erde, 1 Gras, 2 glatt, 3 gebaut)
uniform float nacht = 0.0;
uniform float sonne = 0.3;
uniform vec3 dunst : source_color = vec3(0.98, 0.80, 0.72);
varying vec3 wp;
varying vec3 wn;
uniform bool lose = false;      // Fahrzeug: Muster hängt am Netz, Licht und Dunst an der Welt
varying vec3 wo;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float r(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = VERTEX; wn = NORMAL; wo = VERTEX; if (lose) { wo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wp.y += 9.0; wn = mat3(MODEL_MATRIX) * NORMAL; } }
void fragment() {
	vec3 n = normalize(wn);
	vec3 c = COLOR.rgb;
	float art = UV.y;
	float w = r(wp.xz * 0.6) * 0.9 + r(wp.xz * 2.3 + wp.y) * 0.3;
	// Erdschichten wie Marmorkuchen
	float s = fract(wp.y * 0.62 + w * 0.55);
	float band = smoothstep(0.0, 0.12, s) * smoothstep(0.55, 0.42, s);
	float steil = 1.0 - smoothstep(0.55, 0.85, n.y);
	float erde = 1.0 - smoothstep(0.0, 0.6, art);
	c = mix(c, c * 0.86 + vec3(0.02, 0.0, 0.03), band * erde * (0.35 + 0.65 * steil));
	float gras = clamp(1.0 - abs(art - 1.0) * 1.6, 0.0, 1.0);
	c = mix(c, mix(vec3(0.66, 0.42, 0.34), c * (0.90 + 0.22 * r(wp.xz * 1.1)), smoothstep(0.30, 0.62, n.y + w * 0.12)), gras);
	if (art > 3.5) {
		vec3 rb = 0.72 + 0.28 * cos(6.283 * (wp.y * 0.22 + (wp.x + wp.z) * 0.10) + vec3(0.0, 2.1, 4.2));
		c = art < 4.5 ? mix(c, rb, clamp((art - 3.5) * 2.5, 0.0, 1.0)) : mix(c, mix(vec3(0.98, 0.85, 0.30), c, step(0.45, fract((wp.x + wp.z) * 0.9 - TIME * 1.4))), clamp((art - 4.5) * 2.5, 0.0, 1.0));
	}
	c *= 0.95 + 0.09 * mix(r(wp.xz * 7.0), r(vec2(wp.x + wp.z, wp.y) * 7.0), smoothstep(0.75, 0.55, n.y));
	float naehe = smoothstep(5.75, 5.05, wp.y); c = mix(c, c * vec3(0.72, 0.70, 0.74), naehe * 0.7);
	float ao = mix(0.48, 1.0, COLOR.a);
	vec3 tag = mix(vec3(0.62, 0.48, 0.55), vec3(0.76, 0.77, 0.86), n.y * 0.5 + 0.5);
	vec3 dun = mix(vec3(0.20, 0.16, 0.34), vec3(0.30, 0.34, 0.60), n.y * 0.5 + 0.5);
	float rand = pow(1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0), 3.0);
	vec3 e = c * mix(tag, dun, nacht) * ao + rand * 0.12 * mix(vec3(1.0, 0.85, 0.75), vec3(0.4, 0.5, 0.9), nacht) * ao;
	float glatt = clamp(1.0 - abs(art - 2.0) * 1.5, 0.0, 1.0);
	vec3 sp = reflect(-VIEW, NORMAL);
	e += glatt * pow(clamp(sp.y * 0.6 + sp.x * 0.4 + 0.1, 0.0, 1.0), 14.0) * 0.55;
	e = mix(e, c * mix(1.05, 1.25, nacht) + 0.06, UV.x);
	float d = smoothstep(34.0, 125.0, length(wo - CAMERA_POSITION_WORLD));
	ALBEDO = c * ao * (1.0 - UV.x * 0.7) * (1.0 - d);
	EMISSION = mix(e, dunst, d * 0.75);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.8 + 0.2, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? sonne : 1.0);
}
