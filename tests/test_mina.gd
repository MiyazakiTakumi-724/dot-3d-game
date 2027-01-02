extends GutTest
## 第2部の霧の谷の真実（StoryValley）、ミナ＆セナの相談・罪悪感・決意（StoryMina）、および StoryScenes の統合確認。

const FORBIDDEN := [
	"灯りの瞳", "灯りの村", "ガルド", "母 リナ", "父 ダン", "対のお守り",
	"こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ",
]
const ACT1_SPOILERS := ["入れ替", "闇の騎士", "元・闇の騎士", "本物の勇者", "完璧な存在", "捨て駒", "継ぎ接ぎ"]
const EXPECTED_MINA_IDS := [
	"mina_ask:1", "mina_ask:2", "mina_ask:3",
	"sena_ask:1", "sena_ask:2", "sena_ask:3",
	"mina_guilt", "mina_gate", "mina_vow",
]

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.run.flags[Story.LORD_FRAGMENT] = true  # 1体目のぬしのかけらは、もう拾ったことにする

func after_each():
	Engine.time_scale = 1.0

func _beat(n: int, king := false, chrono := false) -> void:
	var list: Array = RunState.REGION_BOSSES.slice(0, n)
	if king:
		list.append(Story.DARK_KING)
	if chrono:
		list.append(Story.GUARDIAN)
	for b in list:
		if not f.run.is_boss_defeated(b):
			f.run.on_boss_killed(b, 0)

func _see_all() -> void:
	f.run.flags[Story.REVEAL_FLAG] = true
	for r in RegionMemory.PLACES:
		f.run.flags[RegionMemory.memory_flag(r)] = true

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

func _text_of(steps: Array) -> String:
	var out := []
	for s in steps:
		if s.size() >= 3 and String(s[0]).trim_suffix("&") == "say":
			out.append(String(s[2]))
		elif s.size() >= 2 and String(s[0]).trim_suffix("&") == "title":
			out.append(String(s[1]))
	return "\n".join(out)

func test_story_mina_inventory():
	assert_eq(StoryMina.all_ids(), EXPECTED_MINA_IDS)
	assert_eq(StoryMina.NEXT, {"mina_gate": "mina_vow"})

## 1部の町のふだんの話（2027-01-02）：ぬしを1体倒すごとに1つ。2つ目からは、町の襲撃のあと。
func test_daily_life_in_town_opens_one_by_one():
	f.scenes_on = true
	_near("mina")
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "ぬしを倒す前は始まらない")
	for n in [1, 2, 3]:
		_beat(n)
		f.run.flags[TownRaid.DONE] = n >= 2
		for who in ["mina", "sena"]:
			f.enter_area("town", Vector2i(10, 10))
			_near(who)
			assert_true(FieldScenes.meet(f, FieldScenes.person(f, who)))
			assert_eq(f.cutscene.scene_id, "%s_ask:%d" % [who, n])
			assert_true(_run_to_end())
			assert_true(f.player.controllable)
			assert_false(FieldScenes.meet(f, FieldScenes.person(f, who)), "同じ話は1回だけ")

func test_daily_life_waits_for_the_raid():
	assert_eq(StoryMina.ask_due("mina", {}, 0), "")
	assert_eq(StoryMina.ask_due("hana", {}, 1), "")
	assert_eq(StoryMina.ask_due("mina", {}, 1), "mina_ask:1")
	assert_eq(StoryMina.ask_due("mina", {}, 2), "", "襲撃の前は、2つ目の話をしない")
	var after := {TownRaid.DONE: true}
	assert_eq(StoryMina.ask_due("mina", after, 2), "mina_ask:2")
	assert_eq(StoryMina.ask_due("sena", after, 3), "sena_ask:3")
	assert_eq(StoryMina.ask_due("mina", after, 4), "mina_ask:3", "4体倒しても、塔へ行く前なら柵の話ができる")
	after[Story.REVEAL_FLAG] = true
	assert_eq(StoryMina.ask_due("mina", after, 4), "", "闇の騎士のあとは、しない")

func test_daily_life_shows_taste_and_growing_attachment():
	var all := ""
	for id in EXPECTED_MINA_IDS.slice(0, 6):
		all += _text_of(StoryScenes.build(id)["steps"]) + "\n"
	var soup := _text_of(StoryScenes.build("mina_ask:1")["steps"])
	assert_true(soup.contains("スープ") and soup.contains("苦手"), "スープの好みが変わっている（ただ1つ残した手がかり）")
	assert_true(_text_of(StoryScenes.build("mina_ask:3")["steps"]).contains("柵"), "3体目のあとは、柵を直す")
	for w in ACT1_SPOILERS + FORBIDDEN:
		assert_false(all.contains(w), "町のふだんの話にない: " + w)
	for w in ["口調", "構え", "僕", "別人"]:
		assert_false(all.contains(w), "だれも口にしない: " + w)

