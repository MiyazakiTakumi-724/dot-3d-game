extends GutTest
## 記憶の残滓視（旧・胸の灯りの力）。たき火のそばで記憶の断片を見、覚醒後は四つの地方の記憶の断片と未回収かけらへ導く。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each():
	Engine.time_scale = 1.0

func _run(limit := 6000) -> bool:
	for i in limit:
		if not f.cutscene.is_playing():
			return true
		f.cutscene.step(0.1)
		if f.cutscene.box.is_open():
			f.cutscene.press()
	return false

func _clue(region: String) -> Dictionary:
	f.enter_area(LightMemory.CLUES[region][0], Vector2i(6, 6))
	return FieldScenes.person(f, LightMemory.CLUES[region][1])

func test_counts_the_memories():
	var fl := {}
	assert_false(LightMemory.awake(fl))
	assert_eq(LightMemory.unseen_areas(fl), ["mt_4", "gr_4", "lv_4", "cs_4"])
	fl[LightMemory.memory_flag("gr")] = true
	assert_eq(LightMemory.seen_count(fl), 1)
	assert_eq(LightMemory.unseen_areas(fl), ["mt_4", "lv_4", "cs_4"])
	for r in LightMemory.CLUES:
		fl[LightMemory.memory_flag(r)] = true
	assert_true(LightMemory.all_seen(fl))
	assert_eq(LightMemory.region_of("clue_cs"), "cs")
	assert_eq(LightMemory.region_of("sena"), "")

func test_route_leads_to_the_nearest_thing():
	var w := Continent.build()
	var open := func(_ex): return true
	var r := LightMemory.route(w, "town", ["mt_4"], open)
	assert_eq(r["goal"], "mt_4")
	assert_not_null(r["exit"])
	# 出口をたどっていけば、かならず着く
	var at := "town"
	for i in 20:
		var step := LightMemory.route(w, at, ["mt_4"], open)
		if step["exit"] == null:
			break
		at = step["exit"].target
	assert_eq(at, "mt_4")
	assert_eq(LightMemory.route(w, "mt_4", ["gr_4", "mt_4"], open), {"goal": "mt_4", "exit": null})
	assert_eq(LightMemory.route(w, "town", ["mt_4"], func(_ex): return false), {})

func test_a_small_light_shows_on_each_thing_only_after_waking():
	for r in LightMemory.CLUES:
		f.run.on_boss_killed(StoryRegions.BOSS[r], 0)
		var p := _clue(r)
		assert_false(p.is_empty(), r + "：ぬしを倒したあとも残る")
		assert_false(f.heart_lights.has(p["node"]), r + "：目覚めるまでは、小さな灯りが見えない")
	f.run.flags[LightMemory.FLAG] = true
	for r in LightMemory.CLUES:
		var p := _clue(r)
		assert_true(f.heart_lights.has(p["node"]), r + "：目覚めたあとは、見える")

func test_from_the_start_he_can_see_his_own_past_by_a_campfire():
	f.enter_area("town", Vector2i(10, 10))
	assert_false(LightMemory.awake(f.run.flags))
	assert_true(FieldLight.use(f), "はじめから使える")
	assert_false(f.cutscene.is_playing(), "たき火から離れていると、見えない")
	assert_string_contains(f._notice_text, "記憶の断片")
	f._notice_time = 0.0
	f._title_time = 0.0
	f.light.update(9.0)
	for d in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		if f._walkable(f._campfire_cell + d):
			f.player.mover.place(f._campfire_cell + d)
	assert_true(FieldLight.recall_here(f))
	assert_string_contains(f.ui_message(), "記憶の残滓視")
	assert_string_contains(f.ui_message(), "記憶の断片")
	assert_true(FieldLight.use(f))
	assert_eq(f.cutscene.scene_id, "recall:1")
	assert_true(_run())
	assert_true(f.player.controllable)
	assert_false(FieldLight.recall_here(f), "ぬしを倒すまで、新しい思い出はない")
	f.run.on_boss_killed(Story.GIANT, 0)
	assert_true(FieldLight.recall_here(f), "ぬしを倒すと増える")
	f.light.update(9.0)
	assert_true(FieldLight.use(f))
	assert_eq(f.cutscene.scene_id, "recall:2")
	f.cutscene.skip_all()

func test_hearts_of_people_nearby_show_for_a_while():
	f.run.flags[LightMemory.FLAG] = true
	f.enter_area("town", Vector2i(10, 10))
	var sena := FieldScenes.person(f, "sena")
	f.player.mover.place(FieldScenes.beside(f, sena["cell"]))
	assert_true(FieldLight.use(f))
	assert_true(f.heart_lights.has(sena["node"]))
	for p in f._people:
		if Story.is_object(p["person"]["look"]):
			assert_false(f.heart_lights.has(p["node"]), "看板には ともらない")
	f.heart_lights._process(FieldLight.HEART_SEC + 0.1)
	assert_false(f.heart_lights.has(sena["node"]), "しばらくすると、見えなくなる")

