extends GutTest
## ドロップを活かす（2026-12-24、docs/superpowers/specs/2026-12-24-drops-and-selling.md）。
## 敵ごとの素材・作りたい装備の目標・敵だけが落とす装備・重なった装備は素材に・店で売る。

const K := EnemyKind.Kind

var run: RunState

func before_each():
	run = RunState.new("town", Vector2i(1, 1))

func _recipe(id: String) -> int:
	for i in Recipes.LIST.size():
		if Recipes.LIST[i][0] == id:
			return i
	return -1

func _rng(s := 7) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

# ---- 売る

func test_price_is_a_fifth_of_the_shop_price():
	assert_eq(Selling.price("potion"), 3)  # 15G
	assert_eq(Selling.price("sword_light"), 30)  # 150G
	assert_eq([Selling.lot("arrow"), Selling.price("arrow")], [10, 3], "矢は買うときと同じ10本の束で")
	assert_eq(Selling.price("hide"), 2)

func test_every_ordinary_item_sells_for_less_than_it_costs():
	for id in ItemCatalog.ITEMS.keys() + ItemCatalog.MATERIALS.keys() + ItemCatalog.TOOLS.keys() + ItemCatalog.ARROWS.keys():
		if id in ["ball_1", "skill_book"]:
			assert_eq(Selling.price(id), 0, id)
		else:
			assert_gt(Selling.price(id), 0, id)
	for k in Shop.STOCK:
		for row in Shop.STOCK[k]:
			assert_lt(Selling.price(row[0]) * row[2], row[1] * Selling.lot(row[0]), "%s を買って売っても得しない" % row[0])
	for id in ItemCatalog.KEYS:
		assert_eq(Selling.price(id), 0, id)

## 装備を作って売っても、かかったお金と素材の売り値より多くはもらえない
func test_crafting_gear_to_sell_is_never_a_profit():
	for r in Recipes.LIST:
		if not ItemCatalog.exists(r[0]):
			continue
		var cost: int = r[3]
		for m in r[2]:
			cost += Selling.price(m) * r[2][m]
		assert_lte(Selling.price(r[0]), cost, r[0])

func test_sell_one_all_and_buy_back():
	var inv := run.inventory
	inv.add("hide", 5)
	assert_eq(Selling.sell(inv, "hide"), {"id": "hide", "n": 1, "money": 2, "plus": 0})
	var r := Selling.sell(inv, "hide", true)
	assert_eq([r["n"], inv.count("hide"), inv.money], [4, 0, 10])
	assert_true(Selling.buy_back(inv, r))
	assert_eq([inv.count("hide"), inv.money], [4, 2])
	inv.add("arrow", 27)
	Selling.sell(inv, "arrow", true)
	assert_eq([inv.count("arrow"), inv.money], [7, 8], "束にならない分は残る")
	assert_eq(Selling.sell(inv, "arrow"), {})

func test_equipped_gear_and_keys_cannot_be_sold():
	var inv := run.inventory
	inv.add("sword_1")
	inv.add("sword_light")
	inv.equipment.equip("sword_light")
	inv.add("seal_mt", 1)
	assert_eq(Selling.sell(inv, "sword_light"), {})
	assert_eq(Selling.sell(inv, "ball_1"), {})
	assert_eq(Selling.sell(inv, "seal_mt"), {})
	assert_eq(Selling.sell(inv, "sword_1")["money"], 8)
	assert_false(inv.equipment.has("sword_1"))
	assert_eq(Selling.listed(inv), ["sword_light"])

func test_cost_shows_have_and_need():
	run.inventory.add("hide", 3)
	assert_eq(Recipes.cost_have_text(_recipe("armor_leather"), run.inventory), "獣の皮 3/5　40G")

# ---- 敵ごとの素材

