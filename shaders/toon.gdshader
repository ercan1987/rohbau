shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
#include "common.gdshaderinc"
// Für Maschinen, Werkzeuge und Figuren: Farbe je Ecke, Alpha = Leuchten
uniform float lsky = 1.0;
uniform float lblk = 0.0;
uniform float glow = 1.0;
uniform float flash = 0.0;
uniform bool near_view = false;
varying vec3 wn;
varying vec4 vc;
void vertex() { wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); vc = COLOR; }
void fragment() {
	float f = near_view ? 0.0 : fogf(VERTEX);
	float g = step(0.5, 1.0 - vc.a) * glow;
	vec3 c = mix(vc.rgb, vec3(1.0, 0.35, 0.25), flash);
	ALBEDO = c * (1.0 - f);
	float up = 0.72 + 0.28 * wn.y + 0.1 * wn.x;
	EMISSION = mix(mix(c * (ambient(lsky, lblk, 1.0, wn) + 0.03 + (near_view ? vec3(g_head * 0.18) : head(VERTEX, NORMAL))) * up, c * 1.05, g), g_fog.rgb, f);
}
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * smoothstep(0.55, 0.92, lsky);
}
