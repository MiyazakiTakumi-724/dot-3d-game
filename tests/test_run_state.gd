extends GutTest

var rs: RunState

func before_each():
	rs = RunState.new("hills", Vector2i(1, 1))

func _fill():
	rs.inventory.money = 40
	rs.inventory.add("hide", 3)
	rs.inventory.add("potion", 2)
	rs.inventory.equipment.gain("ball_heavy")
	rs.stats.add_exp(5)

## 死ぬとお金の半分だけが消える。持ち物と装備はそのまま（2026-12-24）
func test_death_only_costs_half_the_money():
	_fill()
	rs.inventory.equipment.equip("ball_heavy")
	rs.inventory.add_arrows(Arrow.Kind.NORMAL, 12)
	assert_eq(rs.on_death(), 20)
	var inv := rs.inventory
	assert_eq([inv.money, inv.counts, rs.stats.exp], [20, {"hide": 3, "potion": 2, "arrow": 12}, 5])
	assert_eq(inv.equipment.current(Equipment.Slot.BALL), "ball_heavy")

func test_odd_money_keeps_larger_half():
	rs.inventory.money = 25
	assert_eq(rs.on_death(), 12)
	assert_eq(rs.inventory.money, 13)
	rs.inventory.money = 0
	assert_eq(rs.on_death(), 0)

func test_enemy_reward():
	assert_eq(rs.on_enemy_killed(EnemyKind.Kind.WEAK, 1), 1)  # 経験4でレベル2（2から）
	assert_eq(rs.stats.exp, EnemyKind.exp_reward(EnemyKind.Kind.WEAK, 1))
	assert_eq(rs.stats.level, 2)
	assert_eq(rs.on_enemy_killed(EnemyKind.Kind.MELEE, 1), 1)  # 合わせて11。レベル3は10から
	assert_eq(rs.stats.level, 3)

## 死んでもレベル・経験値・振り分けは残る
func test_death_keeps_stats():
	rs.stats.add_exp(5)
	rs.stats.allocate(PlayerStats.Stat.ATTACK)
	rs.on_death()
	assert_eq([rs.stats.level, rs.stats.exp, rs.stats.points_in(PlayerStats.Stat.ATTACK)], [2, 5, 1])

## 敵のレベルは、その敵のレベルに倒したボスの数を足したもの（8章）
func test_enemy_level_rises_with_bosses():
	assert_eq(rs.enemy_level(1), 1)
	rs.bosses_defeated = 2
	assert_eq(rs.enemy_level(1), 3)

func test_pickups_only_once():
	assert_true(rs.collect("a:7", "money", 15))
	assert_false(rs.collect("a:7", "money", 15))
	assert_true(rs.is_picked("a:7"))
	assert_eq(rs.inventory.money, 15)
	rs.collect("a:8", "ball_heavy", 1)
	rs.collect("a:9", "potion", 1)
	rs.collect("a:10", "wood", 2)
	assert_eq([rs.inventory.equipment.has("ball_heavy"), rs.inventory.count("potion"), rs.inventory.count("wood")], [true, 1, 2])

func test_pickups_stay_picked_after_death():
	rs.collect("a:7", "potion", 1)
	rs.on_death()
	assert_true(rs.is_picked("a:7"))

func test_doors_stay_open_after_death():
	rs.open_door("d0")
	rs.on_death()
	assert_true(rs.is_door_open("d0"))
	assert_false(rs.is_door_open("d1"))

func test_near_checkpoint():
	assert_true(rs.is_near_checkpoint("hills", Vector2i(1, 1)))
	assert_true(rs.is_near_checkpoint("hills", Vector2i(2, 2)))
	assert_false(rs.is_near_checkpoint("hills", Vector2i(3, 1)))

func test_pickup_ids_per_area():
	var run := RunState.new("camp", Vector2i(5, 5))
	assert_true(run.collect("hills:0", "money", 5))
	assert_true(run.collect("rocks:0", "money", 5))
	assert_false(run.collect("hills:0", "money", 5))

func test_checkpoint_only_in_its_area():
	var run := RunState.new("camp", Vector2i(5, 5))
	assert_true(run.is_near_checkpoint("camp", Vector2i(6, 5)))
	assert_false(run.is_near_checkpoint("hills", Vector2i(6, 5)))