func test_every_enemy_has_a_material_in_every_region_it_lives_in():
	var w := Continent.build()
	var from := {}
	for id in w.ids():
		var a := w.area(id)
		for e in a.enemies:
			var m := Loot.kind_material(e[2], a.region)
			assert_true(ItemCatalog.is_material(m), "%s %s" % [a.region, EnemyKind.name_of(e[2])])
			if not from.has(m):
				from[m] = 0
			from[m] += 1
	for m in ["hide", "bone", "scrap", "wood", "herb", "iron_ore", "snow", "scale", "old_steel", "silver", "obsidian", "fire_stone", "mist_moss", "dark_shard"]:
		assert_gte(from.get(m, 0), 2, "%s を狙える敵がいる" % m)

func test_enemies_drop_their_own_material_most_of_the_time():
	var rng := _rng()
	var hits := 0
	for i in 400:
		for d in Loot.roll_kind(K.LOBBER, "山岳", 2, rng).slice(1):
			if d[0] == "iron_ore":
				hits += d[1]
	assert_between(hits, 300, 480, "1体で1個弱")

func test_material_tip_names_the_enemies():
	assert_string_contains(ItemCatalog.describe("iron_ore"), "投石兵")
	assert_string_contains(ItemCatalog.describe("giant_core"), "岩転がしの巨人")

func test_every_plain_material_is_used_in_a_recipe():
	for m in ItemCatalog.MATERIALS:
		if m == Trial.STONE:
			continue  # 灯り石は、作るのではなく鍛えるのに使う（Forge）
		assert_true(Recipes.LIST.any(func(r): return r[2].has(m)), m)

# ---- 目標

func test_goal_lists_materials_and_clears_when_made():
	assert_eq(run.goal_rows(), [])
	assert_true(run.set_goal("armor_leather"))
	run.inventory.add("hide", 4)
	assert_eq(run.goal_rows(), [["hide", 4, 5], ["money", 0, 40]])
	assert_false(run.goal_ready())
	run.inventory.add("hide", 1)
	run.inventory.money = 40
	assert_true(run.goal_ready())
	assert_true(Recipes.make(run.inventory, _recipe("armor_leather")))
	assert_eq(run.goal, "armor_leather")
	run.check_goal()
	assert_eq(run.goal, "", "手に入れたら目標は消える")

func test_goal_toggles_and_saves():
	assert_false(run.set_goal("sword_sting"), "作れない物は目標にできない")
	run.set_goal("sword_long")
	var r2 := RunState.new("town", Vector2i.ONE)
	r2.load_dict(run.to_dict())
	assert_eq(r2.goal, "sword_long")
	run.set_goal("sword_long")
	assert_eq(run.goal, "", "同じ物をもう一度選ぶと外れる")
	var old := run.to_dict()
	old.erase("goal")
	r2.load_dict(old)
	assert_eq(r2.goal, "", "前のセーブでも読める")

# ---- 敵だけが落とす装備

func test_rare_gear_comes_only_from_its_enemy():
	assert_between(RareDrops.OF.size(), 5, 8)
	for k in RareDrops.OF:
		var id: String = RareDrops.OF[k]
		assert_eq(ItemCatalog.sources(id), ["rare"], id)
		assert_false(Recipes.makes(id) or Shop.sells(id), id)
		for region in Loot.REGION_GEAR_RANKS:
			assert_false(id in Loot.gear_pool(region), id)
	for id in ItemCatalog.ITEMS:
		assert_eq("rare" in ItemCatalog.sources(id), id in RareDrops.OF.values(), id)

func test_rare_needs_enemy_level_for_its_rank():
	var rng := _rng()
	for i in 100:
		assert_eq(RareDrops.roll(run, K.GOAT, 2, rng), "", "★3は Lv3 から")
	assert_eq(run.feat("rare_try:%d" % K.GOAT), 0)

