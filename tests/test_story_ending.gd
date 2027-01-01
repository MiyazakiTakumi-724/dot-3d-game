extends GutTest
## 塔の上の終盤と2つのエンディング（StoryEnding：かけら不足エンド／真エンド）。

const FORBIDDEN := [
	"灯りの瞳", "灯りの村", "ガルド", "母 リナ", "父 ダン", "対のお守り",
	"こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ",
]

var f

func _steps(id: String, ctx := {}) -> Array:
	return StoryScenes.build(id, ctx)["steps"]

func _says(id: String, ctx := {}) -> String:
	var out := ""
	for s in _steps(id, ctx):
		var op := String(s[0]).trim_suffix("&")
		if op == "say":
			out += String(s[2]) + "\n"
		elif op == "title":
			out += String(s[1]) + "\n"
	return out

func _spawned(steps: Array, look: String) -> int:
	var names := {}
	for s in steps:
		if s[0] == "stage":
			names.clear()
		if s[0] == "spawn" and s[2] == look:
			names[s[1]] = true
	return names.size()

func _run_to_end(target, limit := 6000) -> bool:
	target.cutscene.auto = true
	for i in limit:
		if target.cutscene.mode in [Cutscene.Mode.NONE, Cutscene.Mode.HOLDING]:
			return true
		target.cutscene.step(0.1)
	return false

func test_old_endings_and_choice_prompt_do_not_exist():
	var ids := StoryScenes.all_ids()
	for removed in ["end_break", "end_sleep", "true_prelude"]:
		assert_false(removed in ids, "旧場面IDは残さない: " + removed)
	var story_consts: Dictionary = load("res://scripts/rules/story.gd").get_script_constant_map()
	assert_false(story_consts.has("CHOICE_PROMPT"))
	assert_false(story_consts.has("CHOICES"))
	assert_false(story_consts.has("TRUE_PRELUDE"))
	assert_false(story_consts.has("ENDING_BREAK"))
	assert_false(story_consts.has("ENDING_SLEEP"))
	assert_false(SceneSets.has("ruin"), "旧舞台 ruin は削除済み")
	assert_false(SceneSets.has("village_old"), "旧舞台 village_old は削除済み")

func test_bad_end_lines_frames_and_map_guide():
	var steps := _steps("bad_end", {"got": 7, "near": "奥の森"})
	var said := _says("bad_end", {"got": 7, "near": "奥の森"})
	assert_string_contains(said, "俺は勇者なんかじゃなかった……それだけだ")
	assert_string_contains(said, "地図の上")
	assert_string_contains(said, "『奥の森』")
	assert_false(_says("bad_end", {"got": 3}).contains("いちばん 近い"))
	assert_eq(_spawned(steps, "frame"), 7, "拾ったかけらの数だけ点灯する")
	assert_eq(_spawned(steps, "frame_dark"), 5, "未回収の分だけ暗い枠")
	assert_eq(_spawned(_steps("bad_end", {"got": 12}), "frame_dark"), 1, "悪い終わりは必ず1つ以上欠けている")
	assert_eq(Story.ending({"all_frags": false}), Story.BAD_ENDING)

func test_bad_end_does_not_change_the_given_context():
	var ctx := {"got": 12}
	ctx.make_read_only()
	assert_gt(_steps("bad_end", ctx).size(), 0)

