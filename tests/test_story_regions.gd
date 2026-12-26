extends GutTest
## 四つの地方の話（2026-12-26 作り直し）：塔の目が見た2Dの絵（表）と、向きを変えると見える裏、そのあとの続き。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func _run(limit := 6000) -> bool:
	f.cutscene.auto = true
	for i in limit:
		if f.cutscene.mode == Cutscene.Mode.NONE:
			return true
		f.cutscene.step(0.1)
	return false

## ユーザーの決定（2026-12-26 18:18）：ぬしを倒したときに見えるのは、ブライトの見た絵と考えだけ。裏は「おもかげ灯し」で探しに行く
func test_after_the_boss_only_the_front_and_brights_thoughts():
	for i in StoryRegions.IDS.size():
		var r: String = StoryRegions.IDS[i]
		var steps: Array = StoryScenes.build(r + "_after", {"pages": Story.boss_beat(StoryRegions.BOSS[r]), "voice": i + 1})["steps"]
		assert_ne(steps[0][0], "stage", r + "：倒した所から始まる")
		assert_false(steps.any(func(st): return st[0] == "f_turn"), r + "：裏は まだ見えない")
		var eye := steps.find(["say", "eye", StoryRegions.LINES[r + "_eye"]])
		assert_gt(eye, 0, r)
		assert_true(steps.slice(eye + 1).any(func(st): return String(st[0]).begins_with("say")), r + "：そのあと、ブライトの考えを聞く")

func test_every_memory_shows_the_front_then_the_back():
	for r in StoryRegions.IDS:
		var steps: Array = StoryScenes.build(r + "_memory")["steps"]
		var turn := -1
		for i in steps.size():
			if steps[i][0] == "f_turn":
				assert_eq(turn, -1, r + "：回すのは1回")
				turn = i
		assert_gt(turn, 0, r)
		assert_eq(steps[turn - 1], ["say", "eye", StoryRegions.LINES[r + "_eye"]], r + "：塔の目の言葉のあとで回す")
		assert_true(String(steps[turn - 1][2]).ends_with("それだけだ。"), r)

## 絵の中の人は、立体になっても 同じ場所にいる。新しく見えるのは、塔の目から見えない所（絵では まっくら）に いた人だけ
## （2026-12-27 01:32 のユーザーの指摘「3Dに遷移したタイミングと立ち位置が違いすぎて分かりにくい」）
func test_people_in_the_picture_stay_where_they_are():
	for r in StoryRegions.IDS:
		var st: Dictionary = StoryRegions.picture(r)[1]
		var flat: Dictionary = st["flat"]
		assert_false(flat.has("paint"), r + "：絵だけに出る人は いない")
		for id in st["actors"]:
			var c := Vector2i((st["actors"][id][1] as Vector2).round())
			var dark: bool = flat["unseen"].any(func(u: Rect2i) -> bool: return u.has_point(c))
			assert_eq(id in flat["solid"], dark, "%s：%s は、見えない所にいるときだけ かくれる" % [r, id])
			if not dark:
				assert_true(st["actors"][id][0] in FlatMap.PEOPLE or st["actors"][id][0] in FlatMap.BIG, "%s：絵がある %s" % [r, id])
		for step in StoryRegions.front(r).slice(1) + StoryRegions.short_front(r):
			if step.size() > 1 and String(step[0]).trim_suffix("&") in ["walk", "pose", "emote", "hop", "face"]:
				assert_does_not_have(flat["solid"], step[1], "%s：表の %s" % [r, step])

## 回したあと、いなかった人が 見える所に とつぜん あらわれない。日が変わるときは、いちど暗くして 題を出す
func test_nobody_pops_up_after_the_turn():
	for r in StoryRegions.IDS:
		for step in StoryRegions.back(r):
			if step[0] == "stage":
				break
			if step[0] == "spawn" and step[2] in FlatMap.PEOPLE:
				assert_gt((step[3] as Vector2).y, 15.0, "%s：%s は、村のほうから歩いてくる" % [r, step[1]])

