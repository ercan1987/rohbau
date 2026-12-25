shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D grund : filter_linear, repeat_disable;
uniform float nacht = 0.0;
uniform vec3 dunst : source_color = vec3(0.98, 0.80, 0.72);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = (wp.xz + 51.2) / 102.4; float drin = step(abs(u.x - 0.5), 0.49) * step(abs(u.y - 0.5), 0.49);
	vec2 e = vec2(0.5, -0.5) / 256.0; float g = 0.25 * (texture(grund, u + e.xx).r + texture(grund, u + e.xy).r + texture(grund, u + e.yx).r + texture(grund, u + e.yy).r);   // weich statt kachelig
	float t = mix(1.0, clamp((3.5 - g * 4.0) / 3.0, 0.0, 1.0), drin);
	float w = sin(wp.x * 0.9 + TIME * 0.8 + sin(wp.z * 0.7)) * sin(wp.z * 1.1 - TIME * 0.6 + sin(wp.x * 0.5));
	vec3 c = mix(vec3(0.42, 0.86, 0.82), vec3(0.13, 0.56, 0.70), smoothstep(0.05, 0.8, t));
	c += smoothstep(0.86, 0.95, w) * 0.10;
	float s = smoothstep(0.10, 0.03, abs(t - 0.10 - 0.05 * sin(TIME * 0.9 + wp.x * 0.4 + wp.z * 0.3))) + smoothstep(0.03, 0.0, t) * 0.55;
	c = mix(c, vec3(1.0, 0.98, 0.94), clamp(s, 0.0, 1.0) * 0.75);
	c = mix(c, c * vec3(0.30, 0.36, 0.62), nacht);
	float d = smoothstep(35.0, 190.0, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO = mix(c, dunst, d); ALPHA = clamp(0.62 + t * 0.6 + s * 0.3 + d, 0.0, 1.0);
}
