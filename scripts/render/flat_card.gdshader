shader_type canvas_item;
// 平らなドット絵の板（2026-12-26）。
// 色は、昔の機械のように段になった少ない色にする。tint はブライトの色、lens はブライトの目の形。
uniform float tint = 0.0;
uniform float lens = 0.0;

void fragment() {
	vec4 c = COLOR;
	vec2 px = floor(UV * vec2(320.0, 180.0));
	c.rgb = floor(c.rgb * 15.0 + 0.5) / 15.0;
	float l = dot(c.rgb, vec3(0.32, 0.5, 0.18));
	l = floor(l * 7.0 + 0.5) / 7.0;
	vec3 violet = l < 0.5 ? mix(vec3(0.07, 0.04, 0.16), vec3(0.50, 0.33, 0.74), l * 2.0) : mix(vec3(0.50, 0.33, 0.74), vec3(0.96, 0.90, 1.0), l * 2.0 - 1.0);
	c.rgb = mix(c.rgb, violet, tint);
	if (lens > 0.0) {
		vec2 q = (floor(px * 0.5) * 2.0 - vec2(160.0, 90.0)) / vec2(178.0, 98.0);
		float lid = abs(q.y) - (1.0 - q.x * q.x) * mix(1.6, 1.0, lens);
		c.rgb = mix(c.rgb, vec3(0.05, 0.02, 0.12), step(0.0, lid));
		c.rgb = mix(c.rgb, vec3(0.45, 0.22, 0.75), step(-0.05, lid) * step(lid, 0.0));
	}
	COLOR = c;
}
