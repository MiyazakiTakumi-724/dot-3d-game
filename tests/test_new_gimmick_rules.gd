extends GutTest
## 新しい6つの仕掛けのルール（2026-12-29。同じ効果の仕掛けを消して入れかえた）：
## 倒れる大木・跳ね台・重なる門・枯れ草の原・池の堤・宝をかついで逃げる小鬼。

func _map(w := 14, h := 10, z := 2) -> HeightMap:
	var m := HeightMap.new(Vector2i(w, h))
	for y in h:
		for x in w:
			m.set_height(Vector2i(x, y), z)
	return m

func _at(x: int, y: int) -> Vector2:
	return HeightMap.cell_center(Vector2i(x, y))

# ---------------------------------------------------------------- データ

func test_data_has_direction_and_prize():
	var g := Gimmick.from_data(["a:0", "LAUNCH", [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)], [Vector2i(1, 1)], [], [], Vector2i(1, 0), Vector2i(6, 1)])
	assert_eq(g.kind, Gimmick.Kind.LAUNCH)
	assert_eq(g.dir, Vector2i(1, 0))
	assert_eq(g.prize, Vector2i(6, 1))
	assert_eq(Gimmick.from_data(["a:0", "CRACK", [Vector2i(1, 1)], [Vector2i(1, 1)]]).prize, Gimmick.NONE)

func test_same_effect_kinds_are_gone():
	for k in ["THORNS", "VINES", "BRITTLE", "LEVER", "SEESAW", "DRAIN"]:
		assert_false(Gimmick.Kind.has(k), k)
	for k in ["TREE", "LAUNCH", "ARCH", "GRASS", "DAM", "THIEF"]:
		assert_true(Gimmick.Kind.has(k), k)

# ---------------------------------------------------------------- 倒れる大木

func test_tree_falls_away_from_the_cutter():
	var t := _at(5, 5)
	assert_eq(TreeFall.dir_from(_at(4, 5), t), Vector2i.RIGHT)
	assert_eq(TreeFall.dir_from(_at(5, 6), t), Vector2i.UP)
	assert_eq(TreeFall.dir_from(_at(5, 4) + Vector2(5, 0), t), Vector2i.DOWN)
	assert_eq(TreeFall.dir_from(t, t), Vector2i.DOWN, "重なっていても向きは決まる")

func test_tree_lane_stops_at_walls_and_higher_ground():
	var m := _map()
	assert_eq(TreeFall.lane(m, Vector2i(5, 5), Vector2i.RIGHT), [Vector2i(6, 5), Vector2i(7, 5), Vector2i(8, 5)] as Array[Vector2i])
	m.set_height(Vector2i(7, 5), 3)
	assert_eq(TreeFall.lane(m, Vector2i(5, 5), Vector2i.RIGHT), [Vector2i(6, 5)] as Array[Vector2i], "高い所には倒れかからない")
	m.set_height(Vector2i(7, 5), 0)
	assert_eq(TreeFall.lane(m, Vector2i(5, 5), Vector2i.RIGHT).size(), 3, "低い所は押しつぶす")
	m.set_wall(Vector2i(5, 4), true)
	assert_true(TreeFall.lane(m, Vector2i(5, 5), Vector2i.UP).is_empty())

func test_tree_becomes_a_bridge_when_open():
	var m := _map()
	var g := Gimmick.from_data(["a:0", "TREE", [Vector2i(6, 5), Vector2i(7, 5)], [Vector2i(5, 5)], [4, 4], [Vector2i(8, 5)], Vector2i(1, 0)])
	m.set_height(Vector2i(5, 5), 4)
	g.close(m)
	assert_true(m.is_wall(Vector2i(5, 5)), "立っている木は通れない")
	assert_eq(m.get_height(Vector2i(6, 5)), 2)
	assert_true(g.by_sword(_at(4, 5), 4, Vector2.RIGHT, m))
	assert_false(g.by_sword(_at(5, 6), 2, Vector2.UP, m), "下からは切れない")
	assert_true(g.by_spin(_at(4, 5), 4, m))
	g.open(m)
	assert_false(m.is_wall(Vector2i(5, 5)), "切りかぶの上は歩ける")
	assert_eq(m.get_height(Vector2i(6, 5)), 4)
	assert_eq(m.get_height(Vector2i(7, 5)), 4)

