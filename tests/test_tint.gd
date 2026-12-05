extends GutTest
## 敵とボスの色の合図（桜井さんの原則 #132 色による区分）。
## 攻撃をためている間は白く点滅し、ダメージを受けたときは赤く光る。

func test_windup_blinks_white_and_hurt_color_is_red():
	for i in 20:
		var c := Tint.windup(i * 0.03)
		assert_almost_eq(c.r, c.g, 0.01, "構えの輝きは白")
		assert_almost_eq(c.g, c.b, 0.01, "構えの輝きは白")
		assert_gt(c.r, 1.0)
	assert_ne(Tint.windup(0.0), Tint.windup(1.0 / Tint.BLINK_HZ * 0.5), "点滅する")
	assert_ne(Tint.windup_flash(0.0), Tint.windup_flash(1.0 / Tint.BLINK_HZ * 0.5), "白い光の強さも点滅する")
	assert_gt(Tint.HURT_COLOR.r, Tint.HURT_COLOR.g + 0.5, "被弾色は赤")
	assert_gt(Tint.HURT_COLOR.r, Tint.HURT_COLOR.b + 0.5, "被弾色は赤")

## 被弾時は元の色に関わらず赤へ寄せ、弱くなって消える。
func test_hurt_flash_is_strong_then_fades():
	assert_eq(Tint.hurt_flash(0.0), 0.0)
	assert_gt(Tint.hurt_flash(0.25), Tint.hurt_flash(0.05), "はじめが強い")
	assert_gt(Tint.hurt_flash(0.01), 0.4)
	assert_lte(Tint.hurt_flash(1.0), 1.0)

func test_flash_adds_material_only_when_used_and_sets_color():
	var s: StackSprite = autofree(StackSprite.new())
	assert_null(s.material, "光らせるまでは材質なし（地形などは今のまま）")
	s.white_flash = 0.8
	assert_not_null(s.material)
	var sm := s.material as ShaderMaterial
	assert_eq(sm.get_shader_parameter("flash"), 0.8)
	assert_eq(sm.get_shader_parameter("flash_color"), Vector3(1.0, 1.0, 1.0))
	s.flash_color = Tint.HURT_COLOR
	assert_eq(sm.get_shader_parameter("flash_color"), Vector3(Tint.HURT_COLOR.r, Tint.HURT_COLOR.g, Tint.HURT_COLOR.b))
	s.white_flash = 0.0
	assert_eq(sm.get_shader_parameter("flash"), 0.0)

## 敵・ボス・擬態箱で、攻撃の構えは白・被弾は赤になることを確かめる。
func test_enemy_and_boss_flash_white_on_attack_and_red_on_hurt():
	var m := HeightMap.new(Vector2i(10, 10))
	for y in 10:
		for x in 10:
			m.set_height(Vector2i(x, y), 1)
	var cam: StackCamera = autofree(StackCamera.new())
	var p: Player = autofree(Player.new())
	p.setup(m, MovementRules.new(), Vector2i(2, 2), cam)

	var e: Enemy = autofree(Enemy.new())
	e.setup(m, Vector2i(4, 2), Vector2.LEFT, p, cam, EnemyKind.Kind.MELEE)
	e._hit_flash = 0.15
	e._tint()
	assert_gt(e.white_flash, 0.0)
	assert_eq(e.flash_color, Color.WHITE, "攻撃の構え・発射時は白く光る")

	e._hit_flash = 0.0
	e.flash()
	e._tint()
	assert_gt(e.white_flash, 0.0)
	assert_eq(e.flash_color, Tint.HURT_COLOR, "ダメージを受けたときは赤く光る")

	var d: BossDecoy = autofree(BossDecoy.new())
	d.setup(m, Vector2i(5, 5), cam)
	d.flash()
	d._process(0.01)
	assert_gt(d.white_flash, 0.0)
	assert_eq(d.flash_color, Tint.HURT_COLOR, "擬態箱の被弾も赤く光る")

	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("mt_5", f.world.area("mt_5").bosses[0][0])
	var b: Boss = f.bosses[0]
	b._wind = 0.5
	b._look()
	assert_gt(b.white_flash, 0.0)
	assert_eq(b.flash_color, Color.WHITE, "ボスの攻撃予兆は白く光る")
	b.flash()
	b._look()
	assert_gt(b.white_flash, 0.0)
	assert_eq(b.flash_color, Tint.HURT_COLOR, "ボスの被弾は赤く光る")
