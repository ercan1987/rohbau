global uniform vec4 g_amb : source_color;
global uniform vec4 g_fog : source_color;
global uniform float g_far;
global uniform float g_head;
const vec3 LAMP = vec3(1.0, 0.72, 0.42);
vec3 ambient(float sky, float blk, float ao, vec3 n) {
	sky = clamp(sky, 0.0, 1.0); blk = clamp(blk, 0.0, 1.0); ao = clamp(ao, 0.0, 1.0);
	float s = pow(sky, 1.8);
	float up = 0.82 + 0.18 * n.y + 0.06 * n.x;
	vec3 l = g_amb.rgb * s * up + LAMP * pow(blk, 1.7) * 1.25 + vec3(0.022, 0.026, 0.036);
	return l * mix(0.42, 1.0, ao);
}
// Helmlampe: Kegel in Blickrichtung
vec3 head(vec3 v, vec3 n_view) {
	float d = length(v);
	float c = dot(v / d, vec3(0.0, -0.06, -1.0));
	float k = smoothstep(0.62, 0.98, c) * 0.85 + smoothstep(0.2, 0.9, c) * 0.15;
	return vec3(1.0, 0.93, 0.8) * g_head * k * exp(-d * 0.11) * (0.35 + 0.65 * clamp(dot(n_view, -v / d), 0.0, 1.0));
}
float fogf(vec3 view_pos) {
	float d = length(view_pos) / g_far;
	return smoothstep(0.55, 1.0, d);
}
