extends GutTest
## 前からある仕掛け（ひびの岩・的と橋・押し板・水晶・支柱・石像）のルール。
## 2026-12-29 に入れかえた6つは test_new_gimmick_rules.gd と test_field_gimmicks.gd。

func _map() -> HeightMap:
	var m := HeightMap.new(Vector2i(8, 8))
	for y in 8:
		for x in 8:
			m.set_height(Vector2i(x, y), 1)
	return m

func _g(kind: Gimmick.Kind, cells: Array, trigger: Array = []) -> Gimmick:
	return Gimmick.make("g1", kind, cells, trigger if not trigger.is_empty() else cells)

func test_from_data_reads_kind_and_cells():
	var g := Gimmick.from_data(["mt_1:0", "TARGET", [Vector2i(3, 1), Vector2i(3, 2)], [Vector2i(5, 1)]])
	assert_eq(g.id, "mt_1:0")
	assert_eq(g.kind, Gimmick.Kind.TARGET)
	assert_eq(g.cells, [Vector2i(3, 1), Vector2i(3, 2)])
	assert_eq(g.trigger, [Vector2i(5, 1)])

func test_closed_crack_and_dam_block_the_cells():
	for k in [Gimmick.Kind.CRACK, Gimmick.Kind.DAM]:
		var m := _map()
		var g := _g(k, [Vector2i(2, 2)])
		g.close(m)
		assert_true(m.is_wall(Vector2i(2, 2)), str(k))
		g.open(m)
		assert_false(m.is_wall(Vector2i(2, 2)), str(k))

func test_target_bridge_is_water_until_opened():
	var m := _map()
	var g := _g(Gimmick.Kind.TARGET, [Vector2i(3, 3), Vector2i(3, 4)], [Vector2i(6, 3)])
	g.close(m)
	assert_true(m.is_water(Vector2i(3, 3)))
	g.open(m)
	assert_false(m.is_water(Vector2i(3, 3)))
	assert_false(m.is_water(Vector2i(3, 4)))

func test_ball_can_be_dropped_on_a_crack_but_not_on_a_dam():
	var m := _map()
	_g(Gimmick.Kind.CRACK, [Vector2i(2, 2)]).close(m)
	_g(Gimmick.Kind.DAM, [Vector2i(4, 2)]).close(m)
	assert_true(IronBall.can_drop_at(HeightMap.cell_center(Vector2i(2, 2)), m, 2))
	assert_false(IronBall.can_drop_at(HeightMap.cell_center(Vector2i(4, 2)), m, 2))

func test_crack_breaks_only_when_dropped_from_above():
	var g := _g(Gimmick.Kind.CRACK, [Vector2i(2, 2)])
	var p := HeightMap.cell_center(Vector2i(2, 2))
	assert_true(g.by_ball(p, 1))
	assert_false(g.by_ball(p, 0))
	assert_false(g.by_ball(HeightMap.cell_center(Vector2i(5, 5)), 3))

func test_other_kinds_ignore_the_ball():
	var g := _g(Gimmick.Kind.DAM, [Vector2i(2, 2)])
	assert_false(g.by_ball(HeightMap.cell_center(Vector2i(2, 2)), 2))

func test_target_opens_when_an_arrow_lands_on_it():
	var g := _g(Gimmick.Kind.TARGET, [Vector2i(3, 3)], [Vector2i(6, 3)])
	assert_true(g.by_arrow(HeightMap.cell_center(Vector2i(6, 3)) + Vector2(5, 0)))
	assert_false(g.by_arrow(HeightMap.cell_center(Vector2i(3, 3))))

# ---- 2026-11-26（3回目の直し）：仕掛けの種類を増やした

func test_new_kinds_from_data():
	var g := Gimmick.from_data(["cs_1:1", "CRYSTAL", [Vector2i(3, 4), Vector2i(3, 3)], [Vector2i(5, 4)], [2, 3]])
	assert_eq(g.kind, Gimmick.Kind.CRYSTAL)
	assert_eq(g.heights, [2, 3])
	assert_eq(Gimmick.from_data(["x:0", "PLATE", [Vector2i(1, 1)], [Vector2i(2, 2)]]).heights, [])

## 押し板：鉄球を板の上に置く（落とす高さは問わない）と、鉄格子が上がる
func test_plate_opens_bars_when_the_ball_rests_on_it():
	var m := _map()
	var g := _g(Gimmick.Kind.PLATE, [Vector2i(2, 2)], [Vector2i(5, 5)])
	g.close(m)
	assert_true(m.is_wall(Vector2i(2, 2)), "鉄格子")
	assert_eq(m.get_blocker(Vector2i(2, 2)), HeightMap.Blocker.BARS)
	assert_false(m.is_wall(Vector2i(5, 5)), "板の上は歩ける")
	assert_true(g.by_ball(HeightMap.cell_center(Vector2i(5, 5)), 0))
	assert_false(g.by_ball(HeightMap.cell_center(Vector2i(5, 5)) + Vector2(12, 0), 0), "板の外")
	assert_false(g.by_ball(HeightMap.cell_center(Vector2i(2, 2)), 2), "鉄格子に落としても開かない")
	g.open(m)
	assert_false(m.is_wall(Vector2i(2, 2)))

