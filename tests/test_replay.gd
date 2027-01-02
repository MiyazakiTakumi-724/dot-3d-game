extends GutTest
## やりこみ要素のルール（2026-12-24）：鍛え直し（Forge）・★の挑戦（Stars）・地方の踏破率（Completion）。

func _run() -> RunState:
	return RunState.new("town", Vector2i(3, 3))

# ---------------------------------------------------------------- 鍛え直し

func test_forging_makes_gear_stronger() -> void:
	var run := _run()
	var inv := run.inventory
	inv.equipment.gain("sword_long")
	inv.equipment.equip("sword_long")
	assert_eq(inv.equipment.attack_of("sword_long"), Equipment.rank_attack(3))
	assert_false(Forge.can(inv, "sword_long"), "材料がない")
	inv.add(Trial.STONE, 15)
	inv.add("refined_shard", 4)
	inv.money = 5000
	for i in Forge.MAX:
		assert_true(Forge.forge(inv, "sword_long"), "＋%d" % (i + 1))
	assert_false(Forge.forge(inv, "sword_long"), "＋5まで")
	assert_eq(inv.count(Trial.STONE), 0, "＋1から順に 1・2・3・4・5個")
	assert_eq(inv.count("refined_shard"), 0)
	assert_eq(inv.money, 5000 - 40 * 3 * 15)
	assert_eq(inv.equipment.attack_of("sword_long"), Equipment.rank_attack(3) + 5)
	assert_eq(inv.equipment.label("sword_long"), ItemCatalog.label("sword_long") + "＋5")

func test_forged_armor_gives_health() -> void:
	var eq := Equipment.new()
	eq.gain("armor_leather")
	var hp := eq.armor_hp()
	eq.set_plus("armor_leather", 3)
	assert_eq(eq.armor_hp(), hp + 3 * Equipment.HP_PER_PLUS)

func test_forge_survives_save_and_selling_back() -> void:
	var run := _run()
	run.inventory.equipment.gain("sword_light")
	run.inventory.equipment.gain("sword_long")
	run.inventory.equipment.equip("sword_long")
	run.inventory.equipment.set_plus("sword_light", 2)
	var other := _run()
	other.load_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(other.inventory.equipment.plus("sword_light"), 2)
	var sold := Selling.sell(other.inventory, "sword_light")
	assert_eq(other.inventory.equipment.plus("sword_light"), 0)
	assert_true(Selling.buy_back(other.inventory, sold))
	assert_eq(other.inventory.equipment.plus("sword_light"), 2)

func test_forge_list_shows_worn_gear_first() -> void:
	var inv := _run().inventory
	inv.equipment.gain("sword_light")
	inv.equipment.gain("sword_long")
	inv.equipment.equip("sword_light")
	var list := Forge.listed(inv)
	assert_eq(list.slice(0, 2), ["ball_1", "sword_light"])
	assert_eq(list.size(), 3)

func test_every_gear_can_be_forged_with_known_materials() -> void:
	for id in ItemCatalog.ITEMS:
		for p in Forge.MAX:
			for m in Forge.materials(id, p):
				assert_true(ItemCatalog.is_material(m), "%s %s" % [id, m])
			assert_gt(Forge.money(id, p), 0)
		assert_true(Forge.materials(id, Forge.MAX).is_empty())

func test_smith_menu_forges() -> void:
	var run := _run()
	var menu := ShopMenu.new()
	add_child_autofree(menu)
	menu.setup(run)
	menu.open("smith")
	assert_true(menu._tab_forge.visible)
	menu.show_forging()
	assert_eq(menu.rows().size(), 1)
	assert_false(menu.choose(0))
	run.inventory.add(Trial.STONE, 1)
	run.inventory.money = 100
	menu.refresh()
	assert_true(menu.choose(0))
	assert_eq(run.inventory.equipment.plus("ball_1"), 1)
	menu.show_selling(false)
	assert_false(menu.forging)
	assert_eq(menu.rows().size(), Recipes.LIST.size())
	menu.open("tool")
	assert_false(menu._tab_forge.visible)
	menu.show_forging()
	assert_false(menu.forging, "鍛えるのは鍛冶屋だけ")

# ---------------------------------------------------------------- ★の挑戦

