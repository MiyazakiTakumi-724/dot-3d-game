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
	var said := ""
	for o in StoryScenes.build("recall:%d" % StoryRecall.NOTICE)["steps"]:
		if o[0] == "say":
			said += o[2]
	assert_string_contains(said, "父さんが、いる")
	assert_string_contains(said, "まえの 日")
	assert_string_contains(said, "ふしぎ")

func test_every_older_day_is_a_flat_scene():
	for id in StoryRecall.all_ids().slice(StoryRecall.NOTICE - 1):
		assert_true(StoryScenes.all_ids().has(id), id)
		var ops: Array = StoryScenes.build(id)["steps"]
		var stages := ops.filter(func(o): return o[0] == "stage")
		assert_gt(stages.size(), 0, id)
		for s in stages:
			assert_true(s[1].has("flat"), id + "：灯りをもらう前の日は、平らな絵")
