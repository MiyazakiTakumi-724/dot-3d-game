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
	var tex := s._atlas
	s.set_model(m)
	assert_same(s._atlas, tex)
	s.white_flash = 0.8
	assert_not_null(s.material)
	s.white_flash = 0.0
	assert_null(s.material)

## ---- 体や影が、手前のマスの地面に塗りつぶされない（2026-12-26、ユーザーの指摘） ----

## 足元の輪切りが front px 前（+y）へのびた、しっぽのある体。
func _tailed(front: int) -> VoxelModel:
	var g := VoxelGrid.new(Vector3i(8, front * 2, 12))
	g.box(Vector3(3.5, front * 1.5 - 1.0, 1.0), Vector3(3.0, front * 0.5 - 1.0, 1.0), Color.GREEN)
	g.box(Vector3(3.5, front * 1.0, 6.0), Vector3(3.0, 3.0, 5.0), Color.GREEN)
	return g.model()

func _body(cam: StackCamera, m: HeightMap, model: VoxelModel, cell: Vector2i) -> StackSprite:
	var s: StackSprite = autofree(StackSprite.new())
	s.camera = cam
	s.sort_by_cell = true
	s.sort_map = m
	s.draw_bias = 1
	s.base_height = m.get_height(cell)
	s.world_pos = HeightMap.cell_center(cell)
	s.set_model(model)
	return s

func test_reach_follows_the_shape():
	var r := _tailed(28).reach()
	var front: float = r[VoxelModel.REACH_DIRS / 4]
	var side: float = r[0]
	assert_gt(front, 20.0, "しっぽののびた向きは長い")
	assert_lt(side, 8.0, "横は短い")

func test_tail_draws_after_the_ground_in_front():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	var s := _body(cam, m, _tailed(28), Vector2i(2, 2))
	s.refresh()
	assert_almost_eq(float(s._sort_band) / StackSprite.Z_PER_PX, floorf(cam.depth_key(HeightMap.cell_center(Vector2i(2, 4)))), 0.01, "2マス先の地面より後に描く")
	assert_true(s.raised)
	s._drawn_rot = PI  # うしろを向けば、しっぽは奥にある
	s.refresh()
	assert_almost_eq(float(s._sort_band) / StackSprite.Z_PER_PX, floorf(cam.depth_key(HeightMap.cell_center(Vector2i(2, 2)))), 0.01)

func test_tail_hangs_over_a_cliff_edge():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	for x in 6:
		for y in 3:
			m.set_height(Vector2i(x, y), 1)
	var s := _body(cam, m, _tailed(28), Vector2i(2, 2))
	s.refresh()
	assert_gt(s._sort_band, floori(cam.depth_key(HeightMap.cell_center(Vector2i(2, 3)))) * StackSprite.Z_PER_PX - 1, "崖の下の地面に、しっぽが消えない")

## 手前の高い段は、体を隠す。体が手前の低い地面より後に描かれても、段だけは体の上に描き直す。
func test_high_step_in_front_still_hides_the_body():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	m.set_height(Vector2i(3, 3), 3)
	var root: Node2D = add_child_autofree(Node2D.new())
	cam.focus = HeightMap.cell_center(Vector2i(2, 2))
	Terrain.build(m, cam, root, {"theme": "grass"})
	for n in root.get_children():
		n.refresh()
	var s := _body(cam, m, _tailed(28), Vector2i(2, 2))
	s.world_pos += Vector2(4, 0)
	s.refresh()
	var found := OverlapSorter.fronts(s, cam).map(func(f): return HeightMap.world_to_cell(f[0].world_pos))
	assert_has(found, Vector2i(3, 3), "手前の高い段は描き直す")
	assert_does_not_have(found, Vector2i(2, 3), "平らな地面は描き直さない")
	assert_does_not_have(found, Vector2i(3, 1), "うしろの段は描き直さない")

func test_shadow_is_painted_by_the_ground():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	var root: Node2D = add_child_autofree(Node2D.new())
	cam.focus = HeightMap.cell_center(Vector2i(2, 2))
	Terrain.build(m, cam, root, {"theme": "grass"})
	var s := _body(cam, m, _tailed(28), Vector2i(2, 2))
	s.shadow_radius = 16.0
	add_child(s)
	s.refresh()
	assert_false(s.ground_shadow, "地面に渡す係がいない所では、自分で描く")
	var keep: Object = GroundShadows.painter
	GroundShadows.painter = self
	s.refresh()
	assert_true(s.ground_shadow)
	GroundShadows.flush(cam, [m])
	var mat: ShaderMaterial = m.get_meta("shade")
	assert_eq(mat.get_shader_parameter("caster_n"), 1)
	var e: Vector4 = mat.get_shader_parameter("casters")[0]
	assert_almost_eq(e.x, 2.5, 0.01)
	assert_almost_eq(e.z, 1.0, 0.01, "半径はマスで渡す")
	assert_almost_eq(fposmod(e.w, 1.0), s.shadow_alpha, 0.01)
	s.force_hidden = true
	s.refresh()
	GroundShadows.flush(cam, [m])
	assert_eq(mat.get_shader_parameter("caster_n"), 0, "見えないものの影は残らない")
	GroundShadows.painter = keep

## 攻撃が落ちる所の輪は手前のマスまで切れずに描き、輪の中に立つ人は、奥にいても輪の上に描く。
func test_people_stand_on_top_of_flat_marks():
	var cam: StackCamera = autofree(StackCamera.new())
	var m := _flat_map()
	var mark := _body(cam, m, Props.warn_mark(20.0, 2), Vector2i(2, 3))
	mark.voxel_scale = Props.VOXEL_SCALE
	mark.refresh()
	assert_true(mark.is_flat_mark())
	assert_true(mark.raised, "手前のマスに切られない")
	var man := _body(cam, m, _tailed(8), Vector2i(2, 2))
	man.refresh()
	assert_false(man.is_flat_mark())
	OverlapSorter._stand_on_marks([man], [mark])
	assert_gt(man.z_index, mark.z_index)
