extends GutTest
## 第2部（闇の騎士を倒したあと）の道案内と、順番を変えて進めたときの言葉（2027-01-02、追加レビュー B-4・B-5・B-10）。

var f

func before_each() -> void:
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	for b in RunState.REGION_BOSSES + ["双子", Story.DARK_KING]:
		f.run.on_boss_killed(b, 0)
	f.run.flags[Story.REVEAL_FLAG] = true
	f.run.flags[LightMemory.FLAG] = true

func after_each() -> void:
	get_tree().paused = false

func _see(regions: Array) -> void:
	for r in regions:
		f.run.flags[LightMemory.memory_flag(r)] = true

func _see_all() -> void:
	_see(LightMemory.CLUES.keys())

func _person(area: String, id: String) -> Dictionary:
	for p in Story.people(area):
		if p["id"] == id:
			return p
	return {}

func _words(area: String, id: String) -> String:
	return "".join(Story.lines(_person(area, id), Story.flags(f.run)))

func _chats(area: String, id: String) -> String:
	var p := _person(area, id)
	return str(p.get("chat_" + Story.talk_key(p, Story.flags(f.run)), p.get("chat", [])))

# ---------------------------------------------------------------- G の道案内（B-5 の2）

func test_light_leads_to_the_next_step_of_the_story() -> void:
	f.enter_area("town", Vector2i(10, 10))
	assert_has(["mt_4", "gr_4", "lv_4", "cs_4"], FieldLight.target(f)["goal"], "1. まだ見ていない記憶の断片")
	_see_all()
	var t := FieldLight.target(f)
	assert_eq(t["goal"], "mv_4", "2. 古砦の霧を払う、割れた紋章")
	f.run.inventory.add(Story.KEEPSAKE, 1)
	t = FieldLight.target(f)
	assert_eq(t["goal"], "mv_5", "3. 忘却の番人クロノ")
	assert_string_contains(t["text"], "忘却の")
	f.run.on_boss_killed(Story.GUARDIAN, 0)
	f.enter_area("town", Vector2i(10, 10))
	t = FieldLight.target(f)
	assert_eq(t["goal"], "town", "4. 塔の門の前のミナ")
	assert_string_contains(t["text"], "ミナ")
	assert_eq(t["pos"], HeightMap.cell_center(FieldScenes.person(f, "mina_gate")["cell"]))
	f.run.flags[LightMemory.RESOLVE] = true
	t = FieldLight.target(f)
	assert_true(Story.PHANTOM_REWARDS.get(t["goal"], "").begins_with("frag"), "5. 未回収の記憶のかけら：%s" % t)
	for id in Story.PHANTOM_REWARDS:
		f.run.flags["phantom:" + id] = true
	assert_eq(FieldLight.target(f)["goal"], "tw_4", "6. 塔の最上階")
	f.run.on_boss_killed(Story.BRIGHT, 0)
	f.run.finish_story()
	assert_eq(FieldLight.target(f), {}, "クリアのあとは、導く先がない")

func test_light_points_at_the_boss_in_the_same_area() -> void:
	_see_all()
	f.run.inventory.add(Story.KEEPSAKE, 1)
	f.enter_area("mv_5", Vector2i(22, 24))
	var t := FieldLight.target(f)
	assert_eq(t["goal"], "mv_5")
	assert_eq(t["pos"], f.bosses[0].walker.pos)

# ---------------------------------------------------------------- たき火の記憶（B-10）

func test_new_recall_plays_at_the_campfire_even_in_the_second_half() -> void:
	f.enter_area("town", Vector2i(10, 10))
	f.player.mover.place(f.run.respawn_cell())
	assert_true(f.near_campfire())
	assert_true(FieldLight.recall_here(f), "まだ見ていない記憶があることを画面に出す")
	assert_true(FieldLight.use(f))
	assert_true(f.cutscene.scene_id.begins_with("recall:"))
	f.cutscene.skip_all()
	for id in StoryRecall.all_ids():
		f.run.flags[StoryScenes.seen_flag(id)] = true
	f.light.wait = 0.0
	assert_false(FieldLight.recall_here(f))
	assert_true(FieldLight.use(f))
	assert_false(f.cutscene.is_playing(), "ぜんぶ見ていれば、たき火のそばでも次の行き先を教える")
	assert_gt(f._light_nodes.size(), 0)

# ---------------------------------------------------------------- ミナの決意のあと（B-4）

