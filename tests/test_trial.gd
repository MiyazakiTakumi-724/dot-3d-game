extends GutTest
## 試練の階段（Trial・TrialFloor。2026-12-24）

const ALL := ["岩転がしの巨人", "草むらの大蛇", "廃城の主", "岩窟のぬし", "溶岩洞のぬし", "女王蜂", "宝箱の王", "双子", "闇の王"]

func _trial(s := 7, at := 1) -> Trial:
	return Trial.begin(at, 0, s)

func test_floors_are_the_same_for_the_same_seed() -> void:
	var a := _trial(3).make_floor(4, true, [])
	var b := _trial(3).make_floor(4, true, [])
	assert_eq(a.area.heights, b.area.heights)
	assert_eq(a.area.objects, b.area.objects)
	assert_eq(a.area.enemies, b.area.enemies)
	var c := _trial(4).make_floor(4, true, [])
	assert_ne([a.area.heights, a.area.enemies], [c.area.heights, c.area.enemies], "挑戦ごとに変わる")

## どの階も、すべての床が入口と歩いて行き来でき、敵は入口から離れている。
func test_every_floor_can_be_walked_both_ways() -> void:
	for s in 12:
		var t := _trial(s * 31 + 1)
		for n in range(1, 41):
			var f := t.make_floor(n, true, ALL)
			assert_not_null(f, "種%d %d階" % [s, n])
			var loaded := Continent.load_map(f.area)
			var map: HeightMap = loaded[0]
			for l in f.lamps:
				map.set_blocker(l, HeightMap.Blocker.NPC)
			var reach := _reach(map, f.start)
			var floor_cells := 0
			var bad := ""
			for y in map.size.y:
				for x in map.size.x:
					var c := Vector2i(x, y)
					if map.is_wall(c) or map.is_pit(c) or map.is_void(c) or map.get_blocker(c) != HeightMap.Blocker.NONE:
						continue
					floor_cells += 1
					if not reach.has(c):
						bad = str(c)
			assert_eq(bad, "", "種%d %d階 %s：行けない床" % [s, n, f.layout])
			assert_gt(floor_cells, 60)
			assert_true(reach.has(f.goal), "出口へ行ける")
			for e in f.area.enemies:
				assert_true(reach.has(e[0]), "敵のいる所へ行ける")
				assert_gt(maxi(absi(e[0].x - f.start.x), absi(e[0].y - f.start.y)), TrialFloor.SAFE, "入口のそばに敵はいない")
				if not f.tide.is_empty():
					assert_gte(map.get_height(e[0]), 2, "敵は溶岩に沈まない")

func _reach(map: HeightMap, from: Vector2i) -> Dictionary:
	var out := {from: true}
	var q: Array[Vector2i] = [from]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if out.has(n) or not map.in_bounds(n) or map.is_wall(n) or map.is_pit(n) or map.is_void(n) or map.get_blocker(n) != HeightMap.Blocker.NONE:
				continue
			if absi(map.get_height(n) - map.get_height(c)) <= 1:
				out[n] = true
				q.append(n)
	return out

## 高低差のゲームなので、どの階にも2段以上の差がある（ぬしの間は1段）。
func test_floors_have_height() -> void:
	for n in range(1, 30):
		var f := _trial(5).make_floor(n, true, ALL)
		var hs := {}
		for row in f.area.heights:
			for ch in String(row):
				if ch != ".":
					hs[ch] = true
		assert_gte(hs.size(), 2, "%d階 %s" % [n, f.layout])

func test_all_layouts_appear_once_in_nine_floors() -> void:
	var seen := {}
	for n in range(9, 18):
		seen[TrialFloor._order(11, n)[n % 9]] = true
	assert_eq(seen.size(), 9)

func test_enemies_grow_with_floors() -> void:
	assert_eq(Trial.level(1), 2)
	assert_eq(Trial.level(11), 8)
	assert_eq(Trial.level(31), 20)
	assert_eq(Trial.count(1), 3)
	assert_eq(Trial.count(30), 8)
	assert_eq(Trial.count(100), 8)
	assert_eq(_trial().make_floor(1, true, []).area.enemies.size(), 3)
	assert_eq(_trial().make_floor(2, true, []).area.enemies[0][3], 2)

## 弓も杖もないうちは、届かない敵を出さない（倒せずに進めなくなる）。
func test_flying_enemies_need_a_ranged_weapon() -> void:
	for n in range(1, 40):
		for e in _trial(9).make_floor(n, false, ["女王蜂"]).area.enemies:
			assert_false(EnemyKind.flies(e[2]))
		assert_true(_trial(9).make_floor(n, false, ["女王蜂"]).area.bosses.is_empty())

