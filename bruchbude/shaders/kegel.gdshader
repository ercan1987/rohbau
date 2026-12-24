shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.8, 0.2, 1.0);
void fragment() {
	float s = 0.8 + 0.2 * step(0.5, fract(UV.x * 7.0 - TIME * 0.5));
	ALBEDO = col.rgb; ALPHA = col.a * (0.72 - 0.34 * UV.x) * s;
}
