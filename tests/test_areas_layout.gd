extends GutTest
## 大陸のエリアの地図を確かめる（tools/area_maps/gen.py で作った地図）。
## 仕掛けで閉じた所があるので、「仕掛けをすべて開けた地図」（open_maps）でも確かめる。
const Reach = preload("res://tests/helpers/reach.gd")

## 速さ60px/秒、1マス16px → 1秒で3.75マス
const CELLS_PER_SECOND := 60.0 / 16.0

var world: WorldMap
var rules := MovementRules.new()
var maps := {}
var open_maps := {}
var gates := {}  # エリア → 重なる門のつながり（開いた地図だけで使う）

func before_all():
	world = Continent.build()
	for id in world.ids():
		maps[id] = Continent.load_map(world.area(id))[0]
		var m: HeightMap = Continent.load_map(world.area(id))[0]
		for g in world.area(id).gimmicks:
			g.open(m)
		open_maps[id] = m
		gates[id] = Reach.links(world.area(id))

## エリアの中の出発点（たき火があればその南、なければ仕掛けで閉じていない出口）。
func _hub(id: String) -> Vector2i:
	var a := world.area(id)
	var info: Dictionary = Continent.load_map(a)[1]
	if info.has("checkpoint"):
		return info["checkpoint"] + Vector2i(0, 1)
	var m: HeightMap = maps[id]
	for ex in a.exits:
		var c := _mid(id, ex, 1)
		if Reach.reachable(m, rules, c).size() > 40:
			return c
	return _mid(id, a.exits[0], 1)

func _mid(area_id: String, ex: ExitDef, inward: int) -> Vector2i:
	var a := world.area(area_id)
	var cells := ex.cells(a.size())
	return cells[cells.size() / 2] - ex.outward() * inward

func _exit_to(area_id: String, target: String, gated: bool) -> ExitDef:
	for ex in world.area(area_id).exits:
		if ex.target == target and (ex.door_id != "") == gated:
			return ex
	return null

func test_continent_has_no_problems():
	assert_eq(world.problems(), [])

func test_all_areas():
	assert_eq(world.ids().size(), 52)  # 30 ＋ 寄り道（各地方3）・草原と廃城の隠しボス・塔の回廊（2026-11-25 夜）＋霧の谷6（2026-11-26）＋霧見の宿場（2026-11-27）
	for id in ["town", "rocks", "hills", "forest", "mt_5", "gr_5", "cs_5", "lv_5", "tw_4"]:
		assert_not_null(world.area(id), id)
	assert_null(world.area("camp"), "野営地は町に作り替えた")

## 広げすぎない（2026-12-28 に戦うエリアを縦横2割弱広げた。最大は丘陵の 45×48 = 2160）
func test_areas_are_small():
	for id in world.ids():
		var s := world.area(id).size()
		assert_lte(s.x * s.y, 2200, "%s %s" % [id, s])

## 2026-11-26（3回目の直し）：町と休憩所のほかのエリアは、四角でない形（ふちが島の外になっている。gen.py の roughen）
func test_area_shapes_are_not_rectangles():
	for id in world.ids():
		var a := world.area(id)
		if id == "town" or Continent.load_map(a)[1].has("checkpoint"):
			continue
		var m: HeightMap = maps[id]
		var outside := 0
		for y in m.size.y:
			for x in m.size.x:
				if m.is_void(Vector2i(x, y)):
					outside += 1
		assert_gt(outside, m.size.x * m.size.y / 20, "%s 島の外 %d" % [id, outside])

func test_heights_within_0_to_8():
	for id in world.ids():
		var m: HeightMap = maps[id]
		for y in m.size.y:
			for x in m.size.x:
				assert_between(m.get_height(Vector2i(x, y)), 0, 8)

func test_flats_are_small_outside_camp():
	for id in world.ids():
		if world.area(id).open_flat:
			continue
		var m: HeightMap = maps[id]
		var found := false
		for y0 in m.size.y - 11:
			for x0 in m.size.x - 11:
				var h := m.get_height(Vector2i(x0, y0))
				var flat := true
				for y in range(y0, y0 + 12):
					for x in range(x0, x0 + 12):
						if m.get_height(Vector2i(x, y)) != h:
							flat = false
							break
					if not flat:
						break
				found = found or flat
		assert_false(found, id)

