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
		assert_eq(_count(_steps(id, {"got": 12}), "f_turn"), 5, "%s：四つの地方と、伯父の絵" % id)

func test_second_visit_goes_straight_to_the_last_picture():
	var again := {"again": true, "got": 12}
	assert_eq(_count(_steps("true_prelude", again), "f_turn"), 1)
	assert_string_contains(_says("true_prelude", again), "もう 見た")

func test_eye_remembers_what_the_player_told_the_lava_traveler():
	assert_string_contains(_says("true_prelude", {"lava": "show"}), "なぜ、話した")
	assert_string_contains(_says("true_prelude", {"lava": "hide"}), "だまって いたな")
	var none := _says("true_prelude", {"lava": ""})
	assert_false(none.contains("なぜ、話した") or none.contains("だまって いたな"), "まだ話していなければ、ふれない")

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
		return _steps(id, {"got": 12}).any(func(s): return s[0] == "pose" and s[1] == "king" and s[2] == "strain")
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

## 五枚目の絵は、灯りの村の跡の広場。戦った所・たき火・お墓と同じ場所（2026-12-27）
func test_the_fifth_picture_is_the_village_plaza():
	var st: Dictionary = _steps("true_prelude").filter(func(s): return s[0] == "stage" and s[1]["actors"].has("me"))[0][1]
	assert_eq(st["set"], "ruin")
	assert_eq(st["actors"]["king"][1], Vector2(VillagePlaces.KING))
	assert_eq(st["actors"]["lantern"][1], VillagePlaces.FIRE)

## 塔の門の前で約束した「外とうを 返しに 行こうね」は、どちらの終わりでも はたす
func test_both_endings_give_the_cloak_back():
	for id in ["end_break", "end_sleep"]:
		var steps := _steps(id)
		var at := steps.find_custom(func(s): return s[0] == "spawn" and s[2] == "cloak")
		assert_gt(at, 0, id)
		assert_eq(StoryEnding.LINES["cloak"], steps.slice(at).filter(func(s): return s[0] == "say")[0][2], id)

## 二つの終わりの ちがい：壊すと、わすれた日が もどる。眠らせると、わすれていく分を ミナが話す
func test_the_two_endings_answer_the_forgetting():
	var t := StoryEnding.LINES
	var broke := _says("end_break")
	assert_string_contains(broke, t["face"])
	assert_string_contains(broke, t["lina_ok"])
	assert_false(broke.contains(t["forget"]))
	var slept := _says("end_sleep")
	assert_string_contains(slept, t["dim"])
	assert_lt(slept.find(t["dim"]), slept.find(t["forget"]), "わけを言ってから")
	assert_eq(_steps("end_sleep").filter(func(s): return s[0] == "say").back()[2], t["tell"], "さいごは、ミナが話しはじめる")
	assert_false(slept.contains(t["face"]))
