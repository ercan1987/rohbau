shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "common.gdshaderinc"
// Einzelner Block in der Hand, als Fundstück oder als fliegendes Trümmerstück
uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float lsky = 1.0;
uniform float lblk = 0.0;
uniform bool viele = false;
varying flat float layer;
varying vec3 wn;
void vertex() { layer = floor((viele ? INSTANCE_CUSTOM.x : COLOR.a) * 255.0 + 0.5); wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec4 t = texture(tex, vec3(UV, layer));
	if (!viele && COLOR.r < 0.5 && t.a < 0.45) { discard; }
	float f = fogf(VERTEX);
	ALBEDO = t.rgb * (1.0 - f);
	EMISSION = mix(t.rgb * (ambient(lsky, lblk, 1.0, wn) + g_head * 0.15) * (0.75 + 0.25 * wn.y), g_fog.rgb, f);
}
void light() { DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * smoothstep(0.55, 0.92, lsky); }