func test_every_exit_reachable_both_ways():
	for id in world.ids():
		var a := world.area(id)
		var m: HeightMap = open_maps[id]
		var hub := _hub(id)
		var fwd := Reach.reachable(m, rules, hub, false, gates[id])
		var back := Reach.reachable(m, rules, hub, true, gates[id])
		for ex in a.exits:
			for c in ex.cells(a.size()):
				assert_true(fwd.has(c) and back.has(c), "%s %s" % [id, c])

func test_enemies_and_pickups_reachable():
	for id in world.ids():
		var a := world.area(id)
		var m: HeightMap = open_maps[id]
		var fwd := Reach.reachable(m, rules, _hub(id), false, gates[id])
		for e in a.enemies:
			assert_true(fwd.has(e[0]), "%s enemy %s" % [id, e[0]])
		for p in a.pickups:
			assert_true(fwd.has(p[0]), "%s pickup %s" % [id, p[0]])

func test_no_pocket_without_exit():
	for id in world.ids():
		for m: HeightMap in [maps[id], open_maps[id]]:
			var hub := _hub(id)
			var links: Dictionary = gates[id] if m == open_maps[id] else {}
			var back := Reach.reachable(m, rules, hub, true, links)
			for c in Reach.reachable(m, rules, hub, false, links):
				assert_true(back.has(c), "%s pocket %s" % [id, c])

func test_no_enemy_near_entries():
	for id in world.ids():
		var safe := world.area(id).entry_safe_cells()
		for e in world.area(id).enemies:
			assert_false(safe.has(e[0]), "%s %s" % [id, e[0]])

## 町とたき火のある休憩所のほかのすべてのエリアに敵がいる（ボスの間はボスだけ）。種類は地方ごと、レベルは地方のレベル
func test_enemies_everywhere_but_town():
	for id in world.ids():
		var a := world.area(id)
		if id == "town" or Continent.load_map(a)[1].has("checkpoint"):
			assert_eq(a.enemies.size(), 0, id)
			continue
		if not a.bosses.is_empty():
			continue
		assert_gt(a.enemies.size(), 0, id)
		for e in a.enemies:
			assert_eq(e[3], Loot.region_level(a.region), id)

func test_many_enemy_kinds():
	var kinds := {}
	for id in world.ids():
		for e in world.area(id).enemies:
			kinds[e[2]] = true
	assert_eq(kinds.size(), EnemyKind.Kind.size())

## 拾いものはすべて品物の id。装備は宝箱だけのものがなく、ランク5は落ちていない
func test_pickups_are_known_items_and_no_chest_only_gear():
	var potions := 0
	for id in world.ids():
		for p in world.area(id).pickups:
			assert_true(ItemCatalog.known(p[1]), "%s %s" % [id, p[1]])
			if p[1] == "potion":
				potions += 1
			if ItemCatalog.exists(p[1]):
				assert_lt(ItemCatalog.rank(p[1]), 5, p[1])
				var other := ItemCatalog.sources(p[1]).filter(func(s): return s != "chest")
				assert_gt(other.size(), 0, p[1])
	assert_gt(potions, 1)

func _heavy_ball() -> Vector2i:
	for p in world.area("forest").pickups:
		if p[1] == "ball_heavy":
			return p[0]
	return Vector2i(-1, -1)

## 門を開けた後は、奥の森の台地（重い鉄球）のあたり→町のたき火が30秒以内
func test_gate_is_a_short_way_back():
	var gate := _exit_to("forest", "town", true)
	var town_gate := _exit_to("town", "forest", true)
	assert_true(gate.opens_here)
	assert_false(town_gate.opens_here)
	var r1 := Reach.distance(maps["forest"], rules, _heavy_ball(), _mid("forest", gate, 0))
	var r2 := Reach.distance(maps["town"], rules, _mid("town", town_gate, 1), Continent.START_CELL)
	assert_gt(r1, 0)
	assert_gt(r2, 0)
	assert_lt((r1 + r2) / CELLS_PER_SECOND, 30.0)

func test_town_has_bonfire_shops_and_no_enemies():
	var a := world.area("town")
	var info: Dictionary = Continent.load_map(a)[1]
	assert_true(info.has("checkpoint"))
	assert_eq(a.enemies.size(), 0)
	var shops := a.merchants.map(func(m): return m[1])
	assert_eq(shops, ["tool", "weapon", "smith"])
	assert_eq(info.get("merchants", []).size(), 3)

