extends GutTest
## 山の祠（2026-12-24）：部屋のデータ・解けること・行きづまらないこと・画面の中での動き。

const DIRS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

func _load(i: int) -> Array:
	return Continent.load_map(Continent.build().area(Shrine.room_id(i)))

func _open_cell(m: HeightMap, c: Vector2i) -> bool:
	return m.in_bounds(c) and not m.is_wall(c) and not m.is_water(c) and not m.is_pit(c)

## 歩き方：地面の (マス, -1) と、橋の上の (マス, 橋の番号)。橋からは下へ落ちることもできる。
## 飛び降りは drop 段まで（羽根のマントがあれば5段）。
func _next(m: HeightMap, bridges: Array, s: Array, drop: int) -> Array:
	var out := []
	var c: Vector2i = s[0]
	var on: int = s[1]
	var h: int = bridges[on].height if on >= 0 else m.get_height(c)
	if on >= 0:
		out.append([c, -1])
	for d in DIRS:
		var n: Vector2i = c + d
		for i in bridges.size():
			if bridges[i].cells.has(n) and bridges[i].height == h and _open_cell(m, n):
				out.append([n, i])
		if _open_cell(m, n):
			var dh := m.get_height(n) - h
			if dh <= 1 and dh >= -drop:
				out.append([n, -1])
	return out

func _reach(m: HeightMap, bridges: Array, from: Vector2i, drop: int) -> Dictionary:
	var seen := {[from, -1]: true}
	var todo := [[from, -1]]
	while not todo.is_empty():
		for n in _next(m, bridges, todo.pop_back(), drop):
			if not seen.has(n):
				seen[n] = true
				todo.append(n)
	return seen

func _start(i: int) -> Vector2i:
	if i == 0:
		return Shrine.START_CELL
	var r: Dictionary = Shrine.ROOMS[i]
	return Vector2i(r["in"][0] + 1, (r["heights"] as Array).size() - 2)

func _goal(i: int) -> Vector2i:
	var r: Dictionary = Shrine.ROOMS[i]
	return r["goal"] if r.has("goal") else Vector2i(r["out"][0] + 1, 0)

func test_rooms_are_hidden_from_the_continent() -> void:
	var w := Continent.build()
	assert_eq(w.problems(), [] as Array[String])
	for i in Shrine.ROOMS.size():
		var id := Shrine.room_id(i)
		assert_not_null(w.area(id))
		assert_false(w.ids().has(id), "大陸のエリアには数えない")
		var hs: Array = Shrine.ROOMS[i]["heights"]
		for row in hs:
			assert_eq(String(row).length(), 15, id)

func test_rooms_need_the_puzzle_and_can_be_solved() -> void:
	for drop in [3, 5]:
		for i in Shrine.ROOMS.size():
			var m: HeightMap = _load(i)[0]
			var a := Continent.build().area(Shrine.room_id(i))
			var br := Shrine.bridges(a.id, m)
			var closed := _reach(m, br, _start(i), drop)
			var plain := _reach(m, [], _start(i), drop)
			assert_false(plain.has([_goal(i), -1]), "%s は橋か仕掛けを使わないと抜けられない（%d段）" % [a.id, drop])
			# 仕掛けは、手前から見て鉄球が届く所（1.5マス）に立てるか、敵を倒すかで開く
			for g in a.gimmicks:
				if g.kind == Gimmick.Kind.PLATE:
					assert_true(closed.keys().any(func(s): return _can_drop(m, br, s, g.trigger[0])), "%s の板に鉄球が届く" % g.id)
					assert_false(plain.keys().any(func(s): return i == 4 and _can_drop(m, br, s, g.trigger[0])), "五の間の板は橋の上からだけ")
				g.open(m)
				closed = _reach(m, br, _start(i), drop)
			assert_true(closed.has([_goal(i), -1]), "%s を抜けられる" % a.id)
			for s in closed:
				assert_true(_reach(m, br, s[0], drop).has([_goal(i), -1]) or s[1] >= 0, "%s の %s で行きづまらない" % [a.id, s[0]])

