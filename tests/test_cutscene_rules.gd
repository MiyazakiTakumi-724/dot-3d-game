extends GutTest
## イベントシーンのルール：人の動き・進行・舞台・場面の中身（『俺は勇者じゃない！』）。

const FORBIDDEN := [
	"灯りの瞳", "灯りの村", "ガルド", "母 リナ", "父 ダン", "対のお守り",
	"こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ",
]

class FakeStage:
	var log: Array = []
	func begin(step: Array) -> Dictionary:
		log.append(step[0])
		if step[0] != "slow":
			return {}
		var t := [0.0]
		return {"tick": func(d: float) -> bool:
			t[0] += d
			return t[0] >= 1.0, "finish": func(): log.append("slow_end")}

func _flat(size := Vector2i(8, 8)) -> HeightMap:
	return HeightMap.new(size)

# ---------------------------------------------------------------- SceneActor

func test_actor_walks_with_steps_and_faces_the_way():
	var m := _flat()
	var a := SceneActor.new()
	a.place(SceneActor.center(Vector2(1, 1)), m)
	a.go(SceneActor.plan(m, a.pos, SceneActor.center(Vector2(5, 1))))
	assert_true(a.is_walking())
	var poses := {}
	for i in 100:
		a.update(0.05, m)
		poses[a.shown_pose()] = true
	assert_false(a.is_walking())
	assert_almost_eq(a.pos.x, SceneActor.center(Vector2(5, 1)).x, 0.1)
	assert_almost_eq(a.facing.x, 1.0, 0.01)
	assert_true(poses.has("step_l") and poses.has("step_r"), "足を交互に出す")

func test_actor_climbs_a_step_smoothly():
	var m := _flat()
	for y in 8:
		m.set_height(Vector2i(3, y), 1)
	var a := SceneActor.new()
	a.place(SceneActor.center(Vector2(2, 1)), m)
	a.go(SceneActor.plan(m, a.pos, SceneActor.center(Vector2(3, 1))))
	var low := 0.0
	for i in 40:
		a.update(0.02, m)
		low = minf(low, a.lift())
	assert_eq(a.height, 1)
	assert_lt(low, 0.0, "段に上がった瞬間は、まだ足が下にある")
	assert_almost_eq(a.lift(), 0.0, 0.01)

func test_arrive_jumps_to_the_end():
	var m := _flat()
	var a := SceneActor.new()
	a.place(SceneActor.center(Vector2(1, 1)), m)
	a.go(SceneActor.plan(m, a.pos, SceneActor.center(Vector2(1, 6))))
	a.arrive(m)
	assert_eq(a.pos, SceneActor.center(Vector2(1, 6)))
	assert_almost_eq(a.facing.y, 1.0, 0.01)
	assert_false(a.is_walking())

func test_hop_ends():
	var a := SceneActor.new()
	a.hop(2)
	a.update(0.1, null)
	assert_gt(a.lift(), 0.0)
	for i in 20:
		a.update(0.05, null)
	assert_false(a.is_hopping())
	assert_eq(a.lift(), 0.0)

# ---------------------------------------------------------------- SceneTimeline

func test_timeline_waits_for_slow_steps():
	var s := FakeStage.new()
	var t := SceneTimeline.new([["a"], ["slow"], ["b"]], s)
	t.update(0.0)
	assert_eq(s.log, ["a", "slow"])
	t.update(0.5)
	assert_eq(s.log.size(), 2)
	t.update(0.6)
	assert_eq(s.log, ["a", "slow", "b"])
	assert_true(t.is_done())

func test_ampersand_does_not_wait_and_sync_does():
	var s := FakeStage.new()
	var t := SceneTimeline.new([["slow&"], ["a"], ["sync"], ["b"]], s)
	t.update(0.0)
	assert_eq(s.log, ["slow", "a"])
	t.update(1.1)
	assert_eq(s.log, ["slow", "a", "b"])

func test_trailing_background_step_does_not_hold_the_end():
	var t := SceneTimeline.new([["slow&"], ["a"]], FakeStage.new())
	t.update(0.0)
	assert_true(t.is_done())

func test_skip_runs_everything_to_the_end():
	var s := FakeStage.new()
	var t := SceneTimeline.new([["slow"], ["wait", 9.0], ["a"], ["slow"]], s)
	t.update(0.0)
	t.skip()
	assert_eq(s.log, ["slow", "slow_end", "a", "slow", "slow_end"])
	assert_true(t.is_done())

# ---------------------------------------------------------------- 舞台と場面の中身

func test_every_set_loads():
	for id in SceneSets.SETS:
		var rows: Array = SceneSets.SETS[id][0]
		var deco: Array = SceneSets.SETS[id][1]
		assert_eq(rows.size(), deco.size(), id)
		for y in rows.size():
			assert_eq(String(rows[y]).length(), String(rows[0]).length(), "%s %d行目" % [id, y])
			assert_eq(String(deco[y]).length(), String(rows[0]).length(), "%s の物 %d行目" % [id, y])
		var got := SceneSets.load_set(id)
		assert_eq(got[0].size, Vector2i(String(rows[0]).length(), rows.size()))

