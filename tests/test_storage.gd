extends GutTest
## 主人公の家（town / gr_t）と、どの町の家でも出し入れできる無限収納（Storage / StorageMenu）。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each():
	get_tree().paused = false

func test_storage_stores_gear_and_counted_items_without_ball_1_or_keys():
	var inv := Inventory.new()
	inv.equipment.gain("sword_1")
	inv.equipment.gain("sword_light")
	inv.add("potion", 5)
	inv.add(Hook.ID, 1)
	inv.add(Story.KEEPSAKE, 1)
	inv.add("charm_eye", 1)
	var st := Storage.new()

	assert_false(Storage.can_store(inv, "ball_1"), "最初の鉄球はしまえない")
	assert_false(Storage.can_store(inv, Hook.ID), "鍵アイテムはしまえない")
	assert_false(Storage.can_store(inv, Story.KEEPSAKE), "お守りはしまえない")
	assert_false(Storage.can_store(inv, "charm_eye"), "装飾品はしまえない")
	assert_true(Storage.can_store(inv, "sword_light"))
	assert_true(Storage.can_store(inv, "potion"))

	assert_true(st.store(inv, "sword_light"))
	assert_false(inv.equipment.has("sword_light"))
	assert_true(st.has_gear("sword_light"))
	assert_true(st.store(inv, "potion", 3))
	assert_eq(inv.count("potion"), 2)
	assert_eq(st.count("potion"), 3)

	assert_true(st.withdraw(inv, "sword_light"))
	assert_true(inv.equipment.has("sword_light"))
	assert_false(st.has_gear("sword_light"))
	assert_true(st.withdraw(inv, "potion", 2))
	assert_eq(inv.count("potion"), 4)
	assert_eq(st.count("potion"), 1)

func test_storage_persists_inside_run_state_and_save_dict():
	var r := RunState.new("town", Vector2i(1, 1))
	r.inventory.equipment.gain("armor_leather")
	r.inventory.add("potion_m", 4)
	assert_true(r.storage.store(r.inventory, "armor_leather"))
	assert_true(r.storage.store(r.inventory, "potion_m", 3))
	var d := r.to_dict()
	var r2 := RunState.new("town", Vector2i(1, 1))
	r2.load_dict(d)
	assert_true(r2.storage.has_gear("armor_leather"))
	assert_eq(r2.storage.count("potion_m"), 3)

func test_every_town_has_home_entrance_and_shared_storage():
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

func test_enter_hero_house_store_in_town_and_withdraw_in_inn_town():
	f.run.inventory.equipment.gain("sword_light")
	f.run.inventory.add("potion", 4)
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

	# 収納箱を開き、持ち物をしまう
	f.player.mover.place(HomeArea.STORAGE_CELL + Vector2i(0, 1))
	assert_true(f.try_use_house())
	assert_true(f.storage_menu.is_open())
	assert_true(f.modal_open())
	assert_true(f.storage_menu._backdrop.visible)
	assert_eq(f.storage_menu._backdrop.mouse_filter, Control.MOUSE_FILTER_STOP)
	f.storage_menu.store_item("sword_light")
	f.storage_menu.all_mode = true
	f.storage_menu.store_item("potion")
	assert_false(f.run.inventory.equipment.has("sword_light"))
	assert_eq(f.run.inventory.count("potion"), 0)
	f.storage_menu.close()

	# 南の戸口から出て霧見の宿場の家から取り出す
	f.player.mover.place(HomeArea.EXIT_DOOR_CELL)
	assert_true(f.try_use_house())
	for i in 6:
		f._process(0.25)
	assert_eq(f.area.id, "town")

	f.enter_area("gr_t", HomeArea.step_cell("gr_t"))
	assert_true(f.try_use_house())
	for i in 6:
		f._process(0.25)
	assert_eq(f.area.id, "gr_t_home")
	f.player.mover.place(HomeArea.STORAGE_CELL + Vector2i(0, 1))
	assert_true(f.try_use_house())
	f.storage_menu.withdraw_item("sword_light")
	f.storage_menu.all_mode = true
	f.storage_menu.withdraw_item("potion")
	assert_true(f.run.inventory.equipment.has("sword_light"))
	assert_eq(f.run.inventory.count("potion"), 4)

func test_home_is_compact_with_furniture():
	assert_eq(HomeArea.WIDTH, 7)
	assert_eq(HomeArea.HEIGHT, 7)
	f.enter_area(HomeArea.home_id("town"), HomeArea.ENTRY_CELL)
	assert_eq(f.map.size, Vector2i(7, 7))
	for c in HomeArea.SOLID_PROPS:
		assert_ne(f.map.get_blocker(c), HeightMap.Blocker.NONE, "家具のマス %s は通れない" % str(c))
	assert_eq(f.map.get_blocker(HomeArea.RUG_CELL), HeightMap.Blocker.NONE, "中央のじゅうたんは歩ける")
	assert_gte(HomeArea.SOLID_PROPS.size(), 7)
	for m: VoxelModel in [Props.home_bookshelf(), Props.home_desk(), Props.home_table(), Props.home_plant(), Props.home_rug()]:
		assert_not_null(m)
		assert_eq(m.size.x % 2, 0)
		assert_eq(m.size.y % 2, 0)

## 家エリアは室内テーマ "home" になり、すでに持っている装備を収納箱から引き出しても消滅しない
func test_duplicate_withdraw_preserved_and_home_theme():
	assert_eq(HomeArea.build_area("town").theme, "home")
	f.run.inventory.equipment.gain("sword_light")
	f.run.storage.gear.append("sword_light")
	var took: bool = f.run.storage.withdraw(f.run.inventory, "sword_light", 1)
	assert_false(took)
	assert_true(f.run.storage.gear.has("sword_light"))