## 落ちているものは、マスの中心から 14px まで近づけば拾える（同じ高さだけ）。ユーザーの指示 2026-11-24。
func test_pickup_reach_is_14px_same_height():
	var c := Vector2i(3, 3)
	var center := HeightMap.cell_center(c)
	assert_true(RunState.can_reach_pickup(center + Vector2(13, 0), 1, c, 1))  # となりのマスのふち
	assert_false(RunState.can_reach_pickup(center + Vector2(15, 0), 1, c, 1))
	assert_false(RunState.can_reach_pickup(center + Vector2(4, 0), 2, c, 1))  # 高さがちがう

func test_bow_and_arrow_pickups():
	rs.collect("c:0", "bow_1", 1)
	rs.collect("c:1", "arrow", 30)
	rs.collect("c:2", "arrow_poison", 5)
	assert_eq(rs.inventory.equipment.effective(Equipment.Slot.BOW), 1)
	assert_eq(rs.inventory.arrow_count(Arrow.Kind.NORMAL), 30)
	assert_eq(rs.inventory.arrow_count(Arrow.Kind.POISON), 5)

## 撃つ矢：選んだ種類が使えて残っていればそれ、なければ普通の矢
func test_take_arrow_falls_back_to_normal():
	var inv := rs.inventory
	inv.add_arrows(Arrow.Kind.NORMAL, 1)
	inv.add_arrows(Arrow.Kind.POISON, 1)
	inv.arrow_kind = Arrow.Kind.POISON
	assert_eq(inv.take_arrow(0), Arrow.Kind.NORMAL)  # 技能がないと毒矢は使えない
	assert_eq(inv.take_arrow(1), Arrow.Kind.POISON)
	assert_eq(inv.take_arrow(1), -1)

## 敵の落とし物は拾い済みとして覚えない（何度でも拾える）
func test_drop_pickup_not_remembered():
	rs.take_drop("potion", 1)
	rs.take_drop("potion", 1)
	assert_eq(rs.inventory.count("potion"), 2)

# ---- 全体の地図（2026-11-25）：たき火・仕掛け・行ったエリア・封印の門

func test_resting_at_a_bonfire_moves_the_checkpoint():
	rs.set_checkpoint("grass_2", Vector2i(12, 10))
	assert_eq(rs.checkpoint_area, "grass_2")
	assert_eq(rs.checkpoint_cell, Vector2i(12, 10))
	assert_true(rs.is_near_checkpoint("grass_2", Vector2i(13, 11)))
	assert_false(rs.is_near_checkpoint("hills", Vector2i(1, 1)))

func test_respawn_is_just_south_of_the_bonfire():
	rs.set_checkpoint("camp", Vector2i(12, 10))
	assert_eq(rs.respawn_cell(), Vector2i(12, 11))

func test_opened_gimmicks_are_remembered():
	assert_false(rs.is_gimmick_open("mt_1:0"))
	rs.open_gimmick("mt_1:0")
	assert_true(rs.is_gimmick_open("mt_1:0"))
	rs.on_death()
	assert_true(rs.is_gimmick_open("mt_1:0"))

func test_visited_areas():
	assert_false(rs.has_visited("town"))
	rs.visit("town")
	assert_true(rs.has_visited("town"))
	assert_eq(rs.visited_ids(), ["town"])

