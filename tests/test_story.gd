extends GutTest
## ストーリー（2026-11-26 の4回目の直し）：言葉は進み具合で変わる。霧の門と村の裏口の霧。

func _run() -> RunState:
	return RunState.new("town", Vector2i(10, 10))

func test_flags_follow_progress() -> void:
	var r := _run()
	var f := Story.flags(r)
	assert_false(f["boss1"])
	assert_false(f["mist"])
	r.on_boss_killed("岩転がしの巨人", 0)
	assert_true(Story.flags(r)["boss1"])
	assert_false(Story.flags(r)["mist"])
	r.on_boss_killed("草むらの大蛇", 0)
	assert_true(Story.flags(r)["mist"], "ぬしを2体で霧が薄くなる")
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_true(Story.flags(r)["dark_king"])

func test_lines_change_with_progress() -> void:
	var sena: Dictionary = Story.people("town")[0]
	var r := _run()
	var first := Story.lines(sena, Story.flags(r))
	assert_gt(first.size(), 0)
	r.on_boss_killed("岩転がしの巨人", 0)
	r.on_boss_killed("草むらの大蛇", 0)
	var later := Story.lines(sena, Story.flags(r))
	assert_ne(first, later, "霧が薄くなると、セナの言葉が変わる")

func test_mist_gate_and_keepsake_door() -> void:
	var r := _run()
	assert_false(r.can_open_door(Story.MIST_DOOR))
	assert_eq(r.mist_bosses_left(), 2)
	r.on_boss_killed("満ち引きする溶岩", 0)
	r.on_boss_killed("廃城の主", 0)
	assert_true(r.can_open_door(Story.MIST_DOOR))
	assert_false(r.can_open_door(Story.KEEP_DOOR))
	r.inventory.add(Story.KEEPSAKE)
	assert_true(r.can_open_door(Story.KEEP_DOOR), "対のお守りで村の裏口の霧が晴れる")
	assert_true(ItemCatalog.is_key(Story.KEEPSAKE), "お守りは売れない")

func test_every_person_has_words_that_fit() -> void:
	var f := {}
	for area_id in Story.PEOPLE:
		for p in Story.people(area_id):
			var convs: Array = []
			for t in p["talk"]:
				convs.append(t[1])
			convs.append_array(p.get("chat", []))
			for conv in convs:
				for page in conv:
					var rows: PackedStringArray = String(page).split("\n")
					assert_lte(rows.size(), 3, "%s のページは3行まで" % p["id"])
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
	assert_eq(Story.PROLOGUE.size(), 1, "はじまりの黒い画面の言葉は、ユーザーが決めた1ページだけ（2026-12-26 夜）")
	var a := Story.ending({"all_frags": true})
	var b := Story.ending({"all_frags": false})
	assert_ne(a, b, "記憶のかけらを すべて集めたかで終わりの言葉が変わる（2026-11-27）")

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
	assert_does_not_have(ids, "mina_gate", "塔の門の前にいるのは、封印が解けてから")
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

# ---------------------------------------------------------------- 2026-11-27：看板は1つずつ・人が歩く・読む間はカメラを止める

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
		held[Trial.GATE] = true  # 試練の階段の門（2026-12-24）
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

## 2026-11-27：話しかけるたびに言葉が変わる。進み具合の話を聞いたら、次からは世間話を順に。進むと、また新しい話から。
func test_talking_again_gives_small_talk_in_turn() -> void:
	var sena: Dictionary = Story.people("town")[0]
	var f := {}
	assert_eq(Story.next_words(sena, f, null, 0), Story.lines(sena, f), "はじめは今の話")
	var key := Story.talk_key(sena, f)
	assert_eq(Story.next_words(sena, f, key, 0), sena["chat"][0])
	assert_eq(Story.next_words(sena, f, key, 1), sena["chat"][1])
	assert_eq(Story.next_words(sena, f, key, sena["chat"].size()), sena["chat"][0], "ひとまわりしたら はじめから")
	var later := {"mist": true}
	assert_eq(Story.next_words(sena, later, key, 3), Story.lines(sena, later), "進むと、新しい話を まず聞く")

func test_every_villager_has_small_talk() -> void:
	for area_id in Story.PEOPLE:
		for p in Story.people(area_id):
			if p["look"] in ["hunter", "elder", "smith", "child", "granny", "traveler"]:
				assert_gt(p.get("chat", []).size(), 1, "%s は世間話を持つ" % p["id"])

func test_field_remembers_what_was_heard() -> void:
	var f = _field()
	var hana: Dictionary = {}
	Requests.accept(f.run, "hana_yarn")  # 頼みごとを終えて、もう頼みがないとき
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

# ---------------------------------------------------------------- 2026-11-27：ユーザーの決めたストーリーの直し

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
	assert_eq(Story.bright_voice_after("廃城の主", r), Story.BRIGHT_VOICE[0], "どの地方からでも1つ目")
	r.on_boss_killed("岩窟のぬし", 0)
	assert_eq(Story.bright_voice_after("岩窟のぬし", r), [], "隠しボスでは聞こえない")
	r.on_boss_killed("岩転がしの巨人", 0)
	assert_eq(Story.bright_voice_after("岩転がしの巨人", r), Story.BRIGHT_VOICE[1])
	assert_eq(Story.BRIGHT_VOICE.size(), Story.STORY_BOSSES.size())
	for b in Story.STORY_BOSSES:
		assert_true(BossKind.DATA.has(b), b)

func test_tower_waits_for_the_dark_king() -> void:
	var r := _run()
	for b in RunState.REGION_BOSSES:
		r.on_boss_killed(b, 0)
	assert_true(Story.flags(r)["regions"])
	assert_false(Story.flags(r)["seal"])
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_true(Story.flags(r)["seal"])

