extends GutTest
## 四つの地方の話（2026-12-28 作り直し。設計は docs/superpowers/specs/2026-12-28-boss-stories.md）：塔の目が見た2Dの絵（表）と、向きを変えると見える裏、そのあとの続き。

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
		var popped := []
		for step in StoryRegions.back(r):
			if step[0] == "stage":
				break
			if step[0] == "spawn" and step[2] in FlatMap.PEOPLE and (step[3] as Vector2).y <= 15.0:  # 村のほうから歩いてくる人はよい
				popped.append(step[1])
		assert_eq(popped, [], r)

func test_the_same_day_is_seen_from_the_same_places():
	for row in [["mt", "そして、あの日――"], ["gr", "そして、あの朝――"], ["lv", "そして、あの夜――"], ["cs", "そして、あの朝――"]]:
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

## 山岳：しばってくれと頼むのは巨人のほう。表では人の言葉に聞こえ、うらで だれの声か分かる
func test_the_giant_asks_to_be_chained():
	var t := StoryRegions.LINES
	assert_ne(_speaker(StoryRegions.front("mt"), t["mt_more"]), "beast", "表では、巨人の声とは分からない")
	assert_eq(_speaker(StoryRegions.back("mt"), t["mt_more"]), "beast", "うらで、巨人が言ったと分かる")
	assert_true(_before("mt", "mt_bind", "mt_more"), "頼んでから、しばられる")

## 草原：きらわれて追い出すと決めてから、つきとばす。大蛇が息子をほしがったことが先に分かる
func test_the_mother_decides_before_she_pushes():
	assert_true(_before("gr", "gr_give", "gr_hate"))
	assert_true(_before("gr", "gr_hate", "gr_never", true))

## 山岳：ブライトの絵にも、人と巨人が友だちだった所がある（2026-12-28 15:32 のユーザーの決定）。くさりの絵より先、くさりのない巨人で
func test_bright_also_saw_that_they_were_friends():
	var steps := StoryRegions.front("mt")
	var stages := steps.filter(func(st): return st[0] == "stage")
	assert_eq(stages.size(), 2)
	for st in stages:
		assert_true(st[1].has("flat"), "塔の目が見た絵は、平らな絵")
	assert_eq(stages[0][1]["actors"]["beast"][0], "giant_free")
	assert_eq(stages[1][1]["actors"]["beast"][0], "giant")
	var said := steps.filter(func(st): return st[0] == "say").map(func(st): return st[2])
	assert_lt(said.find(StoryRegions.LINES["mt_day"]), said.find(StoryRegions.LINES["mt_pull"]))
	assert_eq(_speaker(steps, StoryRegions.LINES["mt_day"]), "eye", "ブライトも、友だちだったと知っている")

## 溶岩：昼間に わけを聞かれても、男も知らない（2026-12-28 15:32 のユーザーの指摘「真相を昼間に話せばいいだけ」への直し）。鐘がとまって、溶岩が起きる
func test_the_bell_man_did_not_know_the_reason():
	assert_true(_before("lv", "lv_dad", "lv_song"), "父も わけを知らない")
	assert_true(_before("lv", "lv_ask", "lv_dunno"), "昼間に、わけを聞かれている")
	assert_eq(_speaker(StoryRegions.back("lv"), StoryRegions.LINES["lv_dunno"]), "bell_man")
	assert_true(_before("lv", "lv_dunno", "lv_out"))
	assert_true(_before("lv", "lv_out", "lv_stop"))
	assert_true(_before("lv", "lv_stop", "lv_wake"), "鐘がとまったから、起きる")
	assert_true(_before("lv", "lv_call", "lv_know"), "町の人は、しずまる前に逃げてしまう")
	assert_true(_before("lv", "lv_know", "lv_good"))
	for id in StoryRegions.LINES:
		assert_false(String(StoryRegions.LINES[id]).contains("静かにな"), id)

