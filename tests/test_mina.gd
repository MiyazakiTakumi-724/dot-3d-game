extends GutTest
## 幼なじみのミナ（2026-12-26 夜）。ユーザーの決定：町でずっと暮らし、途中までは思い出話。ぬしを倒すたびに、人は滅ぶべきなのか悩んで相談する。
## 子守歌の続きをきっかけに「こころ灯り」に目覚め、四つの裏を探しに行き、塔に挑むと決める。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each():
	Engine.time_scale = 1.0

func _mina() -> Dictionary:
	for p in Story.people("town"):
		if p["id"] == "mina":
			return p
	return {}

func _beat(n: int, king := false) -> void:
	for b in RunState.REGION_BOSSES.slice(0, n) + ([Story.DARK_KING] if king else []):
		if not f.run.is_boss_defeated(b):
			f.run.on_boss_killed(b, 0)

func _see_all() -> void:
	f.run.flags[LightMemory.FLAG] = true
	for r in LightMemory.CLUES:
		f.run.flags[LightMemory.memory_flag(r)] = true

func _near(id: String) -> void:
	f.player.mover.place(FieldScenes.beside(f, FieldScenes.person(f, id)["cell"]))

func _run_to_end() -> bool:
	for i in 6000:
		if not f.cutscene.is_playing():
			return true
		f.cutscene.step(0.1)
		if f.cutscene.box.is_open():
			f.cutscene.press()
	return false

func test_she_talks_about_memories_until_late():
	var m := _mina()
	assert_string_contains("".join(Story.lines(m, {})), "かくれんぼ")
	for key in ["", "boss1", "mist", "keepsake", "dark_king"]:
		var said := "".join(Story.lines(m, {key: true} if key != "" else {}))
		assert_false("おくに" in said or "ちいさな 灯り" in said, "大事な話は、終盤まで言わない（%s）" % key)
	var chat := ""
	for c in m["chat"]:
		chat += "".join(c)
	assert_string_contains(chat.replace("\n", " "), "もらう まえ", "伏線：灯りをもらう前の日まで見える、ふしぎ")
	var key := Story.talk_key(m, {})
	for n in m["chat"].size():
		assert_false("まえの 日" in "".join(Story.next_words(m, {}, key, n)), "主人公が気づくまでは、言わない")
		assert_false("?" in "".join(Story.next_words(m, {"old_day": true}, key, n)), "条件の名前は、画面に出さない")
	assert_string_contains("".join(Story.next_words(m, {"old_day": true}, key, 0)), "わすれちゃう", "気づいたら、いちばんに話す")
	assert_string_contains(chat, "はんぶんこ", "伏線：わける")

func test_grave_does_not_have_her_name():
	var said := ""
	for p in Story.people("mv_5"):
		if p["id"] == "grave_all":
			said = "".join(Story.lines(p, {}))
	assert_string_contains(said, "ミナの 名前だけは ない")

func test_hero_asks_mina_after_each_of_the_first_three_lords():
	f.scenes_on = true
	_near("mina")
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "ぬしを倒す前は、向こうから来ない")
	for n in [1, 2, 3]:
		_beat(n)
		f.enter_area("town", Vector2i(10, 10))
		_near("mina")
		FieldScenes.step(f)
		assert_eq(f.cutscene.scene_id, "mina_ask:%d" % n)
		assert_true(_run_to_end())
		assert_true(f.player.controllable)
		FieldScenes.step(f)
		assert_false(f.cutscene.is_playing(), "1体につき1回だけ")
	assert_false(FieldLight.awake(f))

func test_hero_can_ask_sena_too():
	assert_eq(StoryMina.ask_due("sena", {}, 0), "")
	_beat(1)
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.meet(f, FieldScenes.person(f, "sena")))
	assert_eq(f.cutscene.scene_id, "sena_ask:1")
	assert_true(_run_to_end())
	assert_false(FieldScenes.meet(f, FieldScenes.person(f, "sena")), "あとは、ふつうに話す")
	assert_eq(StoryMina.ask_due("hana", {}, 2), "")
	assert_eq(StoryMina.ask_due("sena", {}, 4), "", "4体目のあとは、ミナの子守歌へ")