func test_mina_guilt_plays_once_in_act2():
	assert_eq(StoryScenes.meet_scene("mina", "dark_king"), "mina_guilt")
	assert_eq(StoryScenes.meet_scene("mina", "dark_king"), "mina_guilt")
	assert_eq(StoryScenes.meet_scene("mina", "regions"), "")
	assert_false(StoryMina.guilt_due("mina", f.run.flags, false), "反転前は再生しない")
	_beat(4, true)
	f.run.flags[Story.REVEAL_FLAG] = true
	f.enter_area("town", Vector2i(10, 10))
	f.scenes_on = true
	_near("mina")
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "mina_guilt")
	assert_true(_run_to_end())
	assert_true(f.run.flags.get(StoryScenes.seen_flag("mina_guilt"), false))
	assert_true(f.player.controllable)
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "mina_guilt は1回だけ")
	var txt := _text_of(StoryScenes.build("mina_guilt")["steps"])
	assert_true(txt.contains("待って"), "ミナが何も知らずに待っていた")
	assert_true(txt.contains("言えない") and txt.contains("斬った"), "主人公は、本当のことを言えずに苦しむ")

func test_mina_guilt_does_not_fire_after_resolved_or_cleared():
	# resolved == true（mina_vow 後、未視聴のまま町へ戻ったケース）
	_beat(4, true, true)
	_see_all()
	f.run.flags[RegionMemory.RESOLVE] = true
	assert_false(StoryMina.guilt_due("mina", f.run.flags, true, true, false), "resolved 後は guilt_due が false")
	f.enter_area("town", Vector2i(10, 10))
	f.scenes_on = true
	_near("mina")
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "resolved 後は接近しても mina_guilt が発火しない")
	assert_false(FieldScenes.meet(f, FieldScenes.person(f, "mina")), "resolved 後は話しかけても mina_guilt が発火しない")
	assert_false(f.run.flags.get(StoryScenes.seen_flag("mina_guilt"), false))

	# cleared == true（クリア後、未視聴のまま町へ戻ったケース）
	f.run = RunState.new("town", Vector2i(10, 10))
	f.run.flags[Story.LORD_FRAGMENT] = true
	_beat(4, true, true)
	f.run.flags[Story.REVEAL_FLAG] = true
	f.run.cleared = true
	assert_false(StoryMina.guilt_due("mina", f.run.flags, true, false, true), "cleared 後は guilt_due が false")
	f.enter_area("town", Vector2i(10, 10))
	_near("mina")
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "cleared 後は接近しても mina_guilt が発火しない")
	assert_false(FieldScenes.meet(f, FieldScenes.person(f, "mina")), "cleared 後は話しかけても mina_guilt が発火しない")
	assert_false(f.run.flags.get(StoryScenes.seen_flag("mina_guilt"), false))

func test_valley_truth_exposes_perfect_existence_and_queues_on_chrono():
	f.enter_area("mv_5", Vector2i(22, 24))
	assert_false(f.bosses.is_empty(), "mv_5 にボスが配置されている")
	assert_eq(f.bosses[0].group, Story.GUARDIAN, "mv_5 のボスは忘却の番人クロノ")
	f._story_queue.clear()
	FieldScenes.queue_boss(f, Story.GUARDIAN, Story.flags(f.run))
	assert_eq(f._story_queue.size(), 2, "valley_truth と voice:7 が並ぶ")
	assert_eq(f._story_queue[0][1], "@valley_truth")
	assert_eq(f._story_queue[1][1], "@voice:7")
	assert_true(f.run.flags.get(StoryScenes.seen_flag("valley_truth"), false))

	var pts := FieldScenes.points(f)
	var steps := StoryValley.truth(pts)
	var txt := _text_of(steps)
	assert_true(txt.contains("完璧な存在"), "目の真の目的『完璧な存在』が明かされる")
	assert_true(txt.contains("捨て駒"), "闇の騎士が捨て駒だったと明かされる")
	assert_true(txt.contains("廃棄場"), "霧の谷が記憶の廃棄場だったと明かされる")
	assert_true(txt.contains("勇者"), "本物の勇者の魂に触れる")
	for ng in FORBIDDEN:
		assert_false(txt.contains(ng), "valley_truth に禁則語なし: " + ng)

	FieldScenes.play(f, "valley_truth")
	assert_eq(f.cutscene.scene_id, "valley_truth")
	assert_true(_run_to_end(), "valley_truth が終わる")
	assert_true(f.player.controllable)

	FieldScenes.play(f, "valley_truth")
	f.cutscene.skip_all()
	assert_false(f.cutscene.is_playing())
	assert_true(f.player.controllable)