## 旅の商人は4つの地方と霧の谷の休憩所に1人ずつ
func test_travelling_merchants():
	var shops := {}
	for id in world.ids():
		for m in world.area(id).merchants:
			assert_true(Shop.NAMES.has(m[1]), m[1])
			shops[m[1]] = id
	for r in ["山岳", "草原", "廃城", "溶岩", "霧の谷"]:
		assert_true(shops.has(r), r)
		assert_eq(world.area(shops[r]).region, r)

# ---- 大陸の全体（2026-11-25）

## 出口から入ったとき、そのエリアで歩いて行ける出口（CRACK の仕掛けだけは開けてよい。鉄球は最初から持っている）。
func _exits_from(id: String, cell: Vector2i, use_all: bool) -> Array[ExitDef]:
	var a := world.area(id)
	var m: HeightMap = open_maps[id] if use_all else Continent.load_map(a)[0]
	if not use_all:
		for g in a.gimmicks:
			if g.kind == Gimmick.Kind.CRACK:
				g.open(m)
	var fwd := Reach.reachable(m, rules, cell, false, gates[id] if use_all else {})
	var out: Array[ExitDef] = []
	for ex in a.exits:
		for c in ex.cells(a.size()):
			if fwd.has(c):
				out.append(ex)
				break
	return out

## 町から出口をたどって行けるエリア。門と封印は開けられるものとする。
func _reachable_areas(use_all: bool) -> Dictionary:
	var seen := {"town": true}
	var queue := [["town", Continent.START_CELL]]
	while not queue.is_empty():
		var cur = queue.pop_front()
		for ex in _exits_from(cur[0], cur[1], use_all):
			if seen.has(ex.target):
				continue
			seen[ex.target] = true
			var c: Vector2i = ex.cells(world.area(cur[0]).size())[0]
			queue.append([ex.target, world.arrival(cur[0], ex, c)["cell"]])
	return seen

## 本道：武器の仕掛け（弓・炎・剣）を開けなくても、すべての地方のボスの間まで行ける（好きな順で回れるので）
func test_main_path_reaches_every_boss_without_weapon_gimmicks():
	var seen := _reachable_areas(false)
	for id in ["mt_5", "gr_5", "cs_5", "lv_5", "tw_2", "tw_3", "tw_4", "mv_5"]:
		assert_true(seen.has(id), id)
	for id in ["mt_x", "lv_x", "gr_x", "cs_x"]:
		assert_false(seen.has(id), "隠しボスは仕掛けの先 " + id)
	for id in ["mt_6", "mt_7", "mt_8", "gr_6", "gr_7", "gr_8", "cs_6", "cs_7", "cs_8", "lv_6", "lv_7", "lv_8"]:
		assert_true(seen.has(id), "寄り道のエリアは仕掛けなしで行ける " + id)

func test_every_area_reachable_with_all_gimmicks_open():
	assert_eq(_reachable_areas(true).size(), world.ids().size())

func test_regions_have_bonfire_boss_and_shortcut():
	var fires := {}
	var bosses := {}
	var gates := {}
	for id in world.ids():
		var a := world.area(id)
		var info: Dictionary = Continent.load_map(a)[1]
		if info.has("checkpoint") and a.theme != "town":  # 町（はじまりの町・霧見の宿場）のたき火は数えない
			fires[a.region] = fires.get(a.region, 0) + 1
		bosses[a.region] = bosses.get(a.region, 0) + a.bosses.size()
		for ex in a.exits:
			if ex.door_id != "" and ex.opens_here:
				gates[ex.door_id] = true
	for r in ["山岳", "草原", "廃城", "溶岩", "神秘の塔", "霧の谷"]:
		assert_eq(fires.get(r, 0), 2 if r == "神秘の塔" else 1, r)
		assert_gt(bosses.get(r, 0), 0, r)
	assert_eq(bosses["神秘の塔"], 4, "双子（2体）・闇の騎士・ブライト")
	for d in ["forest_gate", "mt_gate", "gr_gate", "cs_gate", "lv_gate", "mv_gate", RunState.SEAL_DOOR, Story.MIST_DOOR, Story.KEEP_DOOR, "tower_top"]:
		assert_true(gates.has(d), d)
	for d in RunState.BOSS_DOORS:
		assert_true(gates.has(d), d)

