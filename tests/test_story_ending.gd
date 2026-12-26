extends GutTest
## 塔の上の さいごの場面と、三つの終わり（StoryEnding）。

func _steps(id: String, ctx := {}) -> Array:
	return StoryScenes.build(id, ctx)["steps"]

func _says(id: String, ctx := {}) -> String:
	var out := ""
	for s in _steps(id, ctx):
		if s[0] in ["say", "title"]:
			out += String(s[2] if s[0] == "say" else s[1]) + "\n"
	return out

func _count(steps: Array, op: String) -> int:
	return steps.filter(func(s): return s[0] == op).size()

func _spawned(steps: Array, look: String) -> int:
	var names := {}
	for s in steps:
		if s[0] == "stage":
			names.clear()
		if s[0] == "spawn" and s[2] == look:
			names[s[1]] = true
	return names.size()

func test_player_turns_all_five_pictures():
	for id in ["bad_end", "true_prelude"]:
		assert_eq(_count(_steps(id, {"got": 12}), "f_turn"), 5, "%s：四つの地方と、黒い王の絵" % id)

func test_second_visit_goes_straight_to_the_last_picture():
	var again := {"again": true, "got": 12}
	assert_eq(_count(_steps("true_prelude", again), "f_turn"), 1)
	assert_string_contains(_says("true_prelude", again), "もう 見た")

func test_eye_remembers_what_the_player_told_the_lava_traveler():
	assert_string_contains(_says("true_prelude", {"lava": "show"}), "なぜ、見せた")
	assert_string_contains(_says("true_prelude", {"lava": "hide"}), "うそを ついたな")
	var none := _says("true_prelude", {"lava": ""})
	assert_false(none.contains("なぜ、見せた") or none.contains("うそを ついたな"), "まだ話していなければ、ふれない")

func test_missing_fragments_leave_empty_frames():
	var steps := _steps("bad_end", {"got": 7})
	assert_eq(_spawned(steps, "frame"), 7, "拾ったかけらの数だけ ともる")
	assert_eq(_spawned(steps, "frame_dark"), 5)
	assert_eq(_spawned(_steps("bad_end", {"got": 12}), "frame_dark"), 1, "悪い終わりなら、かならず どこかが欠けている")

func test_bad_end_does_not_change_the_given_context():
	var ctx := {"got": 12}
	ctx.make_read_only()
	assert_gt(_steps("bad_end", ctx).size(), 0)

func test_bad_end_names_the_nearest_bridge():
	assert_string_contains(_says("bad_end", {"got": 3, "near": "奥の森"}), "『奥の森』")
	assert_false(_says("bad_end", {"got": 3}).contains("いちばん 近い"))

func test_only_the_full_set_shows_the_left_hand():
	var held := func(id: String) -> bool:
		return _steps(id, {"got": 12}).any(func(s): return s[0] == "pose" and s[1] == "king2" and s[2] == "hold")
	assert_true(held.call("true_prelude"))
	assert_false(held.call("bad_end"), "欠けていると、左手は見えない")

func test_breaking_the_eye_flattens_the_world_and_the_player_walks():
	var steps := _steps("end_break")
	var flat := false
	var walked := false
	for s in steps:
		if s[0] == "stage":
			flat = s[1].has("flat")
		assert_false(s[0] == "look" or s[0] == "f_turn", "瞳の力がないので、カメラでは まわれない")
		if s[0] == "go":
			walked = flat
	assert_true(walked, "平らな絵の中を、自分の足で うらへまわる")
	assert_true(flat, "さいごまで、平らな絵のまま")

func test_sleeping_eye_looks_behind_together():
	assert_eq(_count(_steps("end_sleep"), "look"), 1, "起こした目と いっしょに、うらを見る")

func test_nearest_fragment_follows_what_is_left():
	var f = load("res://scenes/field.tscn").instantiate()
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
