shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_disabled;
// Figuren, Pflanzen, Geräte. COLOR.a: 1 normal, .25 leuchtet
uniform float nacht = 0.0;
uniform float sonne = 0.3;
uniform float wind = 0.0;
uniform vec4 farbe : source_color = vec4(1.0);
uniform vec3 dunst : source_color = vec3(0.98, 0.80, 0.72);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = wind * max(0.0, VERTEX.y) * 0.05; VERTEX.x += sin(TIME * 1.7 + wp.x + wp.z) * k; VERTEX.z += cos(TIME * 1.3 + wp.x) * k;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn); vec3 c = COLOR.rgb; float l = step(COLOR.a, 0.4); if (COLOR.a > 0.5 && COLOR.a < 0.85) c *= farbe.rgb;
	vec3 tag = mix(vec3(0.64, 0.50, 0.55), vec3(0.80, 0.82, 0.92), n.y * 0.5 + 0.5);
	vec3 dun = mix(vec3(0.20, 0.16, 0.34), vec3(0.32, 0.36, 0.62), n.y * 0.5 + 0.5);
	float r = pow(1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0), 3.0);
	vec3 e = c * mix(tag, dun, nacht) + r * 0.14 * mix(vec3(1.0, 0.85, 0.75), vec3(0.4, 0.5, 0.9), nacht);
	e = mix(e, c * mix(1.0, 1.25, nacht), l);
	float d = smoothstep(34.0, 125.0, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO = c * (1.0 - l * 0.8) * (1.0 - d); EMISSION = mix(e, dunst, d * 0.75); ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() { DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.8 + 0.2, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? sonne : 1.0); }