## 10階ごとに、倒したことのある ぬし の まぼろし。まだ倒していなければ、二つ名の階になる。
func test_boss_floors_use_defeated_bosses() -> void:
	var f := _trial(2).make_floor(10, true, ["廃城の主"])
	assert_eq(f.area.bosses[0][1], "廃城の主")
	assert_true(f.area.enemies.is_empty())
	assert_true(_trial(2).make_floor(10, true, []).area.bosses.is_empty())
	assert_false(_trial(2).make_floor(10, true, []).area.enemies.is_empty())
	assert_eq(_trial(2).make_floor(20, true, ["双子"]).area.bosses.size(), 2)

func test_starts_open_every_ten_floors() -> void:
	assert_eq(Trial.starts(0), [1] as Array[int])
	assert_eq(Trial.starts(9), [1] as Array[int])
	assert_eq(Trial.starts(10), [1, 11] as Array[int])
	assert_eq(Trial.starts(34), [1, 11, 21, 31] as Array[int])
	assert_eq(Trial.begin(21, 25, 1).picks, 2 * Trial.SKIP_PICKS, "途中から始めると、その分の加護を先にもらえる")

func test_boons_stack_and_change_numbers() -> void:
	var t := _trial()
	t.picks = 3
	assert_eq(t.offer().size(), 3)
	t.take("atk")
	t.take("atk")
	assert_eq(t.atk(), 6)
	assert_eq(t.picks, 1)
	t.take("hp")
	assert_almost_eq(t.hp_mult(), 1.15, 0.001)
	assert_false(t.can_revive())
	t.take("revive")
	assert_true(t.can_revive())
	t.boons["speed"] = 4
	for i in 60:
		assert_false("speed" in t.offer(), "もう重ねられない")

func test_offers_do_not_repeat() -> void:
	var t := _trial()
	for i in 40:
		var o := t.offer()
		assert_eq(o.size(), 3)
		assert_true(o[0] != o[1] and o[1] != o[2] and o[0] != o[2])

func test_laws() -> void:
	var t := _trial()
	assert_eq(t.damage_mult("sword", 0), 1.0)
	t.law = "high"
	assert_eq(t.damage_mult("sword", 1), 1.5)
	assert_eq(t.damage_mult("sword", 0), 0.5)
	t.law = "blade"
	assert_eq(t.damage_mult("ball", 0), 1.5)
	assert_eq(t.damage_mult("arrow", 0), 0.5)
	assert_eq(t.damage_mult("bomb", 0), 1.0)
	t.law = "cliff"
	assert_eq(t.push_mult(), 2.0)
	assert_eq(t.law_for(1, true, "bowl"), "")
	assert_eq(t.law_for(10, true, "bowl"), "", "二つ名と ぬし の階に掟はない")
	var seen := {}
	for n in range(3, 400):
		seen[t.law_for(n, true, "bowl")] = true
	assert_eq(seen.size(), Trial.LAWS.size() + 1)
	for n in range(3, 400):
		assert_ne(t.law_for(n, false, "bowl"), "wind")

func test_clear_keeps_the_best_floor() -> void:
	var run := RunState.new("town", Vector2i(3, 3))
	var t := _trial()
	t.floor_no = 4
	assert_true(t.clear(run))
	assert_eq(run.feat(Trial.BEST), 4)
	t.floor_no = 2
	assert_false(t.clear(run))
	assert_eq(run.feat(Trial.BEST), 4)
	run.start_cycle("town", Vector2i(3, 3))
	assert_eq(run.feat(Trial.BEST), 4, "次の周でも残る")

func test_rewards_are_real_items() -> void:
	for n in range(1, 61):
		for r in Trial.clear_reward(n) + Trial.first_reward(n):
			assert_true(r[0] == ItemCatalog.MONEY or ItemCatalog.known(r[0]), str(r))
			assert_gt(r[1], 0)
	assert_false(Trial.first_reward(20).is_empty())
	assert_false(Trial.first_reward(50).is_empty())
	assert_true(Trial.first_reward(7).is_empty())

func test_boss_stands_on_open_floor() -> void:
	for s in 40:
		var t := Trial.begin(1, 0, s)
		var fl := t.make_floor(10, true, BossKind.DATA.keys())
		var map: HeightMap = Continent.load_map(fl.area)[0]
		for b in fl.area.bosses:
			assert_false(b[0] in fl.lamps, "%d %s" % [s, b])
			assert_false(map.is_wall(b[0]) or map.is_pit(b[0]), "%d %s" % [s, b])

func test_boss_down_notice_uses_display_title() -> void:
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.trial = Trial.begin(10, 0, 1)
	f.trial.floor_no = 10
	FieldTrial.boss_down(f, Story.DARK_KING, Vector2i(5, 5))
	assert_eq(f._notice_text, "闇の騎士の まぼろしが 消えた")
	assert_false(f._notice_text.contains("闇の王"))
	FieldTrial.boss_down(f, Story.GUARDIAN, Vector2i(5, 5))
	assert_eq(f._notice_text, "忘却の番人 クロノの まぼろしが 消えた")
	assert_false(f._notice_text.contains("らせん塔の番人"))
