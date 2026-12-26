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
	assert_string_contains("".join(Story.next_words(m, {"old_day": true}, key, 0)), "まえの 日", "気づいたら、いちばんに話す")
	assert_string_contains(chat, "はんぶんこ", "伏線：わける")

func test_grave_does_not_have_her_name():
	var said := ""
	for p in Story.people("mv_2"):
		if p["id"] == "grave_friends":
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
	assert_gt(at.call("say", "king", StoryMina.LINES["nobody"]), at.call("morph", "kid1", "bundle2"), "かくしてから、だれもいないと言う")
	assert_true(StoryScenes.build("mina_vow")["steps"].any(func(s): return s[0] == "say" and s[2] == StoryMina.LINES["hid"]), "ミナが、生きていたわけを言う")

## 灯りをもらう前の日まで見える、ふしぎとその答えに、本編でふれる。
func test_the_mystery_of_the_days_before_is_asked_and_answered():
	assert_string_contains(StoryRecall.LINES["ride_c"], "ふしぎ")
	assert_string_contains(StoryMina.LINES["last_mix"], "かさなった")
	assert_string_contains(StoryMina.LINES["last_days"], "もらう まえ")
	var ops: Array = StoryScenes.build("recall:%d" % StoryRecall.NOTICE)["steps"]
	assert_true(ops.any(func(o): return o[0] == "say" and o[2] == StoryRecall.LINES["ride_c"]), "たき火の思い出で、ふしぎに思う")
	ops = StoryScenes.build("mina_last")["steps"]
	assert_true(ops.any(func(o): return o[0] == "say" and o[2] == StoryMina.LINES["last_mix"]), "母のさいごの記憶で、わけが分かる")
