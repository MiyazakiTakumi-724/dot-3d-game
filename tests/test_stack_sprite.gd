extends GutTest

func test_unit_in_back_half_of_cell_draws_after_its_tile():
	var cam: StackCamera = autofree(StackCamera.new())
	var tile: StackSprite = autofree(StackSprite.new())
	tile.camera = cam
	tile.world_pos = HeightMap.cell_center(Vector2i(2, 2))
	var unit: StackSprite = autofree(StackSprite.new())
	unit.camera = cam
	unit.sort_by_cell = true
	unit.draw_bias = 2
	unit.world_pos = Vector2(40, 33)  # (2,2) の奥側
	tile._process(0.0)
	unit._process(0.0)
	assert_gt(unit.z_index, tile.z_index)

func test_far_offscreen_sprite_is_hidden():
	var cam: StackCamera = autofree(StackCamera.new())
	var s: StackSprite = autofree(StackSprite.new())
	s.camera = cam
	s.world_pos = Vector2(600, 0)
	s.refresh()
	assert_false(s.visible)

func test_onscreen_sprite_is_visible_again():
	var cam: StackCamera = autofree(StackCamera.new())
	var s: StackSprite = autofree(StackSprite.new())
	s.camera = cam
	s.world_pos = Vector2(600, 0)
	s.refresh()
	cam.focus = Vector2(600, 0)
	s.refresh()
	assert_true(s.visible)

func test_hidden_sprite_stays_hidden_on_screen():
	var cam: StackCamera = autofree(StackCamera.new())
	var s: StackSprite = autofree(StackSprite.new())
	s.camera = cam
	s.force_hidden = true
	s.refresh()
	assert_false(s.visible)

## 動かない絵は、カメラを回したときだけ描き直す（動くものは always_redraw で毎回）
func test_static_sprite_redraws_only_on_turn():
	var cam: StackCamera = autofree(StackCamera.new())
	var s: StackSprite = autofree(StackSprite.new())
	s.camera = cam
	assert_true(s.needs_redraw())
	s._drawn_angle = cam.angle  # 描いた（_draw は描画中にしか呼べないので、記録だけまねる）
	assert_false(s.needs_redraw())
	cam.focus = Vector2(30, 0)
	assert_false(s.needs_redraw())
	cam.angle = 0.3
	assert_true(s.needs_redraw())
	s._drawn_angle = cam.angle
	s.always_redraw = true
	assert_true(s.needs_redraw())

## 動くものの描く順番：足元の円（半径 r）がかかるマスのうち、自分以下の高さのマスより後に描く。
## マスの手前のふちに立ったとき、手前のマスの地面がキャラにかぶらないように（ユーザーの指摘 2026-11-24）。
func _flat_map() -> HeightMap:
	return HeightMap.new(Vector2i(6, 6))

func test_sort_depth_center_of_cell_uses_own_cell():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	var c := HeightMap.cell_center(Vector2i(2, 2))
	assert_almost_eq(StackSprite.sort_depth(cam, m, c, 0, 5.0), cam.depth_key(c), 0.001)

func test_sort_depth_near_front_edge_uses_front_cell():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	var p := HeightMap.cell_center(Vector2i(2, 2)) + Vector2(0, 6)
	var front := HeightMap.cell_center(Vector2i(2, 3))
	assert_almost_eq(StackSprite.sort_depth(cam, m, p, 0, 5.0), cam.depth_key(front), 0.001)

func test_sort_depth_ignores_higher_front_cell():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	m.set_height(Vector2i(2, 3), 1)
	var own := HeightMap.cell_center(Vector2i(2, 2))
	assert_almost_eq(StackSprite.sort_depth(cam, m, own + Vector2(0, 6), 0, 5.0), cam.depth_key(own), 0.001)

func test_sort_depth_ignores_wall_front_cell():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	m.set_wall(Vector2i(2, 3), true)
	var own := HeightMap.cell_center(Vector2i(2, 2))
	assert_almost_eq(StackSprite.sort_depth(cam, m, own + Vector2(0, 6), 0, 5.0), cam.depth_key(own), 0.001)

func test_unit_at_front_edge_draws_after_front_tile():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	var tile: StackSprite = autofree(StackSprite.new())
	tile.camera = cam
	tile.world_pos = HeightMap.cell_center(Vector2i(2, 3))
	var unit: StackSprite = autofree(StackSprite.new())
	unit.camera = cam
	unit.sort_by_cell = true
	unit.sort_map = m
	unit.draw_bias = 2
	unit.world_pos = HeightMap.cell_center(Vector2i(2, 2)) + Vector2(0, 7)
	tile.refresh()
	unit.refresh()
	assert_gt(unit.z_index, tile.z_index)

## 低いマスは数えない。崖の上の鉄球が、下の地面に立つプレイヤーより後に描かれないように（ユーザーの指摘 2026-11-24）。
func test_sort_depth_ignores_lower_front_cell():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	m.set_height(Vector2i(2, 2), 2)
	var own := HeightMap.cell_center(Vector2i(2, 2))
	assert_almost_eq(StackSprite.sort_depth(cam, m, own + Vector2(0, 6), 2, 5.0), cam.depth_key(own), 0.001)