func test_true_end_verbatim_lines_and_title_drop():
	var steps := _steps("true_end", {"got": 12})
	var said := _says("true_end", {"got": 12})
	var flat := said.replace("\n", "")
	assert_string_contains(flat, "僕がいなくなってから人々を守ってきたのはキミだ。キミだって勇者だよ。")
	assert_string_contains(said, "……みんな、聞いてくれ。俺は——勇者じゃないんだ。")
	assert_true(steps.any(func(s): return String(s[0]).trim_suffix("&") == "title" and s[1] == "俺は勇者じゃない！"), "タイトル回収の title 命令")
	assert_eq(Story.ending({"all_frags": true}), Story.TRUE_ENDING)
	for id in ["bad_end", "true_end"]:
		for st in _steps(id, {"got": 12}):
			if st[0] == "stage":
				assert_false(st[1]["set"] in ["ruin", "village_old"], "%s が旧舞台を使っている" % id)
			elif String(st[0]).trim_suffix("&") == "say":
				var who := String(st[1])
				var txt := String(st[2])
				for ng in FORBIDDEN:
					assert_false(txt.contains(ng), "%s に禁則語 %s (%s)" % [id, ng, txt])
				if who == "hero":
					assert_false(txt.contains("僕"), "%s: hero に僕口調なし (%s)" % [id, txt])
					assert_false(txt.contains("キミ"), "%s: hero にキミ口調なし (%s)" % [id, txt])
				elif who == "real_hero":
					assert_false(txt.contains("俺"), "%s: real_hero に俺口調なし (%s)" % [id, txt])

func test_nearest_fragment_follows_what_is_left():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	var first := FieldScenes.near_fragment(f)
	assert_ne(first, "")
	for id in Story.PHANTOM_REWARDS:
		if f.world.area(id) != null and f.world.area(id).title == first:
			f.run.flags["phantom:" + id] = true
	assert_ne(FieldScenes.near_fragment(f), first, "拾ったら、つぎに近い橋")
	for id in Story.PHANTOM_REWARDS:
		f.run.flags["phantom:" + id] = true
	assert_eq(FieldScenes.near_fragment(f), "")

## Review Focus #3: 11/12 でブライト撃破 → bad_end → 巻き戻り＆fragment_marks().size() == 1 → 12個目回収 → 再撃破 → true_end
func test_bad_end_rewind_to_true_end_roundtrip():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	var frag_areas: Array = []
	for id in Story.PHANTOM_REWARDS:
		if String(Story.PHANTOM_REWARDS[id]).begins_with("frag"):
			frag_areas.append(id)
	assert_eq(frag_areas.size(), Story.FRAGMENTS.size())
	var last_area: String = frag_areas.back()
	for i in frag_areas.size() - 1:
		f.run.flags["phantom:" + frag_areas[i]] = true
		f.run.flags[Story.fragment_flag(i + 1)] = true
	assert_eq(Story.fragment_count(f.run.flags), 11)

	f.enter_area("tw_4", Vector2i(9, 1))
	f.bosses[0].walker.take_damage(99999)
	for i in 40:
		f._process(0.1)
	assert_eq(f.cutscene.scene_id, "bad_end")
	f.cutscene.skip_all()
	assert_true(bool(f.run.flags.get(Story.BAD_END_FLAG, false)))
	assert_false(f.run.cleared)
	assert_false(f.run.is_boss_defeated(Story.BRIGHT))
	assert_true(f.is_switching(), "最終戦前のたき火へ巻き戻る")
	assert_eq(f.map_view.fragment_marks().size(), 1)
	assert_eq(f.map_view.fragment_marks()[0], last_area)

	# 12個目を回収して再挑戦
	f._switch_phase = 0
	f.enter_area(last_area, Vector2i(1, 1))
	f.player.mover.place(f._phantom_chest_cell)
	assert_true(f.open_phantom_chest())
	f.cutscene.skip_all()
	assert_eq(Story.fragment_count(f.run.flags), 12)
	assert_eq(f.map_view.fragment_marks().size(), 0)

	f.enter_area("tw_4", Vector2i(9, 1))
	assert_false(f.bosses.is_empty(), "ブライトと再戦できる")
	f.bosses[0].walker.take_damage(99999)
	for i in 40:
		f._process(0.1)
	assert_eq(f.cutscene.scene_id, "true_end")
	f.cutscene.skip_all()
	assert_true(f.run.cleared)
	assert_true(bool(f.run.flags.get(Story.TRUE_END_FLAG, false)))
	assert_eq(f.area.id, "town")

