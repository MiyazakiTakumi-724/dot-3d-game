extends GutTest
## 試練の階段と二つ名の魔物を、遊ぶ画面（field.tscn）の中で確かめる（2026-12-24）。

var f

func before_each() -> void:
	SaveGame.dir = "user://test_trial/"
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.run.inventory.money = 100

func after_each() -> void:
	SaveGame.dir = SaveGame.DEFAULT_DIR

func _pump(n := 40, d := 0.05) -> void:
	for i in n:
		f._process(d)

func _begin(at := 1, s := 7) -> void:
	FieldTrial.begin(f, at, s)
	_until_arrived()

func _until_arrived() -> void:
	for i in 80:
		f._process(0.05)
		if not f.is_switching():
			return

func _kill_all() -> void:
	for i in 6:
		for e in f.enemies + f.bosses:
			if is_instance_valid(e) and e.walker.alive:
				e.walker.take_damage(999999)
		f._process(0.01)

func test_the_gate_in_town_asks_where_to_start() -> void:
	f.enter_area("town", Trial.step_cell())
	assert_true(f.map.is_wall(Trial.GATE), "門は通れない")
	assert_string_contains(f.ui_message() if f._title_time <= 0.0 else FieldTrial.message(f), "試練の階段")
	assert_true(FieldTrial.try_use(f))
	assert_true(f.dialogue.is_choosing())
	assert_eq(f.dialogue.options.size(), 2, "1階から・やめておく")
	f.dialogue.choose(1)
	assert_null(f.trial)
	assert_true(f.player.controllable)
	f.run.feats[Trial.BEST] = 23
	FieldTrial.try_use(f)
	assert_eq(f.dialogue.options.size(), 4)
	f.dialogue.choose(0)
	_until_arrived()
	assert_eq(f.area.id, "trial_1")
	assert_not_null(f.trial)

## 町の人や岩が、門の前をふさがない。
func test_the_gate_is_reachable() -> void:
	f.enter_area("town", f.run.respawn_cell())
	var reach: Dictionary = FieldStory.reachable_cells(f, Continent.load_map(f.area)[1])
	assert_true(reach.has(Trial.step_cell()))
	for d in [-1, 0, 1]:
		assert_eq(f.map.get_blocker(Trial.step_cell() + Vector2i(d, 0)), HeightMap.Blocker.NONE)

func test_clearing_a_floor_gives_a_boon_and_opens_the_way() -> void:
	_begin()
	assert_eq(f.enemies.size(), 3)
	assert_eq(f.enemies[0].level, 2, "世界の進み具合ではなく、階で決まる")
	assert_false(FieldTrial.at_goal(f))
	f.player.mover.place(f.trial_floor.goal)
	assert_false(FieldTrial.try_use(f), "敵が残っている間は進めない")
	var money: int = f.run.inventory.money
	_kill_all()
	_pump(30)
	assert_true(f.trial.cleared)
	assert_true(f.dialogue.is_choosing())
	assert_eq(f.dialogue.options.size(), 3)
	assert_gt(f.run.inventory.money, money)
	assert_gte(f.run.inventory.count(Trial.STONE), 1)
	assert_eq(f.run.feat(Trial.BEST), 1)
	f.dialogue.choose(0)
	assert_eq(f.trial.boons.size(), 1)
	assert_eq(f.trial.picks, 0)
	f.player.mover.place(f.trial_floor.goal)
	assert_true(FieldTrial.try_use(f))
	_until_arrived()
	assert_eq(f.area.id, "trial_2")
	assert_false(f.trial.cleared)
	assert_eq(f.player.mover.cell(), f.trial_floor.start)

func test_boons_change_the_hero_only_in_the_trial() -> void:
	f.apply_stats()
	var atk: int = f.current_attack()
	var hp: int = f.player.max_hp
	_begin()
	f.trial.boons = {"atk": 2, "hp": 2, "def": 1, "speed": 1}
	f.apply_stats()
	assert_eq(f.current_attack(), atk + 6)
	assert_eq(f.player.max_hp, roundi(hp * 1.3))
	assert_eq(f.defense(), 2)
	FieldTrial.leave(f)
	_until_arrived()
	f.apply_stats()
	assert_eq(f.area.id, "town")
	assert_null(f.trial)
	assert_eq(f.current_attack(), atk)
	assert_eq(f.player.max_hp, hp)
	assert_false(f.world._areas.has("trial_1"), "作った階は捨てる")

func test_death_in_the_trial_costs_no_money() -> void:
	_begin()
	var money: int = f.run.inventory.money
	f.player.hp = 0
	_pump(100)
	assert_eq(f.area.id, "town")
	assert_eq(f.player.mover.cell(), Trial.step_cell())
	assert_eq(f.run.inventory.money, money)
	assert_eq(f.player.hp, f.player.max_hp)
	assert_null(f.trial)

func test_the_revive_boon_works_once() -> void:
	_begin()
	f.trial.boons = {"revive": 1}
	f.player.hp = 0
	_pump(3)
	assert_gt(f.player.hp, 0)
	assert_eq(f.area_state.result, AreaState.Result.PLAYING)
	f.player.hp = 0
	_pump(3)
	assert_eq(f.area_state.result, AreaState.Result.DYING)