## 4つの地方には、地方の印が3つずつ（寄り道のエリアに1つずつ、仕掛けの奥ではない）。隠しボスは1エリアに1体
func test_three_seals_per_region_and_one_hidden_boss_each():
	var seals := {}
	var hidden := {}
	for id in world.ids():
		var a := world.area(id)
		var reach := Reach.reachable(maps[id], rules, _hub(id))
		for p in a.pickups:
			if ItemCatalog.is_key(p[1]):
				seals[p[1]] = seals.get(p[1], 0) + 1
				assert_true(reach.has(p[0]), "%s %s" % [id, p[0]])
		if id.ends_with("_x"):
			assert_eq(a.bosses.size(), 1, id)
			hidden[a.region] = true
	for seal in RunState.BOSS_DOORS.values():
		assert_eq(seals.get(seal, 0), RunState.SEALS_PER_DOOR, seal)
	assert_eq(hidden.size(), 4)

## 2026-11-25 夜（2回目の直し）：たき火のある休憩所はせまい（歩ける所はたき火の広場と出口への道だけ）。敵はいない
func test_bonfire_areas_are_small_and_safe():
	var n := 0
	for id in world.ids():
		var a := world.area(id)
		if a.theme == "town" or not a.bosses.is_empty() or not Continent.load_map(a)[1].has("checkpoint"):
			continue
		n += 1
		assert_eq(a.enemies.size(), 0, id)
		var m: HeightMap = maps[id]
		var walk := 0
		for y in m.size.y:
			for x in m.size.x:
				var c := Vector2i(x, y)
				if not m.is_wall(c) and not m.is_water(c) and not m.is_pit(c):
					walk += 1
		assert_lte(walk, 260, "%s 歩けるマス %d" % [id, walk])  # 各ステージを少し広げたため余裕を持たせる（半分以下は維持）
		assert_lte(walk * 2, m.size.x * m.size.y, "%s 半分より多く歩ける" % id)
	assert_eq(n, 6, "4つの地方と神秘の塔と霧の谷の休憩所")

func test_bonfire_has_room_to_respawn():
	for id in world.ids():
		var info: Dictionary = Continent.load_map(world.area(id))[1]
		if info.has("checkpoint"):
			var m: HeightMap = maps[id]
			var c: Vector2i = info["checkpoint"] + Vector2i(0, 1)
			assert_false(m.is_wall(c) or m.is_water(c) or m.is_pit(c), id)

## 仕掛けは、祠だけの2つのほかは、どの種類も2か所以上で使う（2026-12-29 に、同じ効果の6種類を新しい6種類へ入れかえた）
func test_all_gimmick_kinds_are_used():
	var kinds := {}
	for id in world.ids():
		for g in world.area(id).gimmicks:
			kinds[g.kind] = kinds.get(g.kind, 0) + 1
	assert_eq(kinds.size(), Gimmick.Kind.size() - 2, "見張りの格子と、ふたり同時の板は祠だけ（2026-12-24）")
	for k in kinds:
		assert_gte(kinds[k], 2, Gimmick.Kind.keys()[k])

## 仕掛けの宝は、閉じている間は取れず、開けると取れる（歩いて行けない所・ふさがったマス・prize のマスのどれか）
func test_gimmick_rewards_locked_until_opened():
	var locked := 0
	for id in world.ids():
		var a := world.area(id)
		var closed := Reach.reachable(maps[id], rules, _hub(id))
		var opened := Reach.reachable(open_maps[id], rules, _hub(id), false, gates[id])
		var held := {}
		for g in a.gimmicks:
			held[g.prize] = true
		for p in a.pickups:
			if not closed.has(p[0]) or held.has(p[0]):
				locked += 1
				assert_true(opened.has(p[0]), "%s %s" % [id, p[0]])
	assert_gte(locked, 40)