func test_rare_is_guaranteed_after_enough_kills_and_stops_when_owned():
	var rng := _rng()
	var got_at := []
	for s in 60:
		var r := RunState.new("town", Vector2i.ONE)
		var rg := _rng(s)
		var n := 1
		while RareDrops.roll(r, K.WASP, 2, rg) == "":
			n += 1
		got_at.append(n)
	assert_lte(got_at.max(), RareDrops.SURE)
	assert_lt(got_at.min(), RareDrops.SURE / 2, "運がよければ早く出る")
	run.take_drop("sword_sting", 1)
	assert_eq(run.feat("rare_try:%d" % K.WASP), 0, "拾ったら数え直す")
	for i in 40:
		assert_eq(RareDrops.roll(run, K.WASP, 2, rng), "", "持っていれば、もう落ちない")

# ---- 重なった装備

func test_duplicate_gear_becomes_materials():
	run.take_drop("sword_light", 1)
	assert_eq(run.last_salvage, {})
	assert_true(run.inventory.equipment.has("sword_light"))
	run.take_drop("sword_light", 1)  # 鉄くず3・枝2 の半分（切り上げ）
	assert_eq(run.last_salvage, {"scrap": 2, "wood": 1})
	assert_eq([run.inventory.count("scrap"), run.inventory.count("wood")], [2, 1])
	run.take_drop("hide", 1)
	assert_eq(run.last_salvage, {})

func test_salvage_never_gives_boss_materials():
	for id in ItemCatalog.ITEMS:
		var s := Recipes.salvage(id)
		assert_gt(s.size(), 0, id)
		for m in s:
			assert_false(ItemCatalog.MATERIALS[m]["where"] in BossKind.DATA, "%s %s" % [id, m])

# ---- 画面

func test_field_picks_up_duplicate_and_shows_goal():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("hills", Vector2i(4, 25))
	f.run.take_drop("sword_light", 1)
	f.spawn_drop(f.player.mover.cell(), "sword_light", 1)
	assert_not_null(f._drops[-1][4], "装備には光の柱が立つ")
	f._process(0.016)
	assert_eq(f.drops_left(), 0)
	assert_eq(f.run.inventory.count("scrap"), 2)
	assert_string_contains(f._notice_text, "素材に")
	f.run.set_goal("armor_leather")
	f.spawn_drop(f.player.mover.cell(), "hide", 1)
	f._process(0.016)
	assert_string_contains(f._notice_text, "1/5")
	assert_eq(f.hud.goal_lines()[0], ["作る物：革の服★2", false])

func test_smith_row_has_goal_button():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.shop_menu.open("smith")
	var i := _recipe("armor_leather")
	var row: Button = f.shop_menu._box.get_child(i)
	var goal: Button = row.get_node("Goal")
	goal.pressed.emit()
	assert_eq(f.run.goal, "armor_leather")
	assert_null(f.shop_menu._box.get_child(0).get_node_or_null("Goal"), "薬には付けない")

func test_shop_sells_and_buys_back():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	var inv: Inventory = f.run.inventory
	inv.add("hide", 5)
	f.run.set_goal("armor_leather")
	f.shop_menu.open("tool")
	assert_false(f.shop_menu.selling)
	f.shop_menu.show_selling(true)
	var rs: Array = f.shop_menu.rows()
	assert_eq(rs.map(func(r): return r[0]), ["hide"])
	assert_string_contains(rs[0][1], "★目標の材料")
	assert_true(f.shop_menu.choose(0))
	assert_eq([inv.count("hide"), inv.money], [4, 2])
	var row: Button = f.shop_menu._box.get_child(1)
	(row.get_node("All") as Button).pressed.emit()
	assert_eq([inv.count("hide"), inv.money], [0, 10])
	assert_eq(f.shop_menu.rows().size(), 1, "買い戻す行だけ")
	assert_true(f.shop_menu.choose(0))
	assert_eq([inv.count("hide"), inv.money], [4, 2])
	f.shop_menu.close()
	f.shop_menu.open("smith")
	assert_false(f.shop_menu.selling, "開くといつも買う・作る画面から")
	f.shop_menu.show_selling(true)
	assert_eq(f.shop_menu.rows().size(), 1, "鍛冶屋でも売れる")
