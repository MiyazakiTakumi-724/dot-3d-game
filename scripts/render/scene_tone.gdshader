// イベントシーンの色あい（2026-12-22）。昔の記憶はセピア色に、ふちを暗くする。
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint = vec3(1.0, 0.86, 0.66);
uniform float vignette : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, g * tint * 1.4, amount) * (1.0 + 0.15 * amount);
	float d = length((SCREEN_UV - vec2(0.5)) * vec2(1.15, 1.25));
	float v = floor(smoothstep(0.45, 0.85, d) * 6.0) / 6.0;
	COLOR = vec4(c * (1.0 - v * vignette), 1.0);
}