func test_tree_over_a_river():
	var m := _map()
	for x in [6, 7]:
		m.set_water(Vector2i(x, 5), true)
	var g := Gimmick.from_data(["a:0", "TREE", [Vector2i(6, 5), Vector2i(7, 5)], [Vector2i(8, 5)], [3, 3], [], Vector2i(-1, 0)])
	g.close(m)
	assert_true(m.is_water(Vector2i(6, 5)), "閉じている間は川のまま")
	g.open(m)
	assert_false(m.is_water(Vector2i(6, 5)))
	assert_eq(m.get_height(Vector2i(6, 5)), 3)

# ---------------------------------------------------------------- 跳ね台

func _launch() -> Gimmick:
	return Gimmick.from_data(["a:0", "LAUNCH", [Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4)], [Vector2i(3, 4)], [], [], Vector2i(1, 0), Vector2i(8, 4)])

func test_launch_needs_a_drop_of_two_levels():
	var g := _launch()
	assert_false(g.by_ball(_at(3, 4), 0))
	assert_false(g.by_ball(_at(3, 4), 1), "低い所からでは、おりが少し跳ねるだけ")
	assert_true(g.by_ball(_at(3, 4), 2))
	assert_false(g.by_ball(_at(5, 4), 3), "おりの上に落としても開かない")
	assert_true(LaunchBoard.on_board(g, _at(3, 4)))
	assert_false(LaunchBoard.on_board(g, _at(5, 4)))

func test_launch_board_blocks():
	var m := _map()
	var g := _launch()
	g.close(m)
	assert_false(m.is_wall(Vector2i(3, 4)), "手前の板には乗れる")
	assert_true(m.is_wall(Vector2i(4, 4)), "支点")
	assert_true(m.is_wall(Vector2i(5, 4)), "おり")
	g.open(m)
	assert_true(m.is_wall(Vector2i(4, 4)))
	assert_false(m.is_wall(Vector2i(5, 4)), "おりが飛んだあとは、敵が乗る")

func test_higher_drop_flies_farther():
	assert_gt(LaunchBoard.cells_for(3), LaunchBoard.cells_for(2))
	assert_gt(LaunchBoard.hop_px(2), LaunchBoard.hop_px(0))
	assert_gt(LaunchBoard.damage(100, 3), LaunchBoard.damage(100, 1))
	assert_lt(LaunchBoard.damage(100, 3, true), LaunchBoard.damage(100, 1), "ボスには少しだけ")

func test_landing_flies_over_walls_but_not_out_of_the_map():
	var m := _map()
	assert_eq(LaunchBoard.landing(m, Vector2i(5, 4), Vector2i.RIGHT, 4, 2), Vector2i(9, 4))
	m.set_wall(Vector2i(9, 4), true)
	assert_eq(LaunchBoard.landing(m, Vector2i(5, 4), Vector2i.RIGHT, 4, 2), Vector2i(8, 4), "壁の中には下りない")
	m.set_wall(Vector2i(9, 4), false)
	m.set_wall(Vector2i(7, 4), true)
	assert_eq(LaunchBoard.landing(m, Vector2i(5, 4), Vector2i.RIGHT, 4, 2), Vector2i(9, 4), "間の壁は飛びこえる")
	assert_eq(LaunchBoard.landing(m, Vector2i(12, 4), Vector2i.RIGHT, 4, 2), Vector2i(13, 4))
	m.set_pit(Vector2i(9, 4), true)
	assert_eq(LaunchBoard.landing(m, Vector2i(5, 4), Vector2i.RIGHT, 4, 2), Vector2i(9, 4), "奈落へは落とせる")

# ---------------------------------------------------------------- 重なる門