func test_mina_at_the_gate_does_not_repeat_herself() -> void:
	_see_all()
	f.run.on_boss_killed(Story.GUARDIAN, 0)
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.meet(f, FieldScenes.person(f, "mina_gate")))
	for i in 4:
		if f.cutscene.is_playing():
			f.cutscene.skip_all()
	var mina := FieldScenes.person(f, "mina_gate")
	assert_false(mina.is_empty(), "見送っている間は、門の前にいる")
	assert_false(FieldScenes.meet(f, mina), "決意の場面を くり返さない")
	var words := _words("town", "mina_gate")
	assert_false(words.contains("待って！"))
	assert_string_contains(words, "いってらっしゃい")

# ---------------------------------------------------------------- セナの見送り（B-5 の1）

func test_sena_waits_where_the_hero_always_passes() -> void:
	_see_all()
	f.run.on_boss_killed(Story.GUARDIAN, 0)
	f.run.flags[LightMemory.RESOLVE] = true
	assert_true(_person("tw_1", "sena_tower").is_empty(), "たき火で飛ぶと通らない tw_1 では待たない")
	var info: Dictionary = Continent.load_map(f.world.area("tw_3"))[1]
	f.run.set_checkpoint("tw_3", info["checkpoint"])
	f.enter_area("tw_3", f.run.respawn_cell())
	var sena := FieldScenes.person(f, "sena_tower")
	assert_false(sena.is_empty())
	f.scenes_on = true
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "sena_tower", "たき火で飛んでくると、すぐ声をかけられる")
	f.cutscene.skip_all()
	f.run.flags[Story.BAD_END_FLAG] = true
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "sena_tower", "かけら不足エンドのあとは、励ましに変わる")
	f.cutscene.skip_all()
	f.scenes_on = false

func test_sena_sees_the_hero_coming_up_the_stairs_too() -> void:
	var at: Vector2i = _person("tw_3", "sena_tower")["cell"]
	for ex in f.world.area("tw_3").exits:
		if ex.target == "tw_4":
			var info: Array = Continent.load_map(f.world.area("tw_3"))
			var from: Vector2i = Vector2i(17, 1)
			var path := HeightPath.find(info[0], from, Vector2i(17, 31), 1, 3)
			assert_gt(path.size(), 0)
			assert_true(path.any(func(c): return Vector2(c - at).length() * HeightMap.CELL_PX <= StoryScenes.MEET_RANGE), "tw_2 から歩いて最上階へ行く道でも、声がとどく")

# ---------------------------------------------------------------- 進む順番（B-5 の3〜5）

func test_valley_line_fits_the_memories_already_seen() -> void:
	var said := func() -> String:
		f.run.undo_boss(Story.GUARDIAN)
		f._story_queue.clear()
		f.run.on_boss_killed(Story.GUARDIAN, 0)
		FieldScenes.queue_boss(f, Story.GUARDIAN, Story.flags(f.run))
		var says: Array = StoryScenes.build("valley_truth", f._story_queue[0][2])["steps"].filter(func(st): return st[0] == "say" and st[1] == "hero")
		return says.back()[2]
	var before: String = said.call()
	assert_string_contains(before, "まだ")
	_see_all()
	var after: String = said.call()
	assert_ne(after, before)
	assert_false(after.contains("まだ"))
	f._story_queue.clear()

func test_castle_traveler_waits_until_gord_has_heard() -> void:
	_see(["cs"])
	assert_false(_words("cs_2", "trav_cs").contains("消えた"), "まだランプは消えていない")
	assert_string_contains(_words("cs_2", "trav_cs"), "ゴード")
	assert_false(_chats("cs_2", "trav_cs").contains("花を植え"))
	f.run.flags[StoryScenes.seen_flag("cs_truth")] = true
	assert_string_contains(_words("cs_2", "trav_cs"), "消えた")
	assert_string_contains(_chats("cs_2", "trav_cs"), "花を植え")

func test_tower_traveler_knows_the_dark_knight_has_fallen() -> void:
	assert_false(_words("tw_1", "trav_tw").contains("騎士がいるらしい"))
	f.run.undo_boss(Story.DARK_KING)
	for k in [Story.REVEAL_FLAG, LightMemory.FLAG]:
		f.run.flags.erase(k)
	assert_string_contains(_words("tw_1", "trav_tw"), "騎士がいるらしい")