func _can_drop(m: HeightMap, br: Array, s: Array, t: Vector2i) -> bool:
	var h: int = br[s[1]].height if s[1] >= 0 else m.get_height(s[0])
	return h >= m.get_height(t) and Vector2(s[0] - t).length() <= 1.5

func test_pickups_signs_and_lamps_are_on_reachable_ground() -> void:
	for i in Shrine.ROOMS.size():
		var m: HeightMap = _load(i)[0]
		var r: Dictionary = Shrine.ROOMS[i]
		var a := Continent.build().area(Shrine.room_id(i))
		for g in a.gimmicks:
			g.open(m)
		var got := _reach(m, Shrine.bridges(a.id, m), _start(i), 3)
		for p in a.pickups:
			assert_true(got.has([p[0], -1]), "%s %s" % [a.id, p[1]])
		var solid: Array = r["lamps"].duplicate()
		solid.append(r["sign"][0])
		for c in solid:
			assert_true(_open_cell(m, c), "%s %s" % [a.id, c])
			m.set_blocker(c, HeightMap.Blocker.NPC)
		assert_true(_reach(m, Shrine.bridges(a.id, m), _start(i), 3).has([_goal(i), -1]), "%s：置き物が道をふさがない" % a.id)
		for page in r["sign"][1]:
			assert_lte(String(page).split("\n").size(), 3)

func test_gate_stands_on_the_way_through_the_hut() -> void:
	var m: HeightMap = Continent.load_map(Continent.build().area(Shrine.GATE_AREA))[0]
	assert_true(_open_cell(m, Shrine.GATE_CELL))
	assert_true(_open_cell(m, Shrine.STEP_CELL))
	assert_eq(m.get_height(Shrine.GATE_CELL), m.get_height(Shrine.STEP_CELL))
	m.set_blocker(Shrine.GATE_CELL, HeightMap.Blocker.NPC)
	assert_true(_reach(m, [], Vector2i(14, 12), 3).has([Shrine.STEP_CELL, -1]))
	assert_true(_reach(m, [], Vector2i(14, 12), 3).has([Vector2i(18, 0), -1]), "北への道をふさがない")

# ---------------------------------------------------------------- 画面の中

func _field():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	return f

func _wait_switch(f) -> void:
	for i in 200:
		if not f.is_switching():
			return
		f._process(0.05)

func test_enter_walk_out_and_leave() -> void:
	var f = _field()
	f.enter_area(Shrine.GATE_AREA, Shrine.STEP_CELL)
	assert_string_contains(f.ui_message() if f._title_time <= 0.0 else _msg(f), "祠")
	assert_true(FieldShrine.try_use(f))
	_wait_switch(f)
	assert_eq(f.area.id, Shrine.room_id(0))
	assert_false(f.run.has_visited(f.area.id), "行ったエリアには数えない")
	f._sync_map()
	assert_eq(f.map_view.current_id, Shrine.GATE_AREA)
	f.player.mover.place(Vector2i(3, 11))
	f.player.mover.edge_push = Vector2i.DOWN
	f._play_step()
	_wait_switch(f)
	assert_eq(f.area.id, Shrine.GATE_AREA)
	assert_eq(f.player.mover.cell(), Shrine.STEP_CELL)

func _msg(f) -> String:
	f._title_time = 0.0
	f._start_hint_time = 0.0
	return f.ui_message()

func test_bridge_shows_only_from_its_side_and_drops_the_hero() -> void:
	var f = _field()
	f.enter_area(Shrine.room_id(0), Shrine.START_CELL)
	assert_eq(f._shrine_bridges.size(), 1)
	var b: PhantomBridge = f._shrine_bridges[0]["bridge"]
	f.camera.angle = 0.0
	FieldShrine.step(f, 0.1)
	assert_false(b.solid)
	assert_eq(f.map.get_height(Vector2i(7, 5)), 0)
	f.camera.angle = b.view_angle()
	FieldShrine.step(f, 0.1)
	assert_true(b.solid)
	assert_eq(f.map.get_height(Vector2i(7, 5)), 4)
	f.player.mover.place(Vector2i(7, 5))
	f.camera.angle = b.view_angle() + PI
	for i in 12:
		FieldShrine.step(f, 0.1)
	assert_eq(f.player.mover.height, 0, "橋が消えると下の床へ落ちる")

