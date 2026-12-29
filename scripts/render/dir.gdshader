shader_type canvas_item;
// 向きごとの絵（DirSheet）。絵の1点は色の番号で、色は palette から取る。0 番は何もない。
// 同じ絵（StackSprite）が影や体力のバーも描くので、番号の絵（大きさが sheet と同じ）のときだけ読みかえる。
// flash の分だけ flash_color へ寄せる（構えの白・被弾の赤。flash.gdshader と同じ）。
uniform sampler2D palette : filter_nearest, repeat_disable;
uniform vec2 sheet;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color = vec3(1.0, 1.0, 1.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = COLOR;
	if (textureSize(TEXTURE, 0) == ivec2(sheet)) {
		int i = int(texture(TEXTURE, UV).r * 255.0 + 0.5);
		if (tint.a > 2.0) {
			// 形だけを1色でぬる（二つ名の魔物のまわりの光。StackSprite.glow_rim）
			c = vec4(tint.rgb, i > 0 ? 1.0 : 0.0);
		} else {
			c = texelFetch(palette, ivec2(i, 0), 0) * tint;
		}
	}
	if (c.a > 0.6 && tint.a <= 2.0) {
		// ふちや目の暗い線は、光っている間も残す（姿が白いかたまりにならない）
		float line = 1.0 - smoothstep(0.12, 0.34, max(c.r, max(c.g, c.b)));
		c.rgb = mix(c.rgb, flash_color, flash * mix(1.0, 0.3, line));
	}
	COLOR = c;
}
