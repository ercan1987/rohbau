shader_type spatial;
render_mode ambient_light_disabled;
// Meer wie aus Gießharz
uniform float g_day = 0.09;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float w = sin(wp.x * 1.3 + TIME * 0.8 + sin(wp.z * 2.1 + TIME * 0.5)) * sin(wp.z * 2.4 - TIME * 0.6 + wp.x * 0.4);
	float k = smoothstep(0.55, 0.62, w) - smoothstep(0.70, 0.78, w);
	float foam = 1.0 - smoothstep(0.05, 0.4, abs(wp.z - 30.0 - 0.18 * sin(wp.x * 1.7 + TIME * 1.1)) );
	vec3 c = mix(vec3(0.03, 0.40, 0.52), vec3(0.05, 0.58, 0.64), 0.5 + 0.5 * w);
	c = mix(c, vec3(0.85, 0.97, 0.96), clamp(k * 0.5 + foam * step(0.5, NORMAL.y + 1.0) * 0.8, 0.0, 1.0));
	ALBEDO = c; EMISSION = c * 0.8; ROUGHNESS = 0.15; SPECULAR = 0.5;
}
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * g_day;
	SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 60.0) * 0.3 * ATTENUATION * LIGHT_COLOR / PI;
}
