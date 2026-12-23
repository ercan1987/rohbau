shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
global uniform vec4 g_top : source_color;
global uniform vec4 g_fog : source_color;
global uniform vec3 g_sun_dir;
global uniform vec4 g_sun_col : source_color;
global uniform float g_night;
varying vec3 dir;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { dir = VERTEX; }
// Kran-Silhouetten am Horizont
float crane(vec2 q, float id) {
	float ht = 0.10 + 0.10 * h(vec2(id, 3.0));
	float side = h(vec2(id, 5.0)) < 0.5 ? -1.0 : 1.0;
	float x = q.x * side;
	float mast = step(abs(x), 0.004) * step(q.y, ht) * step(0.0, q.y);
	float jib = step(-0.03, x) * step(x, 0.10) * step(abs(q.y - ht), 0.0035);
	float tip = step(abs(x), 0.003) * step(ht, q.y) * step(q.y, ht + 0.022);
	float rope = step(abs(x - 0.07), 0.0008) * step(ht - 0.05, q.y) * step(q.y, ht);
	return max(max(mast, jib), max(tip, rope));
}
void fragment() {
	vec3 d = normalize(dir);
	float y = max(d.y, 0.0);
	vec3 c = mix(g_fog.rgb, g_top.rgb, pow(smoothstep(0.0, 0.75, y), 0.55));
	float sd = max(dot(d, g_sun_dir), 0.0);
	c += g_sun_col.rgb * (pow(sd, 6.0) * 0.16 + pow(sd, 60.0) * 0.35) * (1.0 - g_night);
	c = mix(c, g_sun_col.rgb * 2.2, smoothstep(0.9985, 0.9991, sd) * (1.0 - g_night));
	float md = dot(d, -g_sun_dir);
	c = mix(c, vec3(0.93, 0.95, 1.0), smoothstep(0.9988, 0.9992, md) * g_night);
	if (d.y > 0.02) {
		vec2 p = d.xz / (d.y + 0.12) * 1.7 + TIME * 0.006;
		float cl = n(p) * 0.55 + n(p * 2.1 + 3.0) * 0.28 + n(p * 4.3) * 0.17;
		float m = smoothstep(0.52, 0.72, cl) * smoothstep(0.02, 0.22, d.y);
		vec3 cc = mix(mix(vec3(1.0), g_sun_col.rgb, 0.35), vec3(0.09, 0.11, 0.18), g_night);
		c = mix(c, cc * (0.86 + 0.14 * smoothstep(0.5, 0.9, cl)), m * 0.85);
		vec2 gg = d.xz / (d.y + 1.0) * 70.0;
		vec2 g = floor(gg);
		float st = step(0.955, h(g)) * smoothstep(0.16, 0.05, length(fract(gg) - 0.5)) * g_night * (1.0 - m);
		c += st * (0.5 + 0.5 * sin(TIME * 2.0 + h(g + 7.0) * 40.0));
	}
	float az = atan(d.z, d.x) / 6.28318 * 22.0;
	float id = floor(az);
	float cr = crane(vec2((fract(az) - 0.5) * 0.285, d.y), id) * step(0.35, h(vec2(id, 1.0)));
	float bl = step(0.0, d.y) * step(d.y, 0.02 + 0.05 * h(vec2(floor(az * 7.0), 2.0)));
	c = mix(c, mix(g_fog.rgb, g_top.rgb, 0.35) * 0.86, max(cr, bl * 0.75));
	ALBEDO = c;
}