const CTX := {"pages": ["一", "二", "三", "四", "五", "六", "七"], "got": 3, "gift": true}

static func _ctx(id: String) -> Dictionary:
	var ctx := CTX.duplicate(true)
	if id.ends_with("_truth"):
		ctx["pages"] += ["八", "九", "十", "十一", "十二", "十三", "十四", "十五", "十六"]
	if id == "true_end":
		ctx["got"] = Story.FRAGMENTS.size()
	return ctx

static func _said(id: String) -> String:
	var out := ""
	for st in StoryScenes.build(id, _ctx(id))["steps"]:
		if String(st[0]).begins_with("say"):
			out += st[2] + "\n"
		elif String(st[0]).begins_with("title"):
			out += st[1] + "\n"
	return out

func test_scene_inventory_and_no_legacy_sets():
	var ids := StoryScenes.all_ids()
	for req in ["prologue", "wake", "king_intro", "king_reveal", "valley_truth", "bright_intro", "bad_end", "true_end"]:
		assert_has(ids, req, "必須場面あり: " + req)
	for id in StoryMina.all_ids() + StoryRegions.all_ids() + StoryRecall.all_ids():
		assert_has(ids, id, "場面あり: " + id)
	for i in Story.FRAGMENTS.size():
		assert_has(ids, "frag:%d" % (i + 1))
	for i in Story.BRIGHT_VOICE.size():
		assert_has(ids, "voice:%d" % (i + 1))
	for removed in ["home", "charm", "garde", "garde_late", "king_fall", "mina_song", "mina_light", "mina_last", "mina_seek", "true_prelude", "end_break", "end_sleep"]:
		assert_false(removed in ids, "旧場面は残さない: " + removed)

	var check_ids: Array = StoryMina.all_ids() + ["sena_tower", "valley_truth", "bright_intro", "bad_end", "true_end"]
	for i in Story.FRAGMENTS.size():
		check_ids.append("frag:%d" % (i + 1))
	for i in Story.BRIGHT_VOICE.size():
		check_ids.append("voice:%d" % (i + 1))
	for id in check_ids:
		for st in StoryScenes.build(id, _ctx(id))["steps"]:
			if st[0] == "stage":
				assert_false(st[1]["set"] in ["ruin", "village_old"], "%s が旧舞台 %s を使っている" % [id, st[1]["set"]])
			elif String(st[0]).trim_suffix("&") == "say":
				for ng in FORBIDDEN:
					assert_false(String(st[2]).contains(ng), "%s に禁則語 %s (%s)" % [id, ng, st[2]])

## Story の言葉は、場面にしても1つも落とさない
func test_scenes_keep_all_the_words():
	var king_pages: Array = Story.BOSS_BEATS[Story.DARK_KING]
	var want := {
		"bad_end": Story.BAD_ENDING,
		"true_end": Story.TRUE_ENDING,
		"king_reveal": [king_pages[0], king_pages[1], king_pages[2], king_pages[4]],
		"valley_truth": Story.BOSS_BEATS[Story.GUARDIAN],
		"bright_intro": StoryScenes.BRIGHT_INTRO,
		"sena_tower": CTX["pages"].slice(0, 4),
		"wake": CTX["pages"],
	}
	for i in Story.FRAGMENTS.size():
		want["frag:%d" % (i + 1)] = [Story.fragment(i + 1)]
	for i in Story.BRIGHT_VOICE.size():
		want["voice:%d" % (i + 1)] = Story.BRIGHT_VOICE[i] + (Story.DOUBT if i + 1 == 4 else [])
	for id in want:
		var said := _said(id)
		for page in want[id]:
			for line in String(page).split("\n"):
				assert_string_contains(said, line, "%s" % id)

func test_say_boxes_fit_three_lines():
	for id in StoryScenes.all_ids():
		for st in StoryScenes.build(id, _ctx(id))["steps"]:
			if String(st[0]).begins_with("say"):
				var rows := String(st[2]).split("\n")
				assert_lte(rows.size(), 3, "%s：%s" % [id, st[2]])
				for row in rows:
					assert_lte(row.length(), 28, "%s：%s" % [id, row])

func test_scenes_on_arrival_play_once():
	assert_eq(StoryScenes.on_arrive("tw_3", {}, true), "king_intro")
	assert_eq(StoryScenes.on_arrive("tw_4", {}, true), "bright_intro")
	assert_eq(StoryScenes.on_arrive("tw_4", {}, false), "", "もう倒した")
	assert_eq(StoryScenes.on_arrive("tw_4", {StoryScenes.seen_flag("bright_intro"): true}, true), "")
	assert_eq(StoryScenes.on_arrive("rocks", {}, true), "")
