extends GutTest
## 頼みごと（2026-12-24）：データの正しさ・進み具合・会話とのつながり。

func _run() -> RunState:
	return RunState.new("town", Vector2i.ZERO)

const LOST_AREAS := ["hills", "gr_3", "cs_3", "lv_3"]
const FORBIDDEN_LEGACY := [
	"灯りの瞳", "灯りの村", "ガルド", "母 リナ", "父 ダン", "対のお守り",
	"こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ", "リナ", "ダン", "鐘つき",
]

func test_data_is_sound() -> void:
	var w := Continent.build()
	var ids := {}
	assert_between(Requests.LIST.size(), 15, 20)
	for r in Requests.LIST:
		assert_false(ids.has(r["id"]), r["id"])
		ids[r["id"]] = true
		assert_ne(Requests.giver_name(r["who"]), "", "%s の頼み主がいる" % r["id"])
		var g: Dictionary = r["goal"]
		match g["type"]:
			"find":
				assert_not_null(w.area(g["area"]), r["id"])
				assert_has(LOST_AREAS, g["area"], "%s の探索先は LOST_AREAS 内" % r["id"])
			"talk":
				assert_ne(Requests.giver_name(g["who"]), "", r["id"])
			"item":
				assert_true(ItemCatalog.is_counted(g["item"]), r["id"])
			"feat", "done":
				assert_true(Requests.FEAT_TEXT.has(g["feat"]), r["id"])
		for x in r["reward"]:
			assert_true(x[0] == ItemCatalog.MONEY or ItemCatalog.is_counted(x[0]), "%s %s" % [r["id"], x[0]])
		assert_ne(Requests.goal_text(r), "", r["id"])
		for page in r["offer"] + r["wait"] + r["done"] + g.get("pages", []):
			assert_lte(String(page).split("\n").size(), 3, page)
			for line in String(page).split("\n"):
				assert_lte(line.length(), 28, line)
		var all_text := "\n".join([r["title"]] + r["offer"] + r["wait"] + r["done"] + g.get("pages", []))
		for ng in FORBIDDEN_LEGACY:
			assert_false(all_text.contains(ng), "%s に旧文言 %s" % [r["id"], ng])
	assert_true(Requests.get_request("marta_ring").is_empty(), "marta_ring は削除済み")
	assert_true(Requests.get_request("gord_knight").is_empty(), "gord_knight は削除済み")
	assert_eq(Requests.get_request("marta_locket")["goal"]["area"], "lv_3")
	assert_eq(Requests.get_request("gord_patrol")["goal"]["kind"], EnemyKind.Kind.DARK_KNIGHT)

## 倒す頼みは、その種類の敵が（1周のうちに）数の足りるだけ戻ってくる所にいる。
func test_wanted_monsters_live_somewhere() -> void:
	var w := Continent.build()
	var kinds := {}
	for id in w.ids():
		for e in w.area(id).enemies:
			kinds[e[2]] = int(kinds.get(e[2], 0)) + 1
	for r in Requests.LIST:
		if r["goal"]["type"] == "kill":
			assert_gte(int(kinds.get(r["goal"]["kind"], 0)), 2, r["id"])

func test_kill_counts_only_after_accepting() -> void:
	var run := _run()
	var r := Requests.get_request("mayor_slime")
	for i in 5:
		run.on_enemy_killed(EnemyKind.Kind.WEAK, 1)
	assert_true(Requests.accept(run, r["id"]))
	assert_false(Requests.accept(run, r["id"]), "2回は引き受けない")
	assert_eq(Requests.progress(run, r), 0)
	assert_false(Requests.complete(run, r["id"]))
	for i in 9:
		run.on_enemy_killed(EnemyKind.Kind.WEAK, 1)
	assert_eq(Requests.progress(run, r), 8)
	assert_eq(Requests.newly_ready(run).size(), 1)
	assert_eq(Requests.newly_ready(run).size(), 0, "知らせは1回")
	var money: int = run.inventory.money
	assert_true(Requests.complete(run, r["id"]))
	assert_eq(run.inventory.money, money + 120)
	assert_eq(run.feat("request"), 1)
	assert_false(Requests.complete(run, r["id"]), "お礼は1回")

