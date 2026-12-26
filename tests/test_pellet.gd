extends GutTest
## まっすぐ飛ぶ魔法の弾：高い所から低い所へは、高さのずれで外れない（2026-12-26 ユーザーの決定）

func _cliff(top: int, cells: int) -> HeightMap:
	var map := HeightMap.new(Vector2i(16, 3))
	for x in cells:
		map.set_height(Vector2i(x, 1), top)
	return map

func _fly(p: Pellet, map: HeightMap, target: Vector2, h: int) -> bool:
	for i in 200:
		p.step(0.01, map)
		if p.hits_body(target, h):
			return true
		if not p.alive:
			return false
	return false

func test_passes_the_lip_of_its_own_plateau():
	var map := _cliff(4, 4)
	var t := HeightMap.cell_center(Vector2i(7, 1))
	var p := Pellet.new()
	p.aim(HeightMap.cell_center(Vector2i(0, 1)), 37.0, t, 4.0)
	assert_true(_fly(p, map, t, 0))

func test_hits_a_lower_body_under_its_path():
	var map := _cliff(4, 1)
	var p := Pellet.new()
	p.aim(HeightMap.cell_center(Vector2i(0, 1)), 37.0, HeightMap.cell_center(Vector2i(10, 1)), 4.0)
	assert_true(_fly(p, map, HeightMap.cell_center(Vector2i(3, 1)), 0), "手前の低い敵の頭の上を通りすぎない")

func test_still_bursts_on_the_aimed_ground():
	var map := _cliff(4, 1)
	var t := HeightMap.cell_center(Vector2i(6, 1))
	var p := Pellet.new()
	p.aim(HeightMap.cell_center(Vector2i(0, 1)), 37.0, t, 0.0)
	for i in 200:
		p.step(0.01, map)
	assert_false(p.alive)
	assert_lt(p.pos.distance_to(t), 8.0, "狙った地面で止まる")

func test_stops_at_ground_higher_than_the_shooter():
	var map := _cliff(2, 1)
	map.set_height(Vector2i(3, 1), 5)
	var t := HeightMap.cell_center(Vector2i(7, 1))
	var p := Pellet.new()
	p.aim(HeightMap.cell_center(Vector2i(0, 1)), 21.0, t, 4.0)
	assert_false(_fly(p, map, t, 0))

func test_same_level_still_needs_the_body():
	var p := Pellet.new()
	p.aim(Vector2(8, 8), 5.0, Vector2(9, 8), 40.0)
	p.pos = Vector2(8, 8)
	p.z = 40.0
	assert_false(p.hits_body(Vector2(8, 8), 0))
