shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "block.gdshaderinc"
varying vec2 uf;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; vc = COLOR.rgb; uf = UV;
	layer = floor(COLOR.a * 255.0 + 0.5);
	// Wind: nur Pflanzen mit eigenen Texturkoordinaten
	if (UV.x > 1.5) { float w = sin(TIME * 1.6 + wp.x * 0.7 + wp.z * 0.5) * 0.06 * (3.0 - UV.y); VERTEX.x += w; VERTEX.z += w * 0.6; }
}
void fragment() {
	int l = int(layer); vec2 uv = uf.x > 1.5 ? uf - 2.0 : flaeche(wp, wn) * par[l].x;
	vec4 t = texture(tex, vec3(uv, layer));
	if (t.a < 0.42) { discard; }
	float f = fogf(VERTEX);
	ALBEDO = t.rgb * (1.0 - f);
	vec3 e = t.rgb * (ambient(vc.g, vc.b, vc.r, wn) + head(VERTEX, NORMAL));
	if (par[l].z == 1.0) { e = mix(e, t.rgb * 1.7, 0.15 + 0.85 * g_night); }
	EMISSION = mix(e, g_fog.rgb, f);
}
void light() {
	float m = smoothstep(0.55, 0.92, vc.g);
	DIFFUSE_LIGHT += (0.25 + 0.75 * abs(dot(NORMAL, LIGHT))) * ATTENUATION * LIGHT_COLOR / PI * m;
}