## 廃城：麦は焼かない。鉄の格子を落として、城の中へ閉じこめる（2026-12-28 15:32 のユーザーの決定）
func test_the_wheat_is_shut_in_not_burned():
	for steps in [StoryRegions.front("cs"), StoryRegions.short_front("cs"), StoryRegions.back("cs")]:
		assert_true(steps.any(func(st): return st[0] == "spawn" and st[2] == "bars"), "格子が落ちる")
		assert_false(steps.any(func(st): return st[0] == "spawn" and st[2] == "fire"), "火は つけない")
	for sack in StoryCastle.SACKS:
		assert_lt(sack.y, StoryCastle.GATE_Y, "麦は、格子の中")
	for text in StoryRegions.LINES.values() + [StoryEnding.LINES["cs"], str(Story.BRIGHT_VOICE), str(Story.PEOPLE)]:
		assert_false(RegEx.create_from_string("麦[^。]*(焼い|焼き|もやし)").search(String(text).replace("\n", "")) != null, text.left(40))
	assert_true(_before("cs", "cs_dont", "cs_keep"), "すてたり もやしたり できないわけを、先に言う")
	assert_true(_before("cs", "cs_traitor", "cs_window"))
	assert_true(_before("cs", "cs_road", "cs_alive"))

## 廃城：だれも毒と知らないうちに、王がさいしょに食べる（毒見ではない。2026-12-28 03:02 のユーザーの決定）
func test_nobody_knew_the_wheat_was_poison():
	assert_true(_before("cs", "cs_yum", "cs_poison"))
	assert_true(_before("cs", "cs_poison", "cs_dont"))
	assert_true(_before("cs", "cs_dont", "cs_stop"))
	for id in StoryRegions.LINES:
		assert_false(String(StoryRegions.LINES[id]).contains("毒見"), id)
	for area in Story.PEOPLE:
		for who in Story.PEOPLE[area]:
			assert_false(str(who).contains("毒見"), who["id"])

## 続きでは、遊ぶ人が自分の手で 1つだけ何かをする（溶岩は、話すか だまっているかを選んだあと）
func test_the_player_does_one_thing_in_each_tale():
	for row in [["mt_truth", 1], ["gr_truth", 1], ["lv_truth", 0], ["lv_show", 1], ["lv_hide", 1], ["cs_truth", 1]]:
		var steps := StoryRegions.steps(row[0], _pages(12))
		assert_eq(steps.filter(func(st): return st[0] == "go").size(), row[1], row[0])

## 話の続きのページは、場面が使う数と同じ
func test_the_talk_has_every_page_the_scene_uses():
	for row in [["mt_2", "trav_mt", "mem_mt", "mt_truth"], ["gr_2", "trav_gr", "mem_gr", "gr_truth"], ["lv_2", "trav_lv", "mem_lv", "lv_truth"], ["gr_t", "gord", "mem_cs", "cs_truth"]]:
		var who: Dictionary = Story.PEOPLE[row[0]].filter(func(p): return p["id"] == row[1])[0]
		var pages: Array = who["talk"].filter(func(t): return t[0] == row[2])[0][1]
		var marks := _pages(pages.size())
		var used := {}
		for st in StoryRegions.steps(row[3], marks):
			for v in st:
				if v is String and v in marks:
					used[v] = true
		assert_eq(used.size(), pages.size(), row[3])

## 名前は4つの話で まとめて引くので、同じ id を ちがう人に使わない
func test_no_two_people_share_an_id():
	var seen := {}
	for r in StoryRegions.IDS:
		var names: Dictionary = StoryRegions.tale(r).get_script_constant_map()["NAMES"]
		for id in names:
			assert_eq(seen.get(id, names[id]), names[id], "%s：%s" % [r, id])
			seen[id] = names[id]

func _pages(n: int) -> Array:
	return range(n).map(func(i): return "ページ%d。" % i)

func _speaker(steps: Array, text: String) -> String:
	for st in steps:
		if st[0] == "say" and st[2] == text:
			return st[1]
	return "（言っていない）"

## 記憶の場面で、言葉 a が言葉 b より先に出るか（last なら、b の さいごに出る所と くらべる）。
func _before(r: String, a: String, b: String, last := false) -> bool:
	var said: Array = StoryScenes.build(r + "_memory")["steps"].filter(func(st): return st[0] == "say").map(func(st): return st[2])
	var i := said.find(StoryRegions.LINES[a])
	var j := said.rfind(StoryRegions.LINES[b]) if last else said.find(StoryRegions.LINES[b])
	return i >= 0 and i < j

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

func test_telling_the_truth_is_remembered():
	_meet_lava()
	f.dialogue.choose(0)
	assert_eq(f.cutscene.scene_id, "lv_show")
	assert_true(_run())
	assert_true(f.player.controllable)
	assert_true(Story.flags(f.run)["lava_show"])
	assert_false(Story.flags(f.run)["lava_hide"])
	assert_false(FieldScenes.meet(f, FieldScenes.person(f, "trav_lv")), "同じ場面は1回だけ")

func test_keeping_silent_is_remembered():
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