func test_song_wakes_the_light_and_sends_him_to_look_behind():
	_beat(4)
	f.enter_area("town", Vector2i(10, 10))
	f.scenes_on = true
	_near("mina")
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "mina_song")
	assert_true(_run_to_end())
	assert_eq(f.cutscene.scene_id, "mina_seek", "子守歌 → 昔の村・母の子どものころ → 母のさいごの記憶・目覚める → 裏を探しに")
	for id in ["mina_song", "mina_light", "mina_last", "mina_seek"]:
		assert_true(f.run.flags.get(StoryScenes.seen_flag(id), false), id)
	assert_true(FieldLight.awake(f))
	assert_true(f.player.controllable)
	var mina := FieldScenes.person(f, "mina")
	assert_lte(absi(mina["cell"].x - f._campfire_cell.x) + absi(mina["cell"].y - f._campfire_cell.y), 40)
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "1回だけ")
	assert_string_contains("".join(Story.lines(mina["person"], Story.flags(f.run))), "大切な もの", "どこへ行くかを言う")

func test_skipping_still_gives_the_light():
	_beat(4)
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.meet(f, FieldScenes.person(f, "mina")))
	for i in 6:
		if f.cutscene.is_playing():
			f.cutscene.skip_all()
	assert_true(FieldLight.awake(f))
	assert_false(f.cutscene.is_playing())
	assert_true(f.player.controllable)

func test_she_waits_at_the_tower_gate_once_every_back_is_seen():
	_beat(4, true)
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.person(f, "mina_gate").is_empty(), "裏を見に行くまでは、門にいない")
	assert_true(f.run.seal_broken())
	assert_false(f.run.can_open_door(RunState.SEAL_DOOR), "封印は解けても、足が前へ出ない")
	assert_string_contains(f.door_hint(RunState.SEAL_DOOR), "ミナ")
	f.run.flags[LightMemory.FLAG] = true
	assert_string_contains(f.door_hint(RunState.SEAL_DOOR), "あと4つ")
	_see_all()
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.person(f, "mina").is_empty(), "家の前には、いない")
	var p := FieldScenes.person(f, "mina_gate")
	assert_false(p.is_empty())
	assert_false(p.has("walker"), "待っているので、歩きまわらない")
	for ex in f.area.exits:
		if ex.target == "tw_1":
			var gate: Vector2i = ex.cells(f.map.size)[1]
			assert_lt(Vector2(p["cell"] - gate).length() * 16.0, StoryScenes.MEET_RANGE + 8.0, "門へ行けば、かならず呼びとめられる")
	f.scenes_on = true
	_near("mina_gate")
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "mina_gate")
	assert_true(_run_to_end())
	assert_eq(f.cutscene.scene_id, "mina_vow", "続けて、決める場面")
	assert_true(f.run.can_open_door(RunState.SEAL_DOOR))
	assert_true(f.player.controllable)
	assert_true(Story.flags(f.run)["tower_wait"], "セナは、塔のふもとで待つ")
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "1回だけ")
	f.scenes_on = false
	f.enter_area("town", Vector2i(10, 10))
	assert_false(FieldScenes.person(f, "mina").is_empty(), "あとは、家の前に戻る")

func test_old_saves_that_reached_the_tower_stay_open():
	_beat(4, true)
	f.run.flags[Story.BAD_END_FLAG] = true
	assert_true(f.run.can_open_door(RunState.SEAL_DOOR))

## 灯りは、ただでは分けられない（2026-12-26 20:28 のユーザーの決定）。どの場面にも、灯りを分ける言葉がない。
func test_nobody_shares_the_light():
	for table in [StoryMina.LINES, StoryEnding.LINES, StoryRecall.LINES, StoryOpening.LINES, StoryRegions.LINES]:
		for k in table:
			var s := String(table[k]).replace("\n", "").replace(" ", "")
			for bad in ["灯りをわけた", "灯りをわけて", "わけてもへらない", "灯りをわける"]:
				assert_false(bad in s, "%s：%s" % [k, s])