func test_mina_gate_to_vow_sets_resolve_and_opens_top_door():
	_beat(4, true, true)
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.person(f, "mina_gate").is_empty(), "4つの記憶を見る前は門にいない")
	assert_false(f.run.can_open_door(Story.TOP_DOOR))
	_see_all()
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.person(f, "mina").is_empty(), "家の前にはいない")
	var p := FieldScenes.person(f, "mina_gate")
	assert_false(p.is_empty(), "門の前にミナが待っている")
	assert_false(p.has("walker"), "待っているので歩きまわらない")
	f.scenes_on = true
	_near("mina_gate")
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "mina_gate")
	assert_true(_run_to_end())
	assert_eq(f.cutscene.scene_id, "mina_vow", "続けて決意の場面")
	assert_true(f.run.flags.get(RegionMemory.RESOLVE, false), "RegionMemory.RESOLVE が立つ")
	assert_true(f.run.can_open_door(Story.TOP_DOOR), "Story.TOP_DOOR が開く")
	assert_true(f.player.controllable)
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "1回だけ")
	f.scenes_on = false
	f.enter_area("town", Vector2i(10, 10))
	assert_false(FieldScenes.person(f, "mina").is_empty(), "決意後は家の前に戻る")

func test_mina_gate_skip_all_still_sets_resolve_and_opens_top_door():
	_beat(4, true, true)
	_see_all()
	f.enter_area("town", Vector2i(10, 10))
	assert_true(FieldScenes.meet(f, FieldScenes.person(f, "mina_gate")))
	f.cutscene.skip_all()
	assert_true(f.run.flags.get(RegionMemory.RESOLVE, false), "1回目の skip_all 後でも RESOLVE が立っている")
	assert_true(f.run.can_open_door(Story.TOP_DOOR), "skip_all 後でも Story.TOP_DOOR が開く")
	for i in 4:
		if f.cutscene.is_playing():
			f.cutscene.skip_all()
	assert_false(f.cutscene.is_playing())
	assert_true(f.player.controllable)

func test_all_mina_and_valley_say_boxes_and_voices():
	for id in StoryMina.all_ids() + ["valley_truth"]:
		var scene := StoryScenes.build(id, {"pages": ["一", "二", "三", "四", "五"]})
		for s in scene["steps"]:
			if String(s[0]).trim_suffix("&") != "say":
				continue
			var who := String(s[1])
			var txt := String(s[2])
			var lines := txt.split("\n")
			assert_lte(lines.size(), 3, "%s: 3行以内 (%s)" % [id, txt])
			for line in lines:
				assert_lte(line.length(), 28, "%s: 28文字以内 (%s)" % [id, line])
			for ng in FORBIDDEN:
				assert_false(txt.contains(ng), "%s: 禁則語 %s (%s)" % [id, ng, txt])
			if who == "hero":
				assert_false(txt.contains("僕"), "%s: hero に僕口調なし (%s)" % [id, txt])
			elif who == "real_hero":
				assert_false(txt.contains("俺"), "%s: real_hero に俺口調なし (%s)" % [id, txt])

## 町のふだんの話と、ミナ・セナの相談の場面で、ほとんど同じ文をくり返さない（B-7）
func test_daily_talk_does_not_repeat_the_scenes() -> void:
	var split := func(text: String) -> Array:
		var flat := text.replace("\n", "").replace("……", "").replace(" ", "")
		for mark in ["。", "？", "！"]:
			flat = flat.replace(mark, "\n")
		return Array(flat.split("\n", false)).filter(func(s): return s.length() >= 8)
	var in_scenes := {}
	for id in StoryMina.all_ids():
		for s in StoryScenes.build(id, {"pages": ["一", "二", "三", "四", "五"]})["steps"]:
			if String(s[0]).trim_suffix("&") == "say":
				for line in split.call(String(s[2])):
					in_scenes[line] = id
	assert_gt(in_scenes.size(), 20)
	for p in Story.people("town"):
		if not p["id"] in ["mina", "sena"]:  # 門の前のミナ（mina_gate）の言葉は、場面がそのまま使う
			continue
		var pages := []
		for t in p["talk"]:
			pages.append_array(t[1])
		for k in p:
			if String(k).begins_with("chat"):
				for c in p[k]:
					pages.append_array(c)
		for page in pages:
			for line in split.call(String(page)):
				for other in in_scenes:
					assert_lt(line.similarity(other), 0.65, "%s の「%s」は %s の「%s」とほぼ同じ" % [p["id"], line, in_scenes[other], other])