## 魔法の水晶：魔法を当てると、足場（cells）が heights の高さまでせり上がる
func test_crystal_raises_steps_when_hit_by_magic():
	var m := _map()
	var g := Gimmick.make("g1", Gimmick.Kind.CRYSTAL, [Vector2i(3, 3), Vector2i(3, 2)], [Vector2i(6, 6)], [2, 3])
	g.close(m)
	assert_eq(m.get_height(Vector2i(3, 3)), 1, "閉じている間は低いまま")
	assert_false(m.is_wall(Vector2i(3, 3)))
	assert_true(g.by_magic(HeightMap.cell_center(Vector2i(6, 6)) + Vector2(8, 0), 4.0))
	assert_false(g.by_magic(HeightMap.cell_center(Vector2i(1, 1)), 4.0))
	g.open(m)
	assert_eq(m.get_height(Vector2i(3, 3)), 2)
	assert_eq(m.get_height(Vector2i(3, 2)), 3)
	g.open(m)
	assert_eq(m.get_height(Vector2i(3, 2)), 3, "2回開けても同じ高さ")

## PILLAR：支柱を爆弾か鉄球で砕くと、高台（cells）が崩れて低い高さに落ちる
func test_pillar_collapses_elevated_ledge():
	var m := _map()
	m.set_height(Vector2i(4, 2), 4)
	m.set_height(Vector2i(4, 3), 4)
	var g := Gimmick.make("g_pillar", Gimmick.Kind.PILLAR, [Vector2i(4, 2), Vector2i(4, 3)], [Vector2i(3, 2)], [1, 1])
	g.close(m)
	assert_eq(m.get_blocker(Vector2i(3, 2)), HeightMap.Blocker.PILLAR)
	assert_true(g.by_bomb(HeightMap.cell_center(Vector2i(3, 2)), 12.0))
	assert_true(g.by_ball(HeightMap.cell_center(Vector2i(3, 2)), 0))
	g.open(m)
	assert_eq(m.get_blocker(Vector2i(3, 2)), HeightMap.Blocker.NONE)
	assert_eq(m.get_height(Vector2i(4, 2)), 1)
	assert_eq(m.get_height(Vector2i(4, 3)), 1)

## GAZE：視線の石像はどの武器でも反応し、開くと遮蔽が消える（正面カメラ制限は Field 側で判定）
func test_gaze_statue_blocks_and_opens():
	var m := _map()
	var g := Gimmick.make("g_gaze", Gimmick.Kind.GAZE, [Vector2i(5, 2)], [Vector2i(4, 2)], [0, 1])
	g.close(m)
	assert_eq(m.get_blocker(Vector2i(4, 2)), HeightMap.Blocker.GAZE)
	assert_eq(m.get_blocker(Vector2i(5, 2)), HeightMap.Blocker.BARS)
	assert_almost_eq(Gimmick.gaze_view_angle(g), 0.0, 0.01)
	assert_true(g.by_sword(HeightMap.cell_center(Vector2i(3, 2)), 1, Vector2.RIGHT, m))
	assert_true(g.by_arrow(HeightMap.cell_center(Vector2i(4, 2))))
	g.open(m)
	assert_eq(m.get_blocker(Vector2i(4, 2)), HeightMap.Blocker.NONE)
	assert_eq(m.get_blocker(Vector2i(5, 2)), HeightMap.Blocker.NONE)

## 爆弾で開くのは、堤・支柱・石像だけ（ひびの岩は鉄球。爆弾は field が鉄球として扱う）
func test_bomb_opens_only_some_kinds():
	var p := HeightMap.cell_center(Vector2i(2, 2))
	for k in Gimmick.Kind.values():
		var g := _g(k, [Vector2i(2, 2)])
		assert_eq(g.by_bomb(p, 20.0), k in [Gimmick.Kind.DAM, Gimmick.Kind.PILLAR, Gimmick.Kind.GAZE], Gimmick.Kind.keys()[k])

## 大陸の仕掛けは、どの種類も、閉じて開けると道や宝がふさがったままにならない
func test_closing_and_opening_every_gimmick_in_the_world():
	var w := Continent.build()
	for id in w.ids():
		var a := w.area(id)
		var m: HeightMap = Continent.load_map(a)[0]
		for g in a.gimmicks:
			g.close(m)
			g.open(m)
			for i in g.cells.size():
				if g.kind == Gimmick.Kind.LAUNCH and i == 1:
					assert_true(m.is_wall(g.cells[i]), "%s 支点は残る" % g.id)
				else:
					assert_false(m.is_wall(g.cells[i]) or m.is_water(g.cells[i]), "%s %s" % [g.id, g.cells[i]])
