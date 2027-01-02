extends GutTest
## ストーリー（『俺は勇者じゃない！』）：進行フラグ・NPC会話・門条件・エンディング・世間話。

func _run() -> RunState:
	return RunState.new("town", Vector2i(10, 10))

func test_flags_follow_progress() -> void:
	var r := _run()
	var f := Story.flags(r)
	assert_false(f["boss1"])
	assert_false(f["seal"])
	assert_false(f["mist"])
	assert_false(f["midpoint"])
	r.on_boss_killed("岩転がしの巨人", 0)
	assert_true(Story.flags(r)["boss1"])
	assert_false(Story.flags(r)["seal"])
	r.on_boss_killed("草むらの大蛇", 0)
	assert_false(Story.flags(r)["mist"], "霧の谷は闇の騎士撃破まで開かない")
	r.on_boss_killed("満ち引きする溶岩", 0)
	r.on_boss_killed("廃城の主", 0)
	assert_true(Story.flags(r)["regions"])
	assert_true(Story.flags(r)["seal"], "4地方のぬし撃破で塔の封印が開く")
	assert_false(Story.flags(r)["mist"])
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_true(Story.flags(r)["dark_king"])
	assert_true(Story.flags(r)["midpoint"])
	assert_true(Story.flags(r)["mist"], "闇の騎士撃破で霧の谷が開く")

func test_lines_change_with_progress() -> void:
	var sena: Dictionary = Story.people("town")[0]
	var r := _run()
	var first := Story.lines(sena, Story.flags(r))
	assert_gt(first.size(), 0)
	for b in RunState.REGION_BOSSES:
		r.on_boss_killed(b, 0)
	var sealed := Story.lines(sena, Story.flags(r))
	assert_ne(first, sealed, "4地方ボス撃破でセナの言葉が変わる")
	r.on_boss_killed(Story.DARK_KING, 0)
	var later := Story.lines(sena, Story.flags(r))
	assert_ne(sealed, later, "中盤反転後でセナの言葉が変わる")

func test_mist_gate_and_keepsake_door() -> void:
	var r := _run()
	assert_false(r.can_open_door(Story.MIST_DOOR))
	for b in RunState.REGION_BOSSES:
		r.on_boss_killed(b, 0)
	assert_false(r.can_open_door(Story.MIST_DOOR), "地方ボスだけでは霧の門は開かない")
	assert_eq(r.mist_bosses_left(), 1)
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_true(r.can_open_door(Story.MIST_DOOR), "闇の騎士撃破で霧の門が開く")
	assert_eq(r.mist_bosses_left(), 0)
	assert_false(r.can_open_door(Story.KEEP_DOOR))
	r.inventory.add(Story.KEEPSAKE)
	assert_true(r.can_open_door(Story.KEEP_DOOR), "黒騎士の割れた紋章で忘却の古砦の霧が晴れる")
	assert_true(ItemCatalog.is_key(Story.KEEPSAKE), "紋章は売れない")

func test_every_person_has_words_that_fit() -> void:
	var f := {}
	for area_id in Story.PEOPLE:
		for p in Story.people(area_id):
			var convs: Array = []
			for t in p["talk"]:
				convs.append(t[1])
			convs.append_array(p.get("chat", []))
			for k in p:
				if String(k).begins_with("chat_"):
					convs.append_array(p[k])
			for conv in convs:
				for page in conv:
					var rows: PackedStringArray = String(page).split("\n")
					assert_lte(rows.size(), 3, "%s のページは3行まで：%s" % [p["id"], page])
					for row in rows:
						assert_lte(row.length(), 28, "%s の1行は28文字まで：%s" % [p["id"], row])
			assert_gt(Story.lines(p, f).size(), 0, "%s ははじめから話す" % p["id"])

