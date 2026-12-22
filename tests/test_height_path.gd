extends GutTest
## 高さを考えた道さがし（2026-12-22 の見直し）：敵が段を回りこんで、高い所の主人公の所まで来る。

## 左が地面（0）、右の x>=5 が3段の台地。台地へは一番下の行（y=6）の階段（x=3 が1段、x=4 が2段）からだけ登れる。
func _plateau() -> HeightMap:
	var m := HeightMap.new(Vector2i(10, 8))
	for y in 8:
		for x in range(5, 10):
			m.set_height(Vector2i(x, y), 3)
	m.set_height(Vector2i(3, 6), 1)
	m.set_height(Vector2i(4, 6), 2)
	return m

func test_path_goes_round_by_the_steps() -> void:
	var m := _plateau()
	var path := HeightPath.find(m, Vector2i(3, 1), Vector2i(6, 1), 1, 1)
	assert_false(path.is_empty())
	assert_true(Vector2i(4, 6) in path, "階段を通る")
	assert_eq(path[-1], Vector2i(6, 1))
	var h := 0
	for c in path:
		assert_true(m.get_height(c) - h <= 1, "1段ずつ登る")
		h = m.get_height(c)

func test_no_path_when_the_steps_are_closed() -> void:
	var m := _plateau()
	m.set_wall(Vector2i(4, 6), true)
	assert_true(HeightPath.find(m, Vector2i(3, 1), Vector2i(6, 1), 1, 1).is_empty())
	assert_true(HeightPath.find(_plateau(), Vector2i(3, 1), Vector2i(6, 1), 1, 1, {Vector2i(4, 6): true}).is_empty(), "入らないマスは通らない")

func test_drop_is_wider_than_climb() -> void:
	var m := _plateau()
	assert_gt(HeightPath.find(m, Vector2i(6, 1), Vector2i(3, 1), 1, 1).size(), 3, "1段ずつなら階段まで回る")
	assert_eq(HeightPath.find(m, Vector2i(6, 1), Vector2i(3, 1), 1, 3).size(), 3, "3段飛び降りられるなら、まっすぐ")

func test_long_way_round_is_given_up() -> void:
	assert_true(HeightPath.find(_plateau(), Vector2i(3, 1), Vector2i(6, 1), 1, 1, {}, 6).is_empty())

func test_straight_line_checks_steps_and_walls() -> void:
	var m := _plateau()
	assert_true(HeightPath.straight(m, HeightMap.cell_center(Vector2i(0, 0)), HeightMap.cell_center(Vector2i(4, 4)), 1))
	assert_false(HeightPath.straight(m, HeightMap.cell_center(Vector2i(3, 1)), HeightMap.cell_center(Vector2i(6, 1)), 1))
	m.set_wall(Vector2i(2, 2), true)
	assert_false(HeightPath.straight(m, HeightMap.cell_center(Vector2i(0, 2)), HeightMap.cell_center(Vector2i(4, 2)), 1))

func test_high_ground_for_shooters() -> void:
	var m := _plateau()
	var target := HeightMap.cell_center(Vector2i(8, 1))
	var path := HeightPath.find_high_ground(m, Vector2i(2, 5), target, 3, 32.0, 120.0, 1, 1)
	assert_false(path.is_empty())
	assert_eq(m.get_height(path[-1]), 3, "主人公と同じ高さまで登る")
	assert_gte(HeightMap.cell_center(path[-1]).distance_to(target), 32.0, "近づきすぎない")

# ---------------------------------------------------------------- 敵の歩き

func _chase_for(w: EnemyWalker, cell: Vector2i, h: int, seconds: float) -> void:
	for i in int(seconds * 60.0):
		w.chase(HeightMap.cell_center(cell), h)
		w.step(1.0 / 60.0)

func test_walker_takes_back_the_high_ground() -> void:
	var m := _plateau()
	var w := EnemyWalker.new(m, Vector2i(3, 1), Vector2.RIGHT, 20, 1)
	w.chase_range = 200.0
	_chase_for(w, Vector2i(6, 1), 3, 14.0)
	assert_eq(w.height, 3, "階段を回って台地へ上がる")
	assert_lt(w.pos.distance_to(HeightMap.cell_center(Vector2i(6, 1))), 24.0)

func test_walker_jumps_down_after_the_player() -> void:
	var m := HeightMap.new(Vector2i(8, 3))
	for x in 3:
		for y in 3:
			m.set_height(Vector2i(x, y), 2)
	var w := EnemyWalker.new(m, Vector2i(1, 1), Vector2.RIGHT, 20, 1)
	w.chase_range = 200.0
	_chase_for(w, Vector2i(6, 1), 0, 5.0)
	assert_eq(w.height, 0, "2段までなら追って飛び降りる")

func test_walker_goes_round_a_wall() -> void:
	var m := HeightMap.new(Vector2i(8, 6))
	for y in 5:
		m.set_wall(Vector2i(4, y), true)
	var w := EnemyWalker.new(m, Vector2i(2, 1), Vector2.RIGHT, 20, 1)
	w.chase_range = 200.0
	_chase_for(w, Vector2i(6, 1), 0, 10.0)
	assert_gt(w.pos.x, 5.0 * 16.0, "壁を回りこむ")

func test_walker_patrols_on_its_level_when_not_chasing() -> void:
	var m := HeightMap.new(Vector2i(8, 3))
	for x in 3:
		for y in 3:
			m.set_height(Vector2i(x, y), 2)
	var w := EnemyWalker.new(m, Vector2i(1, 1), Vector2.RIGHT, 20, 1)
	for i in 600:
		w.step(1.0 / 60.0)
	assert_eq(w.height, 2, "ふだんは飛び降りない")

func test_flat_only_walker_does_not_go_round() -> void:
	var w := EnemyWalker.new(_plateau(), Vector2i(3, 1), Vector2.UP, 20, 0)
	w.chase_range = 200.0
	_chase_for(w, Vector2i(6, 1), 3, 3.0)
	assert_eq(w.height, 0, "登れない敵（巨人）は、その高さのまま")
