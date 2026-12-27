extends GutTest
## 闇の王がガルドだと、主人公がいつ知るか（2026-12-28 のユーザーの決定：対のお守りを見て知る。顔は、さいごまで出さない）。
## 知る前は、どこにも正体を書かない。設計は docs/superpowers/specs/2026-12-28-boss-stories.md の5章。

var f

func before_each() -> void:
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("mv_5", Vector2i(18, 20))

func after_each() -> void:
	f._story_queue.clear()

## 場面の言葉を、話し手の名前といっしょに つなげる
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

func test_nobody_says_who_the_king_is_before_the_charm():
	# 闇の王にも お守りにも まだ会っていない人が、どの進み具合でも 正体を言わない
	var after := ["garde_known", "dark_king", "seal", "cleared", "broke", "slept", "garde_rest", "all_frags", "resolved", "mina_wait", "bad_end"]
	for area in Story.PEOPLE:
		for p in Story.PEOPLE[area]:
			if p.get("only", "") in after or p["id"] == "sena_tower":
				continue
			var words := ""
			for t in p["talk"]:
				if not t[0] in after:
					words += "".join(t[1])
			for key in p:
				if String(key).begins_with("chat") and not String(key).trim_prefix("chat_") in after:
					for c in p[key]:
						words += "".join(c)
			for ng in ["ガルドが 王", "王は、ガルド", "王は ガルド", "ガルドの 外とう", "黒い 外とうに"]:
				assert_false(words.contains(ng), "%s の %s：%s" % [area, p["id"], ng])
	for id in ["home", "king_intro"]:
		assert_false(_said(id).contains("ガルド"), id)

func test_later_fragments_stay_dark_until_the_charm():
	for n in range(1, Story.FRAGMENTS.size() + 1):
		var dark := n >= 7
		assert_eq(Story.is_dark(n, false), dark, "かけら%d" % n)
		assert_false(Story.is_dark(n, true))
		assert_eq(Story.fragment(n, false) != Story.fragment(n, true), dark)
		var said := _said("frag:%d" % n, {"got": n, "known": false})
		assert_eq(said.contains("ガルド"), not dark, "かけら%d の名前" % n)
		assert_eq(StoryScenes.build("frag:%d" % n, {"known": false})["steps"].any(func(s): return s[0] == "stage"), not dark, "まっくらで、絵は見えない")
		assert_string_contains(_said("frag:%d" % n, {"known": true}), "ガルドの記憶")

func test_the_charm_falls_when_the_king_is_half_beaten():
	f.scenes_on = true
	assert_false(Story.flags(f.run)["garde_known"])
	assert_eq(BossKind.title(Story.DARK_KING, Story.flags(f.run)["garde_known"]), Story.DARK_KING)
	_half()
	assert_eq(f.cutscene.scene_id, "charm")
	assert_eq(f.minions.size() if "minions" in f else 0, 0, "狼は、場面のあと")
	f.cutscene.skip_all()
	assert_true(Story.flags(f.run)["garde_known"])
	assert_string_contains(BossKind.title(Story.DARK_KING, Story.flags(f.run)["garde_known"]), "ガルド")
	assert_true(f.player.controllable)

func test_the_charm_scene_plays_only_once():
	f.scenes_on = true
	f.run.flags[Story.GARDE_FLAG] = true
	var called := [0]
	FieldScenes.charm(f, func(): called[0] += 1)
	assert_false(f.cutscene.is_playing(), "挑みなおしたときは、ひとことだけ")
	assert_eq(called[0], 1)

## 一撃で倒して、札の落ちる所を飛びこしても、知ってから見送る
func test_a_single_blow_does_not_skip_the_charm():
	f._story_queue.clear()
	FieldScenes.queue_boss(f, Story.DARK_KING, Story.flags(f.run))
	var ids: Array = f._story_queue.map(func(q): return q[1])
	assert_lt(ids.find("@charm"), ids.find("@king_fall"))
	assert_gt(ids.find("@charm"), -1)
	f._story_queue.clear()
	f.run.flags[Story.GARDE_FLAG] = true
	FieldScenes.queue_boss(f, Story.DARK_KING, Story.flags(f.run))
	assert_eq(f._story_queue.map(func(q): return q[1]).find("@charm"), -1)

func test_an_old_save_that_beat_the_king_already_knows():
	var r := RunState.new("town", Vector2i(5, 6))
	assert_false(Story.flags(r)["garde_known"])
	r.on_boss_killed(Story.DARK_KING, 0)
	assert_true(Story.flags(r)["garde_known"])

