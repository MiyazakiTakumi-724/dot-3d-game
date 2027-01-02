extends GutTest
## 第1部の4地方ボス後演出（*_after）と、第2部の新規4地方裏調査（*_memory・*_truth）。

const EXPECTED_IDS := [
	"mt_after", "mt_memory", "mt_truth",
	"gr_after", "gr_memory", "gr_truth",
	"lv_after", "lv_memory", "lv_truth",
	"cs_after", "cs_memory", "cs_truth",
]
const VIRTUES := {"mt": "勇気", "gr": "慈愛", "lv": "献身", "cs": "誇り"}
const ACT1_SPOILERS := ["勇気", "慈愛", "献身", "誇り", "入れ替", "闇の騎士", "本物の勇者", "捨て駒", "継ぎ接ぎ"]
const FORBIDDEN_LORE := [
	"灯りの瞳", "灯りの村", "ガルド", "母 リナ", "父 ダン", "対のお守り",
	"こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ",
]
const LEGACY_TRAGEDIES := [
	"しばって", "くさりを ゆるめ", "手首", "約束を やぶ",
	"七日", "太らせて", "母は、子を 捨てた", "着がえ", "大きめに 縫った",
	"鐘つき", "子守歌", "おやじとの 約束", "マルタ", "静かにな",
	"毒見", "毒の 麦", "麦", "鉄の 格子", "小さな 王", "うらぎり者", "北の 窓",
]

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

func _text_of(steps: Array) -> String:
	var out := []
	for st in steps:
		if st.size() >= 3 and String(st[0]) == "say":
			out.append(String(st[2]))
		elif st.size() >= 2 and String(st[0]).trim_suffix("&") == "title":
			out.append(String(st[1]))
	return "\n".join(out)

func test_all_ids_has_exact_twelve_scenes():
	assert_eq(StoryRegions.all_ids(), EXPECTED_IDS)

func test_act1_after_scenes_are_spoiler_free():
	for i in StoryRegions.IDS.size():
		var r: String = StoryRegions.IDS[i]
		var steps: Array = StoryScenes.build(r + "_after", {"pages": Story.boss_beat(StoryRegions.BOSS[r]), "voice": i + 1})["steps"]
		assert_ne(steps[0][0], "stage", r + "：倒した所から始まる")
		assert_false(steps.any(func(st): return st[0] == "f_turn"), r + "：裏は まだ見えない")
		var eye := steps.find(["say", "eye", StoryRegions.LINES[r + "_eye"]])
		assert_gt(eye, 0, r + "：塔の目の言葉が出る")
		assert_true(steps.slice(eye + 1).any(func(st): return String(st[0]) == "say"), r + "：そのあと、ブライトの囁きを聞く")
		var text := _text_of(StoryRegions.front(r)) + "\n" + String(StoryRegions.LINES[r + "_eye"])
		for w in ACT1_SPOILERS:
			assert_false(text.contains(w), "%s：第1部ネタバレなし (%s)" % [r, w])

func test_every_memory_turns_once_and_the_hero_remembers_what_he_did():
	for r in StoryRegions.IDS:
		var steps: Array = StoryScenes.build(r + "_memory")["steps"]
		var turn := -1
		for i in steps.size():
			if steps[i][0] == "f_turn":
				assert_eq(turn, -1, r + "：回すのは1回")
				assert_eq(steps[i].size(), 2, r + "：2回目以降は操作ガイドを出さない")
				turn = i
		assert_gt(turn, 0, r)
		assert_eq(steps[turn - 1], ["say", "eye", StoryRegions.LINES[r + "_eye"]], r + "：塔の目の言葉のあとで回す")
		var back: Array = StoryRegions.back(r)
		assert_true(back.any(func(st): return st[0] == "say" and st[1] == "knight" and String(st[2]).contains(VIRTUES[r])), "%s：闇の騎士が『%s』を奪う" % [r, VIRTUES[r]])
		var text := _text_of(back) + "\n" + _text_of(StoryRegions.now(r))
		assert_true(text.contains("俺"), r + "：自分のしたこととして思い出す")
		assert_false(text.contains("本物の勇者"), r + "：本物の勇者があとから来たことは、主人公は知らない")
		assert_false(back.any(func(st): return st[0] == "say" and st[1] == "real_hero"), r)
		var now_steps: Array = StoryRegions.now(r)
		assert_eq(now_steps[0][0], "stage", r)
		assert_string_contains(str(now_steps[1]), "いま")

