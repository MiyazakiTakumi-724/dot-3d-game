extends GutTest
## おもかげ灯し（2026-12-26 夜。ユーザーの決定：灯りを受け継いだ人の記憶を見る力）。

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

func test_route_leads_to_the_nearest_lamp():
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

func test_a_lamp_stays_by_each_clue_after_the_boss():
	for r in LightMemory.CLUES:
		f.run.on_boss_killed(StoryRegions.BOSS[r], 0)
		var p := _clue(r)
		assert_false(p.is_empty(), r + "：ぬしを倒したあとも残る")
		assert_string_contains("".join(Story.lines(p["person"], Story.flags(f.run))), "ランプ", r + "：ランプのことを書いてある")
		assert_true(p.has("lamp"), r + "：ランプの絵がある")

func test_the_lamp_answers_only_after_waking():
	var p := _clue("mt")
	f.player.mover.place(FieldScenes.beside(f, p["cell"]))
	assert_false(FieldLight.use(f), "目覚める前は使えない")
	assert_false(FieldScenes.meet(f, p))
	f.run.flags[LightMemory.FLAG] = true
	assert_false(FieldScenes.meet(f, p), "ぬしが まだ いるうちは、記憶を見ない")
	f.run.on_boss_killed(Story.GIANT, 0)
	assert_true(FieldLight.lamp_here(f).is_empty() or FieldLight.lamp_here(f)["person"]["id"] == "clue_mt")
	assert_true(FieldScenes.meet(f, p), "F でも見られる")
	assert_eq(f.cutscene.scene_id, "mt_memory")
	f.cutscene.skip_all()
	assert_true(LightMemory.seen(f.run.flags, "mt"))
	assert_false(FieldScenes.meet(f, p), "1回だけ")
	assert_string_contains("".join(Story.lines(p["person"], Story.flags(f.run))), "火が", "あとは、ランプに火がもどっている")

func test_using_it_by_the_lamp_shows_the_memory():
	f.run.flags[LightMemory.FLAG] = true
	f.run.on_boss_killed(Story.SNAKE, 0)
	var p := _clue("gr")
	for d in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		if f._walkable(p["cell"] + d):
			f.player.mover.place(p["cell"] + d)
	f._title_time = 0.0
	assert_string_contains(f.ui_message(), "おもかげ灯し")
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
	assert_ne(n.key_at("light", 0), 0, "おもかげ灯しにも、空いているキーが付く")
