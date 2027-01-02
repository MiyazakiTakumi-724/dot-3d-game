extends GutTest
## 鉤縄（2026-11-26 独自の開発1）。

func _map() -> HeightMap:
	var m := HeightMap.new(Vector2i(10, 3))
	m.set_height(Vector2i(3, 1), 2)
	m.set_height(Vector2i(4, 1), 4)
	m.set_height(Vector2i(5, 1), 6)
	m.set_wall(Vector2i(2, 0), true)
	return m

func test_hooks_onto_higher_ground_in_reach():
	var m := _map()
	var from := HeightMap.cell_center(Vector2i(1, 1))
	assert_eq(Hook.ledge(m, from, 0, HeightMap.cell_center(Vector2i(3, 1))), Vector2i(3, 1), "2段上")
	assert_eq(Hook.ledge(m, from, 0, HeightMap.cell_center(Vector2i(4, 1))), Vector2i(-1, -1), "4段上は高すぎる")
	assert_eq(Hook.ledge(m, from, 2, HeightMap.cell_center(Vector2i(4, 1))), Vector2i(4, 1), "2段の所からなら4段へ")
	assert_eq(Hook.ledge(m, from, 0, HeightMap.cell_center(Vector2i(0, 1))), Vector2i(-1, -1), "同じ高さには使わない")
	assert_eq(Hook.ledge(m, from, 0, HeightMap.cell_center(Vector2i(2, 0))), Vector2i(-1, -1), "壁")

func test_hook_range():
	var m := _map()
	m.set_height(Vector2i(9, 1), 1)
	assert_eq(Hook.ledge(m, HeightMap.cell_center(Vector2i(1, 1)), 0, HeightMap.cell_center(Vector2i(9, 1))), Vector2i(-1, -1), "遠すぎる")
	assert_true(Hook.reaches(Vector2.ZERO, Vector2(50, 0)))
	assert_false(Hook.reaches(Vector2.ZERO, Vector2(60, 0)))

func test_cooldown():
	var h := Hook.new()
	assert_true(h.is_ready())
	h.use()
	assert_false(h.is_ready())
	h.update(Hook.COOLDOWN)
	assert_true(h.is_ready())

# ---------------------------------------------------------------- 画面の中で（field）

func _field():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	var m := HeightMap.new(Vector2i(8, 3))
	m.set_height(Vector2i(3, 1), 3)
	m.set_height(Vector2i(4, 1), 3)
	f.map = m
	f.player.mover.map = m
	f.player.mover.place(Vector2i(1, 1))
	for e in f.enemies:
		e.queue_free()
	f.enemies.clear()
	return f

func test_needs_the_hook():
	var f = _field()
	assert_false(f.use_hook(f.camera.world_to_screen(HeightMap.cell_center(Vector2i(3, 1)), 24.0)))

func test_hook_pulls_the_hero_up_a_ledge():
	var f = _field()
	f.run.inventory.add(Hook.ID)
	var screen: Vector2 = f.camera.world_to_screen(HeightMap.cell_center(Vector2i(3, 1)), 3 * StackSprite.LEVEL_PX)
	assert_true(f.use_hook(screen))
	assert_true(f.hook_pulling())
	assert_false(f.player.controllable)
	for i in 30:
		f._step_hook(1.0 / 60.0)
	assert_false(f.hook_pulling())
	assert_eq(f.player.mover.cell(), Vector2i(3, 1))
	assert_eq(f.player.mover.height, 3, "3段上に立った")
	assert_true(f.player.controllable)
	assert_false(f.use_hook(screen), "待ち時間の間は使えない")

## 飛んでいる途中で取りやめになっても（奈落から足場へ戻されるなど）、また動ける（2027-01-02）
func test_hero_can_move_again_when_the_pull_is_cancelled():
	var f = _field()
	f.run.inventory.add(Hook.ID)
	assert_true(f.use_hook(f.camera.world_to_screen(HeightMap.cell_center(Vector2i(3, 1)), 3 * StackSprite.LEVEL_PX)))
	f._step_hook(1.0 / 60.0)
	f._cancel_hook()
	assert_false(f.hook_pulling())
	assert_true(f.player.controllable)