func test_kill_stars_and_mastery() -> void:
	var run := _run()
	var k := EnemyKind.Kind.WEAK
	assert_eq(Stars.kind_stars(run, k), 0)
	assert_eq(Stars.mastery(run, k), 1.0)
	run.kills[k] = 5
	assert_eq(Stars.kind_stars(run, k), 1)
	assert_eq(Stars.kind_left(run, k), 15)
	run.kills[k] = 60
	assert_eq(Stars.kind_stars(run, k), 3)
	assert_eq(Stars.kind_left(run, k), 0)
	assert_almost_eq(Stars.mastery(run, k), 1.09, 0.001)
	assert_eq(Stars.total(run), 3)

func test_dungeon_and_boss_stars() -> void:
	var run := _run()
	run.add_feat("shrine_mt")
	assert_eq(Stars.dungeon(run, "mt"), [true, false, false] as Array[bool], "前のセーブで抜けた分も数える")
	run.feats[Stars.dungeon_best("mt")] = Stars.DUNGEON_TIME["mt"]
	run.feats[Stars.dungeon_safe("mt")] = 1
	assert_eq(Stars.text(Stars.dungeon(run, "mt")), "★★★")
	var g := "草むらの大蛇"
	assert_eq(Stars.count(Stars.boss(run, g)), 0)
	run.flags[RunState.REMATCH_BEST + g] = Stars.boss_time(g) - 0.5
	assert_eq(Stars.text(Stars.boss(run, g)), "★★☆")
	for b in BossKind.DATA:
		assert_between(Stars.boss_time(b), 50, 140, b)

func test_all_stars_reach_the_last_reward() -> void:
	var run := _run()
	for k in EnemyKind.DATA:
		run.kills[k] = 50
	for d in Shrine.DUNGEONS:
		run.feats[Stars.dungeon_done(d["key"])] = 1
		run.feats[Stars.dungeon_best(d["key"])] = 1
		run.feats[Stars.dungeon_safe(d["key"])] = 1
	for g in BossKind.DATA:
		run.flags[RunState.REMATCH_BEST + g] = 1.0
		run.feats[Stars.boss_safe(g)] = 1
	run.feats[Trial.BEST] = 50
	run.feats[BossRush.BEST_TIME] = 1
	run.feats[BossRush.HARD] = 1
	for r in Completion.REGIONS:
		run.feats[Completion.done_key(r)] = 1
	assert_eq(Stars.total(run), Stars.most())
	assert_gt(Stars.most(), Stars.REWARDS[-1][0], "全部集めなくても、最後のごほうびに届く")
	var stones := run.inventory.count(Trial.STONE)
	assert_eq(Stars.claim(run).size(), Stars.REWARDS.size())
	assert_gt(run.inventory.count(Trial.STONE), stones)
	assert_true(Stars.claim(run).is_empty(), "もらえるのは1度だけ")
	assert_true(Stars.next_reward(run).is_empty())
	assert_eq(Stars.looks(run).size(), 4)
	for i in 4:
		assert_true(HeroModel.STYLES.has(Stars.change_look(run)))
	assert_eq(run.look, Stars.DEFAULT_LOOK, "一回りすると はじめの装い")

func test_look_is_saved_only_when_owned() -> void:
	var run := _run()
	run.feats[Stars.reward_flag(35)] = 1
	run.look = "c_night"
	var other := _run()
	other.load_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(other.look, "c_night")
	run.feats.erase(Stars.reward_flag(35))
	other.load_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(other.look, Stars.DEFAULT_LOOK)

func test_records_stay_in_the_next_cycle() -> void:
	var run := _run()
	run.cleared = true
	run.add_feat("shrine_mt")
	run.feats[Stars.dungeon_done("mt")] = 1
	run.feats[Trial.BEST] = 12
	run.feats[Completion.done_key("山岳")] = 1
	run.flags[RunState.REMATCH_BEST + "双子"] = 50.0
	run.inventory.equipment.set_plus("ball_1", 3)
	var before := Stars.total(run)
	run.start_cycle("town", Vector2i(3, 3))
	assert_eq(Stars.total(run), before)
	assert_eq(run.inventory.equipment.plus("ball_1"), 3)

# ---------------------------------------------------------------- 踏破率