## Review Focus #5: true_end → 告白前の town（cleared == true・周回/連戦/再戦解放）→ start_cycle() でフラグ/門リセット・かけら12個保持
func test_true_end_post_clear_town_and_ng_plus_reset():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	for b in RunState.REGION_BOSSES + [Story.DARK_KING, Story.GUARDIAN]:
		f.run.on_boss_killed(b, 0)
	f.run.flags[Story.REVEAL_FLAG] = true
	f.run.flags[Story.BAD_END_FLAG] = true
	f.run.flags[LightMemory.FLAG] = true
	f.run.flags[LightMemory.RESOLVE] = true
	f.run.flags[StoryScenes.seen_flag("king_intro")] = true
	for r in LightMemory.CLUES:
		f.run.flags[LightMemory.memory_flag(r)] = true
	for door_id in [RunState.SEAL_DOOR, Story.MIST_DOOR, Story.KEEP_DOOR, Story.TOP_DOOR]:
		f.run.open_door(door_id)
	for i in Story.FRAGMENTS.size():
		f.run.flags[Story.fragment_flag(i + 1)] = true

	# 塔のたき火で休んだまま最終戦へ挑んだ状態（通常の終盤進行）を再現する
	var tw3_info: Dictionary = Continent.load_map(f.world.area("tw_3"))[1]
	f.run.set_checkpoint("tw_3", tw3_info["checkpoint"])

	f.enter_area("tw_4", Vector2i(9, 1))
	f.bosses[0].walker.take_damage(99999)
	for i in 40:
		f._process(0.1)
	assert_eq(f.cutscene.scene_id, "true_end")
	assert_true(_run_to_end(f), "true_end が選択肢で止まらず最後まで進む")
	assert_eq(f.cutscene.mode, Cutscene.Mode.NONE)
	assert_false(f.dialogue.is_choosing())
	assert_eq(f.area.id, "town")
	assert_eq(f.run.checkpoint_area, "town", "ワープ前に町のたき火がチェックポイントになる")
	assert_true(f.run.cleared)
	assert_true(bool(f.run.flags.get(Story.TRUE_END_FLAG, false)))
	assert_true(f.player.controllable)
	# ワープ直後に1フレーム進めても、たき火休憩通知でクリアおめでとう通知が上書きされない
	f._process(0.05)
	assert_string_contains(f._notice_text, "クリアおめでとう！")
	assert_false(f._notice_text.contains("たき火で休んだ"))

	var row_ids: Array = FieldAfter.menu_rows(f.run, f.world).map(func(r): return r[0])
	assert_has(row_ids, FieldAfter.CYCLE, "周回が解放されている")
	assert_has(row_ids, FieldAfter.RUSH, "ぬしの連戦が解放されている")
	assert_has(row_ids, FieldAfter.REMATCH + Story.BRIGHT, "再戦が解放されている")

	var fl := Story.flags(f.run)
	assert_false(FieldScenes.person(f, "mina").is_empty(), "告白前の町にミナがいる")
	assert_false(FieldScenes.person(f, "sena").is_empty(), "告白前の町にセナがいる")
	for p in f._people:
		var lines := "".join(Story.lines(p["person"], fl))
		assert_false(lines.contains("俺は——勇者じゃないんだ"), "告白前の町の会話にネタバレがない")

	var info: Dictionary = Continent.load_map(f.world.area(Continent.START_AREA))[1]
	f.run.start_cycle(Continent.START_AREA, info["checkpoint"])
	assert_eq(f.run.cycle, 1)
	assert_false(f.run.cleared)
	for cleared_flag in [Story.TRUE_END_FLAG, Story.BAD_END_FLAG, Story.REVEAL_FLAG, LightMemory.FLAG, LightMemory.RESOLVE, StoryScenes.seen_flag("king_intro")]:
		assert_false(f.run.flags.has(cleared_flag), "周回でリセットされる: " + cleared_flag)
	for door_id in [RunState.SEAL_DOOR, Story.MIST_DOOR, Story.KEEP_DOOR, Story.TOP_DOOR]:
		assert_false(f.run.is_door_open(door_id), "周回で門が閉じる: " + door_id)
	for i in Story.FRAGMENTS.size():
		assert_true(bool(f.run.flags.get(Story.fragment_flag(i + 1), false)), "周回でもかけら %d が残る" % (i + 1))