func test_beats_hints_and_ending() -> void:
	for g in BossKind.DATA:
		if g != "ブライト":
			assert_gt(Story.boss_beat(g).size(), 0, "%s を倒したあとの言葉" % g)
	for k in Gimmick.Kind.values():
		assert_ne(Story.gimmick_hint(k), "", "仕掛けのヒント %s" % Gimmick.Kind.keys()[k])
	assert_eq(Story.GIMMICK_HINTS.size(), Gimmick.Kind.size(), "なくした仕掛けのヒントは残さない")
	assert_eq(StoryOpening.parts().size(), 3, "ベッドの目覚め・町・数日後の模擬戦")

func test_people_areas_exist() -> void:
	var w := Continent.build()
	for area_id in Story.PEOPLE:
		assert_not_null(w.area(area_id), area_id)

# ---------------------------------------------------------------- 町の人と看板（field）

func _field():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	return f

func _stand_next_to(f, cell: Vector2i) -> void:
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var c: Vector2i = cell + d
		if not f.map.is_wall(c) and not f.map.is_water(c):
			f.player.mover.place(c)
			return

func test_town_people_are_placed_and_talk() -> void:
	var f = _field()
	assert_false(f.dialogue.is_open(), "テストでは、はじまりの言葉は出さない")
	var ids := []
	for p in f._people:
		ids.append(p["person"]["id"])
		assert_true(f.map.is_wall(p["cell"]), "人のマスはふさぐ")
	for p in Story.people("town"):
		if Story.present(p, Story.flags(f.run)):
			assert_has(ids, p["id"], "%s が町にいる" % p["id"])
	assert_has(ids, "mina", "ミナは はじめから町にいる")
	assert_does_not_have(ids, "mina_gate", "塔の門の前にいるのは、決意直前だけ")
	var sena: Dictionary = f._people[ids.find("sena")]
	_stand_next_to(f, sena["cell"])
	assert_string_contains(f.ui_message(), "話す")
	assert_true(f.try_talk())
	assert_true(f.dialogue.is_open())
	assert_false(f.player.controllable, "話している間は動けない")
	for i in 10:
		f.dialogue.advance()
	assert_false(f.dialogue.is_open())
	assert_true(f.player.controllable)

func test_people_do_not_cut_paths() -> void:
	var f = _field()
	for id in ["town", "mt_2", "gr_2", "cs_2", "lv_2", "tw_1"]:
		f.enter_area(id, _start(f, id))
		for p in f._people:
			var c: Vector2i = p["cell"]
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if dx != 0 or dy != 0:
						assert_false(f.map.is_wall(c + Vector2i(dx, dy)) and f.map.get_blocker(c + Vector2i(dx, dy)) == HeightMap.Blocker.NPC, "人は並べて置かない")

func _start(f, id: String) -> Vector2i:
	var a: AreaDef = f.world.area(id)
	var info: Dictionary = Continent.load_map(a)[1]
	return info.get("checkpoint", a.size() / 2)

func test_gimmick_hint_sign_near_gimmick() -> void:
	var f = _field()
	for aid in f.world.ids():
		var a: AreaDef = f.world.area(aid)
		if a.gimmicks.is_empty():
			continue
		f.enter_area(a.id, _start(f, a.id))
		var signs := 0
		for p in f._people:
			if String(p["person"]["id"]).begins_with("hint_"):
				signs += 1
		assert_gt(signs, 0, "%s に仕掛けのヒントの看板" % a.id)
		return

func test_boss_beat_is_queued() -> void:
	var f = _field()
	f._story_queue.append([0.1, "岩転がしの巨人", Story.boss_beat("岩転がしの巨人"), false])
	f._process(0.2)
	assert_true(f.dialogue.is_open())
	assert_eq(f.dialogue.speaker, "岩転がしの巨人")

# ---------------------------------------------------------------- 看板・移動・カメラ

func _hint_signs(f, kind: int) -> int:
	var n := 0
	for p in f._people:
		if p["person"]["id"] == "hint_%d" % kind:
			n += 1
	return n

