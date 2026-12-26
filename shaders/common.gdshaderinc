global uniform vec4 g_amb : source_color;
global uniform vec4 g_fog : source_color;
global uniform vec4 g_top : source_color;
global uniform vec4 g_sun_col : source_color;
global uniform vec3 g_sun_dir;
global uniform float g_far;
global uniform float g_head;
global uniform float g_night;
const vec3 LAMP = vec3(1.0, 0.70, 0.42);
vec3 ambient(float sky, float blk, float ao, vec3 n) {
	sky = clamp(sky, 0.0, 1.0); blk = clamp(blk, 0.0, 1.0); ao = clamp(ao, 0.0, 1.0);
	float s = pow(sky, 1.8);
	float up = 0.84 + 0.16 * n.y + 0.07 * n.x - 0.03 * n.z;
	vec3 l = g_amb.rgb * s * up + LAMP * pow(blk, 1.6) * 1.35 * (1.0 - 0.8 * s * (1.0 - g_night)) + vec3(0.024, 0.026, 0.038);
	return l * mix(0.40, 1.0, ao);
}
// Taschenlampe: Kegel in Blickrichtung
vec3 head(vec3 v, vec3 n_view) {
	float d = length(v);
	float c = dot(v / d, vec3(0.0, -0.06, -1.0));
	float k = smoothstep(0.62, 0.98, c) * 0.85 + smoothstep(0.2, 0.9, c) * 0.15;
	return vec3(1.0, 0.93, 0.8) * g_head * k * exp(-d * 0.11) * (0.35 + 0.65 * clamp(dot(n_view, -v / d), 0.0, 1.0));
}
// Dunst: nah klar, die Skyline verschwimmt erst weit hinten
float fogf(vec3 view_pos) { float d = length(view_pos) / g_far; return clamp(1.0 - exp(-d * d * 2.6), 0.0, 1.0); }
float hs(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
// Einfacher Himmel für Spiegelungen
vec3 himmel(vec3 r) {
	float y = max(r.y, 0.0);
	vec3 c = mix(g_fog.rgb, g_top.rgb, pow(smoothstep(0.0, 0.75, y), 0.6));
	float a = atan(r.z, r.x) * 9.0; float st = 0.06 + 0.16 * fract(sin(floor(a) * 91.7) * 437.5);
	c = mix(c, mix(g_fog.rgb, g_top.rgb, 0.5) * 0.62, step(r.y, st) * step(-0.25, r.y));
	float s = max(dot(r, g_sun_dir), 0.0);
	return c + g_sun_col.rgb * (pow(s, 90.0) * 1.6 + pow(s, 8.0) * 0.25) * (1.0 - g_night);
}