func test_the_same_day_is_seen_from_the_same_places():
	for row in [["mt", "そして、あの日――"], ["gr", "そして、あの朝――"]]:
		var steps: Array = StoryRegions.back(row[0])
		var at := steps.find_custom(func(s): return s[0] == "title&" and s[1] == row[1])
		assert_gt(at, 0, row[0])
		var actors: Dictionary = steps.slice(0, at).filter(func(s): return s[0] == "stage").back()[1]["actors"]
		var pic: Dictionary = StoryRegions.picture(row[0])[1]
		for id in pic["actors"]:
			if not id in pic["flat"]["solid"]:
				assert_eq(actors[id][1], pic["actors"][id][1], "%s：%s は、絵と同じ所" % [row[0], id])

func test_words_fit_the_box():
	for id in StoryRegions.LINES:
		var rows: PackedStringArray = String(StoryRegions.LINES[id]).split("\n")
		assert_lte(rows.size(), 3, id)
		for row in rows:
			assert_lte(row.length(), 20, "%s：%s" % [id, row])

func test_the_snake_ring_stays_on_the_ground():
	var map: HeightMap = SceneSets.load_set("snake_village")[0]
	for i in StoryRegions.RING_N:
		var p := StoryRegions.ring_at((i + 0.5) / StoryRegions.RING_N)
		var c := Vector2i(p.round())
		assert_true(map.in_bounds(c) and not map.is_void(c), "胴 %d %s" % [i, p])

## 輪は、頭から しっぽまで つながった一ぴきの大蛇（前は、輪とは べつの小さな蛇がいるように見えた。2026-12-26 22:30 のユーザーの指摘）
func test_the_ring_is_one_snake():
	var around := StoryRegions.ring(StoryRegions.GAP, true)
	assert_eq(around["head"][0], "snake_head_shut")
	assert_eq(around["tail"][0], "snake_tail")
	assert_false(around.values().any(func(a): return a[0] == "snake"), "ぬしの模型は まぜない")
	for look in ["coil", "snake_head", "snake_tail"]:
		assert_eq(ActorSprite.scale_of(look), ActorSprite.scale_of("coil"), look + " は同じ大きさ")
	assert_lt(ActorSprite.scale_of("snakelet"), 0.3, "守り神は、小さな蛇")

## つきとばす前に、前の夜のやりとりを見せる
func test_the_night_before_comes_before_the_push():
	var said: Array = StoryScenes.build("gr_memory")["steps"].filter(func(s): return s[0] == "say").map(func(s): return s[2])
	var t := StoryRegions.LINES
	assert_lt(said.find(t["gr_shut"]), said.find(t["gr_only"]))
	assert_lt(said.find(t["gr_hate"]), said.rfind(t["gr_never"]), "きらわれると決めてから、つきとばす")
	assert_has(said, t["gr_road"], "待っていた母親が だれかを言う")