func test_same_hint_sign_only_once_in_the_world() -> void:
	var f = _field()
	var kind := Gimmick.Kind.CRACK
	var with_kind := []
	for aid in f.world.ids():
		for g in f.world.area(aid).gimmicks:
			if g.kind == kind and not with_kind.has(aid):
				with_kind.append(aid)
	assert_gt(with_kind.size(), 1, "ひびの岩は いくつものエリアにある")
	f.enter_area(with_kind[0], _start(f, with_kind[0]))
	assert_eq(_hint_signs(f, kind), 1, "はじめのエリアには看板がある")
	for aid in with_kind.slice(1):
		f.enter_area(aid, _start(f, aid))
		assert_eq(_hint_signs(f, kind), 0, "%s には同じ看板を置かない" % aid)
	f.enter_area(with_kind[0], _start(f, with_kind[0]))
	assert_eq(_hint_signs(f, kind), 1, "はじめのエリアに戻ると、看板はまだある")

func _walkers(f) -> Array:
	var out := []
	for p in f._people:
		if p.has("walker"):
			out.append(p)
	return out

func test_town_people_walk_around() -> void:
	var f = _field()
	var ws := _walkers(f)
	assert_gt(ws.size(), 3, "町の人は歩く")
	for p in f._people:
		assert_eq(p.has("walker"), not Story.is_object(p["person"]["look"]), "%s" % p["person"]["id"])
	f.player.mover.place(Vector2i(1, 1))
	var start := {}
	for p in ws:
		start[p["person"]["id"]] = p["cell"]
	var moved := {}
	for i in 600:
		f._step_people(0.05)
		for p in ws:
			var w: Wanderer = p["walker"]
			assert_true(w.area.has(w.cell), "歩いてよいマスの中")
			for c in w.occupied():
				assert_eq(f.map.get_blocker(c), HeightMap.Blocker.NPC, "人のいるマスはふさぐ")
			if p["cell"] != start[p["person"]["id"]]:
				moved[p["person"]["id"]] = true
	assert_gt(moved.size(), ws.size() / 2, "30秒あれば、たいていの人は歩いている")
	var held := {}
	for p in f._people:
		if p.has("walker"):
			for c in p["walker"].occupied():
				held[c] = true
		else:
			held[p["cell"]] = true
	if HomeArea.TOWNS.has(f.area.id):
		held[HomeArea.lantern_cell(f.area.id)] = true
	if f.area.id == Trial.GATE_AREA:
		held[Trial.GATE] = true
	for y in f.map.size.y:
		for x in f.map.size.x:
			var c := Vector2i(x, y)
			if f.map.get_blocker(c) == HeightMap.Blocker.NPC:
				assert_true(held.has(c), "歩いたあとに ふさいだマスが残らない %s" % c)

func test_people_do_not_walk_into_the_hero() -> void:
	var f = _field()
	for p in _walkers(f):
		var w: Wanderer = p["walker"]
		for d in Wanderer.DIRS:
			assert_false(f._person_can_step(w.cell + d, w) and f.player.mover.cell() == w.cell + d)
	var p0: Dictionary = _walkers(f)[0]
	var w0: Wanderer = p0["walker"]
	for d in Wanderer.DIRS:
		var c: Vector2i = w0.cell + d
		if f._walkable(c):
			f.player.mover.place(c)
			assert_false(f._person_can_step(c, w0), "主人公のいるマスへは歩かない")
			return

func test_talking_stops_the_person_and_the_camera() -> void:
	var f = _field()
	var sena: Dictionary = {}
	for p in f._people:
		if p["person"]["id"] == "sena":
			sena = p
	_stand_next_to(f, sena["cell"])
	assert_true(f.try_talk())
	assert_true(f.camera.locked, "話している間はカメラを回せない")
	var c: Vector2i = sena["walker"].cell
	for i in 20:
		f._process(0.05)
	assert_eq(sena["walker"].cell, c, "話している間は歩かない")
	assert_true(f.camera.locked)
	for i in 10:
		f.dialogue.advance()
	f._process(0.05)
	assert_false(f.camera.locked, "読み終えたら回せる")
	assert_gt(sena["walker"]._hold, 0.0, "話したあとは少し立ち止まる")