## 主人公を本当に歩かせる（data だけの確かめでは、島の外にかかった橋を見のがした。2026-12-24）。
func _walk(f, d: Vector2, px: int) -> void:
	for i in px:
		f.player.mover.move(d, 0.016)
		FieldShrine.step(f, 0.016)

func test_every_bridge_can_be_walked_both_ways() -> void:
	var f = _field()
	f.set_process(false)
	for i in Shrine.ROOMS.size():
		f.enter_area(Shrine.room_id(i), _start(i))
		for e in f._shrine_bridges:
			var b: PhantomBridge = e["bridge"]
			var name := "%s %s" % [f.area.id, b.start]
			for off in [0.0, 0.4, -0.4]:
				f.camera.angle = b.view_angle() + off
				for way in [[b.start, b.goal, 1], [b.goal, b.start, -1]]:
					f.player.mover.place(way[0])
					FieldShrine.step(f, 0.016)
					assert_true(b.solid, name)
					_walk(f, Vector2(b.dir) * way[2], (b.cells.size() + 1) * HeightMap.CELL_PX)
					assert_eq(f.player.mover.cell(), way[1], "%s を渡れる（ずれ %.1f）" % [name, off])
					assert_eq(f.player.mover.height, b.height, name)
			f.camera.angle = b.view_angle() + PI
			f.player.mover.place(b.start)
			FieldShrine.step(f, 1.0)
			assert_false(b.solid, "%s：反対から見ると、ない" % name)

func test_visible_bridge_does_not_block_the_floor_below() -> void:
	var f = _field()
	f.set_process(false)
	f.enter_area(Shrine.room_id(0), Shrine.START_CELL)
	var b: PhantomBridge = f._shrine_bridges[0]["bridge"]
	f.camera.angle = b.view_angle()
	f.player.mover.place(Vector2i(7, 7))
	FieldShrine.step(f, 0.016)
	_walk(f, Vector2.UP, 3 * HeightMap.CELL_PX)
	assert_eq(f.player.mover.cell(), Vector2i(7, 4), "下にいるときは、橋の下をくぐれる")
	assert_eq(f.player.mover.height, 0)

func test_guard_bars_open_when_all_enemies_are_down() -> void:
	var f = _field()
	f.enter_area(Shrine.room_id(3), Vector2i(7, 11))
	assert_eq(f.enemies.size(), 4)
	assert_true(f.map.is_wall(Vector2i(7, 1)))
	for e in f.enemies.duplicate():
		e.walker.take_damage(9999)
	FieldShrine.step(f, 0.1)
	assert_false(f.map.is_wall(Vector2i(7, 1)))
	assert_true(f.run.is_gimmick_open("shrine_mt_4:guard"))

func test_goal_light_leads_back_and_counts() -> void:
	var f = _field()
	f.enter_area(Shrine.room_id(4), Vector2i(11, 3))
	assert_true(FieldShrine.try_use(f))
	assert_eq(f.run.feat(Shrine.FEAT), 1)
	_wait_switch(f)
	assert_eq(f.area.id, Shrine.GATE_AREA)

func test_hook_does_not_climb_inside() -> void:
	var f = _field()
	f.enter_area(Shrine.room_id(2), Vector2i(7, 9))
	f.run.inventory.add(Hook.ID, 1)
	var up: Vector2 = f.camera.world_to_screen(HeightMap.cell_center(Vector2i(7, 7)), 4 * StackSprite.LEVEL_PX)
	assert_false(f.use_hook(up))
	assert_true(f._hook_pull.is_empty())

func test_stone_charm_makes_high_drops_heavier() -> void:
	assert_true(Charms.is_charm(Charms.STONE))
	assert_almost_eq(Charms.stone_mult(null, 3), 1.0, 0.001)
	var inv := Inventory.new()
	inv.add(Charms.STONE)
	assert_almost_eq(Charms.stone_mult(inv, 1), 1.0, 0.001)
	assert_almost_eq(Charms.stone_mult(inv, 2), Charms.STONE_MULT, 0.001)
