extends GutTest
## 祠（2026-12-24）：5つのダンジョンの部屋のデータ・解けること・行きづまらないこと・画面の中での動き。

const Solver := preload("res://tests/helpers/shrine_solver.gd")

func _open_cell(m: HeightMap, c: Vector2i) -> bool:
	return m.in_bounds(c) and not m.is_wall(c) and not m.is_water(c) and not m.is_pit(c)

func _mt() -> Dictionary:
	return Shrine.by_key("mt")

func test_rooms_are_hidden_from_the_continent() -> void:
	var w := Continent.build()
	assert_eq(w.problems(), [] as Array[String])
	assert_eq(Shrine.room_ids().size(), 21)
	for id in Shrine.room_ids():
		assert_not_null(w.area(id))
		assert_false(w.ids().has(id), "大陸のエリアには数えない")
		var r := Shrine.room(id)
		assert_eq((r["heights"] as Array).size(), 15 if not id.begins_with("shrine_mt") else (r["heights"] as Array).size(), id)
		for row in r["heights"]:
			assert_eq(String(row).length(), 15, id)
		for page in r["sign"][1]:
			assert_lte(String(page).split("\n").size(), 3, id)
			for line in String(page).split("\n"):
				assert_lte(line.length(), 26, id)

## 出口の3マスと、となりの部屋から来たときに着くマスには、明かりや石碑を置かない（着いたとたんに、体が物の中に入る。2026-12-29）
func test_nothing_stands_where_the_hero_arrives() -> void:
	var w := Continent.build()
	for id in Shrine.room_ids():
		var a := w.area(id)
		var r := Shrine.room(id)
		for ex in a.exits:
			for c in ex.cells(a.size()):
				for at: Vector2i in [c, c - ex.outward()]:
					assert_false(r["lamps"].has(at) or r["sign"][0] == at, "%s %s" % [id, at])

## 仕掛けを使わないと抜けられず、使えば抜けられて、どこからでも行きづまらない。拾いものは全部取れる。
## 飛び降りられる段は、ふだん3・羽根のマントで5。写し身の部屋は状態が多いので3だけ。
func test_rooms_need_the_puzzle_and_never_trap_the_hero() -> void:
	for id in Shrine.room_ids():
		for drop in [3] if id.begins_with("shrine_mv") else [3, 5]:
			if id != "shrine_lv_1":  # 溶岩だけが道をふさぐ部屋
				assert_false(Solver.make(id, drop, true).solve()["goal"], "%s は仕掛けを使わないと抜けられない（%d段）" % [id, drop])
			var s = Solver.make(id, drop)
			var r: Dictionary = s.solve()
			assert_true(r["goal"], "%s を抜けられる（%d段）" % [id, drop])
			assert_eq(r["stuck"], [], "%s で行きづまらない（%d段）" % [id, drop])
			assert_eq(r["opened"].size(), s.area.gimmicks.size(), "%s の仕掛けを全部動かせる" % id)
			var ground := {}
			for st in r["seen"]:
				if st[1] < 0:
					ground[st[0]] = true
			for p in s.area.pickups:
				assert_true(ground.has(p[0]), "%s %s" % [id, p[1]])

## 溶岩の部屋は、満ちる前に間に合う（1マス0.32秒の、ゆっくりめの足で）。
func test_tide_rooms_can_be_crossed_in_time() -> void:
	for id in Shrine.room_ids():
		if not Shrine.room(id).has("tide"):
			continue
		var s = Solver.make(id)
		for g in s.area.gimmicks:
			assert_true(s.crosses(func(st): return s.triggers(g, st)), g.id)
			g.open(s.map)
		assert_true(s.crosses(s.is_goal), id)

func test_gates_stand_beside_the_way_of_the_rest_areas() -> void:
	var w := Continent.build()
	for d in Shrine.DUNGEONS:
		var loaded := Continent.load_map(w.area(d["area"]))
		var m: HeightMap = loaded[0]
		var gate: Vector2i = d["gate"]
		var step := Shrine.step_cell(d)
		assert_true(_open_cell(m, gate) and _open_cell(m, step), d["key"])
		assert_eq(m.get_height(gate), m.get_height(step), d["key"])
		m.set_blocker(gate, HeightMap.Blocker.NPC)
		var seen := {step: true}
		var todo := [step]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for v in Solver.DIRS:
				var n: Vector2i = c + v
				if _open_cell(m, n) and not seen.has(n) and absi(m.get_height(n) - m.get_height(c)) <= 1:
					seen[n] = true
					todo.append(n)
		for e in w.area(d["area"]).exits:
			if e.door_id != "":
				continue
			assert_true(e.cells(m.size).any(func(c): return seen.has(c)), "%s：門は出口 %s への道をふさがない" % [d["key"], e.target])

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
	for d in Shrine.DUNGEONS:
		var step := Shrine.step_cell(d)
		f.enter_area(d["area"], step)
		assert_string_contains(_msg(f), d["name"])
		assert_true(FieldShrine.try_use(f))
		_wait_switch(f)
		var first := Shrine.room_id(d["key"], 0)
		assert_eq(f.area.id, first)
		assert_false(f.run.has_visited(first), "行ったエリアには数えない")
		f._sync_map()
		assert_eq(f.map_view.current_id, d["area"])
		f.player.mover.place(Vector2i(d["door"][0] + 1, f.map.size.y - 1))
		f.player.mover.edge_push = Vector2i.DOWN
		f._play_step()
		_wait_switch(f)
		assert_eq(f.area.id, d["area"])
		assert_eq(f.player.mover.cell(), step)

