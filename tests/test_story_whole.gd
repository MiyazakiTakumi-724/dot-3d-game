extends GutTest
## はじめから終わりまで通して読んだときの、つじつま（2026-12-26 夜の見直し。
## docs/superpowers/specs/2026-12-26-story-deepening.md の「通しで読んでの直し」）。

func _said(steps: Array, who := "*") -> String:
	var out := ""
	for st in steps:
		if String(st[0]).begins_with("say") and (who == "*" or st[1] == who):
			out += st[2] + "\n"
	return out

func _find(steps: Array, f: Callable) -> int:
	for i in steps.size():
		if f.call(steps[i]):
			return i
	return -1

func _words(area_id: String, person_id: String) -> String:
	for p in Story.people(area_id):
		if p["id"] == person_id:
			return str(p["talk"]) + str(p.get("chat", []))
	return ""

## お守りは一つ。にげた夜に裏口で落とした「対のお守り」が、焼けた村の裏口に残っていて、霧を晴らす（もう片方は闇の王の首もと）
func test_there_is_only_one_charm() -> void:
	assert_eq(ItemCatalog.name_of(Story.KEEPSAKE), "対のお守り")
	assert_false(str(Story.PEOPLE).contains("村のお守り"), "前の名前が残っていない")
	for w in [["mv_2", "spirit"]]:
		var said := _words(w[0], w[1])
		if said != "":
			assert_string_contains(said, "対の お守り")
	var steps := StoryOpening.steps()
	var drop := _find(steps, func(st): return st[0] == "spawn" and st[2] == "charm" and st[3] is Vector2 and st[3].distance_to(StoryOpening.GATE) < 1.0)
	assert_gt(drop, _find(steps, func(st): return st[0] == "f_rise"), "立体になってから落とす")
	assert_lt(drop, _find(steps, func(st): return st[0] == "face" and st[1] == "lina" and str(st[2]) == "gate"), "母が ふりかえる前に、裏口に落ちている")

func test_picking_up_the_charm_tells_whose_it_is() -> void:
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	await wait_physics_frames(2)
	f._story_queue.clear()
	f._on_picked(Story.KEEPSAKE, 1)
	assert_eq(f._story_queue.size(), 1)
	assert_eq(f._story_queue[0][2], Story.CHARM_FOUND)
	assert_string_contains(f.door_hint(Story.KEEP_DOOR), "落ちて", "近くに落ちているお守りを、さがす")
	for page in Story.CHARM_FOUND + Story.CHARM_ANSWERS:
		for row in String(page).split("\n"):
			assert_lte(row.length(), 20, row)

## 戦いの途中で、お守りを見て「伯父さんだ」と知ったあとなので、だれなのか分からない、とは言わない
func test_nobody_forgets_what_the_charm_told() -> void:
	assert_false("".join(Story.BOSS_BEATS[Story.DARK_KING]).contains("だれなのか"))
	assert_false("".join(Story.BAD_ENDING).contains("だれを 斬った"))

## 目がさめたのは、火が消えたからではない。見てきたことを、だれも話しに来なくなったから
func test_why_the_eye_woke_is_told() -> void:
	var steps: Array = StoryScenes.build("true_prelude", {"got": 12})["steps"]
	var keeper := _find(steps, func(st): return st[0] == "say" and st[2] == StoryEnding.LINES["keeper2"])
	var why := _find(steps, func(st): return st[0] == "say" and st[2] == StoryEnding.LINES["woke"])
	assert_gt(keeper, 0)
	assert_gt(why, keeper, "むかしの約束を見せてから、ブライトが わけを言う")
	assert_false(str(Story.PEOPLE).contains("火が 消えたから"), "町のうわさも、はじまりの場面と合っている")

## 灯りを受け継ぐ前の日は、いつも平らな絵で見せる
func test_the_days_before_the_light_are_flat() -> void:
	var steps: Array = StoryScenes.build("home", {})["steps"]
	assert_true(steps[0][1].has("flat"))
	for n in 3:
		var r: Array = StoryScenes.build("recall:%d" % (n + 1), {})["steps"]
		for st in r:
			if st[0] == "stage" and st[1]["set"] == "village":
				assert_true(st[1].has("flat"), "recall:%d" % (n + 1))

## 裏の話をしたことを、相手が答える前に知らせる（主人公は話さないので、地の文で）
func test_the_hero_tells_before_they_answer() -> void:
	for id in ["mt_truth", "gr_truth", "cs_truth"]:
		var pages := []
		for i in 12:
			pages.append("p%d" % i)
		var says: Array = StoryScenes.build(id, {"pages": pages})["steps"].filter(func(st): return st[0] == "say")
		assert_eq(says[0][1], "", id)
		assert_string_contains(says[0][2], "話した")
		assert_eq(says[1][2], "p0", id)

## 主人公は話さない。塔の目の問いは、その場にいない塔の目ではなく、主人公が思い出す
func test_the_question_is_remembered() -> void:
	var steps: Array = StoryScenes.build("mina_vow", {})["steps"]
	assert_eq(_said(steps, "eye"), "")
	assert_string_contains(_said(steps, ""), "ほろびた")
	assert_false("".join(Story.ENDING_SLEEP).contains("しずかに 話した"))

## 裏の記憶は、昔の夜から「いま」へ戻る。いつの話か、字で分かる
func test_the_memories_say_when_it_is_now_again() -> void:
	for r in StoryRegions.IDS:
		var now: Array = StoryRegions.now(r)
		assert_eq(now[0][0], "stage")
		assert_string_contains(str(now[1]), "いま")