func test_scenes_play_and_can_be_skipped():
	for row in [["mt", "mt_2", "mt_5"], ["gr", "gr_2", "gr_5"], ["lv", "lv_2", "lv_5"], ["cs", "gr_t", "cs_5"]]:
		var r: String = row[0]
		f.enter_area(LightMemory.CLUES[r][0], Vector2i(6, 6))
		FieldScenes.play_memory(f, r)
		assert_eq(f.cutscene.scene_id, r + "_memory")
		assert_true(_run(), r + "_memory が終わる")
		assert_true(f.player.controllable, r)
		f.enter_area(row[2], Vector2i(6, 6))
		FieldScenes.play(f, r + "_after", {"pages": Story.boss_beat(StoryRegions.BOSS[r]), "points": {"boss": f.player.mover.cell()}})
		assert_true(_run(), r + "_after が終わる")
		assert_true(f.player.controllable, r)
		assert_true(f._area_root.visible, r)
		f.run.on_boss_killed(StoryRegions.BOSS[r], 0)
		f.enter_area(row[1], Vector2i(6, 6))
		var who: String = StoryRegions.people(r + "_truth")[0]
		var p := FieldScenes.person(f, who)
		assert_false(p.is_empty(), who)
		var count: int = f._people.size()
		FieldScenes.play(f, r + "_truth", {"pages": Story.lines(p["person"], Story.flags(f.run))})
		assert_true(_run(), r + "_truth が終わる")
		assert_eq(f._people.size(), count, r)
		FieldScenes.play(f, r + "_after", {"pages": Story.boss_beat(StoryRegions.BOSS[r]), "points": {"boss": f.player.mover.cell()}})
		f.cutscene.auto = false
		for i in 40:
			f.cutscene.step(0.1)
		f.cutscene.skip_all()
		assert_eq(f.cutscene.mode, Cutscene.Mode.NONE, r)
		assert_true(f._area_root.visible, r)

func test_the_people_of_the_story_tell_the_rest_only_after_the_memory():
	assert_eq(StoryScenes.meet_scene("trav_mt", ""), "mt_tale")
	for row in [["trav_mt", "giant", "mem_mt", "mt_truth"], ["trav_gr", "snake", "mem_gr", "gr_truth"], ["trav_lv", "lava", "mem_lv", "lv_truth"], ["gord", "castle", "mem_cs", "cs_truth"]]:
		assert_eq(StoryScenes.meet_scene(row[0], row[1]), "", row[0] + "：倒しただけでは、まだ話さない")
		assert_eq(StoryScenes.meet_scene(row[0], row[2]), row[3], row[0] + "：裏を見たあとに、続きを話す")

func _meet_lava() -> void:
	f.run.on_boss_killed(Story.LAVA, 0)
	f.run.flags[LightMemory.memory_flag("lv")] = true
	f.enter_area("lv_2", Vector2i(6, 6))
	assert_true(FieldScenes.meet(f, FieldScenes.person(f, "trav_lv")))
	assert_true(_run())
	assert_true(f.dialogue.is_open(), "見せるか、だまっているかを選ぶ")
	assert_false(f.player.controllable, "選ぶまで動けない")

func test_showing_the_gate_is_remembered():
	_meet_lava()
	f.dialogue.choose(0)
	assert_eq(f.cutscene.scene_id, "lv_show")
	assert_true(_run())
	assert_true(f.player.controllable)
	assert_true(Story.flags(f.run)["lava_show"])
	assert_false(Story.flags(f.run)["lava_hide"])
	assert_false(FieldScenes.meet(f, FieldScenes.person(f, "trav_lv")), "同じ場面は1回だけ")

func test_hiding_the_gate_is_remembered():
	_meet_lava()
	f.dialogue.choose(1)
	assert_eq(f.cutscene.scene_id, "lv_hide")
	assert_true(_run())
	assert_true(f.player.controllable)
	assert_true(Story.flags(f.run)["lava_hide"])

func test_a_small_clue_waits_before_each_boss():
	for row in [["mt_4", "clue_mt", Story.GIANT], ["gr_4", "clue_gr", Story.SNAKE], ["cs_4", "clue_cs", Story.LORD], ["lv_4", "clue_lv", Story.LAVA]]:
		f.enter_area(row[0], Vector2i(6, 6))
		var p := FieldScenes.person(f, row[1])
		assert_false(p.is_empty(), row[1] + " が置かれる")
		if not p.is_empty():
			assert_true(Story.is_object(p["person"]["look"]), "歩きまわらない")

func test_boss_scene_is_queued():
	for r in StoryRegions.IDS:
		f._story_queue.clear()
		FieldScenes.queue_boss(f, StoryRegions.BOSS[r], Story.flags(f.run))
		assert_eq(f._story_queue[0][1], "@%s_after" % r)