func test_arches_link_when_they_line_up_on_screen():
	var a := _at(2, 8)
	var b := _at(10, 2)
	var v := TwinArch.view_angle(a, b)
	assert_true(TwinArch.linked(v, a, b))
	assert_true(TwinArch.linked(v + PI, a, b), "反対がわから見ても重なる")
	assert_true(TwinArch.linked(v + deg_to_rad(5.0), a, b), "少しずれていても よい")
	assert_false(TwinArch.linked(v + deg_to_rad(20.0), a, b))
	assert_false(TwinArch.linked(v + PI / 2, a, b))
	assert_gt(TwinArch.glow(v + deg_to_rad(12.0), a, b), TwinArch.glow(v + deg_to_rad(40.0), a, b), "近づくほど明るい")

func test_arch_does_not_change_the_map():
	var m := _map()
	var g := Gimmick.from_data(["a:0", "ARCH", [Vector2i(2, 2), Vector2i(8, 8)], [Vector2i(2, 2), Vector2i(8, 8)], [], [Vector2i(8, 8)]])
	g.close(m)
	assert_false(m.is_wall(Vector2i(2, 2)))
	assert_eq(g.other(Vector2i(2, 2)), Vector2i(8, 8))
	assert_eq(g.other(Vector2i(8, 8)), Vector2i(2, 2))
	assert_eq(g.other(Vector2i(5, 5)), Gimmick.NONE)

# ---------------------------------------------------------------- 枯れ草の原

func _grass() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in 3:
		for x in 5:
			out.append(Vector2i(x + 2, y + 2))
	return out

func test_fire_runs_downwind_and_not_upwind():
	var f := GrassFire.new(_grass(), Vector2i.RIGHT)
	assert_true(f.ignite(Vector2i(4, 3)))
	assert_false(f.ignite(Vector2i(4, 3)), "燃えている所には付かない")
	assert_false(f.ignite(Vector2i(9, 9)), "草のない所には付かない")
	for i in 60:
		f.update(0.05)
	assert_true(f.burnt(Vector2i(6, 3)), "風下へ")
	assert_true(f.burnt(Vector2i(5, 2)), "横へも少し")
	assert_false(f.burnt(Vector2i(3, 3)), "風上へは燃えない")

func test_fire_moves_faster_downwind():
	var f := GrassFire.new(_grass(), Vector2i.RIGHT)
	f.ignite(Vector2i(3, 3))
	var t := 0.0
	var at := {}
	while t < 4.0:
		f.update(0.02)
		t += 0.02
		for c in [Vector2i(4, 3), Vector2i(3, 2)]:
			if not at.has(c) and (f.burning(c) or f.burnt(c)):
				at[c] = t
	assert_lt(at[Vector2i(4, 3)], at[Vector2i(3, 2)])

func test_grass_grows_back():
	var f := GrassFire.new(_grass(), Vector2i.RIGHT)
	f.ignite(Vector2i(2, 3))
	for i in 100:
		f.update(0.05)
	assert_false(f.any_burning())
	assert_true(f.burnt(Vector2i(6, 3)))
	for i in ceili(GrassFire.REGROW / 0.5) + 1:
		f.update(0.5)
	assert_false(f.burnt(Vector2i(6, 3)), "しばらくすると、また生える")

func test_fire_magic_lights_the_cells_it_touches():
	var f := GrassFire.new(_grass(), Vector2i.RIGHT)
	assert_true(f.touching(_at(2, 2), 4.0).has(Vector2i(2, 2)))
	assert_true(f.touching(_at(9, 9), 4.0).is_empty())

# ---------------------------------------------------------------- 池の堤

func test_flood_runs_ahead_and_spreads():
	var m := _map()
	var tank: Array[Vector2i] = [Vector2i(2, 4), Vector2i(3, 4), Vector2i(2, 5), Vector2i(3, 5)]
	var wet := Flood.path(m, tank, Vector2i.RIGHT)
	assert_true(wet.has(Vector2i(4, 4)))
	assert_true(wet.has(Vector2i(3 + Flood.LENGTH, 4)))
	assert_false(wet.has(Vector2i(1, 4)), "うしろへは流れない")
	assert_false(wet.has(Vector2i(4 + Flood.LENGTH, 4)))
	assert_lt(wet[Vector2i(4, 4)], wet[Vector2i(6, 4)], "近い所から順に")
	assert_true(wet.has(Vector2i(8, 3)) and wet.has(Vector2i(8, 6)), "先へ行くほど広がる")

