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
void fragment() {
	vec3 d = normalize(dir);
	float y = max(d.y, 0.0);
	vec3 c = mix(g_fog.rgb, g_top.rgb, pow(smoothstep(0.0, 0.75, y), 0.55));
	float sd = max(dot(d, g_sun_dir), 0.0);
	c += g_sun_col.rgb * (pow(sd, 6.0) * 0.16 + pow(sd, 60.0) * 0.35) * (1.0 - g_night);
	// Bei Wolken ist die Sonnenfarbe gedimmt: Scheibe verschwindet, Himmel zieht zu
	float gr = 1.0 - smoothstep(0.25, 0.95, g_sun_col.r);
	c = mix(c, g_sun_col.rgb * 2.2, smoothstep(0.9985, 0.9991, sd) * (1.0 - g_night) * (1.0 - smoothstep(0.0, 0.5, gr)));
	float md = dot(d, -g_sun_dir);
	c = mix(c, vec3(0.93, 0.95, 1.0), smoothstep(0.9988, 0.9992, md) * g_night);
	if (d.y > 0.02) {
		vec2 p = d.xz / (d.y + 0.12) * 1.7 + TIME * 0.006;
		float cl = n(p) * 0.55 + n(p * 2.1 + 3.0) * 0.28 + n(p * 4.3) * 0.17;
		float m = smoothstep(0.52 - 0.34 * gr, 0.72 - 0.2 * gr, cl) * smoothstep(0.02, 0.22, d.y);
		vec3 cc = mix(mix(vec3(1.0), g_sun_col.rgb, 0.35), vec3(0.09, 0.11, 0.18), g_night) * (1.0 - 0.45 * gr);
		c = mix(c, cc * (0.86 + 0.14 * smoothstep(0.5, 0.9, cl)), m * 0.85);
		vec2 gg = d.xz / (d.y + 1.0) * 70.0;
		vec2 g = floor(gg);
		float st = step(0.955, h(g)) * smoothstep(0.16, 0.05, length(fract(gg) - 0.5)) * g_night * (1.0 - m);
		c += st * (0.5 + 0.5 * sin(TIME * 2.0 + h(g + 7.0) * 40.0));
	}
	// Ferne Küste
	float az = atan(d.z, d.x) * 9.0; float k = 0.012 + 0.022 * n(vec2(az, 3.0)) + 0.010 * n(vec2(az * 4.0, 9.0));
	c = mix(c, mix(g_fog.rgb, g_top.rgb, 0.45) * 0.88, step(d.y, k) * smoothstep(0.35, 0.6, n(vec2(az * 0.35, 1.0))) * 0.7);
	c = mix(c, g_fog.rgb, step(d.y, 0.0));
	ALBEDO = c;
}