## 黒い王に追われたふたりが生きていたわけ：左手が剣をおさえ、外とうで灯りをかくした（2026-12-26 22:30 のユーザーの疑問）。
func test_why_the_two_lived():
	var steps: Array = StoryScenes.build("mina_gate", {"pages": Story.lines({"talk": [["", ["a", "b", "c", "d", "e"]]]}, {})})["steps"]
	var at := func(op: String, id: String, what: String) -> int: return steps.find_custom(func(s): return s[0] == op and s[1] == id and s[2] == what)
	var hold: int = at.call("pose", "king", "hold")
	assert_gt(hold, at.call("pose", "king", "raise"), "ふりあげた剣を、左手がおさえる")
	assert_gt(at.call("morph", "hero", "bundle"), hold)
	assert_gt(at.call("morph", "kid1", "bundle2"), hold)
	assert_gt(at.call("say", "king", StoryValley.LINES["nobody"]), at.call("morph", "kid1", "bundle2"), "かくしてから、だれもいないと言う")
	assert_true(StoryScenes.build("mina_vow")["steps"].any(func(s): return s[0] == "say" and s[2] == StoryMina.LINES["hid_why"]), "ミナが、生きていたわけを言う")

## 灯りをもらう前の日まで見える、ふしぎとその答えに、本編でふれる。答えは、自分の小さな灯りを見つけるときに出す（2026-12-27）。
func test_the_mystery_of_the_days_before_is_asked_and_answered():
	assert_string_contains(StoryRecall.LINES["ride_c"], "どうして")
	var said := func(id: String) -> Array: return StoryScenes.build(id)["steps"].filter(func(o): return o[0] == "say").map(func(o): return o[2])
	assert_has(said.call("recall:%d" % StoryRecall.NOTICE), StoryRecall.LINES["ride_c"], "たき火の思い出で、ふしぎに思う")
	var last: Array = said.call("mina_last")
	for k in ["last_mix", "last_days", "last_why"]:
		assert_has(last, StoryMina.LINES[k])
		assert_gt(last.find(StoryMina.LINES[k]), last.find(StoryMina.LINES["behind_own"]), "自分の小さな灯りを見つけてから、わけが分かる")

## 目覚めの順番（2026-12-27 02:13 のユーザーの決定）：昔の冬 → 母の子どものころ（「これは母の記憶……なのか？」）→ 母のさいごの日 → 再会・目覚め。
func test_he_doubts_when_he_sees_his_mothers_memory():
	var titles := []
	for id in ["mina_song", "mina_light", "mina_last"]:
		for o in StoryScenes.build(id)["steps"]:
			if o[0] in ["title", "title&"]:
				titles.append(o[1])
	assert_eq(titles.size(), 4, str(titles))
	assert_string_contains(titles[0], "冬")
	assert_eq(StoryMina.LINES["dan_doubt"].replace("\n", "").replace(" ", ""), "これは母の記憶……なのか？")
	var ops: Array = StoryScenes.build("mina_light")["steps"]
	var at := func(k: String) -> int: return ops.find_custom(func(o): return o[0] == "say" and o[2] == StoryMina.LINES[k])
	assert_gt(at.call("dan_doubt"), at.call("dan_her"), "母だと分かってから、うたがう")

## 男の子がだれなのかは、先に言わない（2026-12-27 05:18 のユーザーの決定「この男の子はダン、のあたりの紹介いらない」）。つぎの朝、自分で名のってから、父だと分かる。
func test_the_boy_is_not_introduced_before_he_says_his_name():
	var scene := StoryScenes.build("mina_light")
	assert_false("ダン" in scene["names"]["boy"], "札の名前でも、先に言わない")
	var ops: Array = scene["steps"]
	var named: int = ops.find_custom(func(o): return o[0] == "say" and o[2] == StoryMina.LINES["dan_dan"])
	assert_gt(named, 0)
	for o in ops.slice(0, named):
		if o[0] == "say":
			assert_false("ダン" in o[2] or "じぶんの 父" in o[2], o[2])
	assert_string_contains(ops[named + 1 + ops.slice(named + 1).find_custom(func(o): return o[0] == "say")][2], "父と 母に なる")

