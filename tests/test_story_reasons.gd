extends GutTest
## 「なぜ？」にゲームの中で答えること（2027-01-02 レビュー）。

func _said(id: String, ctx := {}) -> String:
	var out := ""
	for s in StoryScenes.build(id, ctx)["steps"]:
		if String(s[0]).begins_with("say"):
			out += "%s：%s\n" % [s[1], String(s[2]).replace("\n", "")]
	return out

const PTS := {"points": {"boss": Vector2i(19, 23), "before": Vector2i(19, 21), "behind": Vector2i(19, 25), "level": 8, "angle": 0.0}}

func test_the_goal_of_the_eye_is_told_only_after_chrono():
	var early := _said("king_reveal", PTS) + _said("king_alone", PTS)
	for i in range(1, 7):
		early += _said("voice:%d" % i)
	for word in ["完璧", "の核", "継ぎ接ぎ"]:
		assert_false(word in early, "クロノの前に言わない：" + word)
	var truth := _said("valley_truth", PTS)
	assert_eq(truth.count("生まれ変わる"), 1, "目の目的は1回だけ言う")

func test_why_the_eye_swapped_and_sent_the_knight_back():
	var truth := _said("valley_truth", PTS)
	assert_string_contains(truth, "守る力が残るうちは奪えない")
	assert_string_contains(truth, "声まで奪った")
	assert_string_contains(truth, "勇者の体が振るう剣だけ")

func test_why_the_tower_gate_is_closed():
	var sena: Dictionary = Story.people("town").filter(func(p): return p["id"] == "sena")[0]
	var pages := "".join(Story.lines(sena, {})).replace("\n", "")
	assert_string_contains(pages, "塔の門は、闇で閉じている")
	assert_string_contains(pages, "四つの地方のぬしを倒さないと")

## 町を襲わせたわけは、襲われたセーブでだけ、クロノのあとに明かす。
func test_why_the_town_was_attacked():
	var with := _said("valley_truth", PTS)
	assert_string_contains(with, "町へ魔物を放て")
	assert_string_contains(with, "俺を塔へ来させるためか")
	var old := PTS.duplicate(true)
	old["raid"] = false
	assert_false("町へ魔物" in _said("valley_truth", old))
	assert_false("町を襲わせた" in _said("valley_truth", old))

## 悪い夢を見ていなければ、夢の話はしない。
func test_the_dreams_are_explained_only_if_he_had_them():
	assert_string_contains(_said("king_alone", PTS), "悪い夢")
	var none := PTS.duplicate(true)
	none["dreams"] = false
	assert_false("夢" in _said("king_alone", none))

func test_the_hero_reacts_right_after_the_truth():
	assert_true("king_alone" in StoryScenes.all_ids())
	var said := _said("king_alone", PTS)
	assert_string_contains(said, "俺が、斬ったのか")

func test_each_region_answers_its_question():
	var want := {"mt": "逃がすためだった", "gr": "帰り道を忘れて", "lv": "嘘をついた", "cs": "わけを話せば"}
	for r in want:
		assert_string_contains(_said(r + "_memory"), want[r])
		assert_false(want[r] in _said(r + "_after", {"pages": ["", ""]}), r + "：第1部では まだ言わない")

func test_the_eye_speaks_differently_from_the_hero():
	var ids := StoryScenes.all_ids()
	for id in ids:
		if id in ["wake", "sena_tower", "boss_beat"] or id.begins_with("mina") or id.begins_with("sena"):
			continue
		var ctx: Dictionary = PTS.duplicate(true)
		ctx["pages"] = ["", "", ""]
		for s in StoryScenes.build(id, ctx)["steps"]:
			if String(s[0]).begins_with("say") and s[1] in ["eye", "bright"]:
				assert_false("俺" in String(s[2]), "%s：目は「俺」と言わない（%s）" % [id, s[2]])

func test_the_hero_says_sorry_before_he_is_forgiven():
	var t: Array = Story.TRUE_ENDING
	var sorry := t.find("……すまなかった。")
	assert_gt(sorry, -1)
	assert_lt(sorry, t.find_custom(func(x): return x.contains("キミだって勇者だよ")))
