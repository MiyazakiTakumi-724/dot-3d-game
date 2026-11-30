extends GutTest
## 敵とボスの色の合図（2026-11-29、桜井さんの原則 #132 色による区分）。

func test_windup_blinks_red_and_is_never_the_hurt_white():
	for i in 20:
		var c := Tint.windup(i * 0.03)
		assert_gt(c.r, c.g + 0.4, "構えは赤い")
		assert_lt(c.g, 1.0, "白（当たった光）にはならない")
	assert_ne(Tint.windup(0.0), Tint.windup(1.0 / Tint.BLINK_HZ * 0.5), "点滅する")

## 当たった光は、色を明るくするのでなく白へ寄せる（StackSprite.white_flash・flash.gdshader）。赤い敵でも白く見える
func test_hurt_flash_is_strong_then_fades():
	assert_eq(Tint.hurt_flash(0.0), 0.0)
	assert_gt(Tint.hurt_flash(0.25), Tint.hurt_flash(0.05), "はじめが強い")
	assert_gt(Tint.hurt_flash(0.01), 0.4)
	assert_lte(Tint.hurt_flash(1.0), 1.0)

func test_flash_adds_material_only_when_used():
	var s: StackSprite = autofree(StackSprite.new())
	assert_null(s.material, "光らせるまでは材質なし（地形などは今のまま）")
	s.white_flash = 0.8
	assert_not_null(s.material)
	assert_eq((s.material as ShaderMaterial).get_shader_parameter("flash"), 0.8)
	s.white_flash = 0.0
	assert_eq((s.material as ShaderMaterial).get_shader_parameter("flash"), 0.0)