## 霧の谷（2026-11-26）：沼の小道の南の霧の門の先。村の裏口のすぐ外に対のお守りがあり、裏口をふさぐ霧が晴れる（2026-12-27）
func test_mist_valley():
	var mv := []
	for id in world.ids():
		if world.area(id).region == "霧の谷":
			mv.append(id)
			assert_eq(world.area(id).theme, "mist", id)
	assert_eq(mv.size(), 6)
	assert_not_null(_exit_to("gr_6", "mv_1", true), "沼の小道から霧の門")
	assert_eq(_exit_to("gr_6", "mv_1", true).door_id, Story.MIST_DOOR)
	assert_eq(_exit_to("mv_4", "mv_5", true).door_id, Story.KEEP_DOOR)
	var keep := false
	var reach := Reach.reachable(maps["mv_4"], rules, _hub("mv_4"))
	for p in world.area("mv_4").pickups:
		if p[1] == Story.KEEPSAKE:
			keep = true
			assert_true(reach.has(p[0]), "お守りは取りに行ける")
	assert_true(keep)
	assert_eq(world.area("mv_5").bosses[0][1], "らせん塔の番人")
	for k in [EnemyKind.Kind.WOLF, EnemyKind.Kind.DARK_KNIGHT]:
		var found := false
		for id in mv:
			for e in world.area(id).enemies:
				found = found or e[2] == k
		assert_true(found, EnemyKind.name_of(k))

## 町を出てすぐの丘陵で、高さの強みを地形で教える（2026-11-29、桜井さんの原則 #085）。
## 町の側の入口から近い所にスライムがいて、その横に2段以上高い、歩いて登れるマスがある（上から鉄球を落とせる）。
## スライムは1段しか登れないので、そこへは来られない。
func test_hills_teaches_dropping_from_above():
	var id := "hills"
	var a := world.area(id)
	var m: HeightMap = maps[id]
	var entry := Vector2i(-1, -1)
	for ex in a.exits:
		if ex.target == "town":
			entry = _mid(id, ex, 1)
	assert_ne(entry, Vector2i(-1, -1), "丘陵に町への出口がある")
	var fwd := Reach.reachable(m, rules, entry)
	var found := false
	for e in a.enemies:
		if e[2] != EnemyKind.Kind.WEAK or Vector2(e[0] - entry).length() > 10.0:
			continue
		var lane: Array[Vector2i] = [e[0]]
		for k in range(1, 4):
			for s in [1, -1]:
				var c: Vector2i = e[0] + Vector2i(e[1]) * k * s
				if m.get_height(c) <= m.get_height(e[0]) + 1:
					lane.append(c)
		for c in lane:
			for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var hi: Vector2i = c + d
				if fwd.has(hi) and m.get_height(hi) - m.get_height(c) >= 2:
					found = true
	assert_true(found, "丘陵の町の入口の近くに、高い所から鉄球を落とせるスライム")

## 水・溶岩が地面より高く浮いたり、島の外へ棒状に突き出たり、島の中に1マス穴が開いていないこと。
func test_no_floating_water_or_void_holes():
	for id in world.ids():
		var a := world.area(id)
		var loaded := Continent.load_map(a)
		var m: HeightMap = loaded[0]
		var deco: Dictionary = loaded[1]["deco"]
		for y in m.size.y:
			for x in m.size.x:
				var c := Vector2i(x, y)
				if m.is_void(c):
					var non_void := 0
					for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
						var n: Vector2i = c + d
						if m.in_bounds(n) and not m.is_void(n):
							non_void += 1
					assert_lt(non_void, 4, "%s: 島の内部に穴がある %s" % [id, c])
					continue
				if m.is_pit(c):
					continue
				var h := m.get_height(c)
				if m.is_water(c):
					var card_land := 0
					for dy in [-1, 0, 1]:
						for dx in [-1, 0, 1]:
							if dx == 0 and dy == 0:
								continue
							var n := c + Vector2i(dx, dy)
							var card := absi(dx) + absi(dy) == 1
							if not m.in_bounds(n) or m.is_void(n):
								continue
							if card:
								card_land += 1
							if m.is_pit(n):
								continue
							var nh := m.get_height(n)
							if m.is_water(n):
								if card:
									assert_eq(nh, h, "%s: 水・溶岩の高さが隣でずれている %s->%s" % [id, c, n])
							elif deco.get(n, "") != "bridge":
								assert_gte(nh, h, "%s: 水・溶岩が岸より高く浮いている %s(%d) > %s(%d)" % [id, c, h, n, nh])
					assert_gte(card_land, 2, "%s: 水・溶岩が空中へ突き出ている %s" % [id, c])
				elif deco.get(c, "") == "bridge":
					for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
						var n: Vector2i = c + d
						if m.in_bounds(n) and m.is_water(n):
							assert_lte(m.get_height(n), h, "%s: 水が橋より高い %s" % [id, c])