func test_reading_a_sign_locks_the_camera() -> void:
	var f = _field()
	for p in f._people:
		if Story.is_object(p["person"]["look"]):
			_stand_next_to(f, p["cell"])
			assert_true(f.try_talk())
			assert_true(f.camera.locked, "看板を読んでいる間はカメラを回せない")
			f._process(0.05)
			assert_true(f.camera.locked)
			return
	fail_test("町に看板がない")

func test_talking_again_gives_small_talk_in_turn() -> void:
	var sena: Dictionary = Story.people("town")[0]
	var f := {}
	assert_eq(Story.next_words(sena, f, null, 0), Story.lines(sena, f), "はじめは今の話")
	var key := Story.talk_key(sena, f)
	assert_eq(Story.next_words(sena, f, key, 0), sena["chat"][0])
	assert_eq(Story.next_words(sena, f, key, 1), sena["chat"][1])
	assert_eq(Story.next_words(sena, f, key, sena["chat"].size()), sena["chat"][0], "ひとまわりしたら はじめから")
	var later := {"midpoint": true, "dark_king": true, "mist": true}
	assert_eq(Story.next_words(sena, later, key, 3), Story.lines(sena, later), "進むと、新しい話を まず聞く")

func test_every_villager_has_small_talk() -> void:
	for area_id in Story.PEOPLE:
		for p in Story.people(area_id):
			if p["look"] in ["hunter", "elder", "smith", "child", "granny", "traveler"]:
				assert_gt(p.get("chat", []).size(), 1, "%s は世間話を持つ" % p["id"])

func test_field_remembers_what_was_heard() -> void:
	var f = _field()
	var hana: Dictionary = {}
	Requests.accept(f.run, "hana_yarn")
	f.run.flags["req:hana_yarn"] = "done"
	for p in f._people:
		if p["person"]["id"] == "hana":
			hana = p
	_stand_next_to(f, hana["cell"])
	var heard := []
	for i in 3:
		assert_true(f.try_talk())
		heard.append(f.dialogue.pages.duplicate())
		for j in 10:
			f.dialogue.advance()
	assert_eq(heard[0], Story.lines(hana["person"], {}))
	assert_eq(heard[1], hana["person"]["chat"][0])
	assert_eq(heard[2], hana["person"]["chat"][1])

# ---------------------------------------------------------------- 進行・かけら・エンディング（アプローチ3）

func test_fragments_are_read_in_order_wherever_picked() -> void:
	var fl := {}
	assert_eq(Story.next_fragment(fl), 1)
	fl[Story.fragment_flag(1)] = true
	fl[Story.fragment_flag(2)] = true
	assert_eq(Story.next_fragment(fl), 3)
	for i in Story.FRAGMENTS.size():
		fl[Story.fragment_flag(i + 1)] = true
	assert_eq(Story.next_fragment(fl), 0, "すべて読んだ")

func test_bright_speaks_after_each_story_boss_in_turn() -> void:
	var r := _run()
	r.on_boss_killed("廃城の主", 0)
	assert_eq(Story.voice_number("廃城の主", r), 1, "どの地方からでも1つ目")
	r.on_boss_killed("岩窟のぬし", 0)
	assert_eq(Story.voice_number("岩窟のぬし", r), 0, "隠しボスでは聞こえない")
	r.on_boss_killed("岩転がしの巨人", 0)
	assert_eq(Story.voice_number("岩転がしの巨人", r), 2)
	assert_eq(Story.BRIGHT_VOICE.size(), Story.STORY_BOSSES.size())
	for b in Story.STORY_BOSSES:
		assert_true(BossKind.DATA.has(b), b)

func test_tower_opens_at_four_regions_and_mist_waits_for_dark_knight() -> void:
	var r := _run()
	for b in RunState.REGION_BOSSES:
		r.on_boss_killed(b, 0)
	assert_true(Story.flags(r)["regions"])
	assert_true(Story.flags(r)["seal"], "4地方撃破で塔の封印が開く")
	assert_false(Story.flags(r)["mist"], "霧の谷はまだ閉じている")
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_true(Story.flags(r)["mist"], "闇の騎士撃破で霧の谷が開く")

