shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
global uniform float g_far;
// Weicher Fleck unter Figuren und Autos, wenn echte Schatten aus sind
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.02, 0.03, 0.05);
	ALPHA = (1.0 - smoothstep(0.25, 1.0, d)) * 0.42 * (1.0 - smoothstep(0.3, 0.6, length(VERTEX) / g_far));
}