## 物にふれて記憶を見ることはない（2027-01-02 ユーザー）：絵に変わる前に、物が光ったり、手をのばしたりしない。
func test_the_memory_comes_from_himself_not_from_a_thing():
	for r in StoryRegions.IDS:
		var steps: Array = StoryScenes.build(r + "_memory")["steps"]
		var at := steps.find_custom(func(s): return s[0] == "stage")
		for s in steps.slice(0, at):
			assert_false(String(s[0]).trim_suffix("&") in ["ember", "flow", "fx", "pose", "grains"], "%s：%s" % [r, s])
			if String(s[0]).trim_suffix("&") == "light":
				assert_eq(s[1], "hero", r)
		assert_eq(steps.slice(0, at).filter(func(s): return s[0] == "say").map(func(s): return s[1]), ["hero"], r + "：思い出すのは主人公")

## 本物の勇者があとから来たことは、証人が「あんただ」と思いこんだまま話す。主人公は、本当のことを言えない。
func test_the_witness_thinks_it_was_him():
	for r in StoryRegions.IDS:
		var t := StoryRegions.LINES
		assert_string_contains(t[r + "_t1"], "あのあと、勇者様")
		assert_string_contains(t[r + "_t2"], "あん")
		var says: Array = StoryRegions.steps(r + "_truth", []).filter(func(s): return s[0] == "say")
		assert_string_contains(says[0][2], "言えなかった")
		assert_eq(says[4], ["say", "hero", t[r + "_t_hero"]], r + "：主人公が、言葉につまる")
		assert_false(t[r + "_t_hero"].contains("勇者"), r)

func test_the_eye_has_no_name_before_the_dark_knight():
	for r in StoryRegions.IDS:
		assert_eq(StoryScenes.build(r + "_after", {"pages": ["", ""]})["names"]["eye"], "塔の目", r)
		assert_eq(StoryScenes.build(r + "_memory")["names"]["eye"], "ブライト", r)
	for i in Story.BRIGHT_VOICE.size():
		assert_eq(StoryScenes.build("voice:%d" % (i + 1)).get("names", StoryScenes.NAMES)["eye"], "塔の目" if i < 5 else "ブライト", "voice:%d" % (i + 1))
	var says: Array = StoryScenes.build("king_reveal")["steps"].filter(func(s): return s[0] == "say")
	var first := says.find_custom(func(s): return String(s[2]).contains("ブライト"))
	assert_lt(first, says.find_custom(func(s): return s[1] == "eye"), "主人公が名前を思い出してから、ブライトが話す")
	assert_eq(says[first][1], "")