func test_flood_goes_down_not_up():
	var m := _map()
	var tank: Array[Vector2i] = [Vector2i(2, 4)]
	for y in 10:
		m.set_height(Vector2i(6, y), 3)
	var wet := Flood.path(m, tank, Vector2i.RIGHT)
	assert_true(wet.has(Vector2i(5, 4)))
	assert_false(wet.has(Vector2i(6, 4)), "1段でも高い所へは流れない")
	for y in 10:
		m.set_height(Vector2i(6, y), 0)
		m.set_height(Vector2i(7, y), 0)
	assert_true(Flood.path(m, tank, Vector2i.RIGHT).has(Vector2i(7, 4)), "低い方へは流れ落ちる")

func test_dam_opens_only_with_a_bomb():
	var m := _map()
	var g := Gimmick.from_data(["a:0", "DAM", [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)], [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)], [], [], Vector2i(0, 1), Vector2i(4, 4)])
	g.close(m)
	assert_true(m.is_wall(Vector2i(4, 4)))
	assert_false(g.by_ball(_at(4, 4), 3))
	assert_false(g.by_sword(_at(2, 3), 2, Vector2.RIGHT, m))
	assert_true(g.by_bomb(_at(5, 4), 20.0))
	g.open(m)
	assert_false(m.is_wall(Vector2i(4, 4)))

# ---------------------------------------------------------------- 逃げる小鬼

func _run_thief(t: Thief, hero: Vector2, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		t.update(0.05, hero, 2)

func test_thief_runs_away_when_the_hero_comes_close():
	var m := _map(24, 24)
	var t := Thief.new(m, Vector2i(12, 12))
	_run_thief(t, _at(2, 2), 2.0)
	assert_eq(t.cell(), Vector2i(12, 12), "遠ければ逃げない")
	var hero := _at(10, 12)
	var before := t.pos.distance_to(hero)
	_run_thief(t, hero, 1.2)
	assert_gt(t.pos.distance_to(hero), before + 24.0)
	assert_true(maxi(absi(t.cell().x - 12), absi(t.cell().y - 12)) <= Thief.RANGE, "巣から遠くへは行かない")

func test_thief_gets_tired():
	var m := _map(24, 24)
	var t := Thief.new(m, Vector2i(12, 12))
	var rested := false
	for i in 200:
		t.update(0.05, t.pos + Vector2(-20, 0), 2)
		rested = rested or t.state == Thief.State.PANT
	assert_true(rested, "走りつづけると、息が切れて止まる")

func test_thief_only_uses_one_level_steps():
	var m := _map(24, 24)
	for y in 24:
		m.set_height(Vector2i(14, y), 4)
		m.set_height(Vector2i(9, y), 0)
	var t := Thief.new(m, Vector2i(12, 12))
	for i in 400:
		t.update(0.05, t.pos + Vector2(12, 12).rotated(i * 0.05), 2)
		assert_true(t.cell().x > 9 and t.cell().x < 14, "2段の崖は、上にも下にも逃げられない")
		assert_eq(t.height, m.get_height(t.cell()))

func test_thief_is_caught_by_touch_ball_and_sword():
	var m := _map()
	var t := Thief.new(m, Vector2i(5, 5))
	assert_false(t.touched(_at(3, 5), 2))
	assert_true(t.touched(_at(5, 5) + Vector2(6, 0), 2))
	assert_false(t.touched(_at(5, 5) + Vector2(6, 0), 3), "高さが違うと つかめない")
	assert_true(t.hit_by_ball(_at(5, 5) + Vector2(8, 0), 2, IronBall.HIT_RADIUS))
	assert_false(t.hit_by_ball(_at(8, 5), 2, IronBall.HIT_RADIUS))
	t.catch_it()
	assert_eq(t.state, Thief.State.CAUGHT)
	var at := t.pos
	_run_thief(t, at + Vector2(10, 0), 1.0)
	assert_eq(t.pos, at)