func test_sena_moves_to_the_tower() -> void:
	var r := _run()
	var town_sena: Dictionary = Story.people("town")[0]
	var tower_sena: Dictionary = Story.people("tw_3")[0]
	assert_eq(tower_sena["id"], "sena_tower")
	assert_true(Story.present(town_sena, Story.flags(r)))
	assert_false(Story.present(tower_sena, Story.flags(r)))
	for b in RunState.REGION_BOSSES + [Story.DARK_KING, Story.GUARDIAN]:
		r.on_boss_killed(b, 0)
	for reg in RegionMemory.PLACES:
		r.flags[RegionMemory.memory_flag(reg)] = true
	assert_true(Story.present(town_sena, Story.flags(r)), "決意するまでは、町にいる")
	assert_false(Story.present(tower_sena, Story.flags(r)))
	r.flags[RegionMemory.RESOLVE] = true
	assert_true(Story.present(tower_sena, Story.flags(r)), "最上階の封印が開くと、塔のふもとで見送る")
	assert_false(Story.present(town_sena, Story.flags(r)))
	r.finish_story()
	assert_true(Story.present(town_sena, Story.flags(r)), "終わったら町へ戻る")

func test_endings_depend_on_fragments() -> void:
	assert_string_contains("".join(Story.BAD_ENDING), "俺は勇者なんかじゃなかった")
	assert_string_contains("".join(Story.BAD_ENDING), "地図に出ている")
	assert_string_contains("".join(Story.TRUE_ENDING), "キミだって勇者だよ")
	assert_string_contains("".join(Story.TRUE_ENDING), "俺は勇者じゃない！")

func test_mv_npcs_align_with_forgotten_fort() -> void:
	assert_eq(Story.people("mv_5"), [], "mv_5 に旧ヘルメットは置かない")
	var mv2 := "".join(Story.lines(Story.people("mv_2")[0], {}))
	assert_string_contains(mv2, "忘却の古砦")
	assert_string_contains(mv2, "黒騎士の割れた紋章")

func test_full_screen_pages_fit() -> void:
	var all: Array = Story.BAD_ENDING + Story.TRUE_ENDING + Story.DOUBT + Story.CREST_FOUND + Story.CREST_ANSWERS
	for b in Story.BRIGHT_VOICE:
		all.append_array(b)
	for g in Story.BOSS_BEATS:
		all.append_array(Story.BOSS_BEATS[g])
	for page in all:
		var rows: PackedStringArray = String(page).split("\n")
		assert_lte(rows.size(), 4, page)
		for row in rows:
			assert_lte(row.length(), 28, row)

func test_inn_town_has_rumor_people() -> void:
	var ppl: Array = Story.people(Story.INN_TOWN)
	assert_gte(ppl.size(), 5)
	var w := Continent.build()
	assert_not_null(w.area(Story.INN_TOWN))
	assert_eq(w.area(Story.INN_TOWN).theme, "town")

## 1体目の地方のぬしは、記憶のかけらを必ず1つ持っている（2027-01-02）
func test_the_first_lord_always_holds_a_fragment() -> void:
	var r := RunState.new("town", Continent.START_CELL)
	assert_false(Story.lord_fragment_due(r))
	r.on_boss_killed(Story.SNAKE, 0)
	assert_true(Story.lord_fragment_due(r))
	r.flags[Story.LORD_FRAGMENT] = true
	assert_false(Story.lord_fragment_due(r), "1回だけ")
	var from_bridges: int = Story.PHANTOM_REWARDS.values().filter(func(v): return v.begins_with("frag")).size()
	assert_eq(from_bridges + 1, Story.FRAGMENTS.size(), "ぜんぶで12個のまま")
	var old := RunState.new("town", Continent.START_CELL)
	old.on_boss_killed(Story.SNAKE, 0)
	old.flags["phantom:hills"] = true
	old.flags[Story.fragment_flag(1)] = true
	assert_false(Story.lord_fragment_due(old), "前のセーブで丘陵のかけらを取っていれば、もう出ない")