## 封印は4つの地方のボスで開き、霧の門は闇の騎士、塔の最上階は闇の騎士＋忘却の番人＋4つの断片＋決意で開く（アプローチ3）
func test_tower_seal_and_approach3_gates():
	assert_false(rs.can_open_door(RunState.SEAL_DOOR))
	assert_eq(rs.seal_bosses_left(), 4)
	assert_eq(rs.mist_bosses_left(), 1)
	assert_false(rs.can_open_door(Story.MIST_DOOR))
	assert_false(rs.can_open_door(Story.TOP_DOOR))
	assert_false(rs.can_open_door(Story.KEEP_DOOR))
	rs.on_boss_killed("岩転がしの巨人", 10)
	rs.on_boss_killed("草むらの大蛇", 10)
	assert_eq(rs.mist_bosses_left(), 1, "地方のぬし2体では霧の門は開かない")
	assert_false(rs.can_open_door(Story.MIST_DOOR))
	rs.on_boss_killed("岩窟のぬし", 10)
	rs.on_boss_killed("廃城の主", 10)
	assert_false(rs.can_open_door(RunState.SEAL_DOOR))
	assert_eq(rs.seal_bosses_left(), 1)
	assert_eq(rs.bosses_defeated, 4)
	rs.on_boss_killed("満ち引きする溶岩", 10)
	assert_true(rs.seal_broken(), "4地方のぬしで塔の封印は解ける")
	assert_true(rs.can_open_door(RunState.SEAL_DOOR), "闇の騎士や決意は塔の門に不要")
	assert_false(rs.can_open_door(Story.MIST_DOOR), "闇の騎士を倒すまで霧の門は閉じている")
	assert_true(rs.can_open_door("forest_gate"))
	rs.on_boss_killed(Story.DARK_KING, 10)
	assert_eq(rs.mist_bosses_left(), 0, "闇の騎士を倒すと霧の門が開く")
	assert_true(rs.can_open_door(Story.MIST_DOOR))
	assert_false(rs.tower_top_unlocked())
	assert_false(rs.can_open_door(Story.TOP_DOOR))
	rs.on_boss_killed(Story.GUARDIAN, 10)
	assert_false(rs.tower_top_unlocked(), "4つの断片と決意が要る")
	for r in LightMemory.CLUES:
		rs.flags[LightMemory.memory_flag(r)] = true
	assert_false(rs.tower_top_unlocked(), "決意が要る")
	rs.flags[LightMemory.RESOLVE] = true
	assert_true(rs.tower_top_unlocked())
	assert_true(rs.can_open_door(Story.TOP_DOOR))
	# いずれか1つ欠けると最上階は開かない
	var rs_no_dark := RunState.new("town", Vector2i(1, 1))
	rs_no_dark.on_boss_killed(Story.GUARDIAN, 0)
	for r in LightMemory.CLUES:
		rs_no_dark.flags[LightMemory.memory_flag(r)] = true
	rs_no_dark.flags[LightMemory.RESOLVE] = true
	assert_false(rs_no_dark.tower_top_unlocked())
	assert_eq(rs_no_dark.mist_bosses_left(), 1)
	rs.inventory.add(Story.KEEPSAKE, 1)
	assert_true(rs.can_open_door(Story.KEEP_DOOR))

## ストーリーのボス一覧・声の番号・Story.flags のスキーマ
func test_story_schema_and_voice_numbers():
	assert_eq(Story.TOP_DOOR, "tower_top")
	assert_eq(Story.GUARDIAN, "らせん塔の番人")
	assert_eq(Story.REVEAL_FLAG, "truth_revealed")
	assert_eq(Story.TRUE_END_FLAG, "true_end")
	assert_eq(Story.STORY_BOSSES, ["岩転がしの巨人", "草むらの大蛇", "満ち引きする溶岩", "廃城の主", "双子", "闇の王", "らせん塔の番人"])
	var r := RunState.new("town", Vector2i(1, 1))
	r.on_boss_killed("岩転がしの巨人", 0)
	assert_eq(Story.voice_number("岩転がしの巨人", r), 1)
	r.on_boss_killed("草むらの大蛇", 0)
	assert_eq(Story.voice_number("草むらの大蛇", r), 2)
	r.on_boss_killed("満ち引きする溶岩", 0)
	assert_eq(Story.voice_number("満ち引きする溶岩", r), 3)
	r.on_boss_killed("廃城の主", 0)
	assert_eq(Story.voice_number("廃城の主", r), 4)
	assert_eq(Story.voice_number("双子", r), 5)
	assert_eq(Story.voice_number(Story.DARK_KING, r), 6)
	assert_eq(Story.voice_number(Story.GUARDIAN, r), 7)
	assert_eq(Story.voice_number("岩窟のぬし", r), 0)
	for i in range(1, 8):
		assert_gt(StoryScenes.build("voice:%d" % i)["steps"].size(), 0, "voice:%d が安全に構築できる" % i)
	assert_has(Story.BAD_ENDING, "俺は勇者なんかじゃなかった……それだけだ")
	for i in Story.FRAGMENTS.size():
		var lines := String(Story.FRAGMENTS[i]).split("\n")
		assert_lte(lines.size(), 3, "かけら%dは3行以内" % (i + 1))
		for line in lines:
			assert_lte(line.length(), 28, "かけら%dの行が28文字以内: %s" % [i + 1, line])
	var story_consts: Dictionary = load("res://scripts/rules/story.gd").get_script_constant_map()
	assert_false(story_consts.has("CHOICE_PROMPT"))
	assert_false(story_consts.has("CHOICES"))
	var fl := Story.flags(r)
	var expected := [
		"boss1", "r1", "r2", "r3", "giant", "snake", "lava", "castle", "regions", "seal",
		"dark_king", "midpoint", "mist", "chrono", "awake", "old_day",
		"mem_mt", "mem_gr", "mem_lv", "mem_cs", "mems", "resolved",
		"tower_top", "mina_wait", "tower_wait", "cleared", "true_end", "bad_end",
		"frag4", "frag8", "all_frags", "keepsake",
	]
	for k in expected:
		assert_true(fl.has(k), "Story.flags に %s がある" % k)
	assert_false(fl.has("garde_known"), "旧キー garde_known は残さない")
	assert_true(fl["seal"])
	assert_false(fl["mist"])
	assert_false(fl["midpoint"])
	assert_false(fl["chrono"])
	assert_false(fl["tower_top"])
	r.on_boss_killed(Story.DARK_KING, 0)
	fl = Story.flags(r)
	assert_true(fl["mist"])
	assert_true(fl["midpoint"])
	assert_false(fl["mina_wait"])
	r.on_boss_killed(Story.GUARDIAN, 0)
	for reg in LightMemory.CLUES:
		r.flags[LightMemory.memory_flag(reg)] = true
	fl = Story.flags(r)
	assert_true(fl["chrono"])
	assert_true(fl["mina_wait"])
	assert_false(fl["tower_top"])
	r.flags[LightMemory.RESOLVE] = true
	fl = Story.flags(r)
	assert_true(fl["tower_top"])
	assert_true(fl["tower_wait"])