func test_flat_and_3d_actor_position_consistency():
	for r in StoryRegions.IDS:
		var st: Dictionary = StoryRegions.picture(r)[1]
		var flat: Dictionary = st["flat"]
		for id in st["actors"]:
			var pos: Vector2 = st["actors"][id][1]
			var c_round := Vector2i(pos.round())
			var c_floor := Vector2i(pos.floor())
			var dark_r: bool = flat["unseen"].any(func(u: Rect2i) -> bool: return u.has_point(c_round))
			var dark_f: bool = flat["unseen"].any(func(u: Rect2i) -> bool: return u.has_point(c_floor))
			assert_eq(dark_r, dark_f, "%s：%s の unseen 境界が round/floor で一致" % [r, id])
			assert_eq(id in flat["solid"], dark_r, "%s：%s は見えない所にいるときだけ隠れる" % [r, id])
			if not dark_r:
				var look: String = st["actors"][id][0]
				assert_true(look in FlatMap.PEOPLE or look in FlatMap.BIG or look == "fire", "%s：2D絵がある %s (%s)" % [r, id, look])
		var pic_idx := -1
		var front_steps: Array = StoryRegions.front(r)
		for i in front_steps.size():
			if front_steps[i][0] == "stage" and front_steps[i][1] == st:
				pic_idx = i
				break
		assert_gte(pic_idx, 0, r + "：front に picture(r) が含まれる")
		for step in front_steps.slice(pic_idx + 1) + StoryRegions.short_front(r):
			if step.size() > 1 and String(step[0]).trim_suffix("&") in ["walk", "pose", "emote", "hop", "face"]:
				assert_does_not_have(flat["solid"], step[1], "%s：表の %s" % [r, step])
		var popped := []
		for step in StoryRegions.back(r):
			if step[0] == "stage":
				break
			if step[0] == "spawn" and step[2] in FlatMap.PEOPLE and (step[3] as Vector2).y <= 15.0:
				popped.append(step[1])
		assert_eq(popped, [], r + "：回転直後に人が急に湧かない")

func test_same_moment_keeps_actors_in_same_positions():
	for row in [["mt", "そして、あの日――"], ["gr", "そして、あの朝――"], ["lv", "そして、あの夜――"], ["cs", "そして、あの朝――"]]:
		var r: String = row[0]
		var steps: Array = StoryRegions.back(r)
		var at := steps.find_custom(func(s): return s[0] == "title&" and s[1] == row[1])
		assert_gt(at, 0, r)
		var actors: Dictionary = steps.slice(0, at).filter(func(s): return s[0] == "stage").back()[1]["actors"]
		var pic: Dictionary = StoryRegions.picture(r)[1]
		for id in pic["actors"]:
			if not id in pic["flat"]["solid"]:
				assert_eq(actors[id][1], pic["actors"][id][1], "%s：%s は絵と同じ位置" % [r, id])

func test_words_fit_box_and_voices_match():
	for id in StoryRegions.LINES:
		var rows: PackedStringArray = String(StoryRegions.LINES[id]).split("\n")
		assert_lte(rows.size(), 3, id)
		for row in rows:
			assert_lte(row.length(), 20, "%s：%s" % [id, row])
	for r in StoryRegions.IDS:
		for st in StoryRegions.front(r) + StoryRegions.back(r) + StoryRegions.now(r) + StoryRegions.steps(r + "_truth", []):
			if st[0] != "say":
				continue
			var who: String = st[1]
			var text: String = st[2]
			if who == "hero":
				assert_false(text.contains("僕"), "%s hero に僕口調なし: %s" % [r, text])
			elif who in ["real_hero", "past_hero"]:
				assert_false(text.contains("俺"), "%s %s に俺口調なし: %s" % [r, who, text])

func test_each_truth_has_one_go_step_and_zero_legacy_strings():
	for r in StoryRegions.IDS:
		var id := String(r) + "_truth"
		var steps := StoryRegions.steps(id, _pages(3))
		assert_eq(steps.filter(func(st): return st[0] == "go").size(), 1, id + "：go は1つ")
		var all_text := _text_of(StoryRegions.front(r)) + "\n" + _text_of(StoryRegions.back(r)) + "\n" + _text_of(StoryRegions.now(r)) + "\n" + _text_of(StoryRegions.steps(id, []))
		for w in FORBIDDEN_LORE:
			assert_false(all_text.contains(w), "%s：禁則語なし (%s)" % [r, w])
		for w in LEGACY_TRAGEDIES:
			assert_false(all_text.contains(w), "%s：旧悲劇なし (%s)" % [r, w])
	for k in StoryRegions.LINES:
		var s := String(StoryRegions.LINES[k])
		for w in FORBIDDEN_LORE + LEGACY_TRAGEDIES:
			assert_false(s.contains(w), "LINES[%s] に旧文言なし (%s)" % [k, w])