func _finish_region(run: RunState, world: WorldMap, region: String) -> void:
	for id in world.ids():
		var a := world.area(id)
		if a.region != region:
			continue
		run.visit(id)
		for i in a.pickups.size():
			run.collect(a.pickup_id(i), "money", 1)
		for g in a.gimmicks:
			run.open_gimmick(g.id)
		if Story.PHANTOM_REWARDS.has(id):
			run.flags["phantom:" + id] = true
		for b in a.bosses:
			run.on_boss_killed(BossKind.group(b[1]), 0)
	for d in Shrine.DUNGEONS:
		if d["region"] == region:
			run.add_feat(Shrine.feat(d))

func test_every_area_belongs_to_a_region() -> void:
	var world := Continent.build()
	for id in world.ids():
		assert_true(Completion.REGIONS.has(world.area(id).region), id)

func test_every_region_can_reach_100() -> void:
	var world := Continent.build()
	var run := _run()
	for r in Completion.REGIONS:
		assert_lt(Completion.percent(run, world, r), 100, r)
	assert_true(Completion.claim(run, world).is_empty())
	for r in Completion.REGIONS:
		_finish_region(run, world, r)
		assert_eq(Completion.percent(run, world, r), 100, r)
		assert_eq(Completion.claim(run, world), [r] as Array[String])
	assert_eq(Completion.done_count(run), Completion.REGIONS.size())
	assert_eq(Completion.journal_rows(run, world).size(), Completion.REGIONS.size() + 1)

func test_unvisited_regions_stay_hidden() -> void:
	var world := Continent.build()
	var run := _run()
	run.visit("town")
	var rows := Completion.journal_rows(run, world)
	assert_string_contains(rows[1][0], "はじまりの地")
	assert_eq(rows[2][0], "？？？")

# ---------------------------------------------------------------- ぬしの連戦

func test_boss_rush_order_covers_all_bosses() -> void:
	var a := BossRush.ORDER.duplicate()
	var b := BossKind.DATA.keys()
	a.sort()
	b.sort()
	assert_eq(a, b)

func test_boss_rush_records() -> void:
	var run := _run()
	var areas := {}
	for g in BossRush.ORDER:
		areas[g] = "x"
	run.on_boss_killed("双子", 0)
	run.on_boss_killed("草むらの大蛇", 0)
	var short := BossRush.of(run, areas)
	assert_eq(short.list, ["草むらの大蛇", "双子"] as Array[String])
	short.win(run, 10.0, false)
	assert_gt(short.wait, 0.0)
	assert_eq(short.current(), "双子")
	short.win(run, 10.0, false)
	assert_true(short.finished())
	assert_eq(run.feat(BossRush.BEST_TIME), 0, "全部の ぬしがそろっていなければ、時間は残さない")
	for g in BossRush.ORDER:
		run.on_boss_killed(g, 0)
	var full := BossRush.of(run, areas)
	var stones := run.inventory.count(Trial.STONE)
	for g in BossRush.ORDER:
		full.win(run, 20.5, true)
	assert_eq(run.feat(BossRush.BEST_TIME), 246)
	assert_eq(Stars.text(Stars.rush(run)), "★★★")
	assert_eq(run.inventory.count(Trial.STONE), stones + 12 + 15)

# ---------------------------------------------------------------- 画面の中で

func _field(id := "town", c := Vector2i(-1, -1)):
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	if id != "town" or c.x >= 0:
		var a = f.world.area(id)
		f.enter_area(id, c if c.x >= 0 else a.exits[0].cells(a.size())[0])
	f.set_process(false)
	for e in f.enemies:
		e.set_process(false)
	return f

func after_each() -> void:
	HeroModel.style = Stars.DEFAULT_LOOK