func _msg(f) -> String:
	f._title_time = 0.0
	f._start_hint_time = 0.0
	return f.ui_message()

func test_bridge_shows_only_from_its_side_and_drops_the_hero() -> void:
	var f = _field()
	f.enter_area("shrine_mt_1", Shrine.start_cell(_mt()))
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
	for id in Shrine.room_ids():
		f.enter_area(id, Shrine.entry_cell(id))
		f._shrine.erase("tide")  # 溶岩は別に確かめる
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
	f.enter_area("shrine_mt_1", Shrine.start_cell(_mt()))
	var b: PhantomBridge = f._shrine_bridges[0]["bridge"]
	f.camera.angle = b.view_angle()
	f.player.mover.place(Vector2i(7, 7))
	FieldShrine.step(f, 0.016)
	_walk(f, Vector2.UP, 3 * HeightMap.CELL_PX)
	assert_eq(f.player.mover.cell(), Vector2i(7, 4), "下にいるときは、橋の下をくぐれる")
	assert_eq(f.player.mover.height, 0)

func test_guard_bars_open_when_all_enemies_are_down() -> void:
	var f = _field()
	f.enter_area("shrine_mt_4", Vector2i(7, 11))
	assert_eq(f.enemies.size(), 4)
	assert_true(f.map.is_wall(Vector2i(7, 1)))
	for e in f.enemies.duplicate():
		e.walker.take_damage(9999)
	FieldShrine.step(f, 0.1)
	assert_false(f.map.is_wall(Vector2i(7, 1)))
	assert_true(f.run.is_gimmick_open("shrine_mt_4:guard"))

func test_goal_light_leads_back_and_counts() -> void:
	var f = _field()
	f.enter_area("shrine_mt_5", Vector2i(11, 3))
	assert_true(FieldShrine.try_use(f))
	assert_eq(f.run.feat("shrine_mt"), 1)
	_wait_switch(f)
	assert_eq(f.area.id, _mt()["area"])

func test_hook_does_not_climb_inside() -> void:
	var f = _field()
	f.enter_area("shrine_mt_3", Vector2i(7, 9))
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

# ---------------------------------------------------------------- 風・石・溶岩・写し身

func _still(id: String, cell := Vector2i(-1, -1)):
	var f = _field()
	f.set_process(false)
	f.player.set_process(false)
	f.enter_area(id, Shrine.entry_cell(id) if cell.x < 0 else cell)
	return f

func test_wind_carries_the_hero_up_the_screen() -> void:
	for k in 4:
		var angle := k * PI / 2
		var dir := ShrineWind.up_dir(angle)
		assert_eq(Vector2(dir), Vector2.UP.rotated(angle).round(), "カメラの角度と、画面の上の向きが合う")
	var f = _still("shrine_gr_1", Vector2i(7, 12))
	f.camera.angle = 0.0
	assert_string_contains(FieldShrine.wind_message(f), "着く所がない")
	assert_true(FieldShrine.fly(f))
	assert_true(f._hook_pull.is_empty(), "着く所がなければ飛ばない")
	f.camera.angle = -PI / 2
	FieldShrine.step(f, 0.1)
	assert_string_contains(FieldShrine.wind_message(f), "風に乗る")
	var to := ShrineWind.landing(f.map, Vector2i(7, 12), ShrineWind.up_dir(f.camera.angle))
	assert_eq(to, Vector2i(2, 12))
	assert_eq(f._shrine["wind_mark"].world_pos, HeightMap.cell_center(to), "着く所に印が出る")
	assert_true(FieldShrine.try_use(f))
	assert_false(f.player.controllable)
	for i in 60:
		FieldHazards.step_hook(f, 0.02)
	assert_true(f._hook_pull.is_empty())
	assert_true(f.player.controllable)
	assert_eq(f.player.mover.cell(), to)
	assert_eq(f.player.mover.height, 3)

func test_stones_rise_with_the_view_and_carry_things() -> void:
	var f = _still("shrine_cs_1")
	f.camera.angle = PI / 2
	FieldShrine.step(f, 0.1)
	var blue := Vector2i(4, 10)
	var red := Vector2i(10, 5)
	assert_eq([f.map.get_height(blue), f.map.get_height(red)], [0, 4])
	f.player.mover.place(blue)
	f.ball.rules_ball.state = IronBall.State.ON_GROUND
	f.ball.rules_ball.pos = HeightMap.cell_center(blue)
	f.ball.rules_ball.height = 0
	f.camera.angle = 0.0
	FieldShrine.step(f, 0.1)
	assert_eq([f.map.get_height(blue), f.map.get_height(red)], [2, 2])
	assert_eq(f.player.mover.height, 2, "乗っていれば、いっしょに上がる")
	assert_eq(f.ball.rules_ball.height, 2)
	_walk(f, Vector2.UP, 20)
	assert_eq(f.player.mover.cell().y, 9, "上がった石から、上の床へ歩ける")
	f.camera.angle = PI / 2
	FieldShrine.step(f, 0.1)
	assert_eq(f.ball.rules_ball.height, 0)

