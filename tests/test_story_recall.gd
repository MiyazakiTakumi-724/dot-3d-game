extends GutTest
## 主人公が、胸の灯りの中に見る自分の記憶（2026-12-26 夜。ユーザーの決定：はじめから、灯りにある記憶を見られる）。

func _fl(seen: Array, last := 0) -> Dictionary:
	var out := {StoryRecall.LAST: last}
	for n in seen:
		out[StoryScenes.seen_flag("recall:%d" % n)] = true
	return out

func test_more_days_come_back_as_the_lords_fall():
	assert_eq(StoryRecall.open_count(0), 1)
	assert_eq(StoryRecall.open_count(1), 3)
	assert_eq(StoryRecall.open_count(4), StoryRecall.COUNT)

func test_goes_around_in_order():
	assert_eq(StoryRecall.next({}, 0), 1)
	assert_eq(StoryRecall.next(_fl([1], 1), 0), 1, "1つしかなければ、同じ日")
	assert_eq(StoryRecall.next(_fl([1], 1), 1), 2)
	assert_eq(StoryRecall.next(_fl([1, 2, 3, 4, 5], 5), 4), 1)

func test_fresh_until_seen():
	assert_true(StoryRecall.fresh({}, 0))
	assert_false(StoryRecall.fresh(_fl([1], 1), 0))
	assert_true(StoryRecall.fresh(_fl([1], 1), 2))
	assert_false(StoryRecall.fresh(_fl([1, 2, 3, 4, 5], 5), 4))

## はじめに見えるのは、灯りをもらったあとの、町での日々（立体）。もらう前の日が まざっていると、あとで気づく（2026-12-26 22:30 のユーザーの決定）。
func test_first_memories_are_from_after_the_light():
	var ops: Array = StoryScenes.build("prologue")["steps"]
	var from: int = ops.find_custom(func(o): return o[0] == "title" and "十年" in o[1])
	assert_gt(from, 0)
	for id in ["prologue", "recall:1"]:
		var steps: Array = StoryScenes.build(id)["steps"]
		for i in range(from if id == "prologue" else 0, steps.size()):
			if steps[i][0] == "stage":
				assert_eq(steps[i][1]["set"], "hamlet", id + "：はじまりの町")
				assert_false(steps[i][1].has("flat"), id + "：灯りの瞳で見た日なので、立体")
	assert_false(ops.any(func(o): return o[0] == "say" and "まえの 日" in o[2]), "はじまりでは、まだ気づかない")

func test_he_notices_the_older_days_by_the_fire():
	assert_false(StoryRecall.notice_due({}, 0), "ぬしを倒すまでは、町の日々だけ")
	assert_true(StoryRecall.notice_due({}, 1))
	assert_false(StoryRecall.notice_due(_fl([StoryRecall.NOTICE]), 1), "1回だけ")
	var said := _said("recall:%d" % StoryRecall.NOTICE)
	assert_lt(said.find("父さんの かた"), said.find("もらう 前の 記憶……？"), "だれなのかが分かってから、おどろく")
	assert_string_contains(said.replace("\n", "").replace(" ", ""), "これは灯りをもらう前の記憶……？どうして……？", "ユーザーの決めた言葉（2026-12-27）")
	assert_false(said.contains("まざって"), "わけは、目覚めるまで分からない")

func _said(id: String) -> String:
	var out := ""
	for o in StoryScenes.build(id)["steps"]:
		if o[0] == "say":
			out += o[2] + "\n"
	return out

## 灯りを受け継ぐと、もとの記憶は だんだん なくなっていく（2026-12-27 01:32 のユーザーの決定）。十年後の主人公は、父の顔も思い出せない。
func test_his_own_old_days_are_gone_after_ten_years():
	var said := _said("prologue")
	assert_string_contains(said.substr(said.find("おだんご")), "父さんの\n顔も 思い出せない")
	var said2 := _said("recall:3")
	assert_string_contains(said2, "母さんは、もう", "母も、灯りをもらう前のことを忘れている")
	assert_string_contains(_said("recall:4"), "顔は、もう", "母も、自分の母の顔を思い出せない")

## ミナは、忘れていく主人公の かわりに、昔を話してくれる。
func test_mina_tells_him_the_old_days():
	assert_string_contains(_said("prologue"), "話して あげる")
	var mina: Dictionary = Story.PEOPLE["town"].filter(func(p): return p["id"] == "mina")[0]
	assert_false(JSON.stringify(mina["talk"]).contains("おぼえてる？"), "忘れている人に、おぼえてるかとは聞かない")
	assert_true(mina["chat"].any(func(c): return c[0] == "?old_day" and JSON.stringify(c).contains("わすれちゃう")), "もらう前の日が見えると聞いて、おどろく")

func test_every_older_day_is_a_flat_scene():
	for id in StoryRecall.all_ids().slice(StoryRecall.NOTICE - 1):
		assert_true(StoryScenes.all_ids().has(id), id)
		var ops: Array = StoryScenes.build(id)["steps"]
		var stages := ops.filter(func(o): return o[0] == "stage")
		assert_gt(stages.size(), 0, id)
		for s in stages:
			assert_true(s[1].has("flat"), id + "：灯りをもらう前の日は、平らな絵")