## 歴代の灯り守は、だれも新しい力に目覚めなかった（リナも）。歌の意味も、灯りの奥に人がいることも知らない。母との再会は、母にも予想外で、涙が出るほどうれしい。
func test_no_keeper_knew_and_lina_is_surprised():
	assert_string_contains(StoryMina.LINES["lull_why"], "知らない")
	assert_string_contains(StoryMina.LINES["behind_odd"], "見えなかった")
	assert_string_contains(StoryMina.LINES["last_forget"], "わすれて")
	var ops: Array = StoryScenes.build("mina_last")["steps"]
	var at := func(k: String) -> int: return ops.find_custom(func(o): return o[0] == "say" and o[2] == StoryMina.LINES[k])
	assert_true(ops.slice(at.call("meet_b"), at.call("meet_d")).any(func(o): return o[0] == "emote" and o[1] == "lina" and o[2] == "tear"), "母は泣く")
	assert_gt(at.call("power"), at.call("behind_own"))

## 絵に見えていた人は、立体になっても同じ人が同じ場所にいる。ダンは、絵の中でパン屋のうらへ走りこんだ その場で見つかる（2026-12-27 01:32 のユーザーの指摘）。
func test_dan_is_found_where_he_ran():
	var ops: Array = StoryScenes.build("mina_light")["steps"]
	var st: Dictionary = ops.filter(func(o): return o[0] == "stage" and o[1].has("flat"))[0][1]
	assert_false(st["flat"].has("paint"), "絵だけに出る人は、いない")
	assert_eq(st["flat"]["solid"], ["tot"], "新しく見えるのは、家のうらに かくれていた子だけ")
	var turn: int = ops.find_custom(func(o): return o[0] == "f_turn")
	var last := {}
	for o in ops.slice(0, turn):
		if o[0] in ["walk", "walk&"] and o[2] is Vector2:
			last[o[1]] = o[2]
	assert_eq(last["boy"], StoryMina.BREAD_BACK)
	assert_lt(last["boy"].distance_to(st["actors"]["tot"][1]), 1.5)
	assert_string_contains(StoryMina.LINES["dan_who"], "谷", "まいごの子は、村の外の霧の谷で 親とはぐれた子")

## 逃げた夜は、三回見せる（はじまり・記憶のかけら11・塔の門の前）。どれも同じ場所・同じ立ち位置で、王は初めから すぐうしろにいる（2026-12-27）。
func test_the_night_in_the_valley_is_told_the_same_way():
	var stage := func(id: String, who: String) -> Dictionary:
		for s in StoryScenes.build(id, {"pages": ["a", "b", "c", "d", "e"]})["steps"]:
			if s[0] == "stage" and s[1]["set"] == "mist" and s[1]["actors"].has(who):
				return s[1]["actors"]
		return {}
	for id in ["frag:11", "mina_gate"]:
		var a: Dictionary = stage.call(id, "king")
		assert_eq(a["hero"][1], StoryOpening.FALL, id)
		assert_eq(a["king"][1], StoryOpening.KING_NEAR, id + "：王は、もう追いついている")
	var steps: Array = StoryScenes.build("mina_gate", {"pages": ["a", "b", "c", "d", "e"]})["steps"]
	var said := func(k: String) -> int: return steps.find_custom(func(s): return s[0] == "say" and s[2] == StoryValley.LINES[k])
	assert_lt(said.call("dim"), said.call("stay"), "灯りが弱まり")
	assert_lt(said.call("stay"), said.call("small"), "ミナが だきしめ、小さな灯りが光る")
	assert_lt(said.call("small"), said.call("put_out"))
	assert_lt(said.call("nobody"), said.call("asleep"), "ねむるのは、かくされてから")
	assert_gt(steps.find_custom(func(s): return s[0] == "spawn" and s[1] == "cloak"), -1, "黒い外とうから見る")