## 旧版（灯りの瞳）のセーブを読んでも落ちず、進行不能にもならない（Review Focus #2）
func test_legacy_save_loads_without_crash_or_lockout():
	var legacy := {
		"version": 1,
		"bosses": ["岩転がしの巨人", "草むらの大蛇", "満ち引きする溶岩", "廃城の主"],
		"bosses_defeated": 4,
		"checkpoint_area": "mv_5",
		"checkpoint_cell": [99, 99],
		"cleared": false,
		"flags": {
			"garde_known": true,
			"ending": "break",
			"lv_gate": "show",
		},
	}
	var loaded := RunState.new("town", Vector2i(1, 1))
	loaded.load_dict(legacy)
	assert_true(bool(loaded.flags.get(Story.REVEAL_FLAG, false)), "garde_known は truth_revealed へ写像される")
	assert_true(LightMemory.awake(loaded.flags), "garde_known の旧セーブも light_memory を解放して進行不能を防ぐ")
	assert_true(Story.flags(loaded)["midpoint"], "garde_known は midpoint として見える")
	assert_true(loaded.seal_broken(), "4地方撃破で封印は解けている")
	assert_eq(loaded.mist_bosses_left(), 1, "闇の騎士を倒すまで霧の門は閉じる")

	var cleared_legacy := {
		"version": 1,
		"bosses": [Story.DARK_KING, Story.BRIGHT],
		"checkpoint_area": "town",
		"checkpoint_cell": [-5, -3],
		"cleared": true,
		"flags": {"bad_end": true, "ending": "sleep"},
		"kills": null,
	}
	var loaded2 := RunState.new("town", Vector2i(1, 1))
	loaded2.load_dict(cleared_legacy)
	assert_true(Story.flags(loaded2)["midpoint"], "闇の騎士撃破だけで midpoint が真になる")
	assert_true(LightMemory.awake(loaded2.flags), "闇の騎士撃破済みの旧セーブも light_memory を解放する")
	assert_eq(loaded2.mist_bosses_left(), 0)
	assert_true(Story.flags(loaded2)["true_end"], "旧 bad_end 経由のクリア済みセーブも true_end 扱い")
	assert_gte(loaded2.checkpoint_cell.x, 0)
	assert_gte(loaded2.checkpoint_cell.y, 0)

## 悪い終わりのあとは、ブライトを倒したことを取り消す（2026-11-27）
func test_undo_boss_after_bad_end():
	rs.on_boss_killed("双子", 10)
	rs.on_boss_killed("ブライト", 10)
	rs.undo_boss("ブライト")
	assert_false(rs.is_boss_defeated("ブライト"))
	assert_false(rs.marks.has("ブライト"), "倒した時間の記録も取り消す")
	assert_eq(rs.bosses_defeated, 1, "敵のレベルも戻る")