## 高さを生かした敵の置き方（2026-12-22 の見直し、gen.py の seat_enemies）：撃つ敵の多くは見おろせる所に、
## 歩いて寄る敵の多くは、上から鉄球を落とせる所（2段以上高い足場のそば）にいる。
func test_enemy_seats_use_height():
	var ranged := 0
	var ranged_high := 0
	var walkers := 0
	var under := 0
	for id in world.ids():
		var m: HeightMap = maps[id]
		for e in world.area(id).enemies:
			var c: Vector2i = e[0]
			var low := 0
			var high := 0
			var ledge := false
			for dy in range(-5, 6):
				for dx in range(-5, 6):
					var n := c + Vector2i(dx, dy)
					if not HeightPath.open(m, n, {}):
						continue
					var dh := m.get_height(n) - m.get_height(c)
					low += 1 if dh < 0 else 0
					high += 1 if dh > 0 else 0
					if dh >= 2 and absi(dx) <= 3 and absi(dy) <= 3:
						ledge = true
			if e[2] in [EnemyKind.Kind.SHOOTER, EnemyKind.Kind.LOBBER, EnemyKind.Kind.MAGE]:
				ranged += 1
				ranged_high += 1 if low > high else 0
			elif not EnemyKind.flies(e[2]):
				walkers += 1
				under += 1 if ledge else 0
	assert_gte(ranged_high * 4, ranged * 3, "撃つ敵 %d体のうち、見おろす所に %d体" % [ranged, ranged_high])
	# 敵どうしを広く離すこと（下のテスト）を優先するので、寄る敵は3分の1以上でよい
	assert_gte(under * 3, walkers, "寄る敵 %d体のうち、上から狙える所に %d体" % [walkers, under])

## 拡大後の各ステージでモンスターどうしが近すぎず、連戦になりにくい間隔が保たれていること
func test_enemies_have_comfortable_spacing():
	var nn_sum := 0.0
	var area_count := 0
	for id in world.ids():
		var es := world.area(id).enemies
		if es.size() < 2:
			continue
		area_count += 1
		var area_nn := 0.0
		for i in es.size():
			var a: Vector2i = es[i][0]
			var best := 9999.0
			for j in es.size():
				if i == j:
					continue
				var b: Vector2i = es[j][0]
				var d := Vector2(a - b).length()
				best = minf(best, d)
				if j > i:
					assert_gte(d, 6.0, "%s の敵どうしが近すぎる %s - %s (%.2f)" % [id, a, b, d])
			area_nn += best
		nn_sum += area_nn / es.size()
	assert_gt(area_count, 0)
	assert_gte(nn_sum / area_count, 10.0, "敵の平均最近傍距離は10マス(160px)以上")

## 戦いやすさ（2026-12-28、gen.py の open_arenas）：下から上へは1段でも攻撃できないので、
## 敵のまわり（半径4マス）に、敵と同じ高さで歩いて行ける所が広くあること。
func test_enemies_have_flat_ground_to_fight_on():
	var sum := 0
	var n := 0
	var narrow := 0
	for id in world.ids():
		var m: HeightMap = maps[id]
		for e in world.area(id).enemies:
			var at: Vector2i = e[0]
			var seen := {at: true}
			var todo: Array[Vector2i] = [at]
			while not todo.is_empty():
				var c: Vector2i = todo.pop_back()
				for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
					var k: Vector2i = c + d
					if not seen.has(k) and Vector2(k - at).length() <= 4.0 and HeightPath.open(m, k, {}) and m.get_height(k) == m.get_height(at):
						seen[k] = true
						todo.append(k)
			sum += seen.size()
			n += 1
			narrow += 1 if seen.size() < 12 else 0
	assert_gte(float(sum) / n, 28.0, "敵と同じ高さで戦えるマスの平均（全部で49マス）")
	assert_lte(narrow, 4, "せまい所にいる敵")

## 町・宿場・休憩所は、家や門や場面の立ち位置が決まっているので、大きさを変えない（2026-12-28）
func test_places_without_fights_keep_their_size():
	var want := {"town": Vector2i(37, 31), "gr_t": Vector2i(32, 22), "mt_2": Vector2i(26, 24), "gr_2": Vector2i(25, 25),
		"cs_2": Vector2i(24, 25), "lv_2": Vector2i(24, 24), "mv_2": Vector2i(25, 26), "tw_1": Vector2i(32, 28)}
	for id in want:
		assert_eq(world.area(id).size(), want[id], id)