func test_the_journal_hides_the_dark_memories():
	for i in Story.FRAGMENTS.size():
		f.run.flags[Story.fragment_flag(i + 1)] = true
	var j: JournalPanel = f.menu.journal
	j.select_fragment(9)
	assert_eq(j._frag_text.text, Story.fragment(9, false))
	assert_false(j._frag_head.text.contains("ガルド"))
	f.run.flags[Story.GARDE_FLAG] = true
	j._refresh_fragments()
	assert_eq(j._frag_text.text, Story.fragment(9, true))

## 知る前に拾った まっくらな かけらが、読めるようになったと教える
func test_the_player_is_told_that_the_memories_opened():
	for n in [6, 8]:
		f.run.flags = {}
		for i in n:
			f.run.flags[Story.fragment_flag(i + 1)] = true
		f._story_queue.clear()
		FieldScenes.queue_boss(f, Story.DARK_KING, Story.flags(f.run))
		assert_eq(f._story_queue.any(func(q): return q[1] == "" and q[2] == Story.DARK_OPENS), n > 6, "かけら%d" % n)

## 顔は、さいごまで出さない（2026-12-28 のユーザーの決定）：王になったあとのガルドに、人の姿（garde）は使わない
func test_his_face_is_never_shown_again():
	for id in ["king_intro", "charm", "king_fall", "garde", "garde_late", "true_prelude", "bad_end", "end_sleep", "sena_tower", "frag:9", "frag:10", "frag:11", "frag:12"]:
		for s in StoryScenes.build(id, {"got": 12, "pages": ["一", "二", "三", "四", "五", "六", "七"]})["steps"]:
			if s[0] == "stage":
				for who in s[1]["actors"]:
					assert_ne(s[1]["actors"][who][0], "garde", id)
			elif String(s[0]).trim_suffix("&") in ["spawn", "morph"]:
				assert_ne(s[2], "garde", id)
	assert_false(ResourceLoader.exists("res://art/flat/big_king_bare_f.png"))

## かくれんぼの つづき：うらへまわって、左手に手をかさね、剣は だれも斬らずに 地面にささる
func test_the_hide_and_seek_ends():
	for id in ["garde", "garde_late"]:
		var steps: Array = StoryScenes.build(id, {})["steps"]
		var at := func(want: Callable) -> int: return steps.find_custom(want)
		var go: int = at.call(func(s): return s[0] == "go")
		var hand: int = at.call(func(s): return s[0] == "pose" and s[1] == "hero" and s[2] == "reach")
		var sword: int = at.call(func(s): return s[0] == "spawn" and s[2] == "sword_stand")
		var count: int = at.call(func(s): return s[0] == "say" and String(s[2]).begins_with("いーち"))
		var found: int = at.call(func(s): return s[0] == "say" and s[1] == "far" and String(s[2]).contains("もう いいよ"))
		var whole: int = at.call(func(s): return s[0] == "spawn" and s[2] == "charm_whole")
		for pair in [[go, hand], [hand, sword], [sword, count], [count, found], [found, whole]]:
			assert_gt(pair[0], -1, id)
			assert_lt(pair[0], pair[1], id)
		assert_false(steps.any(func(s): return s[0] == "sfx" and s[1] == "sword"), id + "：斬らない")
		var fades := steps.slice(hand, found).filter(func(s): return s[0] == "fade")
		assert_eq(fades.back()[1], 0.0, "まっくらになって、声だけが聞こえる")

## 塔の上の五枚目の絵は、見送ったときと同じ立ち位置（2D と立体で、人の場所が変わらない）
func test_the_fifth_picture_matches_the_farewell():
	var steps: Array = StoryScenes.build("true_prelude", {"got": 12})["steps"]
	var i := steps.find_custom(func(s): return s[0] == "stage" and s[1]["actors"].has("me"))
	assert_eq(steps[i][1]["actors"]["king"][1], StoryKing.AT)
	var rest := steps.slice(i)
	assert_eq(rest.filter(func(s): return s[0] == "walk" and s[1] == "me")[0][2], StoryKing.HAND)
	assert_eq(rest.filter(func(s): return s[0] == "spawn" and s[2] == "sword_stand")[0][3], StoryKing.SWORD)
	assert_lt(rest.find_custom(func(s): return s[0] == "spawn" and s[2] == "sword_stand"), rest.find_custom(func(s): return s[0] == "say" and s[2] == Story.TRUE_PRELUDE[1]), "ささった剣を見てから言う")
