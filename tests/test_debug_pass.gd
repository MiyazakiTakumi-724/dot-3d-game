extends GutTest
## 2026-12-24 の全体のデバッグで見つけた不具合（tools/soak.gd ででたらめに操作して見つけたもの）。

var f

func before_each() -> void:
	SaveGame.dir = "user://test_debug/"
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each() -> void:
	SaveGame.dir = SaveGame.DEFAULT_DIR

## エリアを移ると、前のエリアのマスのまま部屋の中の物を置いていた。溶岩の部屋では「戻る所」が前のエリアのマスになり、
## 入ってすぐ溶岩に沈むと、部屋の外へ飛ばされて動けなくなった。
func test_entering_a_room_puts_the_hero_first() -> void:
	f.enter_area("lv_6", Vector2i(20, 12))
	for id in Shrine.room_ids():
		var c := Shrine.start_cell(Shrine.dungeon(id)) if Shrine.index_of(id) == 0 else Vector2i(7, 13)
		f.enter_area(id, c)
		if f._shrine.has("safe"):
			assert_eq(f._shrine["safe"], c, "%s：溶岩から戻る所は、入ってきた所" % id)

## 歩いている間に作る地形の模型が1つ50〜100ミリ秒かかり、新しい地方へ入るたびに画面が何度も止まった。別のスレッドで作る。
func test_terrain_of_the_next_areas_is_built_off_the_main_thread() -> void:
	Terrain._models.clear()
	f.enter_area("mt_2", Vector2i(12, 12))
	assert_gt(f.warm_left(), 0)
	var had: int = Terrain._models.size()
	f._process(0.016)
	f._process(0.016)
	assert_true(f._terrain_task >= 0, "別のスレッドで作っている")
	for i in 400:
		if Terrain._models.size() >= had + 5:
			break
		OS.delay_msec(5)
		f._process(0.016)
	assert_gte(Terrain._models.size(), had + 5, "作り終えたものから使える")

# ---------------------------------------------------------------- 画面が重いとき（1コマが長いとき）の壁抜け

const LAG := 0.13  ## Godot が1コマで進める、いちばん長い時間（重いPCや、読み込みの直後）

func _strip(walls: Array) -> HeightMap:
	var m := HeightMap.new(Vector2i(12, 3))
	for x in walls:
		for y in 3:
			m.set_wall(Vector2i(x, y), true)
	return m

func test_hero_does_not_jump_through_a_thin_wall_on_a_long_frame() -> void:
	for x0 in range(0, 16, 3):
		var mv := PlayerMover.new(_strip([4]), MovementRules.new())
		mv.place(Vector2i(2, 1))
		mv.pos.x += x0 - 8
		for i in 12:
			mv.move(Vector2(60.0 * 1.6 * 1.9 * LAG, 0), LAG)
			assert_lt(mv.cell().x, 4, "壁の手前で止まる（はじめの位置 %d）" % x0)

func test_hero_falls_into_a_thin_pit_on_a_long_frame() -> void:
	var m := HeightMap.new(Vector2i(12, 3))
	for y in 3:
		m.set_pit(Vector2i(4, y), true)
	var mv := PlayerMover.new(m, MovementRules.new())
	mv.place(Vector2i(3, 1))
	mv.pos.x += 5.0
	mv.move(Vector2(20, 0), LAG)
	assert_true(mv.fell, "1マスの奈落を飛び越えない")

func test_enemies_do_not_run_into_walls_on_a_long_frame() -> void:
	for mult in [1.0, 3.0, 6.0]:
		for x0 in range(-7, 8, 2):
			var w := EnemyWalker.new(_strip([5]), Vector2i(2, 1), Vector2.RIGHT, 10, 1)
			w.pos.x += x0
			w.speed_mult = mult
			for i in 30:
				w.step(LAG)
				assert_false(w.map.is_wall(w.cell()), "速さ%d倍で、壁の中に入らない" % mult)
			w.dir = Vector2.RIGHT

func test_knocked_enemies_stop_at_walls_on_a_long_frame() -> void:
	for x0 in range(-7, 8, 2):
		var w := EnemyWalker.new(_strip([4]), Vector2i(3, 1), Vector2.RIGHT, 10, 1)
		w.pos.x += x0
		w.knock(Vector2.RIGHT, 60.0)
		for i in 4:
			w.update_knock(LAG)
		assert_lt(w.cell().x, 4)

# ---------------------------------------------------------------- 見た目

## 石畳の広場の中のたき火・ボスの立つ所・柱の下だけ、四角く草が残っていた（地図を広げたとき、1マスが2×2になったため）。
func test_no_grass_patches_inside_paved_squares() -> void:
	for id in ["gr_t", "cs_x", "town"]:
		var l := Continent.load_map(f.world.area(id))
		var deco: Dictionary = l[1]["deco"]
		for spot in [l[1].get("checkpoint", Vector2i(-1, -1))] + f.world.area(id).bosses.map(func(b): return b[0]):
			if spot.x < 0:
				continue
			for c in [spot, spot + Vector2i(1, 0), spot + Vector2i(0, 1), spot + Vector2i(1, 1)]:
				assert_eq(Terrain.surface_at(l[0], deco, c), "stone", "%s %s" % [id, c])
	var cs := Continent.load_map(f.world.area("cs_x"))
	for c in cs[1]["deco"]:
		if c is Vector2i and cs[1]["deco"][c] == "column" and c.x < 26:
			assert_eq(Terrain.surface_at(cs[0], cs[1]["deco"], c), "stone", "柱の下 %s" % c)

# ---------------------------------------------------------------- 2周目

## 装飾品は1つあれば足りるのに、2周目のダンジョンの奥でまた同じ物が出ていた。代わりに技能の書にする。
func test_a_charm_already_owned_turns_into_a_skill_book() -> void:
	var r := RunState.new("town", Vector2i(3, 3))
	r.take_drop(Charms.STONE, 1)
	assert_eq(r.inventory.count(Charms.STONE), 1)
	assert_eq(r.last_salvage, {})
	r.take_drop(Charms.STONE, 1)
	assert_eq(r.inventory.count(Charms.STONE), 1, "2つ目は持たない")
	assert_eq(r.inventory.count("skill_book"), 1)
	assert_eq(r.last_salvage, {"skill_book": 1})

func test_old_saves_with_two_of_a_charm_are_tidied() -> void:
	var r := RunState.new("town", Vector2i(3, 3))
	r.inventory.add(Charms.STONE, 2)
	var back := RunState.new("town", Vector2i(3, 3))
	back.load_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(back.inventory.count(Charms.STONE), 1)
	assert_eq(back.inventory.count("skill_book"), 1)

# ---------------------------------------------------------------- 場面のあと

## 場面が終わったとき、話していた人が主人公と同じマスに立つことがあり、主人公が動けなくなった。
func test_nobody_stands_on_the_hero_after_a_scene() -> void:
	f.enter_area("town", Vector2i(16, 12))
	var p: Dictionary = FieldScenes.person(f, "sena")
	assert_false(p.is_empty())
	f.player.mover.place(p["cell"])
	f.cutscene.play("test", {"steps": [["wait", 0.1]], "people": ["sena"]})
	for i in 100:
		f.cutscene.step(0.05)
	assert_false(f.map.is_wall(f.player.mover.cell()), "主人公のマスはふさがっていない")
	assert_true(f.map.is_wall(p["cell"]), "人は、となりに立っている")