func test_region_witness_mem_talk_has_three_pages_and_no_legacy_strings():
	var specs := [
		["mt_2", "trav_mt", "mem_mt", StoryMountain.LINES, "mt_t"],
		["gr_2", "trav_gr", "mem_gr", StorySnake.LINES, "gr_t"],
		["lv_2", "trav_lv", "mem_lv", StoryBell.LINES, "lv_t"],
		["gr_t", "gord", "mem_cs", StoryCastle.LINES, "cs_t"],
	]
	for sp in specs:
		var p: Dictionary = Story.people(sp[0]).filter(func(x): return x["id"] == sp[1])[0]
		var mem_pages: Array = p["talk"].filter(func(t): return t[0] == sp[2])[0][1]
		assert_eq(mem_pages.size(), 3, "%s の %s は3ページ" % [sp[1], sp[2]])
		assert_eq(mem_pages[0], sp[3][sp[4] + "0"], sp[1] + " p0")
		assert_eq(mem_pages[1], sp[3][sp[4] + "1"], sp[1] + " p1")
		assert_eq(mem_pages[2], sp[3][sp[4] + "2"], sp[1] + " p2")
		var joined := "\n".join(mem_pages)
		var whole_person := str(p["talk"]) + str(p.get("chat", []))
		for k in p:
			if String(k).begins_with("chat_"):
				whole_person += str(p[k])
		for w in FORBIDDEN_LORE + LEGACY_TRAGEDIES:
			assert_false(whole_person.contains(w), "%s に旧文言なし (%s)" % [sp[1], w])
		assert_false(joined.contains("ガルド"), sp[1])
	for clue_spec in [["mt_4", "clue_mt"], ["gr_4", "clue_gr"], ["lv_4", "clue_lv"], ["cs_4", "clue_cs"]]:
		var c: Dictionary = Story.people(clue_spec[0]).filter(func(x): return x["id"] == clue_spec[1])[0]
		var txt := str(c["talk"])
		for w in FORBIDDEN_LORE + LEGACY_TRAGEDIES:
			assert_false(txt.contains(w), "%s に旧文言なし (%s)" % [clue_spec[1], w])

func test_no_two_people_share_an_id():
	var seen := {}
	for r in StoryRegions.IDS:
		var names: Dictionary = StoryRegions.tale(r).get_script_constant_map()["NAMES"]
		for id in names:
			assert_eq(seen.get(id, names[id]), names[id], "%s：%s" % [r, id])
			seen[id] = names[id]

func _pages(n: int) -> Array:
	return range(n).map(func(i): return "調査ページ%d。" % i)

func test_scenes_play_and_can_be_skipped():
	for row in [["mt", "mt_2", "mt_5"], ["gr", "gr_2", "gr_5"], ["lv", "lv_2", "lv_5"], ["cs", "gr_t", "cs_5"]]:
		var r: String = row[0]
		f.enter_area(RegionMemory.PLACES[r][0], Vector2i(6, 6))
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
		FieldScenes.play(f, r + "_truth", {"pages": _pages(3)})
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
	for row in [["trav_mt", "giant", "mem_mt", "mt_truth"], ["trav_gr", "snake", "mem_gr", "gr_truth"], ["trav_lv", "lava", "mem_lv", "lv_truth"], ["gord", "castle", "mem_cs", "cs_truth"]]:
		assert_eq(StoryScenes.meet_scene(row[0], row[1]), "", row[0] + "：倒しただけでは、まだ話さない")
		assert_eq(StoryScenes.meet_scene(row[0], row[2]), row[3], row[0] + "：裏を見たあとに、続きを話す")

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
