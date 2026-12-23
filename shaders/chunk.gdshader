shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
#include "common.gdshaderinc"
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying flat float layer;
varying vec3 vc;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	vc = COLOR.rgb;
	layer = floor(COLOR.a * 255.0 + 0.5);

}
void fragment() {
	vec3 a = abs(wn);
	vec2 uv = a.y > 0.5 ? wp.xz : (a.x > 0.5 ? vec2(-wp.z * sign(wn.x), -wp.y) : vec2(wp.x * sign(wn.z), -wp.y));
	vec4 t = texture(tex, vec3(uv, layer));
	float f = fogf(VERTEX);
	ALBEDO = t.rgb * (1.0 - f) * mix(0.75, 1.0, vc.r);
	vec3 e = t.rgb * (ambient(vc.g, vc.b, vc.r, wn) + head(VERTEX, NORMAL));
	e = mix(e, t.rgb * 1.25, t.a);
	EMISSION = mix(e, g_fog.rgb, f);
}
void light() {
	float m = smoothstep(0.55, 0.92, vc.g);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * m;
}
