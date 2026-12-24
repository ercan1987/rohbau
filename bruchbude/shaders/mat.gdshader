shader_type spatial;
render_mode ambient_light_disabled;
// Schneidematte, auf der die Stadt steht
uniform float g_day = 0.09;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float grid(vec2 p, float w) { vec2 f = abs(fract(p - 0.5) - 0.5) / max(fwidth(p), vec2(0.0001)); return 1.0 - clamp(min(f.x, f.y) - w, 0.0, 1.0); }
void fragment() {
	vec3 a = vec3(0.10, 0.37, 0.33);
	float l = grid(wp.xz / 5.0, 0.5) * 0.55 + grid(wp.xz, 0.0) * 0.14;
	vec2 c = (wp.xz - vec2(22.0, 14.0)) / vec2(27.0, 24.0);
	float sh = smoothstep(0.75, 1.25, length(pow(abs(c), vec2(3.0))));
	vec3 col = mix(a, vec3(0.62, 0.86, 0.76), l * 0.6);
	ALBEDO = col; EMISSION = col * 0.75 * mix(0.5, 1.0, sh); ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() { DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * g_day; }
