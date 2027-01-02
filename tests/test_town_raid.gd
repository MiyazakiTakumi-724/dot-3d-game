extends GutTest
## 町への襲撃のルール（2027-01-02）。波の順番・ふたりの無事のゲージ・起きる条件。

func _run_after(lords: int) -> RunState:
	var run := RunState.new("town", Vector2i(18, 15))
	for b in RunState.REGION_BOSSES.slice(0, lords):
		run.on_boss_killed(b, 0)
	return run

func test_it_waits_for_the_second_lord() -> void:
	assert_false(TownRaid.due(_run_after(1)))
	assert_true(TownRaid.due(_run_after(2)))
	assert_true(TownRaid.due(_run_after(4)), "先に4体倒していても、町へ戻れば起きる")
	var run := _run_after(2)
	run.flags[TownRaid.DONE] = true
	assert_false(TownRaid.due(run), "1回だけ")

func test_waves_come_one_after_another() -> void:
	var raid := TownRaid.new()
	var seen := []
	for i in 2000:
		var alive := 0  # 出たらすぐ倒す
		for s in raid.step(0.1, alive):
			seen.append([raid.wave, s])
		if raid.won(0):
			break
	assert_true(raid.won(0))
	var total := 0
	for w in TownRaid.WAVES:
		total += w["foes"].size()
	assert_eq(seen.size(), total, "全部の魔物が1回ずつ出る")
	for i in seen.size() - 1:
		assert_lte(seen[i][0], seen[i + 1][0])

func test_the_next_wave_waits_until_the_field_is_clear() -> void:
	var raid := TownRaid.new()
	for i in 400:
		raid.step(0.1, 1)
	assert_eq(raid.wave, 0, "1体でも残っていれば、次は来ない")
	assert_false(raid.won(1))

func test_the_two_hold_out_only_so_long() -> void:
	var raid := TownRaid.new()
	assert_eq(raid.rate(), 1.0)
	raid.press(1.0, 1)
	var one := 1.0 - raid.rate()
	assert_gt(one, 0.0)
	raid.press(1.0, 2)
	assert_almost_eq(1.0 - raid.rate(), one * 3.0, 0.001, "囲む数だけ早く減る")
	assert_false(raid.lost())
	raid.press(1000.0, 1)
	assert_true(raid.lost())
	assert_eq(raid.rate(), 0.0)

func test_they_catch_their_breath_when_nobody_is_near() -> void:
	var raid := TownRaid.new()
	raid.press(4.0, 1)
	var low := raid.rate()
	raid.press(4.0, 0)
	assert_gt(raid.rate(), low)
	raid.press(1000.0, 0)
	assert_eq(raid.rate(), 1.0)

## 剣と鉄球が届かない敵（空を飛ぶ敵など）は、弓や杖を持っていない人が困るので出さない。
func test_every_foe_can_be_beaten_with_the_first_weapons() -> void:
	for w in TownRaid.WAVES:
		for foe in w["foes"]:
			assert_false(foe[0] in [EnemyKind.Kind.FLYER, EnemyKind.Kind.WASP, EnemyKind.Kind.BEETLE, EnemyKind.Kind.GAZER, EnemyKind.Kind.GHOST], EnemyKind.name_of(foe[0]))
			assert_true(TownRaid.GATES.has(foe[1]))

## 魔物は、町の入口からふたりの所まで歩いて来られる。ふたりの前には、鉄球を落とせる高い所がある。
func test_the_way_is_open_and_a_ledge_looks_down_on_it() -> void:
	var world := Continent.build()
	var map: HeightMap = Continent.load_map(world.area("town"))[0]
	for g in TownRaid.GATES:
		for c: Vector2i in TownRaid.GATES[g]:
			assert_false(map.is_wall(c), "%s は入口として空いている" % str(c))
			for to in TownRaid.RING:
				assert_false(HeightPath.find(map, c, to, 1, EnemyWalker.CHASE_DROP).is_empty(), "%s から歩いて来られる" % str(c))
	for c in [TownRaid.HANA, TownRaid.GRANNY, TownRaid.START]:
		assert_false(map.is_wall(c))
	var high := false
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c: Vector2i = TownRaid.HANA + Vector2i(dx, dy)
			if map.in_bounds(c) and not map.is_wall(c) and map.get_height(c) - map.get_height(TownRaid.HANA) >= 2:
				high = true
	assert_true(high, "そばに、2段以上高い所がある")

func test_later_retries_bring_fewer_foes() -> void:
	var raid := TownRaid.new()
	raid.wave = TownRaid.WAVES.size() - 1
	var full: int = raid.foes().size()
	raid.tries = 1
	assert_eq(raid.foes().size(), full, "1回目のやり直しでは、数は同じ")
	raid.tries = 2
	assert_eq(raid.foes().size(), full - 1)
	raid.tries = 9
	assert_eq(raid.foes().size(), 2, "2体より少なくはならない")
