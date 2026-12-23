shader_type canvas_item;
// 攻撃の構え（白）や被弾（赤）を元の色に関わらずはっきり光らせる。
// COLOR には、もう絵の色がかかっている（もう一度 texture をかけると、光ったあとずっと暗くなる。2026-12-24 に直した）。
// flash の分だけ flash_color へ寄せる。足元の影（半透明）は色を変えない。
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color = vec3(1.0, 1.0, 1.0);

void fragment() {
	vec4 c = COLOR;
	if (c.a > 0.6) {
		c.rgb = mix(c.rgb, flash_color, flash);
	}
	COLOR = c;
}
