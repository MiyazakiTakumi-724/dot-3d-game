extends GutTest
## ヒットストップ（2026-11-29、桜井さんの原則 #003・#047）。

func test_nothing_stops_until_a_hit():
	var h := HitStop.new()
	assert_false(h.active())
	assert_eq(h.time_scale(), 1.0)

func test_a_hit_slows_the_world_for_a_moment():
	var h := HitStop.new()
	h.hit(0.08)
	assert_true(h.active())
	assert_eq(h.time_scale(), HitStop.SCALE)
	h.update(0.05)
	assert_true(h.active())
	h.update(0.05)
	assert_false(h.active())
	assert_eq(h.time_scale(), 1.0)

func test_hits_do_not_add_up_the_longer_one_wins():
	var h := HitStop.new()
	h.hit(0.1)
	h.hit(0.04)
	assert_almost_eq(h.remaining, 0.1, 0.0001)
	h.hit(0.2)
	assert_almost_eq(h.remaining, 0.2, 0.0001)

func test_stronger_hits_stop_longer_but_not_forever():
	var weak := HitStop.for_hit(3)
	var strong := HitStop.for_hit(20)
	assert_gt(strong, weak)
	assert_gt(HitStop.for_hit(5, 2), HitStop.for_hit(5, 0), "高い所からの一撃は長く止まる")
	assert_gt(HitStop.for_hit(5, 0, true), HitStop.for_hit(5, 0, false), "倒した一撃は長く止まる")
	assert_lte(HitStop.for_hit(999, 9, true), HitStop.MAX)
	assert_gte(weak, HitStop.BASE)