func test_tide_burns_and_returns_the_hero() -> void:
	var f = _still("shrine_lv_1")
	var home: Vector2i = f.player.mover.cell()
	FieldShrine.step(f, 0.1)
	assert_eq(f._shrine["safe"], home)
	f.player.mover.place(Vector2i(7, 8))
	FieldShrine.step(f, 0.1)
	assert_eq(f.player.mover.cell(), Vector2i(7, 8), "引いている間は歩ける")
	var hp: int = f.player.hp
	for i in 70:
		FieldShrine.step(f, 0.1)
	assert_eq(f.player.mover.cell(), home, "沈むと、さいごに立っていた高い床へ")
	assert_eq(hp - f.player.hp, ceili(f.player.max_hp * FieldShrine.LAVA_HURT))

func test_tide_hurts_enemies_but_not_the_fire_ball() -> void:
	var f = _still("shrine_lv_3")
	var saw := {}
	for e in f.enemies:
		saw[e.kind] = [e, e.walker.hp]
		e.walker.pos = HeightMap.cell_center(Vector2i(4, 7))
		e.walker.height = 0
	f._shrine["tide"].time = 6.5
	f._shrine["surface"] = 2.0
	FieldShrine.step(f, 1.1)
	assert_lt(saw[EnemyKind.Kind.BEETLE][0].walker.hp, saw[EnemyKind.Kind.BEETLE][1])
	assert_eq(saw[EnemyKind.Kind.BOMBER][0].walker.hp, saw[EnemyKind.Kind.BOMBER][1])

func test_twin_walks_north_whatever_the_view_and_opens_the_pair() -> void:
	var f = _still("shrine_mv_1")
	var t: ShrineTwin = f._shrine["twin"]
	f.camera.angle = PI / 2
	var from: Vector2 = t.mover.pos
	f.player.walk_input = Vector2.UP * 60.0
	FieldShrine.step(f, 0.1)
	assert_almost_eq(t.mover.pos.x, from.x, 0.01)
	assert_lt(t.mover.pos.y, from.y)
	f.player.walk_input = Vector2.ZERO
	var g: Gimmick = f.area.gimmicks[0]
	f.player.mover.place(g.trigger[0])
	FieldShrine.step(f, 0.1)
	assert_false(f.run.is_gimmick_open(g.id), "ひとりでは開かない")
	t.mover.place(g.trigger[1])
	FieldShrine.step(f, 0.1)
	assert_true(f.run.is_gimmick_open(g.id))
	assert_false(f.map.is_wall(g.cells[0]))

func test_camera_keeps_both_on_the_screen() -> void:
	var f = _still("shrine_mv_1", Vector2i(5, 8))
	var twin: Vector2 = f._shrine["twin"].mover.pos
	for k in 8:
		f.camera.angle = k * PI / 4
		f.camera.focus = FieldShrine.focus(f)
		for p in [f.player.mover.pos, twin]:
			var s: Vector2 = f.camera.world_to_screen(p, f.camera.focus_height)
			assert_true(Rect2(10, 24, 300, 132).has_point(s), "向き %d：%s" % [k, s])

func test_player_input_drives_the_twin() -> void:
	var f = _still("shrine_mv_1")
	f.camera.angle = PI / 2
	Input.action_press("move_up")
	f.player._process(0.05)
	Input.action_release("move_up")
	assert_almost_eq(f.player.walk_input.normalized().y, -1.0, 0.01, "カメラの向きによらず、画面の上")
	f.player.controllable = false
	f.player._process(0.05)
	assert_eq(f.player.walk_input, Vector2.ZERO)

func test_twin_cuts_enemies() -> void:
	var f = _still("shrine_mv_3")
	var e = f.enemies[0]
	var hp: int = e.walker.hp
	e.walker.pos = f._shrine["twin"].mover.pos
	e.walker.height = f._shrine["twin"].mover.height
	FieldShrine.step(f, 0.1)
	assert_lt(e.walker.hp, hp)

func test_new_charms() -> void:
	var f = _still("shrine_mt_1")
	var speed: float = f.player.speed_mult
	f.run.inventory.add(Charms.ANKLET)
	f.apply_stats()
	assert_almost_eq(f.player.speed_mult, speed + Charms.ANKLET_SPEED, 0.001)
	assert_eq(Charms.ALL.size(), 13, "試練の階段の2つを足した（2026-12-24）")
	for d in Shrine.DUNGEONS:
		assert_true(Charms.is_charm(d["charm"]))
		assert_true(JournalPanel.CHARM_PLACES.has(d["charm"]))