func test_ball_on_ledge_draws_before_player_below():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	m.set_height(Vector2i(2, 2), 2)
	var ball: StackSprite = autofree(StackSprite.new())
	ball.camera = cam
	ball.sort_by_cell = true
	ball.sort_map = m
	ball.draw_bias = 3
	ball.base_height = 2
	ball.world_pos = HeightMap.cell_center(Vector2i(2, 2)) + Vector2(0, 6)  # 崖のふち
	var unit: StackSprite = autofree(StackSprite.new())
	unit.camera = cam
	unit.sort_by_cell = true
	unit.sort_map = m
	unit.draw_bias = 2
	unit.world_pos = HeightMap.cell_center(Vector2i(2, 3)) + Vector2(0, -6)  # すぐ下の地面
	ball.refresh()
	unit.refresh()
	assert_lt(ball.z_index, unit.z_index)

## 村人がマスの真ん中に立ち、主人公が奥のマスの手前のふちに立つと、足元がかかる手前のマスで奥行きを決めるので
## 主人公が上に描かれていた（ユーザーの指摘 2026-11-30）。order_overlaps が本当の足元の奥行きでそろえる。
func _unit(cam: StackCamera, m: HeightMap, pos: Vector2, bias: int) -> StackSprite:
	var s: StackSprite = autofree(StackSprite.new())
	s.camera = cam
	s.sort_by_cell = true
	s.sort_map = m
	s.draw_bias = bias
	s.world_pos = pos
	s.refresh()
	return s

func _villager_map() -> HeightMap:
	var m := _flat_map()
	m.set_blocker(Vector2i(3, 3), HeightMap.Blocker.NPC)
	return m

func test_villager_in_front_draws_over_hero_at_back_edge():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _villager_map()
	var hero := _unit(cam, m, HeightMap.cell_center(Vector2i(2, 2)) + Vector2(4, 7), 2)
	var villager := _unit(cam, m, HeightMap.cell_center(Vector2i(3, 3)), 1)
	StackSprite.order_overlaps([hero, villager])
	assert_gt(villager.z_index, hero.z_index)

## カメラを回すと、主人公の足元がかかる左のマスの方が、村人のマスより手前になることがある。
func test_villager_in_front_draws_over_hero_with_turned_camera():
	for angle in [0.3, 0.6, -0.4, 1.2]:
		var cam: StackCamera = autofree(StackCamera.new())
		cam.angle = angle
		var m := _villager_map()
		var hero := _unit(cam, m, HeightMap.cell_center(Vector2i(2, 2)) + Vector2(4, 7), 2)
		var villager := _unit(cam, m, HeightMap.cell_center(Vector2i(3, 3)), 1)
		if cam.depth_key(villager.world_pos) <= cam.depth_key(hero.world_pos):
			continue
		StackSprite.order_overlaps([villager, hero])
		assert_gt(villager.z_index, hero.z_index, "angle %s" % angle)

func test_hero_in_front_of_villager_still_draws_over():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _villager_map()
	var hero := _unit(cam, m, HeightMap.cell_center(Vector2i(3, 4)), 2)
	var villager := _unit(cam, m, HeightMap.cell_center(Vector2i(3, 3)), 1)
	StackSprite.order_overlaps([hero, villager])
	assert_gt(hero.z_index, villager.z_index)

func test_order_overlaps_leaves_far_apart_sprites():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	var hero := _unit(cam, m, HeightMap.cell_center(Vector2i(1, 1)), 2)
	var enemy := _unit(cam, m, HeightMap.cell_center(Vector2i(4, 4)), 1)
	var hz := hero.z_index
	var ez := enemy.z_index
	StackSprite.order_overlaps([hero, enemy])
	assert_eq(hero.z_index, hz)
	assert_eq(enemy.z_index, ez)

func test_large_sprite_draws_over_adjacent_ground_and_tallgrass_all_angles():
	var m := HeightMap.new(Vector2i(7, 7))
	var deco := {"theme": "grass"}
	for y in 7:
		for x in 7:
			var c := Vector2i(x, y)
			m.set_height(c, 2)
			deco[c] = "tallgrass"
	var cam: StackCamera = autofree(StackCamera.new())
	var root: Node2D = autofree(Node2D.new())
	Terrain.build(m, cam, root, deco)
	var center := Vector2i(3, 3)
	var serpent := _unit(cam, m, HeightMap.cell_center(center), 2)
	serpent.base_height = 2
	serpent.sort_radius = 22.0
	var cells_map: Dictionary = root.get_meta("cells")
	for step in 8:
		cam.angle = step * TAU / 8.0
		cam.focus = serpent.world_pos
		serpent.refresh()
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var c := center + Vector2i(dx, dy)
				var nodes: Array = cells_map[c]
				for n in nodes:
					var s := n as StackSprite
					s.refresh()
					assert_gt(serpent.z_index, s.z_index, "angle=%s cell=%s" % [cam.angle, c])

## フラッシュ終了時にシェーダーマテリアルを外し、同一モデル再設定はスキップして配列を共有維持する
func test_flash_clears_material_and_set_model_is_idempotent():
	var s: StackSprite = autofree(StackSprite.new())
	var m := VoxelModel.new()
	m.size = Vector3i(4, 4, 4)
	m.set_voxel(Vector3i(1, 1, 1), Color.RED)
	s.set_model(m)
	var layers := s._layers
	s.set_model(m)
	assert_same(s._layers, layers)
	s.white_flash = 0.8
	assert_not_null(s.material)
	s.white_flash = 0.0
	assert_null(s.material)
