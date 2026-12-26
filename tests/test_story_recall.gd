extends GutTest
## 主人公が、胸の灯りの中に見る自分の記憶（2026-12-26 夜。ユーザーの決定：はじめから、灯りにある記憶を見られる）。

func _fl(seen: Array, last := 0) -> Dictionary:
	var out := {StoryRecall.LAST: last}
	for n in seen:
		out[StoryScenes.seen_flag("recall:%d" % n)] = true
	return out

func test_more_days_come_back_as_the_lords_fall():
	assert_eq(StoryRecall.open_count(0), 1)
	assert_eq(StoryRecall.open_count(1), 2)
	assert_eq(StoryRecall.open_count(4), StoryRecall.COUNT)

func test_goes_around_in_order():
	assert_eq(StoryRecall.next({}, 0), 1)
	assert_eq(StoryRecall.next(_fl([1], 1), 0), 1, "1つしかなければ、同じ日")
	assert_eq(StoryRecall.next(_fl([1], 1), 1), 2)
	assert_eq(StoryRecall.next(_fl([1, 2, 3], 3), 4), 1)

func test_fresh_until_seen():
	assert_true(StoryRecall.fresh({}, 0))
	assert_false(StoryRecall.fresh(_fl([1], 1), 0))
	assert_true(StoryRecall.fresh(_fl([1], 1), 2))
	assert_false(StoryRecall.fresh(_fl([1, 2, 3], 3), 4))

func test_every_day_is_a_flat_scene():
	for id in StoryRecall.all_ids():
		assert_true(StoryScenes.all_ids().has(id), id)
		var ops: Array = StoryScenes.build(id)["steps"]
		var stages := ops.filter(func(o): return o[0] == "stage")
		assert_gt(stages.size(), 0, id)
		for s in stages:
			assert_true(s[1].has("flat"), id + "：灯りをもらう前の日は、平らな絵")