func test_hook_drags_an_enemy_down_from_a_ledge():
	var f = _field()
	f.run.inventory.add(Hook.ID)
	var e := Enemy.new()
	e.setup(f.map, Vector2i(3, 1), Vector2.RIGHT, f.player, f.camera, EnemyKind.Kind.SHOOTER, Enemy.SHOOT_INTERVAL, 10)
	add_child_autofree(e)
	f._wire_enemy(e)
	f.enemies.append(e)
	var hp := e.walker.hp
	var screen: Vector2 = f.camera.world_to_screen(e.walker.pos, e.walker.height * StackSprite.LEVEL_PX + 4.0)
	assert_true(f.use_hook(screen))
	assert_true(e.walker.knocking())
	for i in 40:
		e._process(1.0 / 40.0)
	assert_eq(e.walker.height, 0, "台から引きずり下ろした")
	assert_lt(e.walker.hp, hp, "3段落ちて痛い")

func test_sena_gives_hook_and_shop_does_not_sell_it():
	for row in Shop.STOCK["tool"]:
		assert_ne(row[0], Hook.ID, "道具屋に鉤縄は売っていない")
	var f = _field()
	f.enter_area("town", Continent.START_CELL)
	assert_eq(f.run.inventory.count(Hook.ID), 0)
	var sena := {}
	for p in f._people:
		if p["person"]["id"] == "sena":
			sena = p
			break
	assert_false(sena.is_empty())
	var cell: Vector2i = sena["cell"]
	var step := Vector2i.ZERO
	for d: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
		var n: Vector2i = cell + d
		if f.map.in_bounds(n) and not f.map.is_wall(n) and f.map.get_blocker(n) == HeightMap.Blocker.NONE:
			step = n
			break
	f.player.mover.place(step)
	assert_true(f.try_talk())
	for i in 12:
		if f.dialogue.is_open():
			f.dialogue.advance()
	assert_eq(f.run.inventory.count(Hook.ID), 1, "セナと話して鉤縄を入手する")
	assert_true(f.has_hook())

func test_valuable_chest_tools_skill_book_and_elixir():
	var f = _field()
	var pts: int = f.run.stats.points
	f.select_slot(Hotbar.Item.TOOL)
	f.run.inventory.add("skill_book", 1)
	assert_true(f.use_tool())
	assert_eq(f.run.stats.points, pts + 1)
	assert_eq(f.run.inventory.count("skill_book"), 0)

	f.player.set_hp(1)
	f.mana.value = 0.0
	f.run.inventory.add("elixir", 1)
	assert_true(f.use_tool())
	assert_eq(f.player.hp, f.player.max_hp)
	assert_eq(f.mana.value, f.mana.max_value)
	assert_gt(f.buffs.value("atk"), 0.0)
	assert_eq(f.run.inventory.count("elixir"), 0)

func test_hook_blocks_river_gimmick_and_memory_places():
	# 1. 川・仕掛けを越える鉤縄を禁止
	var m := HeightMap.new(Vector2i(8, 5))
	for y in 5:
		for x in 8:
			m.set_height(Vector2i(x, y), 2)
		m.set_water(Vector2i(3, y), true)
	m.set_water(Vector2i(3, 2), false)
	m.set_blocker(Vector2i(3, 2), HeightMap.Blocker.DAM)
	m.set_height(Vector2i(2, 1), 4)
	m.set_height(Vector2i(2, 2), 4)
	var from := HeightMap.cell_center(Vector2i(4, 2))
	assert_eq(Hook.ledge(m, from, 2, HeightMap.cell_center(Vector2i(2, 2))), Vector2i(-1, -1), "堤ごしに高台へ飛べない")
	assert_eq(Hook.ledge(m, from, 2, HeightMap.cell_center(Vector2i(2, 1))), Vector2i(-1, -1), "川と堤の角を斜めに抜けられない")

	# 2. 記憶の場所（幻の橋の高台）へ鉤縄で直接飛べない
	var f = _field()
	f.enter_area("hills", f.world.area("hills").exits[0].cells(f.world.area("hills").size())[0])
	assert_not_null(f.phantom)
	f.run.inventory.add(Hook.ID)
	var mv: PlayerMover = f.player.mover
	var b: PhantomBridge = f.phantom
	var below: Vector2i = b.goal
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var cand: Vector2i = b.goal + d
		if f.map.in_bounds(cand) and not f.map.is_water(cand) and f.map.get_height(cand) < b.height and f.map.get_height(cand) >= b.height - Hook.MAX_UP:
			below = cand
			break
	if below != b.goal:
		mv.place(below)
		var screen: Vector2 = f.camera.world_to_screen(HeightMap.cell_center(b.goal), b.height * StackSprite.LEVEL_PX)
		assert_false(f.use_hook(screen), "幻の橋の高台へは鉤縄で飛べない")
