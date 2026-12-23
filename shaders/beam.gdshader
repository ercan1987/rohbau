shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
varying float h;
void vertex() { h = UV.y; }
void fragment() {
	float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float near = smoothstep(2.5, 9.0, length(VERTEX));
	ALBEDO = vec3(1.0, 0.74, 0.12);
	ALPHA = pow(f, 1.2) * h * (0.62 + 0.12 * sin(TIME * 3.0)) * near;
}
