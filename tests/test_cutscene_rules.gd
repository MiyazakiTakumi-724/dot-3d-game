extends GutTest
## イベントシーンのルール（2026-12-22）：人の動き・進行・舞台・場面の中身。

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

## 灯りの村は、子どもが道にまよえる広さ（2026-12-27 のユーザーの決定。せまい村で「まいごの子」はおかしい）。
## 焼けた村も昔の冬も、同じ大きさ・同じ広場。家のうらの裏口も、同じ所にある。
func test_the_village_of_light_is_wide() -> void:
	var houses := func(set_: String) -> int:
		var map: HeightMap = SceneSets.load_set(set_)[0]
		var deco: Dictionary = SceneSets.load_set(set_)[1]["deco"]
		var n := 0
		for y in map.size.y:
			for x in map.size.x:
				var c := Vector2i(x, y)
				if deco.get(c, "") == "house" and deco.get(c + Vector2i.LEFT, "") != "house" and deco.get(c + Vector2i.UP, "") != "house":
					n += 1
		return n
	for id in ["village", "village_back", "village_old", "ruin"]:
		assert_eq(SceneSets.load_set(id)[0].size, Vector2i(30, 22), id)
	assert_eq(houses.call("village"), 8)
	assert_eq(houses.call("village_back"), 8)
	assert_lt(houses.call("village_old"), 5, "昔は家が少ない")
	for id in ["village_back", "ruin"]:
		var map: HeightMap = SceneSets.load_set(id)[0]
		assert_false(map.is_wall(Vector2i(StoryOpening.GATE)), id)
		assert_false(map.is_wall(Vector2i(StoryOpening.HIDE)), id)

const CTX := {"pages": ["一", "二", "三", "四", "五", "六", "七"], "got": 3, "gift": true}

## 場面ごとの、わたすもの（地方の話のつづきは ページが多い。かけらがそろっていないと、選ぶ場面には来ない）
static func _ctx(id: String) -> Dictionary:
	var ctx := CTX.duplicate(true)
	if id.ends_with("_truth"):
		ctx["pages"] += ["八", "九", "十", "十一", "十二", "十三", "十四", "十五", "十六"]
	if id == "true_prelude":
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

## 前からの言葉は、場面にしても1つも落とさない
func test_scenes_keep_all_the_words():
	var want := {"bad_end": Story.BAD_ENDING, "true_prelude": Story.TRUE_PRELUDE, "end_break": Story.ENDING_BREAK, "end_sleep": Story.ENDING_SLEEP,
		"charm": Story.CHARM_BEAT, "garde": Story.GARDE_OPEN + Story.GARDE_BEAT, "garde_late": Story.GARDE_OPEN + Story.GARDE_LATE.slice(1), "king_fall": Story.BOSS_BEATS[Story.DARK_KING],
		"sena_fort": CTX["pages"], "sena_tower": CTX["pages"].slice(0, 6), "wake": CTX["pages"]}
	for i in Story.FRAGMENTS.size():
		want["frag:%d" % (i + 1)] = [Story.fragment(i + 1)]
	for i in Story.BRIGHT_VOICE.size():
		want["voice:%d" % (i + 1)] = Story.BRIGHT_VOICE[i]
	for id in want:
		var said := _said(id)
		for page in want[id]:
			for line in String(page).split("\n"):
				assert_string_contains(said, line)

func test_say_boxes_fit_three_lines():
	for id in StoryScenes.all_ids():
		for st in StoryScenes.build(id, _ctx(id))["steps"]:
			if String(st[0]).begins_with("say"):
				assert_lte(String(st[2]).split("\n").size(), 3, "%s：%s" % [id, st[2]])

func test_scenes_on_arrival_play_once():
	assert_eq(StoryScenes.on_arrive("tw_4", {}, true), "bright_intro")
	assert_eq(StoryScenes.on_arrive("tw_4", {}, false), "", "もう倒した")
	assert_eq(StoryScenes.on_arrive("tw_4", {StoryScenes.seen_flag("bright_intro"): true}, true), "")
	assert_eq(StoryScenes.on_arrive("rocks", {}, true), "")
