extends GutTest
## 起動・シーン表示・全エリア読込・セーブ互換・主要UI/技能の結合チェック。
## `scenes/field.tscn` の非表示事故や、ロード直後のステータス・UIの崩れを早期に防ぐ。

var f

func before_each():
	SaveGame.dir = "user://test_saves_integrity/"
	for i in range(1, SaveGame.SLOTS + 1):
		SaveGame.erase(i)
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each():
	Engine.time_scale = 1.0
	get_tree().paused = false

func after_all():
	for i in range(1, SaveGame.SLOTS + 1):
		SaveGame.erase(i)
	SaveGame.dir = SaveGame.DEFAULT_DIR

func test_main_scenes_are_visible_and_field_enforces_visibility():
	var tscn := FileAccess.get_file_as_string("res://scenes/field.tscn")
	assert_false(tscn.contains("visible = false"), "field.tscn のルートが非表示で保存されていないこと")
	assert_true(f.visible, "Field 自体が表示されている")
	assert_true(f.is_visible_in_tree(), "Field が画面に表示されている")
	assert_true(f._terrain_root.is_visible_in_tree(), "地形ルートが表示されている")
	assert_true(f.player.is_visible_in_tree(), "プレイヤーが表示されている")
	assert_true(f.atmosphere.visible, "空気レイヤーが有効")
	assert_true(f._ui_layer.visible, "UIレイヤーが表示されている")
	assert_true(f.hud.is_visible_in_tree(), "HUD が表示されている")

	# たとえエディタ等で Field が非表示になっても、_ready() で必ず表示へ戻ること
	var f2 = load("res://scenes/field.tscn").instantiate()
	f2.visible = false
	add_child_autofree(f2)
	assert_true(f2.visible)
	assert_true(f2.is_visible_in_tree())

	var st = load("res://scenes/stage_01.tscn").instantiate()
	add_child_autofree(st)
	assert_true(st.is_visible_in_tree(), "stage_01.tscn も表示状態であること")

func test_title_start_and_continue_keep_world_visible():
	f.show_title()
	assert_true(f.is_visible_in_tree(), "タイトル中も背景の世界は見えている")
	assert_true(f._terrain_root.is_visible_in_tree())
	assert_true(f.title_menu.is_open())

	f.start_new_game(1)
	f.cutscene.skip_all()
	assert_true(f.is_visible_in_tree())
	assert_true(f._terrain_root.is_visible_in_tree())
	assert_true(f.player.is_visible_in_tree())
	assert_true(f.hud.is_visible_in_tree())

	f.show_title()
	assert_true(f.load_game(1))
	assert_true(f.is_visible_in_tree())
	assert_true(f._terrain_root.is_visible_in_tree())
	assert_true(f.player.is_visible_in_tree())
	assert_true(f.hud.is_visible_in_tree())

func test_endgame_save_load_preserves_equipment_mana_skills_and_menus():
	var payload := {
		"version": 1,
		"checkpoint_area": "town",
		"checkpoint_cell": [16, 11],
		"bonfire_order": ["town", "gr_2", "mt_2", "mv_2", "lv_2", "cs_2"],
		"bonfires": {"town": [16, 11], "gr_2": [8, 12], "mt_2": [8, 9], "mv_2": [9, 12], "lv_2": [10, 11], "cs_2": [11, 12]},
		"bosses": ["岩転がしの巨人", "草むらの大蛇", "岩窟のぬし", "宝箱の王", "廃城の主"],
		"bosses_defeated": 5,
		"inventory": {
			"money": 119,
			"tool_id": "potion_m",
			"arrow_kind": 0,
			"counts": {"arrow": 89, "potion_m": 16},
			"bags": {"tools": {"arrow": 89, "potion_m": 16}, "materials": {}, "keys": {}},
			"equipment": {
				"equipped": {"0": "ball_spike", "1": "sword_giant", "2": "bow_wind", "3": "staff_frost", "4": "armor_star"},
				"owned": ["ball_spike", "sword_giant", "bow_wind", "staff_frost", "armor_star"],
			},
		},
		"stats": {"level": 21, "exp": 6381, "points": 0, "alloc": {"0": 6, "1": 6, "2": 3, "5": 6}},
	}
	DirAccess.make_dir_recursive_absolute(SaveGame.dir)
	var file := FileAccess.open(SaveGame.path(1), FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()

	assert_true(f.load_game(1))
	assert_true(f.is_visible_in_tree())
	assert_eq(f.player.max_hp, 63)
	assert_eq(f.player.hp, 63)
	assert_eq(roundi(f.mana.max_value), 65, "ロード直後も防具・杖のマナ加算(+15)が反映される")
	assert_eq(roundi(f.mana.value), 65, "ロード直後に最大マナまで満たされている")
	assert_true(f.player.can_crouch)
	assert_eq(f.rules.max_drop, 4)
	assert_true(f.near_campfire())
	f._process(2.1)
	assert_string_contains(f.ui_message(), "たき火から移動する")

	# たき火移動・全メニュー・マップの開閉にエラーがないこと
	assert_true(f.try_use_campfire())
	assert_true(f.travel_menu.is_open())
	assert_eq(f.travel_menu.rows().size(), 6)
	f.travel_menu.choose(5)  # cs_2 へ移動
	for i in 4:
		f._process(0.25)
	assert_false(f.travel_menu.is_open())
	assert_eq(f.area.id, "cs_2")
	assert_true(f._terrain_root.is_visible_in_tree())

	f.open_inventory()
	for page in [InventoryMenu.Page.EQUIP, InventoryMenu.Page.STATS, InventoryMenu.Page.ITEMS, InventoryMenu.Page.SETTINGS, InventoryMenu.Page.JOURNAL]:
		f.menu.show_page(page)
		f.menu.refresh()
	f.close_inventory()
	f.toggle_map()
	assert_true(f.map_view.visible)
	f.toggle_map()
	f.shop_menu.open("tool")
	f.shop_menu.close()
	f.storage_menu.open()
	f.storage_menu.close()
	f.pause_menu.open(100.0)
	f.pause_menu.close()
	assert_false(get_tree().paused)

func test_all_areas_enter_and_render_visible():
	for id in f.world.ids():
		var a: AreaDef = f.world.area(id)
		var info: Dictionary = Continent.load_map(a)[1]
		var fallback: Vector2i = a.exits[0].cells(a.size())[0] if not a.exits.is_empty() else Continent.START_CELL
		var spawn: Vector2i = info.get("checkpoint", fallback)
		f.enter_area(a.id, spawn)
		assert_eq(f.area.id, a.id)
		assert_true(f.is_visible_in_tree(), "%s で Field が表示状態であること" % a.id)
		assert_gt(f._terrain_root.get_child_count(), 0, "%s の地形ノードが作られていること" % a.id)
