extends GutTest
## クリアのあとの遊び（2026-12-24）：難しい難易度・周回・再戦・実績。

func _run() -> RunState:
	return RunState.new("town", Vector2i.ZERO)

func _field():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	return f

func _wait_switch(f) -> void:
	for i in 200:
		if not f.is_switching():
			return
		f._process(0.05)

func _clear(run: RunState) -> void:
	for g in BossKind.DATA:
		run.on_boss_killed(g, 0)
	run.finish_story()

func test_hard_hits_harder() -> void:
	assert_eq(Damage.enemy_hit(10, false, 0, true), 15)
	assert_eq(Damage.enemy_hit(10, false, 0), 10)
	var s := GameSettings.new()
	s.difficulty = GameSettings.HARD
	assert_false(s.easy_mode)
	var t := GameSettings.new()
	t.load_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(t.difficulty, GameSettings.HARD)
	t.load_dict({"easy_mode": true})
	assert_eq(t.difficulty, GameSettings.EASY, "前の設定のファイルも読める")

func test_hard_enemies_are_tougher() -> void:
	var f = _field()
	var id := "hills"
	f.enter_area(id, f.world.area(id).size() / 2)
	var hp: int = f.enemies[0].walker.max_hp
	f.settings.difficulty = GameSettings.HARD
	f.enter_area(id, f.world.area(id).size() / 2)
	assert_eq(f.enemies[0].walker.max_hp, roundi(hp * FieldAfter.HARD_HP))
	assert_eq(f.enemies[0].walker.hp, f.enemies[0].walker.max_hp)

func test_cycle_keeps_the_hero_and_resets_the_world() -> void:
	var run := _run()
	assert_false(run.can_start_cycle())
	_clear(run)
	run.stats.add_exp(500)
	var lv: int = run.stats.level
	run.inventory.add("charm_cape")
	run.inventory.add("seal_mt", 3)
	run.inventory.add("herb", 4)
	run.flags["frag_1"] = true
	run.flags["ending"] = "seal"
	run.flags["phantom:hills"] = true
	Requests.accept(run, "hana_yarn")
	run.collect("rocks:0", "potion", 1)
	run.on_death()
	assert_true(run.can_start_cycle())
	run.start_cycle("town", Vector2i(5, 5))
	assert_eq(run.cycle, 1)
	assert_eq(run.stats.level, lv)
	assert_eq(run.inventory.count("herb"), 4)
	assert_eq(run.inventory.count("charm_cape"), 1)
	assert_eq(run.inventory.count("seal_mt"), 0)
	assert_true(run.flags.get("frag_1", false))
	assert_false(run.flags.has("ending"))
	assert_false(run.flags.has("phantom:hills"))
	assert_eq(Requests.state(run, "hana_yarn"), "")
	assert_false(run.is_boss_defeated("ブライト"))
	assert_false(run.is_picked("rocks:0"))
	assert_eq(run.enemy_level(1), 1 + RunState.CYCLE_LEVELS)
	assert_eq(run.checkpoint_area, "town")

func test_menu_shows_the_next_cycle_only_after_clear() -> void:
	var f = _field()
	assert_eq(FieldAfter.menu_rows(f.run, f.world), [])
	_clear(f.run)
	var rows := FieldAfter.menu_rows(f.run, f.world)
	assert_eq(rows.size(), 2 + BossKind.DATA.size(), "次の周・ぬしの連戦・12体の再戦")

func test_start_the_next_cycle_from_the_menu() -> void:
	var f = _field()
	_clear(f.run)
	f._on_travel(FieldAfter.CYCLE)
	assert_true(f.dialogue.is_open())
	f.dialogue.chose.emit(1)
	assert_eq(f.run.cycle, 0, "やめておける")
	f._on_travel(FieldAfter.CYCLE)
	f.dialogue.chose.emit(0)
	assert_eq(f.run.cycle, 1)
	assert_eq(f.area.id, "town")
	assert_true(f.player.controllable)
	assert_false(f._cycle_asked)

func test_rematch_each_boss() -> void:
	var f = _field()
	_clear(f.run)
	for g in BossKind.DATA:
		assert_true(FieldAfter.start_rematch(f, g), g)
		_wait_switch(f)
		assert_gt(f.bosses.size(), 0, g)
		var c: Vector2i = f.player.mover.cell()
		assert_false(f.map.is_wall(c) or f.map.is_water(c) or f.map.is_pit(c), "%s の間の立つ所" % g)
		var beaten: int = f.run.bosses_defeated
		for b in f.bosses.duplicate():
			b.walker.take_damage(999999)
		assert_eq(f.run.bosses_defeated, beaten, "物語は進まない")
		assert_eq(f._rematch, "")
		assert_true(f._story_queue.is_empty())
		assert_gt(float(f.run.flags.get(RunState.REMATCH_BEST + str(g), -1.0)), -0.5)
	assert_eq(f.run.feat("rematch"), BossKind.DATA.size())