## どんな順番で集めても、12個そろう（そろわないと、本当の終わりが見られない）。
func test_twelve_fragments_can_always_be_gathered() -> void:
	var bridges := Story.PHANTOM_REWARDS.keys().filter(func(k): return Story.PHANTOM_REWARDS[k].begins_with("frag"))
	for old_save in [false, true]:  # 前のセーブは、丘陵の橋の先でもかけらを拾った
		for before in [0, 3, bridges.size()]:  # 1体目のぬしを倒す前に、橋の先の宝を開けた数
			for hills in [false, true]:
				var r := RunState.new("town", Continent.START_CELL)
				var take := func():
					var n := Story.next_fragment(r.flags)
					if n > 0:
						r.flags[Story.fragment_flag(n)] = true
				if hills:
					r.flags["phantom:hills"] = true  # 今は、お金だけ
					if old_save:
						take.call()
				for i in before:
					r.flags["phantom:" + bridges[i]] = true
					take.call()
				r.on_boss_killed(Story.SNAKE, 0)
				if Story.lord_fragment_due(r):
					r.flags[Story.LORD_FRAGMENT] = true
					take.call()
				for i in range(before, bridges.size()):
					r.flags["phantom:" + bridges[i]] = true
					take.call()
				assert_eq(Story.fragment_count(r.flags), 12, "前のセーブ %s・先に %d・丘陵 %s" % [old_save, before, hills])

func test_the_hero_thinks_about_who_he_was() -> void:
	for n in range(1, 7):
		assert_ne(Story.fragment_thought(n, false), "", str(n))
		assert_ne(Story.fragment_thought(n, true), Story.fragment_thought(n, false), "%d：自分がだれか知ったあとは、ちがうことを思う" % n)
	assert_string_contains(Story.fragment_thought(3, false), "町が")
	for n in range(7, 13):
		assert_eq(Story.fragment_thought(n, false), "", "読めないかけらには、何も言わない")
	assert_eq(StoryScenes.build("frag:1", {"known": false})["steps"].back()[2], Story.fragment_thought(1, false))

func test_bad_end_reveals_remaining_fragments_on_world_map() -> void:
	assert_string_contains("".join(Story.BAD_ENDING), "地図に出ている")
	var w := Continent.build()
	var r := RunState.new("town", Continent.START_CELL)
	var view := WorldMapView.new()
	view.setup(w, r)
	add_child_autofree(view)
	assert_eq(view.fragment_marks().size(), 0, "バッドエンド前はかけらの印を出さない")

	r.flags[Story.BAD_END_FLAG] = true
	assert_eq(view.fragment_marks().size(), 11, "1つは地方のぬしから必ず手に入るので、のこりの11か所に印が出る")
	r.flags["phantom:forest"] = true
	r.flags[Story.fragment_flag(1)] = true
	var marks := view.fragment_marks()
	assert_eq(marks.size(), 10)
	assert_false("forest" in marks, "拾ったかけらの印は消える")

	for i in range(2, Story.FRAGMENTS.size() + 1):
		r.flags[Story.fragment_flag(i)] = true
	assert_eq(view.fragment_marks().size(), 0, "すべて集めたら印は消える")

func test_town_npcs_mention_hero_house() -> void:
	var town_sena: Dictionary = Story.people("town")[0]
	var inn_toma: Dictionary = Story.people(Story.INN_TOWN)[0]
	assert_true(town_sena["chat"].any(func(c): return "".join(c).contains("青い提灯")))
	assert_string_contains("".join(inn_toma["chat"].back()), "ベッド")

func test_dialogue_ignores_click_while_paused() -> void:
	var f = _field()
	f.dialogue.open("案内", ["テスト1", "テスト2"])
	f.dialogue._process(0.25)
	get_tree().paused = true
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	f.dialogue._input(ev)
	get_tree().paused = false
	assert_true(f.dialogue.is_open())
	assert_eq(f.dialogue.index, 0)

