extends GutTest
## tw_3（塔の最上階前）と mv_5（忘却の古砦）の地形とボス配置、旧・村の跡ファイルの削除を確かめる。

const Continent := preload("res://scripts/areas/continent.gd")
const Reach := preload("res://tests/helpers/reach.gd")

var world: WorldMap
var rules := MovementRules.new()

func before_all():
	world = Continent.build()

func _walkable(m: HeightMap, c: Vector2i) -> bool:
	return m.in_bounds(c) and not m.is_void(c) and not m.is_wall(c) and not m.is_water(c) and not m.is_pit(c)

func _flat_h8_rect_around(m: HeightMap, center: Vector2i) -> Rect2i:
	var h := 8
	var ok := func(c: Vector2i) -> bool:
		return _walkable(m, c) and m.get_height(c) == h
	if not ok.call(center):
		return Rect2i()
	var y_min := center.y
	while ok.call(Vector2i(center.x, y_min - 1)):
		y_min -= 1
	var y_max := center.y
	while ok.call(Vector2i(center.x, y_max + 1)):
		y_max += 1
	var best := Rect2i()
	for y0 in range(y_min, center.y + 1):
		for y1 in range(center.y, y_max + 1):
			var x0 := center.x
			var x1 := center.x
			var col_ok := func(x: int) -> bool:
				for y in range(y0, y1 + 1):
					if not ok.call(Vector2i(x, y)):
						return false
				return true
			while col_ok.call(x0 - 1):
				x0 -= 1
			while col_ok.call(x1 + 1):
				x1 += 1
			var cand := Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
			if cand.size.x * cand.size.y > best.size.x * best.size.y:
				best = cand
	return best

func _has_rect_of_h(m: HeightMap, h: int, rw: int, rh: int) -> bool:
	for y0 in m.size.y - rh + 1:
		for x0 in m.size.x - rw + 1:
			var ok := true
			for y in range(y0, y0 + rh):
				for x in range(x0, x0 + rw):
					var c := Vector2i(x, y)
					if not _walkable(m, c) or m.get_height(c) != h:
						ok = false
						break
				if not ok:
					break
			if ok:
				return true
	return false

func _lowest_entry(a: AreaDef, m: HeightMap) -> Vector2i:
	var best := Vector2i(-1, -1)
	var low := 999
	for c: Vector2i in a.entry_safe_cells():
		if _walkable(m, c) and m.get_height(c) < low:
			low = m.get_height(c)
			best = c
	return best