func test_leaving_ends_the_rematch() -> void:
	var f = _field()
	_clear(f.run)
	FieldAfter.start_rematch(f, "岩転がしの巨人")
	_wait_switch(f)
	f.enter_area("town", Continent.START_CELL)
	assert_eq(f._rematch, "")
	f.enter_area("mt_5", f.world.area("mt_5").size() / 2)
	assert_eq(f.bosses.size(), 0)

func test_achievements_unlock_once_and_are_kept() -> void:
	var a := Achievements.new()
	var run := _run()
	assert_eq(a.check(run), [])
	run.add_feat("ledge_kill")
	assert_eq(a.check(run).size(), 1)
	assert_eq(a.check(run).size(), 0)
	Achievements.path = "user://test_achievements.json"
	assert_true(a.save_file())
	var b := Achievements.new()
	b.load_file()
	assert_true(b.unlocked.has("LEDGE_1"))
	DirAccess.remove_absolute(Achievements.path)
	Achievements.path = Achievements.FILE

func test_every_achievement_can_be_met() -> void:
	var run := _run()
	_clear(run)
	run.stats.add_exp(200000)
	for k in ["ledge_kill", "high_kill", "guard_break", "request", "rematch", "hard_clear", "shrine_mt", "shrine_gr", "shrine_cs", "shrine_lv", "shrine_mv"]:
		run.add_feat(k, 60)
	for i in Story.FRAGMENTS.size():
		run.flags[Story.fragment_flag(i + 1)] = true
	for c in Charms.ALL:
		run.inventory.add(c)
	for r in Requests.LIST:
		run.flags["req:" + str(r["id"])] = "done"
	for k in EnemyKind.DATA:
		run.kills[k] = 60
	for id in Continent.build().ids().slice(0, 12):
		run.set_checkpoint(id, Vector2i.ONE)
	run.inventory.add("ball_5")
	for id in Recipes.LIST.map(func(r): return r[0]) if "LIST" in Recipes else []:
		run.inventory.add(id)
	run.cycle = 1
	# やりこみ要素（2026-12-24）
	run.feats[Trial.BEST] = 30
	for k in ["elite_kill", "forge_max", BossRush.BEST_TIME]:
		run.add_feat(k, 10)
	for r in Completion.REGIONS:
		run.add_feat(Completion.done_key(r))
	for d in Shrine.DUNGEONS:
		run.feats[Stars.dungeon_best(d["key"])] = 60
		run.feats[Stars.dungeon_safe(d["key"])] = 1
	for g in BossKind.DATA:
		run.flags[RunState.REMATCH_BEST + str(g)] = 30.0
		run.feats[Stars.boss_safe(g)] = 1
	var ids := {}
	for x in Achievements.LIST:
		assert_false(ids.has(x[0]))
		ids[x[0]] = true
		assert_true(Achievements.met(x[0], run), x[0])
		assert_lte(String(x[1]).length(), 26, x[1])
		assert_lte(String(x[2]).length(), 26, x[2])
		assert_false(String(x[1]).contains("灯り"), x[1])
		assert_false(String(x[2]).contains("灯り"), x[2])
		assert_false(String(x[1]).contains("闇の王"), x[1])
		assert_false(String(x[2]).contains("闇の王"), x[2])

func test_clear_achievement_requires_only_cleared() -> void:
	var run := _run()
	assert_false(Achievements.met("CLEAR", run))
	run.cleared = true
	assert_true(Achievements.met("CLEAR", run), "ending フラグなしで CLEAR になる")
	run.marks["闇の王"] = 12.0
	var rows := Achievements.new().journal_rows(run)
	assert_false(rows.any(func(r): return String(r[0]).contains("闇の王")), "記録画面にも闇の王を出さない")

class FakeSteam:
	var got := []
	func setAchievement(id: String) -> void:
		got.append(id)
	func storeStats() -> void:
		got.append("store")

func test_steam_gets_the_id_if_present() -> void:
	assert_false(SteamBridge.unlock("CLEAR"), "Steam がなければ何もしない")
	var s := FakeSteam.new()
	add_child_autofree(Node.new())
	assert_true(SteamBridge.unlock("CLEAR", s))
	assert_eq(s.got, ["CLEAR", "store"])