func test_changing_small_talk_matches_the_talk() -> void:
	for area in Story.PEOPLE:
		for p in Story.PEOPLE[area]:
			var keys: Array = p["talk"].map(func(t): return t[0])
			for k in p:
				if not String(k).begins_with("chat_"):
					continue
				assert_has(keys, String(k).trim_prefix("chat_"), "%s の %s" % [p["id"], k])
				for pages in p[k]:
					for page in pages:
						assert_lte(String(page).split("\n").size(), 3, page)
						for row in String(page).split("\n"):
							assert_lte(row.length(), 28, row)

## 3-b ①：クリア後の町は告白前の状態。村人たちは正体を知らず、感謝と温かさを向けてくる。
func test_town_remembers_the_ending() -> void:
	var run := RunState.new("town", Vector2i(10, 10))
	run.cleared = true
	var sena: Dictionary = Story.people("town")[0]
	var f := Story.flags(run)
	var said := "".join(Story.lines(sena, f))
	assert_gt(said.length(), 0)
	var small := ""
	for n in 6:
		small += "".join(Story.next_words(sena, f, Story.talk_key(sena, f), n))
	assert_false(small.contains("仇を"))
	assert_false(said.contains("本物の勇者"))
	assert_false(said.contains("元・闇の騎士"))
	run.flags[Story.TRUE_END_FLAG] = true
	var f_true := Story.flags(run)
	assert_eq("".join(Story.lines(sena, f_true)), said, "告白前の町なので、クリア後会話は同じ")

func test_sena_and_toma_act2_guidance() -> void:
	var r := _run()
	for b in RunState.REGION_BOSSES:
		r.on_boss_killed(b, 0)
	r.on_boss_killed(Story.DARK_KING, 0)
	r.flags[Story.REVEAL_FLAG] = true
	for reg in RegionMemory.PLACES:
		r.flags[RegionMemory.memory_flag(reg)] = true
	var sena: Dictionary = Story.people("town")[0]
	var toma: Dictionary = Story.people(Story.INN_TOWN)[0]
	var fl := Story.flags(r)
	assert_false(fl["mina_wait"])
	assert_true(fl["mems"])
	assert_eq(Story.talk_key(sena, fl), "mems")
	var sena_mems := "".join(Story.lines(sena, fl))
	assert_string_contains(sena_mems, "霧の谷の古砦")
	assert_false(sena_mems.contains("ミナが待っている"), "クロノ撃破前の mems ではミナ待機と言わない")
	var sena_chat_mems := "".join(sena["chat_mems"][0])
	assert_string_contains(sena_chat_mems, "霧の谷の古砦")
	assert_false(sena_chat_mems.contains("ミナが待っている"))

	assert_eq(Story.talk_key(toma, fl), "midpoint")
	var toma_mid := "".join(Story.lines(toma, fl))
	assert_false(toma_mid.contains("消えた"), "クロノ撃破前に気配が消えたとは言わない")
	assert_string_contains(toma_mid, "砦")
	assert_string_contains(toma_mid, "気配")

	r.on_boss_killed(Story.GUARDIAN, 0)
	var fl2 := Story.flags(r)
	assert_true(fl2["mina_wait"])
	assert_eq(Story.talk_key(sena, fl2), "mina_wait")
	assert_string_contains("".join(Story.lines(sena, fl2)), "ミナが待っている")
	assert_true(sena.has("chat_mina_wait"))
	assert_string_contains("".join(sena["chat_mina_wait"][0]), "ミナが待っている")

## 11・12 は黒鎧の中の本物の勇者（僕・キミ）の言葉。7〜10 は闇の騎士（俺）（B-3）
func test_fragment_voice_names_the_right_person() -> void:
	for n in range(1, Story.FRAGMENTS.size() + 1):
		var real := n <= 6 or n >= 11
		assert_eq(Story.fragment_voice(n, true), "本物の勇者の記憶" if real else "闇の騎士の記憶", str(n))
		for word in (["俺"] if real else ["僕", "キミ"]):
			assert_false(Story.FRAGMENTS[n - 1].contains(word), "言葉づかいも同じ：%d" % n)
