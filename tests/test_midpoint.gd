extends GutTest
## 中盤の反転タイミング検証（tw_3 闇の騎士）：
## ・50% HP の抵抗演出では正体を明かさない（Review Focus #4）。
## ・記憶のかけら 7〜12 は反転前までノイズで伏せられ、12個の PHANTOM_REWARDS 宝箱は別管理で保たれる。
## ・一撃撃破やカットシーンのスキップでも第2部が必ず解放される（Review Focus #1）。

var f

func before_each() -> void:
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("tw_3", Vector2i(19, 19))

func after_each() -> void:
	f._story_queue.clear()

func _said(id: String, ctx := {}) -> String:
	var scene := StoryScenes.build(id, ctx)
	var names: Dictionary = StoryScenes.NAMES.duplicate()
	names.merge(scene.get("names", {}), true)
	var out := ""
	for s in scene["steps"]:
		if String(s[0]).begins_with("say"):
			out += "%s：%s\n" % [names.get(s[1], ""), s[2]]
		elif String(s[0]).begins_with("title"):
			out += String(s[1]) + "\n"
	return out

func _half() -> Boss:
	var b: Boss = f.bosses[0]
	b.walker.hp = int(b.walker.max_hp * 0.4)
	b._check_phase()
	return b

func test_nobody_reveals_dark_knight_before_midpoint():
	var said := _said("king_intro") + "\n" + StoryKing.LEFT_HAND + "\n" + StoryKing.STRUGGLE_NOTICE
	for ng in ["本物の勇者", "元・闇の騎士", "入れ替", "ガルド", "灯りの瞳", "灯りの村", "対のお守り"]:
		assert_false(said.contains(ng), "反転前にネタバレ語 %s がある" % ng)

func test_dark_frags_stay_masked_until_midpoint_and_12_chests_intact():
	for n in range(1, Story.FRAGMENTS.size() + 1):
		var dark := n >= 7
		assert_eq(Story.is_dark(n, false), dark, "かけら%d" % n)
		assert_false(Story.is_dark(n, true))
		assert_eq(Story.fragment(n, false) != Story.fragment(n, true), dark)
		var masked := _said("frag:%d" % n, {"got": n, "known": false})
		assert_eq(masked.contains("ノイズ"), dark, "かけら%d のノイズ表示" % n)
		assert_eq(StoryScenes.build("frag:%d" % n, {"known": false})["steps"].any(func(s): return s[0] == "stage"), not dark)
		if dark:
			assert_string_contains(_said("frag:%d" % n, {"known": true}), "闇の騎士の記憶" if n <= 10 else "本物の勇者の記憶", "かけら%d はだれの記憶か" % n)
	# 12個の PHANTOM_REWARDS 宝箱がすべて残っており、真相発覚シーンで消費されない
	var frag_rewards := Story.PHANTOM_REWARDS.values().filter(func(v): return String(v).begins_with("frag:"))
	assert_eq(frag_rewards.size(), 12)
	FieldScenes.play(f, "king_reveal")
	f.cutscene.skip_all()
	for n in range(1, 13):
		assert_false(f.run.flags.get(Story.fragment_flag(n), false), "frag_%d はカットシーンで消費されない" % n)

## Review Focus #4：50% HP 演出はネタバレしない（REVEAL_FLAG・midpoint・LightMemory を立てない）
func test_half_hp_struggle_does_not_reveal_truth():
	f.scenes_on = true
	assert_false(bool(f.run.flags.get(Story.REVEAL_FLAG, false)))
	assert_false(Story.flags(f.run)["midpoint"])
	assert_false(LightMemory.awake(f.run.flags))
	var b := _half()
	assert_false(f.cutscene.is_playing(), "50% HP ではネタバレカットシーンを流さない")
	assert_false(bool(f.run.flags.get(Story.REVEAL_FLAG, false)), "REVEAL_FLAG を立てない")
	assert_false(Story.flags(f.run)["midpoint"], "midpoint を立てない")
	assert_false(LightMemory.awake(f.run.flags), "LightMemory を立てない")
	assert_eq(b.pose_name(), "hold", "左手が右腕を抑える姿勢を見せる")
	assert_eq(f._notice_text, StoryKing.STRUGGLE_NOTICE)

## Review Focus #1：一撃撃破して king_reveal をスキップしても第2部がすべて解放される
func test_skipping_king_reveal_still_unlocks_act2():
	f.scenes_on = true
	f._story_queue.clear()
	# 50% HP を飛ばした一撃撃破を再現
	f.run.on_boss_killed(Story.DARK_KING, 0)
	FieldScenes.queue_boss(f, Story.DARK_KING, Story.flags(f.run))
	# カットシーン開始前・スキップ前でもフラグと第2部解放は完了している
	assert_true(bool(f.run.flags.get(Story.REVEAL_FLAG, false)))
	assert_true(LightMemory.awake(f.run.flags))
	assert_true(Story.flags(f.run)["midpoint"])
	assert_true(f.run.can_open_door(Story.MIST_DOOR))
	assert_eq(f.run.mist_bosses_left(), 0)
	assert_false(Story.is_dark(7, Story.flags(f.run)["midpoint"]))
	var ids: Array = f._story_queue.map(func(q): return q[1])
	assert_gt(ids.find("@king_reveal"), -1)
	assert_gt(ids.find("@voice:6"), ids.find("@king_reveal"))
	# @king_reveal を再生開始して即 skip_all()
	var q: Array = f._story_queue.pop_front()
	FieldScenes.start_queued(f, String(q[1]).trim_prefix("@"), q[2])
	assert_eq(f.cutscene.scene_id, "king_reveal")
	f.cutscene.skip_all()
	assert_true(bool(f.run.flags.get(Story.REVEAL_FLAG, false)))
	assert_true(LightMemory.awake(f.run.flags))
	assert_true(f.run.can_open_door(Story.MIST_DOOR))
	assert_false(Story.is_dark(12, Story.flags(f.run)["midpoint"]))
	assert_true(f.player.controllable)
	assert_true(f._story_queue.any(func(item): return item[1] == "@voice:6"))

func test_old_save_that_beat_dark_knight_already_knows_midpoint():
	var r := RunState.new("town", Vector2i(5, 6))
	assert_false(Story.flags(r)["midpoint"])
	assert_false(LightMemory.awake(r.flags))
	r.load_dict({
		"bosses": [Story.DARK_KING],
		"flags": {},
	})
	assert_true(Story.flags(r)["midpoint"])
	assert_true(LightMemory.awake(r.flags))
	assert_true(r.can_open_door(Story.MIST_DOOR))

func test_the_journal_hides_the_dark_memories():
	for i in Story.FRAGMENTS.size():
		f.run.flags[Story.fragment_flag(i + 1)] = true
	var j: JournalPanel = f.menu.journal
	j.select_fragment(9)
	assert_eq(j._frag_text.text, Story.fragment(9, false))
	f.run.flags[Story.REVEAL_FLAG] = true
	j._refresh_fragments()
	assert_eq(j._frag_text.text, Story.fragment(9, true))

func test_the_player_is_told_that_the_memories_opened():
	for n in [6, 7, 8, 12]:
		f.run.flags = {}
		for i in n:
			f.run.flags[Story.fragment_flag(i + 1)] = true
		f._story_queue.clear()
		FieldScenes.queue_boss(f, Story.DARK_KING, Story.flags(f.run))
		assert_eq(f._story_queue.any(func(q): return q[1] == "" and q[2] == Story.DARK_OPENS), n >= 7, "かけら%d" % n)
		assert_eq(Story.fragment_count(f.run.flags), n, "かけら数を変えない")