func test_items_are_handed_over() -> void:
	var run := _run()
	Requests.accept(run, "granny_herb")
	run.inventory.add("herb", 7)
	assert_true(Requests.complete(run, "granny_herb"))
	assert_eq(run.inventory.count("herb"), 2)

func test_one_at_a_time_and_in_order() -> void:
	var run := _run()
	assert_eq(Requests.offer(run, "hana", {})["id"], "hana_yarn")
	Requests.accept(run, "hana_yarn")
	assert_true(Requests.offer(run, "hana", {"boss1": true}).is_empty())
	Requests.mark_got(run, "hana_yarn")
	Requests.complete(run, "hana_yarn")
	assert_true(Requests.offer(run, "hana", {}).is_empty(), "次はボスを倒してから")
	assert_eq(Requests.offer(run, "hana", {"boss1": true})["id"], "hana_bat")

func test_progress_survives_the_save() -> void:
	var run := _run()
	Requests.accept(run, "miro_high")
	run.add_feat("high_kill", 2)
	run.cycle = 1
	run.marks["ブライト"] = 12.5
	var back := _run()
	back.load_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(Requests.progress(back, Requests.get_request("miro_high")), 2)
	assert_eq(back.cycle, 1)
	assert_almost_eq(float(back.marks["ブライト"]), 12.5, 0.01)

func test_shrine_counts_even_if_done_before() -> void:
	var run := _run()
	run.add_feat("shrine_mt")
	Requests.accept(run, "sena_shrine")
	assert_true(Requests.ready(run, Requests.get_request("sena_shrine")))

# ---------------------------------------------------------------- 画面の中

func _field():
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	return f

func _person(f, id: String) -> Dictionary:
	for p in f._people:
		if p["person"]["id"] == id:
			return p
	return {}

func _talk(f, id: String) -> void:
	var p := _person(f, id)
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var c: Vector2i = p["cell"] + d
		if not f.map.is_wall(c) and not f.map.is_water(c):
			f.player.mover.place(c)
			break
	assert_true(f.try_talk())

func _finish(f) -> void:
	for i in 40:
		if not f.dialogue.is_open() or not f.dialogue.options.is_empty():
			return
		f.dialogue.advance()

func test_talk_offer_accept_and_reward() -> void:
	var f = _field()
	assert_eq(FieldRequests.mark_for(f, "granny"), "！")
	_talk(f, "granny")  # はじめは自分の話
	_finish(f)
	_talk(f, "granny")
	_finish(f)
	assert_eq(f._offered, "granny_herb")
	f.dialogue.chose.emit(0)
	assert_eq(Requests.state(f.run, "granny_herb"), "on")
	assert_eq(FieldRequests.mark_for(f, "granny"), "")
	f.run.inventory.add("herb", 5)
	assert_eq(FieldRequests.mark_for(f, "granny"), "？")

func test_lost_item_lies_on_reachable_ground_and_is_picked() -> void:
	var f = _field()
	for r in Requests.LIST:
		if r["goal"]["type"] != "find":
			continue
		Requests.accept(f.run, r["id"])
		var a: AreaDef = f.world.area(r["goal"]["area"])
		f.enter_area(a.id, a.size() / 2)
		assert_eq(f._lost_items.size(), 1, r["id"])
		if f._lost_items.is_empty():
			continue
		var c: Vector2i = f._lost_items[0][0]
		assert_true(FieldRequests.hidden(f.map, c), "%s は段のかげにある" % r["id"])
		f.player.mover.place(c)
		FieldRequests.step(f, 0.1)
		assert_true(Requests.ready(f.run, r), r["id"])

func test_journal_lists_requests() -> void:
	var run := _run()
	assert_eq(JournalPanel.new().get_class(), "Control")
	assert_string_contains(Requests.journal_rows(run)[1][0], "！")
	Requests.accept(run, "hana_yarn")
	assert_string_contains(Requests.journal_rows(run)[1][0], "毛糸玉")