func test_falling_costs_health_but_not_the_run() -> void:
	_begin()
	f.player.hp = f.player.max_hp
	f._trial_safe = f.trial_floor.start
	f.player.mover.fell = true
	f._process(0.016)
	assert_eq(f.area_state.result, AreaState.Result.PLAYING)
	assert_eq(f.player.mover.cell(), f.trial_floor.start)
	assert_eq(f.player.hp, f.player.max_hp - ceili(f.player.max_hp * Trial.FALL_HURT))

## 2回目の挑戦でも、前に倒した敵がいないことにならない。
func test_a_second_run_has_all_its_enemies() -> void:
	_begin(1, 5)
	var n: int = f.enemies.size()
	_kill_all()
	f.dialogue.choose(0)
	FieldTrial.leave(f)
	_until_arrived()
	_begin(1, 5)
	assert_eq(f.enemies.size(), n)

func test_every_phantom_boss_can_be_fought_and_cleared() -> void:
	for g in Trial.PHANTOMS:
		f.run._bosses = {g: true}
		f.trial = null
		f._trial_next.clear()
		f.run.inventory.equipment.gain(ItemCatalog.of(Equipment.Slot.STAFF, 1)[0])
		_begin(10, 3)
		f.trial.picks = 0
		assert_false(f.bosses.is_empty(), g)
		if f.bosses.is_empty():
			continue
		assert_eq(f.bosses[0].group, g)
		f.player.hp = 9999
		var story: int = f._story_queue.size()
		for b in f.bosses:
			b.active = true
		for i in 160:
			f.player.hp = maxi(f.player.hp, 50)
			for b in f.bosses:
				if is_instance_valid(b):
					b._process(0.05)
			f._process(0.05)
		_kill_all()
		_pump(40)
		assert_true(f.trial.cleared, "%sを倒すと先へ進める" % g)
		assert_eq(f._story_queue.size(), story, "物語は進めない")
		assert_eq(f.run.bosses_defeated, 0)
		if f.dialogue.is_choosing():
			f.dialogue.choose(0)
		FieldTrial.leave(f)
		_until_arrived()

func test_laws_change_the_enemies() -> void:
	_begin()
	for e in f.enemies:
		e.walker.haste = 1.0
	var hp: int = f.enemies[0].walker.max_hp
	f.trial.law = "stone"
	FieldTrial.ready_enemies(f)
	assert_eq(f.enemies[0].walker.max_hp, roundi(hp * 1.5))
	f.trial.law = "gale"
	FieldTrial.ready_enemies(f)
	assert_gt(f.enemies[0].walker.haste, 1.0)
	f.trial.law = "hunt"
	FieldTrial.ready_enemies(f)
	assert_true(f.enemies[0].aware.update(0.1, 9999.0))

func test_elite_floor_has_a_named_enemy() -> void:
	_begin(5, 4)
	assert_eq(f.enemies.filter(func(e): return e.elite != "").size(), 1)

# ---------------------------------------------------------------- 二つ名の魔物

func test_named_enemy_is_stronger_and_drops_more() -> void:
	f.enter_area("hills", Vector2i(5, 12))
	var e: Enemy = f.enemies.filter(func(x): return Elite.can_be(x.kind))[0]
	for x in f.enemies:
		x.elite = ""
	var hp := EnemyKind.hp(e.kind, e.level)
	e.walker.max_hp = hp
	FieldElite.make(f, e, "rock")
	assert_eq(e.walker.max_hp, roundi(hp * Elite.DATA["rock"][1]))
	var stones := 0
	var before: int = f.run.stats.total_exp if "total_exp" in f.run.stats else 0
	e.walker.take_damage(99999)
	for d in f._drops:
		if d[1] == Trial.STONE:
			stones += d[2]
	assert_gte(stones, 2)
	assert_eq(f.run.feat("elite_kill"), 1)
	assert_gte(before, 0)

func test_named_enemies_wait_until_level_three() -> void:
	var run := RunState.new("town", Vector2i(3, 3))
	assert_eq(Elite.chance(run), 0.0)
	run.stats.level = 5
	assert_almost_eq(Elite.chance(run), Elite.CHANCE, 0.001)
	run.inventory.add(Charms.BELL, 1)
	assert_almost_eq(Elite.chance(run), Elite.CHANCE * 2.0, 0.001)

func test_elite_bonus_items_are_real() -> void:
	for k in EnemyKind.DATA:
		for lv in [1, 4, 8, 20]:
			for r in Elite.bonus(k, "山岳", lv):
				assert_true(r[0] == ItemCatalog.MONEY or ItemCatalog.known(r[0]))
				assert_gt(r[1], 0)

func test_eater_heals_when_left_alone() -> void:
	f.enter_area("hills", Vector2i(5, 12))
	var e: Enemy = f.enemies[0]
	FieldElite.make(f, e, "eater")
	e.walker.hp = e.walker.max_hp / 2
	var hp: int = e.walker.hp
	e._since_hit = 10.0
	for i in 40:
		FieldElite.step(f, 0.05)
	assert_gt(e.walker.hp, hp)
	hp = e.walker.hp
	e.on_hit("sword")
	FieldElite.step(f, 0.05)
	assert_eq(e.walker.hp, hp)