func _roomy(m: HeightMap, c: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var n := c + Vector2i(dx, dy)
			if not _walkable(m, n) or absi(m.get_height(n) - m.get_height(c)) > 1:
				return false
	return true

func test_tw_3_terrace_bonfire_dark_knight_and_door():
	var a := world.area("tw_3")
	assert_not_null(a)
	assert_eq(a.title, "塔の最上階前")
	var loaded := Continent.load_map(a)
	var m: HeightMap = loaded[0]
	var info: Dictionary = loaded[1]

	assert_eq(a.bosses.size(), 1)
	assert_eq(a.bosses[0][1], "闇の王")
	var boss_cell: Vector2i = a.bosses[0][0]
	assert_eq(m.get_height(boss_cell), 8, "闇の王は H=8 のテラス")
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
			Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		var c: Vector2i = boss_cell + d
		assert_true(_walkable(m, c), "±1/±2 が歩ける %s" % c)
		assert_eq(m.get_height(c), 8, "±1/±2 が H=8 %s" % c)
	assert_true(_has_rect_of_h(m, 8, 11, 9), "H=8 の平らなテラスが 11×9 以上")
	var rect := _flat_h8_rect_around(m, boss_cell)
	assert_gte(rect.size.x, 11, "ボス周囲の平地幅 %s" % rect)
	assert_gte(rect.size.y, 9, "ボス周囲の平地奥行 %s" % rect)
	assert_gte(boss_cell.x - rect.position.x, 2, "ボスは西端から2マス以上")
	assert_gte(rect.end.x - 1 - boss_cell.x, 2, "ボスは東端から2マス以上")
	assert_gte(boss_cell.y - rect.position.y, 2, "ボスは北端から2マス以上")
	assert_gte(rect.end.y - 1 - boss_cell.y, 2, "ボスは南端から2マス以上")

	var north := a.exits.filter(func(e): return e.target == "tw_2")
	assert_eq(north.size(), 1)
	var n_cell: Vector2i = north[0].cells(a.size())[0]
	assert_lt(m.get_height(n_cell), 8, "北側入口はテラスより低い")
	var reach := Reach.reachable(m, rules, n_cell)
	assert_true(reach.has(boss_cell), "北の登り道からテラスのボスまで行ける")
	var shards := a.pickups.filter(func(p): return p[1] == "star_shard" and p[2] == 1)
	assert_eq(shards.size(), 1, "tw_3 に star_shard×1 が残っている")
	if not shards.is_empty():
		assert_true(reach.has(shards[0][0]), "star_shard に到達できる %s" % shards[0][0])

	assert_true(info.has("checkpoint"), "たき火がある")
	var fire: Vector2i = info["checkpoint"]
	assert_gte(Vector2(fire - boss_cell).length(), 8.0, "たき火はボスから8マス以上")
	assert_true(_walkable(m, fire + Vector2i(0, 1)), "たき火の南が歩ける")

	var south := a.exits.filter(func(e): return e.target == "tw_4")
	assert_eq(south.size(), 1)
	assert_eq(south[0].door_id, "tower_top")
	assert_true(south[0].opens_here)

	var f: Node = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.enter_area("tw_3", boss_cell)
	var pts := FieldScenes.around(f, boss_cell)
	assert_ne(pts["before"], pts["behind"], "前後とも平らに並べる")
	assert_eq(f.map.get_height(pts["before"]), 8)
	assert_eq(f.map.get_height(pts["behind"]), 8)

func test_mv_5_multi_tiered_fort_chrono_and_pickups():
	var a := world.area("mv_5")
	assert_not_null(a)
	assert_eq(a.title, "忘却の古砦")
	assert_eq(a.theme, "mist")
	var m: HeightMap = Continent.load_map(a)[0]

	var outside := 0
	var max_h := 0
	var has_h7 := false
	for y in m.size.y:
		for x in m.size.x:
			var c := Vector2i(x, y)
			if m.is_void(c):
				outside += 1
			elif _walkable(m, c):
				max_h = maxi(max_h, m.get_height(c))
	assert_gt(outside, m.size.x * m.size.y / 20, "四角でない外縁")

	var north := a.exits.filter(func(e): return e.target == "mv_4")
	assert_eq(north.size(), 1)
	var entry: Vector2i = north[0].cells(a.size())[0]
	assert_eq(m.get_height(entry), 1, "北入口は H=1")

	assert_eq(a.bosses.size(), 1)
	assert_eq(a.bosses[0][1], "らせん塔の番人")
	var home: Vector2i = a.bosses[0][0]
	assert_eq(m.get_height(home), 6, "番人の本拠地は H=6 の聖域")
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c: Vector2i = home + Vector2i(dx, dy)
			assert_true(_walkable(m, c), "5×5 聖域が歩ける %s" % c)
			assert_eq(m.get_height(c), 6, "5×5 聖域が H=6 %s" % c)

	var reach := Reach.reachable(m, rules, entry)
	for c: Vector2i in reach:
		if _walkable(m, c) and m.get_height(c) == 7:
			has_h7 = true
			break
	assert_true(has_h7, "到達可能な H=7 の見晴らし台がある")
	assert_eq(max_h, 7)

	var low_entry := _lowest_entry(a, m)
	assert_eq(m.get_height(low_entry), 1, "一番低い入口が H=1")
	var posts := BossPosts.along(m, low_entry, home)
	assert_gte(posts.size(), 2, "持ち場が2つ以上")
	assert_eq(posts[-1], home)
	var prev_h := -1
	for p in posts:
		assert_gt(m.get_height(p), prev_h, "持ち場の高さが狭義単調増加")
		assert_true(_roomy(m, p), "持ち場の周囲3×3が歩ける %s" % p)
		prev_h = m.get_height(p)

	assert_eq(a.pickups.size(), 3, "拾いものが3つ")
	for p in a.pickups:
		assert_true(reach.has(p[0]), "拾いものに到達できる %s" % p[0])

func test_mv_4_keeps_keepsake_pickup():
	var a := world.area("mv_4")
	var m: HeightMap = Continent.load_map(a)[0]
	var north := a.exits.filter(func(e): return e.target == "mv_3")
	var entry: Vector2i = north[0].cells(a.size())[0]
	var reach := Reach.reachable(m, rules, entry)
	var found := a.pickups.filter(func(p): return p[1] == "keepsake")
	assert_eq(found.size(), 1, "mv_4 に keepsake が1つ")
	if not found.is_empty():
		assert_true(reach.has(found[0][0]), "keepsake に到達できる")

func test_village_files_deleted_and_fog_moved_to_field_story():
	assert_false(FileAccess.file_exists("res://scripts/rules/village_places.gd"))
	assert_false(FileAccess.file_exists("res://scripts/game/field_village.gd"))
	assert_false(FileAccess.file_exists("res://tests/test_village_ruin.gd"))
	var s := StackSprite.new()
	add_child_autofree(s)
	FieldStory.drift_fog(s, 0)
	assert_almost_eq(s.modulate.a, 0.8, 0.001)
	assert_eq(s.shadow_radius, 0.0)
	assert_true(s.always_redraw)
	FieldStory.clear_fog([s])
	assert_true(s.is_inside_tree())