## 真エンドを見終えたときだけクリアになる（B-1）
func test_only_the_true_end_clears_the_game():
	rs.on_boss_killed("ブライト", 10)
	assert_false(rs.cleared, "倒しただけでは、まだ終わりを見ていない")
	assert_false(rs.can_start_cycle())
	rs.finish_story()
	assert_true(rs.cleared)
	assert_true(rs.can_start_cycle())
	assert_true(rs.flags.get(Story.TRUE_END_FLAG, false))

## 前の版で、かけらが足りないのに真エンド済みになったセーブは、見ていない終わりの前へ戻す（B-1）
func test_false_clears_go_back_to_the_unseen_ending():
	for marked in [true, false]:
		var d := RunState.new("town", Vector2i(1, 1)).to_dict()
		d["bosses"] = [Story.DARK_KING, Story.GUARDIAN, Story.BRIGHT]
		d["cleared"] = true
		d["flags"] = {"frag_1": true}
		if marked:
			d["flags"][Story.TRUE_END_FLAG] = true
		var r := RunState.new("town", Vector2i(1, 1))
		r.load_dict(d)
		assert_false(r.cleared)
		assert_false(r.flags.has(Story.TRUE_END_FLAG))
		assert_eq(StoryPending.group(r.flags), Story.BRIGHT, "つづきから始めると、終わりの場面が流れる")

func test_real_clears_stay_cleared():
	rs.on_boss_killed("ブライト", 10)
	for i in Story.FRAGMENTS.size():
		rs.flags[Story.fragment_flag(i + 1)] = true
	rs.finish_story()
	var r := RunState.new("town", Vector2i(1, 1))
	r.load_dict(rs.to_dict())
	assert_true(r.cleared)
	assert_true(r.flags.get(Story.TRUE_END_FLAG, false))
	assert_eq(StoryPending.group(r.flags), "")

## 倒したボスは戻らない。2回目は数えない
func test_bosses_are_remembered():
	assert_gt(rs.on_boss_killed("双子", 60), 0)
	assert_eq(rs.on_boss_killed("双子", 60), 0)
	assert_eq(rs.bosses_defeated, 1)
	assert_true(rs.is_boss_defeated("双子"))

## ボスの間の門は、その地方の印が3つあると開く
func test_boss_doors_need_three_seals():
	var rs := RunState.new("town", Vector2i(1, 1))
	assert_false(rs.can_open_door("mt_boss"))
	assert_eq(rs.seals_left("mt_boss"), 3)
	rs.inventory.add("seal_mt", 3)
	assert_true(rs.can_open_door("mt_boss"))
	assert_true(rs.can_open_door("forest_gate"))

## インベントリのアイテムが「装備・素材・大事なもの・道具/矢」の区分に分かれて保持・保存される
func test_inventory_categories_and_buckets():
	var inv := Inventory.new()
	inv.equipment.gain("sword_light")
	inv.add("iron_ore", 3)
	inv.add("seal_mt", 2)
	inv.add(Hook.ID, 1)
	inv.add("potion", 2)
	inv.add("arrow_fire", 5)

	assert_eq(inv.category_ids(ItemCatalog.Category.GEAR), ["ball_1", "sword_light"])
	assert_eq(inv.category_ids(ItemCatalog.Category.MATERIAL), ["iron_ore"])
	assert_eq(inv.category_ids(ItemCatalog.Category.KEY), ["seal_mt", Hook.ID])
	assert_eq(inv.category_ids(ItemCatalog.Category.TOOL), ["potion", "arrow_fire"])
	assert_eq(inv.material_bag, {"iron_ore": 3})
	assert_eq(inv.key_bag, {"seal_mt": 2, Hook.ID: 1})
	assert_eq(inv.tool_bag, {"potion": 2, "arrow_fire": 5})

	assert_true(inv.take("potion", 2))
	assert_false(inv.tool_bag.has("potion"))
	assert_true(inv.tool_bag.has("arrow_fire"))

	var inv2 := Inventory.new()
	inv2.load_dict(inv.to_dict())
	assert_eq(inv2.material_bag, {"iron_ore": 3})
	assert_eq(inv2.key_bag, {"seal_mt": 2, Hook.ID: 1})
	assert_eq(inv2.tool_bag, {"arrow_fire": 5})
	assert_true(inv2.equipment.has("sword_light"))