func test_dungeon_run_is_timed() -> void:
	var f = _field()
	var d: Dictionary = Shrine.DUNGEONS[0]
	f.enter_area(d["area"], Shrine.step_cell(d))
	assert_true(FieldShrine.try_use(f))
	f.enter_area(f._switch_to["area"], f._switch_to["cell"])
	f._switch_phase = 0
	FieldStars.step(f, 100.0)
	FieldStars.finish_dungeon(f, d)
	assert_eq(f.run.feat(Stars.dungeon_best("mt")), 100)
	assert_eq(Stars.text(Stars.dungeon(f.run, "mt")), "★★★")
	assert_true(f._dungeon_run.is_empty())
	# もう一度：仕掛けは元に戻り、傷を受けると無傷ではなくなる
	var gid: String = ""
	for i in (d["rooms"] as Array).size():
		for g in f.world.area(Shrine.room_id("mt", i)).gimmicks:
			gid = g.id
	assert_ne(gid, "")
	f.run.open_gimmick(gid)
	FieldStars.start_dungeon(f, d)
	assert_false(f.run.is_gimmick_open(gid))
	assert_eq(FieldStars.hud_lines(f).size(), 1)
	f.player.clear_invulnerable()
	assert_true(f.hurt_player(3))
	assert_false(f._dungeon_run["safe"])
	f.enter_area("town", Continent.START_CELL)
	assert_true(f._dungeon_run.is_empty(), "外へ出たら、数えるのをやめる")

func test_boss_rush_goes_to_the_next_boss() -> void:
	var f = _field()
	for g in BossKind.DATA:
		f.run.on_boss_killed(g, 0)
	f.run.finish_story()
	var rows := FieldAfter.menu_rows(f.run, f.world)
	assert_true(rows.any(func(r): return r[0] == FieldAfter.RUSH))
	assert_true(FieldAfter.chosen(f, FieldAfter.RUSH))
	var areas := FieldAfter.boss_areas(f.world)
	assert_eq(f._switch_to["area"], areas[BossRush.ORDER[0]])
	f.enter_area(f._switch_to["area"], f._switch_to["cell"])
	f._switch_phase = 0
	assert_not_null(f._rush)
	assert_eq(FieldStars.hud_lines(f).size(), 2)
	f._rematch_time = 30.0
	f.player.set_hp(1)
	FieldAfter.rematch_won(f, BossRush.ORDER[0], f.player.mover.cell())
	assert_gt(f.player.hp, 1, "いのちが少し戻る")
	assert_eq(f._rush.won, 1)
	assert_eq(f.run.feat(Stars.boss_safe(BossRush.ORDER[0])), 1)
	FieldAfter._step_rush(f, BossRush.WAIT + 0.1)
	assert_eq(f._switch_to["area"], areas[BossRush.ORDER[1]])
	f.enter_area(f._switch_to["area"], f._switch_to["cell"])
	assert_not_null(f._rush)
	f.enter_area("town", Continent.START_CELL)
	assert_null(f._rush, "ぬしの間から出ると おわり")
	assert_eq(f.run.feat(BossRush.BEST_COUNT), 1)

func test_boss_rush_can_be_finished() -> void:
	var f = _field()
	for g in BossKind.DATA:
		f.run.on_boss_killed(g, 0)
	f.run.finish_story()
	FieldAfter.start_rush(f)
	for i in BossRush.ORDER.size():
		f.enter_area(f._switch_to["area"], f._switch_to["cell"])
		f._switch_phase = 0
		assert_eq(f._rematch, BossRush.ORDER[i])
		assert_gt(f.bosses.size(), 0, BossRush.ORDER[i])
		f._rematch_time = 60.0
		FieldAfter.rematch_won(f, BossRush.ORDER[i], f.player.mover.cell())
		FieldAfter._step_rush(f, BossRush.WAIT + 0.1)
	assert_null(f._rush)
	assert_eq(f.run.feat(BossRush.BEST_TIME), 720)

func test_rewards_and_looks_in_the_field() -> void:
	var f = _field()
	for k in EnemyKind.DATA:
		f.run.kills[k] = 50
	FieldStars.claim(f)
	assert_eq(Stars.looks(f.run).size(), 2)
	f.menu.journal.show_tab(JournalPanel.Tab.STARS)
	assert_true(f.menu.journal._look_button.visible)
	f.menu.journal.change_look()
	assert_eq(HeroModel.style, "c_night")
	assert_eq(FieldStars.damage(f, EnemyKind.Kind.WEAK, 100), 109)

func test_journal_tabs_fit_in_the_page() -> void:
	var f = _field()
	await get_tree().process_frame
	var j: JournalPanel = f.menu.journal
	var end := 0.0
	for t in j._tab_buttons:
		j.show_tab(t)
		var b: Button = j._tab_buttons[t]
		assert_gte(b.position.x, end - 0.5, b.text)
		end = b.position.x + b.get_combined_minimum_size().x
	assert_lte(end, JournalPanel.SIZE.x)