func test_sena_moves_to_the_fort_and_the_tower() -> void:
	var r := _run()
	var town_sena: Dictionary = Story.people("town")[0]
	var fort_sena: Dictionary = Story.people("mv_4")[0]
	var tower_sena: Dictionary = Story.people("tw_1")[0]
	assert_eq(fort_sena["id"], "sena_fort")
	assert_eq(tower_sena["id"], "sena_tower")
	assert_true(Story.present(town_sena, Story.flags(r)))
	assert_false(Story.present(fort_sena, Story.flags(r)))
	r.visit("mv_2")
	assert_true(Story.present(fort_sena, Story.flags(r)), "谷のたき火まで来ると、村の裏口の前で待っている")
	assert_false(Story.present(town_sena, Story.flags(r)), "そのあいだ町にはいない")
	var said := "".join(Story.lines(fort_sena, Story.flags(r)))
	assert_string_contains(said, "お前まで 失いたくない")
	for b in RunState.REGION_BOSSES:
		r.on_boss_killed(b, 0)
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_false(Story.present(fort_sena, Story.flags(r)))
	assert_true(Story.present(town_sena, Story.flags(r)), "決意するまでは、町で相談に のってくれる")
	assert_false(Story.present(tower_sena, Story.flags(r)))
	r.flags[LightMemory.RESOLVE] = true
	assert_true(Story.present(tower_sena, Story.flags(r)), "封印が解けると、塔のふもとで止めに来る")
	assert_false(Story.present(town_sena, Story.flags(r)))
	r.on_boss_killed(Story.BRIGHT, 0)
	assert_true(Story.present(town_sena, Story.flags(r)), "終わったら町へ戻る")

func test_endings_depend_on_fragments() -> void:
	assert_eq(Story.ending({"all_frags": false}), Story.BAD_ENDING)
	assert_string_contains("".join(Story.BAD_ENDING), "やはり 人間は 愚かだ")
	assert_eq(Story.ending({"all_frags": true}), Story.TRUE_PRELUDE)
	assert_eq(Story.CHOICES.size(), 2)
	assert_string_contains(Story.ending_after("break").back(), "ほんとうの おわり")
	assert_string_contains(Story.ending_after("sleep").back(), "ほんとうの おわり")
	assert_ne(Story.ending_after("break"), Story.ending_after("sleep"))

func test_father_is_dan() -> void:
	var said := ""
	for p in Story.people("mv_5"):
		said += "".join(Story.lines(p, {}))
	assert_string_contains(said, "ダン")

func test_full_screen_pages_fit() -> void:
	var all: Array = Story.PROLOGUE + Story.BAD_ENDING + Story.TRUE_PRELUDE + Story.ENDING_BREAK + Story.ENDING_SLEEP
	for b in Story.BRIGHT_VOICE:
		all.append_array(b)
	all.append_array(Story.CHARM_BEAT + Story.GARDE_OPEN + Story.GARDE_BEAT + Story.GARDE_LATE)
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

func test_bad_end_reveals_remaining_fragments_on_world_map() -> void:
	assert_string_contains("".join(Story.BAD_ENDING), "地図の上")
	var w := Continent.build()
	var r := RunState.new("town", Continent.START_CELL)
	var view := WorldMapView.new()
	view.setup(w, r)
	add_child_autofree(view)
	assert_eq(view.fragment_marks().size(), 0, "バッドエンド前はかけらの印を出さない")

	r.flags[Story.BAD_END_FLAG] = true
	assert_eq(view.fragment_marks().size(), 12, "バッドエンド後は未取得のかけらエリア12か所に印が出る")
	r.flags["phantom:hills"] = true
	r.flags[Story.fragment_flag(1)] = true
	var marks := view.fragment_marks()
	assert_eq(marks.size(), 11)
	assert_false("hills" in marks, "拾ったかけらの印は消える")

	for i in range(2, Story.FRAGMENTS.size() + 1):
		r.flags[Story.fragment_flag(i)] = true
	assert_eq(view.fragment_marks().size(), 0, "すべて集めたら印は消える")

func test_town_npcs_mention_hero_house() -> void:
	var town_sena: Dictionary = Story.people("town")[0]
	var inn_toma: Dictionary = Story.people(Story.INN_TOWN)[0]
	assert_string_contains("".join(town_sena["chat"].back()), "青い提灯")
	assert_string_contains("".join(inn_toma["chat"].back()), "ベッド")

## ポーズ中に会話ウィンドウへクリックが届いてもページが進まない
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

## 進み具合で変わる世間話（chat_<条件>）は、その人の talk にある条件だけに付く。長さも同じ決まり（2026-12-26）
func test_changing_small_talk_matches_the_talk():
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

## 選んだ終わりで、町の人の言葉が変わる。終わったあとは「仇を討つ気か」とは言わない
func test_town_remembers_the_ending():
	var run := RunState.new("town", Vector2i(10, 10))
	run.cleared = true
	var sena: Dictionary = Story.people("town")[0]
	var said := {}
	for choice in Story.CHOICE_IDS:
		run.flags[Story.ENDING_FLAG] = choice
		var f := Story.flags(run)
		said[choice] = "".join(Story.lines(sena, f))
		var small := ""
		for n in 6:
			small += "".join(Story.next_words(sena, f, Story.talk_key(sena, f), n))
		assert_false(small.contains("仇を"), choice)
		assert_string_contains(small, "黒い 光が")
	assert_ne(said["break"], said["sleep"])
