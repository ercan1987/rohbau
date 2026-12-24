shader_type canvas_item;
// Unschärfe oben und unten: Dadurch wirkt die Stadt klein wie ein Modell
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float power = 1.0;
void fragment() {
	float d = max(0.0, abs(SCREEN_UV.y - 0.47) - 0.24) / 0.28;
	float r = d * d * 0.0065 * power;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	if (r > 0.0004) {
		vec2 a = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) * r;
		for (int i = 0; i < 10; i++) { float t = float(i) * 2.4; c += texture(screen, SCREEN_UV + vec2(cos(t), sin(t)) * a * sqrt(float(i + 1) / 10.0) * 1.4).rgb; }
		c /= 11.0;
	}
	float v = length((SCREEN_UV - 0.5) * vec2(1.0, 0.85));
	COLOR = vec4(c * (1.0 - smoothstep(0.42, 0.85, v) * 0.35), 1.0);
}
