extends GutTest
## 主人公の家（town / gr_t）。中のベッドで休める。収納箱は 2026-12-24 になくした。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each():
	get_tree().paused = false

func test_every_town_has_a_home():
	var towns := HomeArea.TOWNS.keys()
	assert_has(towns, "town")
	assert_has(towns, "gr_t")
	for tid in towns:
		var a := HomeArea.build_area(HomeArea.home_id(tid))
		assert_eq(a.id, HomeArea.home_id(tid))
		assert_true(HomeArea.is_home(a.id))
		var loaded := Continent.load_map(a)
		var hm: HeightMap = loaded[0]
		assert_true(hm.is_wall(Vector2i(0, 0)))
		assert_false(hm.is_wall(HomeArea.EXIT_DOOR_CELL))
		assert_eq(loaded[1]["deco"].get("theme"), "home")
		var town_hm: HeightMap = Continent.load_map(Continent.build().area(tid))[0]
		assert_true(town_hm.is_wall(HomeArea.door_cell(tid)), "%s の家の扉マスは壁であること" % tid)
		for free_c: Vector2i in [HomeArea.step_cell(tid), HomeArea.lantern_cell(tid)]:
			assert_true(town_hm.in_bounds(free_c) and not town_hm.is_wall(free_c) and not town_hm.is_water(free_c) and not town_hm.is_void(free_c), "%s %s が歩ける" % [tid, free_c])

func test_enter_hero_house_rest_and_leave():
	f.enter_area("town", HomeArea.step_cell("town"))
	assert_true(HomeArea.near_entrance("town", f.player.mover.cell()))
	assert_true(f.try_use_house())
	for i in 6:
		f._process(0.25)
	assert_eq(f.area.id, "town_home")
	assert_false(f.run.has_visited("town_home"), "家の内部はワールドマップの訪問記録に入れない")

	# 地図同期でもエラーが出ず、町の座標へ丸められる
	f.toggle_map()
	assert_eq(f.map_view.current_id, "town")
	f.toggle_map()

	# ベッドで全回復
	f.player.set_hp(1)
	f.player.mover.place(HomeArea.BED_CELL + Vector2i(0, 1))
	assert_true(f.try_use_house())
	assert_eq(f.player.hp, f.player.max_hp)

	# 南の戸口から出る
	f.player.mover.place(HomeArea.EXIT_DOOR_CELL)
	assert_true(f.try_use_house())
	for i in 6:
		f._process(0.25)
	assert_eq(f.area.id, "town")

func test_home_is_compact_with_furniture():
	assert_eq(HomeArea.WIDTH, 7)
	assert_eq(HomeArea.HEIGHT, 7)
	f.enter_area(HomeArea.home_id("town"), HomeArea.ENTRY_CELL)
	assert_eq(f.map.size, Vector2i(7, 7))
	for c in HomeArea.SOLID_PROPS:
		assert_ne(f.map.get_blocker(c), HeightMap.Blocker.NONE, "家具のマス %s は通れない" % str(c))
	assert_eq(f.map.get_blocker(HomeArea.RUG_CELL), HeightMap.Blocker.NONE, "中央のじゅうたんは歩ける")
	assert_gte(HomeArea.SOLID_PROPS.size(), 6)
	for m: VoxelModel in [Props.home_bookshelf(), Props.home_desk(), Props.home_table(), Props.home_plant(), Props.home_rug()]:
		assert_not_null(m)
		assert_eq(m.size.x % 2, 0)
		assert_eq(m.size.y % 2, 0)

func test_home_theme():
	assert_eq(HomeArea.build_area("town").theme, "home")
