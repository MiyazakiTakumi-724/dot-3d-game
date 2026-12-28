extends GutTest
## 2026-12-29 に入れかえた6つの仕掛けを、大陸のエリアの中で動かして確かめる（FieldGimmicks）。
## 倒れる大木・跳ね台・重なる門・枯れ草の原・池の堤・逃げる小鬼。どれも、宝を出すことと、敵に効くことの両方。

const FieldScene := preload("res://scenes/field.tscn")

var f

func before_each():
	f = FieldScene.instantiate()
	add_child_autofree(f)

## area_id に入って、そこの kind の仕掛けを返す（敵は止めておく）。
func _enter(area_id: String, kind: Gimmick.Kind) -> Gimmick:
	var a: AreaDef = f.world.area(area_id)
	f.enter_area(area_id, a.exits[0].cells(a.size())[0])
	for g: Gimmick in f.area.gimmicks:
		if g.kind == kind:
			return g
	return null

func _step(seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		f.gims.step(f, 0.05)

## 地面の敵を1体、マス c に立たせる（いのちは多くして、倒れないように）。
func _foe(c: Vector2i) -> Enemy:
	for e: Enemy in f.enemies:
		if not e.walker.flying and not e.airborne() and not e.has_meta("used"):
			e.set_meta("used", true)
			e.walker.pos = HeightMap.cell_center(c)
			e.walker.height = f.map.get_height(c)
			e.walker.max_hp = 1000
			e.walker.hp = 1000
			return e
	return null

func _prize(g: Gimmick) -> int:
	for i in f.area.pickups.size():
		if f.area.pickups[i][0] == g.prize:
			return i
	return -1

func _center(c: Vector2i) -> Vector2:
	return HeightMap.cell_center(c)

# ---------------------------------------------------------------- 倒れる大木

func test_tree_cut_toward_the_ledge_becomes_a_bridge():
	var g := _enter("mt_4", Gimmick.Kind.TREE)
	f.run.inventory.equipment.gain("sword_1")
	var tree := g.trigger[0]
	f.player.mover.place(tree - g.dir)
	f.player.mover.facing = Vector2(g.dir)
	var foe := _foe(tree + g.dir * 2)
	assert_true(f.map.is_wall(tree))
	assert_true(f.swing_sword())
	assert_false(f.run.is_gimmick_open(g.id), "倒れおわるまでは、橋にならない")
	_step(TreeFall.FALL_TIME + 0.1)
	assert_true(f.run.is_gimmick_open(g.id))
	for i in g.cells.size():
		assert_eq(f.map.get_height(g.cells[i]), g.heights[i], "橋の高さ")
	assert_eq(foe.walker.hp, 1000 - TreeFall.damage(1000), "下にいた敵を押しつぶす")
	# 橋を歩いて、高台の宝まで行ける
	f.player.mover.place(tree)
	for i in 60:
		f.player.mover.move(Vector2(g.dir))
	assert_true(g.guard.has(f.player.mover.cell()) or f.player.mover.height >= g.heights[-1], "向こうの高台へ渡れる")

func test_tree_cut_the_wrong_way_grows_back():
	var g := _enter("mv_3", Gimmick.Kind.TREE)
	var tree := g.trigger[0]
	f.gims.cut(f, g, _center(tree + g.dir))
	_step(TreeFall.FALL_TIME + 0.2)
	assert_false(f.run.is_gimmick_open(g.id), "橋になる向きではない")
	assert_true(f.map.is_wall(tree))
	f.gims.cut(f, g, _center(tree - g.dir))
	_step(TreeFall.FALL_TIME + 0.2)
	assert_false(f.run.is_gimmick_open(g.id), "育つまでは切れない")
	_step(TreeFall.LIE_TIME + TreeFall.REGROW)
	f.gims.cut(f, g, _center(tree - g.dir))
	_step(TreeFall.FALL_TIME + 0.2)
	assert_true(f.run.is_gimmick_open(g.id), "また育ってから、正しい向きへ倒せる")

## 倒れる絵は1つ0.1秒ほどかかるので、切る前に、別のスレッドで作っておく（切ったとたんに画面が止まらないように）
func test_falling_tree_pictures_are_made_ahead():
	GimmickProps._cache.clear()
	var a: AreaDef = f.world.area("mt_4")
	f.enter_area("mt_4", a.exits[0].cells(a.size())[0])
	assert_eq(GimmickProps.slow_ones(Gimmick.Kind.TREE, false).size(), 3, "倒れる絵が3つ")
	for i in 4000:
		f._warm_pose()
		if GimmickProps.slow_ones(Gimmick.Kind.TREE, false).is_empty():
			break
		OS.delay_msec(2)
	assert_eq(GimmickProps.slow_ones(Gimmick.Kind.TREE, false), [])

func test_tree_bridge_stays_after_coming_back():
	var g := _enter("gr_8", Gimmick.Kind.TREE)
	assert_true(f.map.is_water(g.cells[0]))
	f.open_gimmick(g)
	f.enter_area("town", Continent.START_CELL)
	g = _enter("gr_8", Gimmick.Kind.TREE)
	for i in g.cells.size():
		assert_false(f.map.is_water(g.cells[i]), "川に橋がかかったまま")
		assert_eq(f.map.get_height(g.cells[i]), g.heights[i])
	assert_false(f.map.is_wall(g.trigger[0]), "切りかぶの上は歩ける")

# ---------------------------------------------------------------- 跳ね台

func test_ball_on_the_board_throws_the_cage():
	var g := _enter("hills", Gimmick.Kind.LAUNCH)
	var i := _prize(g)
	assert_true(f.pickup_sealed(i))
	f.ball.rules_ball.height = f.map.get_height(g.cells[0])
	f.ball.rules_ball.fall_levels = 1
	f._on_ball_landed(_center(g.cells[0]), 0)
	assert_false(f.run.is_gimmick_open(g.id), "1段の高さからでは、おりが少しはねるだけ")
	_step(0.6)
	f.ball.rules_ball.fall_levels = 2
	f._on_ball_landed(_center(g.cells[0]), 0)
	assert_true(f.run.is_gimmick_open(g.id))
	assert_true(f.pickup_sealed(i), "飛んでいる間は取れない")
	_step(LaunchBoard.FLY_TIME + 0.1)
	assert_false(f.pickup_sealed(i), "着いておりがこわれると取れる")
	assert_false(f._pickup_nodes[i].force_hidden)

func test_board_throws_an_enemy_every_time():
	var g := _enter("lv_1", Gimmick.Kind.LAUNCH)
	f.open_gimmick(g)
	f.ball.rules_ball.height = f.map.get_height(g.cells[0])
	f.ball.rules_ball.fall_levels = 3
	for turn in 2:
		var foe := _foe(g.cells[2])
		if foe == null:
			break
		f._on_ball_landed(_center(g.cells[0]), 0)
		assert_gt(foe.stunned, 0.0, "目を回す")
		_step(LaunchBoard.FLY_TIME / 2)
		assert_gt(foe.tossed, 8.0, "高く飛んでいる")
		_step(LaunchBoard.FLY_TIME / 2 + 0.1)
		assert_lte(foe.tossed, 0.0)
		assert_ne(foe.walker.cell(), g.cells[2], "飛んだ先に下りる")
		assert_false(f.map.is_wall(foe.walker.cell()))
		assert_lt(foe.walker.hp, 1000)
		foe.walker.pos = _center(g.cells[0] - g.dir * 6)

# ---------------------------------------------------------------- 重なる門

func test_arches_open_only_when_they_line_up():
	var g := _enter("mt_8", Gimmick.Kind.ARCH)
	var a := g.cells[0]
	var b := g.cells[1]
	var view := TwinArch.view_angle(_center(a), _center(b))
	f.camera.angle = view + PI / 2
	f.player.mover.place(a)
	_step(0.2)
	assert_eq(f.player.mover.cell(), a, "重なっていなければ、ただの門")
	f.camera.angle = view
	_step(0.1)
	assert_eq(f.player.mover.cell(), b, "重なる向きから見て入ると、もう片方から出る")
	assert_eq(f.player.mover.height, f.map.get_height(b))
	assert_true(f.run.is_gimmick_open(g.id))
	_step(0.5)
	assert_eq(f.player.mover.cell(), b, "出るまでは、すぐ戻されない")
	f.camera.angle = view + PI / 2
	f.player.mover.place(b + Vector2i(0, 1))
	_step(0.1)
	f.player.mover.place(b)
	_step(0.1)
	assert_eq(f.player.mover.cell(), a, "一度通れば、どの向きからでも通れる")

func test_river_arch_leads_across():
	var g := _enter("cs_8", Gimmick.Kind.ARCH)
	f.camera.angle = TwinArch.view_angle(_center(g.cells[0]), _center(g.cells[1]))
	f.player.mover.place(g.cells[1])
	_step(0.1)
	assert_eq(f.player.mover.cell(), g.cells[0], "向こうからも通れる")

# ---------------------------------------------------------------- 枯れ草の原

func test_fire_runs_through_the_grass_to_the_prize():
	var g := _enter("gr_3", Gimmick.Kind.GRASS)
	var i := _prize(g)
	f.player.mover.place(g.cells[0] - g.dir)
	var foe := _foe(g.cells[0] + g.dir)
	assert_true(f.pickup_sealed(i))
	f._burn_gimmicks(_center(g.cells[0]), 2.0)
	assert_false(f.run.is_gimmick_open(g.id), "風下の宝までは、まだ燃えていない")
	var hp: int = f.player.hp
	_step(2.0)
	assert_true(f.run.is_gimmick_open(g.id))
	assert_false(f.pickup_sealed(i))
	assert_lt(foe.walker.hp, 1000, "草の中の敵が燃える")
	assert_true(foe.walker.is_burning())
	assert_eq(f.player.hp, hp, "風上にいれば燃えない")

func test_the_hero_burns_downwind():
	var g := _enter("lv_6", Gimmick.Kind.GRASS)
	f.player.mover.place(g.cells[0] + g.dir * 2)
	var hp: int = f.player.hp
	f._burn_gimmicks(_center(g.cells[0]), 2.0)
	_step(1.0)
	assert_lt(f.player.hp, hp, "風下にいると、自分も燃える")

# ---------------------------------------------------------------- 池の堤

func test_bomb_breaks_the_dam_and_the_water_pushes():
	var g := _enter("cs_1", Gimmick.Kind.DAM)
	var i := _prize(g)
	var foe := _foe(g.trigger[0] + g.dir * 2)
	var before := foe.walker.pos
	assert_true(f.pickup_sealed(i))
	f.ball.rules_ball.fall_levels = 3
	f._on_ball_landed(_center(g.trigger[0]), 0)
	assert_false(f.run.is_gimmick_open(g.id), "鉄球では こわれない")
	f._bombs.append([_center(g.trigger[0] + g.dir), f.map.get_height(g.trigger[0]), 0.0, 10, 8])
	f._process(0.016)
	assert_true(f.run.is_gimmick_open(g.id))
	assert_false(f.pickup_sealed(i), "池の底の宝が取れる")
	_step(1.0)
	for k in 30:
		foe.walker.update_knock(0.05)
	assert_lt(foe.walker.hp, 1000)
	assert_gt((foe.walker.pos - before).dot(Vector2(g.dir)), 8.0, "水に押し流される")

# ---------------------------------------------------------------- 逃げる小鬼

func test_thief_drops_the_prize_where_it_is_caught():
	var g := _enter("gr_1", Gimmick.Kind.THIEF)
	var i := _prize(g)
	assert_true(f.pickup_sealed(i))
	var t: Thief = f.gims._thieves[g.id]["thief"]
	f.player.mover.place(g.cells[0] + Vector2i(2, 0))
	_step(1.0)
	assert_ne(t.cell(), g.cells[0], "近づくと逃げる")
	var at := t.cell()
	f.gims.on_shot(f, t.pos, 4.0)
	assert_false(f.run.is_gimmick_open(g.id), "矢と魔法はかわす")
	f.gims.on_ball(f, t.pos, t.height, 1)
	assert_true(f.run.is_gimmick_open(g.id), "鉄球を当てると つかまる")
	assert_false(f.pickup_sealed(i))
	assert_eq(f.gims.pickup_cell(f, i), at, "つかまえた所に宝を落とす")
	await wait_physics_frames(2)  # 小鬼の絵が本当に消えたあとも、エラーなく進む
	_step(0.2)
	# 落とした所で取れる
	f.player.mover.place(at)
	f._play_step()
	assert_true(not f._pickup_nodes.has(i) or f.chest_here() == i)

func test_thief_can_be_caught_by_hand_when_tired():
	var g := _enter("cs_1", Gimmick.Kind.THIEF)
	var t: Thief = f.gims._thieves[g.id]["thief"]
	t.state = Thief.State.PANT
	t._rest = 1.0
	f.player.mover.pos = t.pos + Vector2(8, 0)
	f.player.mover.height = t.height
	_step(0.05)
	assert_true(f.run.is_gimmick_open(g.id))

## どの小鬼も、歩くだけの主人公から逃げつづけて、出口や仕掛けのマスへは入らず、地図の外へ出ない
func test_thieves_keep_to_their_home():
	for id in ["gr_1", "cs_1", "lv_3", "mt_4"]:
		var g := _enter(id, Gimmick.Kind.THIEF)
		var t: Thief = f.gims._thieves[g.id]["thief"]
		var ran := false
		for i in 300:
			var from := t.pos + Vector2(30, 0).rotated(i * 0.11)
			t.update(0.05, from, t.height)
			ran = ran or t.cell() != g.cells[0]
			assert_false(f.map.is_wall(t.cell()) or f.map.is_water(t.cell()) or t.forbidden.has(t.cell()), "%s %s" % [id, t.cell()])
		assert_true(ran, "%s の小鬼は逃げる所がある" % id)

# ---------------------------------------------------------------- 共通

## 出て入り直しても、開いた仕掛けの宝は取れるまま、閉じた仕掛けは閉じたまま
func test_state_after_coming_back():
	for id in ["hills", "gr_3", "mv_4", "gr_1", "mt_8"]:
		var a: AreaDef = f.world.area(id)
		var at: Vector2i = a.exits[0].cells(a.size())[0]
		f.enter_area(id, at)
		var mine := []
		for g: Gimmick in a.gimmicks:
			if FieldGimmicks.handles(g.kind):
				mine.append(g)
				f.open_gimmick(g)
		f.enter_area("town", Continent.START_CELL)
		f.enter_area(id, at)
		for g: Gimmick in mine:
			var i := _prize(g)
			if i >= 0:
				assert_false(f.pickup_sealed(i), g.id)
				assert_eq(f.gims.pickup_cell(f, i), g.prize, "%s 取らずに出たら、もとの場所にある" % g.id)

## 死んでいる間は、水も火も小鬼も主人公に何もしない（止まらずに進むだけ）
func test_nothing_breaks_while_dying():
	var g := _enter("cs_1", Gimmick.Kind.DAM)
	f.open_gimmick(g)
	f.player.set_hp(0)
	f.area_state.on_player_died(false)
	_step(2.0)
	assert_true(f.gims._floods.is_empty())
