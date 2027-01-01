extends "res://tests/helpers/boss_room.gd"
## 高い所に居座るだけで勝てないように（2026-12-26、BossHigh）

func test_perch_counts_up_and_falls_faster():
	assert_almost_eq(BossHigh.perch(1.0, 0.5, true), 1.5, 0.001)
	assert_almost_eq(BossHigh.perch(2.0, 0.5, false), 1.0, 0.001)
	assert_eq(BossHigh.perch(0.1, 0.5, false), 0.0)

func test_sink_cells_skip_floor_sunk_and_keep():
	var map := HeightMap.new(Vector2i(7, 7))
	for y in 7:
		for x in 7:
			map.set_height(Vector2i(x, y), 3 if x >= 3 else 1)
	var c := Vector2i(4, 3)
	var cells := BossHigh.sink_cells(map, c, 1, {}, {Vector2i(5, 3): true})
	assert_has(cells, c)
	assert_does_not_have(cells, Vector2i(2, 3), "ボスの床は沈めない")
	assert_does_not_have(cells, Vector2i(5, 3), "出口の近くは沈めない")
	var sunk := {}
	for s in cells:
		sunk[s] = true
	assert_eq(BossHigh.sink_cells(map, c, 1, sunk, {Vector2i(5, 3): true}).size(), 0, "二重に沈めない")

func test_hop_cell_is_walkable_from_the_player():
	var map := HeightMap.new(Vector2i(9, 3))
	for x in 9:
		map.set_height(Vector2i(x, 1), 3)
	map.set_height(Vector2i(3, 1), 6)  # 登れない崖
	var c := BossHigh.hop_cell(map, Vector2i(5, 1), {})
	assert_true(c.x > 3 and absi(c.x - 5) >= BossHigh.HOP_NEAR, str(c))
	assert_eq(map.get_height(c), 3)
	assert_eq(BossHigh.hop_cell(HeightMap.new(Vector2i(1, 1)), Vector2i.ZERO, {}), Vector2i(-9999, -9999))

func test_lava_lobs_and_sinks_the_platform_then_it_comes_back():
	var b := enter("満ち引きする溶岩")
	var c := Vector2i(18, 6)
	var h: int = f.map.get_height(c)
	assert_gt(h, b.walker.height)
	stand(c)
	var saw_lob := false
	var sank := false
	for i in 200:
		run(0.05)
		saw_lob = saw_lob or not f._arcs.is_empty()
		if f.map.get_height(c) == h - 1:
			sank = true
			break
	assert_true(saw_lob, "溶岩の玉を山なりに投げる")
	assert_true(sank, "足もとが1段沈む")
	assert_eq(f.player.mover.height, h - 1, "主人公も一緒に下がる")
	assert_gt(hits, 0, "沈むまで居座ると痛い")
	f.player.mover.place(b.walker.cell() + Vector2i(3, 0))
	run(BossHigh.SINK_FOR + 1.0)
	assert_eq(f.map.get_height(c), h, "しばらくすると戻る")

func test_lava_platform_never_sinks_twice():
	var b := enter("満ち引きする溶岩")
	var before := {}
	for y in f.map.size.y:
		for x in f.map.size.x:
			before[Vector2i(x, y)] = f.map.get_height(Vector2i(x, y))
	f.player.mover.place(Vector2i(18, 6))
	for i in 600:
		run(0.05)
		for s in f._sinks:
			for c in s["cells"]:
				if before[c] - f.map.get_height(c) > 1:
					fail_test("%s が二重に沈んだ" % c)
					return
	b.walker.take_damage(99999)
	f.player.mover.place(Vector2i(18, 20))
	for i in 400:  # 倒したあとの場面と話の間は、世界が止まる
		if f.cutscene != null:
			f.cutscene.skip_all()
		if f.dialogue != null and f.dialogue.is_open():
			f.dialogue.close()
		run(0.05)
	for c in before:
		if f.map.get_height(c) != before[c]:
			fail_test("%s の高さが戻らない" % c)
			return
	pass_test("ボスを倒しても、高さは元に戻る")

func _higher_near(b: Boss, min_d: int, max_d: int) -> Vector2i:
	var origin := b.walker.cell()
	var base_h: int = b.walker.height
	for d in range(min_d, max_d + 1):
		for dy in range(-d, d + 1):
			for dx in range(-d, d + 1):
				if maxi(absi(dx), absi(dy)) != d:
					continue
				var c := origin + Vector2i(dx, dy)
				if f.map.in_bounds(c) and not f.map.is_void(c) and not f.map.is_wall(c) and not f.map.is_water(c) and not f.map.is_pit(c) and f.map.get_height(c) > base_h:
					var hop := BossHigh.hop_cell(f.map, c, {})
					if hop.x >= 0:
						return c
	return Vector2i(-1, -1)

func test_guardian_lobs_and_hops_up_beside_the_player():
	var b := enter("らせん塔の番人")
	var c := _higher_near(b, 4, 12)
	assert_ne(c, Vector2i(-1, -1), "番人の近くに高い足場がある")
	assert_gt(f.map.get_height(c), b.walker.height)
	stand(c)
	run(BossHigh.LIMIT["らせん塔の番人"] + 3.0)
	assert_gte(b.walker.height, f.map.get_height(c), "主人公と同じ高さへ跳んでくる")
	assert_lt(b.walker.pos.distance_to(f.player.mover.pos), 6 * 16.0)
	assert_has(b.specials_used, "hop_up")

func test_chest_king_jumps_up_and_opens_then_returns():
	var b := enter("宝箱の王")
	var floor_h: int = b.walker.height
	var c := Vector2i(27, 11)
	assert_gt(f.map.get_height(c), floor_h)
	stand(c)
	for i in 240:
		run(0.05)
		if b._perched:
			break
	assert_true(b._perched)
	assert_gt(b.walker.height, floor_h)
	assert_gt(b.open_time, 0.0, "着いた直後は口が開いている")
	b._shuffle = 0.0
	b._shuffle_places()
	assert_eq(b.walker.height, floor_h, "入れ替わると下へ戻る")
	for d in b.decoys:
		assert_eq(d.walker.height, floor_h, "にせものは上に残らない")

func test_no_high_moves_on_the_same_level():
	var b := enter("らせん塔の番人")
	stand(b.walker.cell() + Vector2i(0, -3))
	if f.player.mover.height > b.walker.height:
		f.player.mover.place(b.walker.cell())
	run(4.0)
	assert_eq(b._perch, 0.0)
	assert_true(f._arcs.is_empty())

func test_normal_enemy_bullets_reach_any_lower_height():
	var b := enter("らせん塔の番人")
	b.set_process(false)
	var p: Player = f.player
	var from: Vector2i = f.world.area("mv_5").bosses[0][0]
	var low_cell: Vector2i = f.world.area("mv_5").exits[0].cells(f.world.area("mv_5").size())[0] + Vector2i(0, 2)
	var bullet := Bullet.new()
	p.mover.place(low_cell)
	bullet.aim(HeightMap.cell_center(from), f.map.get_height(from), p.mover.pos, p.mover.height, 80.0)
	bullet.damage = 3
	assert_gt(f.map.get_height(from), p.mover.height)
	f.boss_shot(bullet)
	var hp: int = p.hp
	for i in 140:
		f._step_bullets(0.05)
	assert_lt(p.hp, hp, "台地の奥から撃っても、下の主人公に当たる")