func test_the_thing_answers_only_after_waking():
	var p := _clue("mt")
	f.player.mover.place(FieldScenes.beside(f, p["cell"]))
	assert_false(FieldScenes.meet(f, p), "目覚める前は、記憶を見られない")
	f.run.flags[LightMemory.FLAG] = true
	assert_false(FieldScenes.meet(f, p), "ぬしが まだ いるうちは、記憶を見ない")
	f.run.on_boss_killed(Story.GIANT, 0)
	assert_true(FieldLight.thing_here(f).is_empty() or FieldLight.thing_here(f)["person"]["id"] == "clue_mt")
	assert_true(FieldScenes.meet(f, p), "F でも見られる")
	assert_eq(f.cutscene.scene_id, "mt_memory")
	f.cutscene.skip_all()
	assert_true(LightMemory.seen(f.run.flags, "mt"))
	assert_false(FieldScenes.meet(f, p), "1回だけ")
	assert_string_contains("".join(Story.lines(p["person"], Story.flags(f.run))), "記憶の断片", "あとは、記憶の断片のことが書いてある")

func test_using_it_by_the_lamp_shows_the_memory():
	f.run.flags[LightMemory.FLAG] = true
	f.run.on_boss_killed(Story.SNAKE, 0)
	var p := _clue("gr")
	for d in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		if f._walkable(p["cell"] + d):
			f.player.mover.place(p["cell"] + d)
	f._title_time = 0.0
	assert_string_contains(f.ui_message(), "記憶の残滓視")
	assert_string_contains(f.ui_message(), "記憶の断片")
	assert_true(FieldLight.use(f))
	assert_eq(f.cutscene.scene_id, "gr_memory")
	assert_true(_run())
	assert_true(LightMemory.seen(f.run.flags, "gr"))
	assert_true(f.player.controllable)

func test_from_afar_the_light_shows_the_way():
	f.run.flags[LightMemory.FLAG] = true
	for b in RunState.REGION_BOSSES:
		f.run.on_boss_killed(b, 0)
	f.enter_area("town", Vector2i(10, 10))
	var t := FieldLight.target(f)
	assert_true(t.has("pos"))
	assert_has(["mt_4", "gr_4", "lv_4", "cs_4"], t["goal"])
	assert_true(FieldLight.use(f))
	assert_string_contains(f._notice_text, "記憶の残滓")
	assert_string_contains(f._notice_text, "記憶の断片")
	assert_gt(f._light_nodes.size(), 4, "光の粒が飛ぶ")
	assert_false(FieldLight.use(f), "続けては使えない")
	for i in 60:
		FieldLight.step(f, 0.1)
	assert_eq(f._light_nodes.size(), 0, "粒は消える")
	for r in LightMemory.CLUES:
		f.run.flags[LightMemory.memory_flag(r)] = true
	t = FieldLight.target(f)
	assert_true(Story.PHANTOM_REWARDS.get(t["goal"], "").begins_with("frag"), "ぜんぶ見たら、記憶のかけらのほう：%s" % t)

## 前の割り当てを保存していても、新しい動作のキーが重なって ぜんぶ元に戻ったりしない
func test_new_key_does_not_reset_saved_binds():
	var k := KeyBinds.new()
	assert_eq(k.key_at("light", 0), KEY_G)
	var old := k.to_dict()
	old.erase("light")
	old["hook"] = [KEY_G]
	old["spin"] = [KEY_X]
	var n := KeyBinds.new()
	n.load_dict(old)
	assert_eq(n.key_at("hook", 0), KEY_G)
	assert_eq(n.key_at("spin", 0), KEY_X, "変えたキーは残る")
	assert_ne(n.key_at("light", 0), KEY_G)
	assert_ne(n.key_at("light", 0), 0, "記憶の残滓視にも、空いているキーが付く")

func test_fourth_memory_notice_checks_chrono_not_seal():
	f.run.flags[LightMemory.FLAG] = true
	for b in RunState.REGION_BOSSES:
		f.run.on_boss_killed(b, 0)
	f.run.on_boss_killed(Story.DARK_KING, 0)
	for r in ["mt", "gr", "lv"]:
		f.run.flags[LightMemory.memory_flag(r)] = true
	assert_true(f.run.seal_broken())
	assert_false(f.run.is_boss_defeated(Story.GUARDIAN))
	f.enter_area("cs_4", Vector2i(6, 6))
	FieldScenes.play_memory(f, "cs")
	f.cutscene.skip_all()
	assert_string_contains(f._notice_text, "忘却の古砦")
	assert_false(f._notice_text.contains("ミナが 待っている"), "クロノ撃破前はミナ待機と言わない")
	assert_false(f._notice_text.contains("黒い王"), "旧文言『黒い王』を出さない")

	f.run.on_boss_killed(Story.GUARDIAN, 0)
	f.run.flags.erase(LightMemory.memory_flag("cs"))
	f._notice_text = ""
	FieldScenes.play_memory(f, "cs")
	f.cutscene.skip_all()
	assert_string_contains(f._notice_text, "塔の 門の 前で、ミナが 待っている")
