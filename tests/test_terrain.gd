extends GutTest

func test_parse_symbols():
	var layout := ["C1_", "#DG"]
	var m := HeightMap.new(Vector2i(3, 2))
	var info := Terrain.parse(layout, m)
	assert_eq(info["checkpoint"], Vector2i(0, 0))
	assert_eq(info["goal"], Vector2i(2, 1))
	assert_eq(info["doors"], [Vector2i(1, 1)])
	assert_eq(m.get_height(Vector2i(1, 0)), 1)
	assert_true(m.is_pit(Vector2i(2, 0)))
	assert_true(m.is_wall(Vector2i(0, 1)))
	assert_eq(m.get_blocker(Vector2i(1, 1)), HeightMap.Blocker.DOOR)

func test_parse_without_markers():
	var m := HeightMap.new(Vector2i(2, 1))
	var info := Terrain.parse(["01"], m)
	assert_false(info.has("checkpoint"))
	assert_false(info.has("goal"))
	assert_eq(info["doors"], [])

func test_parse_outdoor_symbols():
	var m := HeightMap.new(Vector2i(4, 1))
	var info := Terrain.parse(["RT~="], m)
	assert_true(m.is_wall(Vector2i(0, 0)))
	assert_true(m.is_wall(Vector2i(1, 0)))
	assert_true(m.is_water(Vector2i(2, 0)))
	assert_false(m.is_wall(Vector2i(3, 0)))
	assert_false(m.is_water(Vector2i(3, 0)))
	assert_eq(m.get_height(Vector2i(3, 0)), 0)
	assert_eq(info["deco"], {Vector2i(0, 0): "rock", Vector2i(1, 0): "tree", Vector2i(3, 0): "bridge"})

## 2層の地図：高さの層（. は島の外）と、物の層
func test_parse_layers():
	var heights := [".122", "0011"]
	var objects := [".T~=", "C_BG"]
	var m := HeightMap.new(Vector2i(4, 2))
	var info := Terrain.parse_layers(heights, objects, m)
	assert_true(m.is_void(Vector2i(0, 0)))
	assert_eq(m.get_height(Vector2i(1, 0)), 1)
	assert_true(m.is_wall(Vector2i(1, 0)))
	assert_true(m.is_water(Vector2i(2, 0)))
	assert_eq(m.get_height(Vector2i(2, 0)), 2)
	assert_false(m.is_wall(Vector2i(3, 0)))
	assert_eq(info["checkpoint"], Vector2i(0, 1))
	assert_true(m.is_pit(Vector2i(1, 1)))
	assert_true(m.is_wall(Vector2i(2, 1)))
	assert_eq(info["goal"], Vector2i(3, 1))
	assert_eq(m.get_height(Vector2i(3, 1)), 1)  # ゴールも高さの層の高さになる
	assert_eq(info["deco"], {Vector2i(1, 0): "tree", Vector2i(3, 0): "bridge", Vector2i(2, 1): "bush"})

func test_parse_layers_other_objects():
	var m := HeightMap.new(Vector2i(4, 1))
	var info := Terrain.parse_layers(["0000"], ["PRFD"], m)
	assert_true(m.is_wall(Vector2i(0, 0)))
	assert_true(m.is_wall(Vector2i(1, 0)))
	assert_false(m.is_wall(Vector2i(2, 0)))  # 花は歩ける
	assert_eq(info["doors"], [Vector2i(3, 0)])
	assert_eq(info["deco"], {Vector2i(0, 0): "pine", Vector2i(1, 0): "rock", Vector2i(2, 0): "flower"})

func _flat(h: int) -> HeightMap:
	var m := HeightMap.new(Vector2i(5, 5))
	for y in 5:
		for x in 5:
			m.set_height(Vector2i(x, y), h)
	return m

## 周りが同じ高さなら、上の面だけ描く（側面は見えない）
func test_column_bottom_flat_is_top_only():
	assert_eq(Terrain.column_bottom(_flat(2), Vector2i(2, 2)), 2)

## 隣（斜めも）が低いと、その高さまで側面を描く
func test_column_bottom_next_to_lower():
	var m := _flat(3)
	m.set_height(Vector2i(3, 3), 1)
	assert_eq(Terrain.column_bottom(m, Vector2i(2, 2)), 1)

## 島のふちでは、断面が0より下へ伸びる
func test_column_bottom_at_island_edge_goes_down():
	var m := _flat(2)
	m.set_void(Vector2i(2, 1), true)
	var b := Terrain.column_bottom(m, Vector2i(2, 2))
	assert_lt(b, 0)
	assert_eq(b, -Terrain.foundation_levels(Vector2i(2, 2)))

## 隣が水なら、水面が低い分だけ岸を描く
func test_column_bottom_next_to_water():
	var m := _flat(2)
	m.set_water(Vector2i(2, 3), true)
	assert_eq(Terrain.column_bottom(m, Vector2i(2, 2)), 1)

## 奈落の隣は、裂け目の底まで描く
func test_column_bottom_next_to_pit():
	var m := _flat(1)
	m.set_pit(Vector2i(2, 3), true)
	assert_lt(Terrain.column_bottom(m, Vector2i(2, 2)), 0)

func test_lower_sides_bits():
	var m := HeightMap.new(Vector2i(3, 3))
	m.set_height(Vector2i(1, 1), 2)
	m.set_height(Vector2i(1, 0), 2)
	assert_eq(Terrain.lower_sides(m, Vector2i(1, 1)), 2 | 4 | 8)

func test_lower_sides_counts_map_edge():
	var m := HeightMap.new(Vector2i(3, 3))
	assert_eq(Terrain.lower_sides(m, Vector2i(0, 1)), 8)

func test_top_color_brighter_when_higher():
	assert_gt(Terrain.top_color(5).v, Terrain.top_color(1).v)
	assert_gt(Terrain.top_color(8).v, Terrain.top_color(7).v)

## 段のふちの明るい線は、モデルを増やさずにスプライトが描く（モデルの数を抑えて、エリアに入るときに待たせないため）
func test_build_sets_rim_sides_on_ground_sprites():
	var m := HeightMap.new(Vector2i(3, 3))
	m.set_height(Vector2i(1, 1), 2)
	var cam := StackCamera.new()
	var root := Node2D.new()
	Terrain.build(m, cam, root)
	var found := false
	for c in root.get_children():
		var s: StackSprite = c
		if HeightMap.world_to_cell(s.world_pos) == Vector2i(1, 1):
			assert_eq(s.rim_sides, 1 | 2 | 4 | 8)
			assert_eq(s.rim_layer, (2 - s.base_height) * StackSprite.LEVEL_PX)
			found = true
	assert_true(found)
	root.free()
	cam.free()

func test_model_keys_match_build_and_warm():
	var m := HeightMap.new(Vector2i(4, 4))
	m.set_height(Vector2i(1, 1), 3)
	var keys := Terrain.model_keys(m, {})
	assert_gt(keys.size(), 0)
	for k in keys:
		assert_false(k.contains("/15"), "rim must not be in the key: " + k)
	Terrain.warm(keys, 1000.0)
	for k in keys:
		assert_true(Terrain.is_cached(k), k)

func test_side_has_level_bands():
	# 1段ごとに暗い帯が入る：高さの境目の輪切りは、その1つ上より暗い
	var m := Terrain.ground_model(4, 4, 2, false, 0)
	assert_lt(m.get_voxel(Vector3i(0, 0, 8)).v, m.get_voxel(Vector3i(0, 0, 9)).v)

## 木や岩（歩けないマスの上の物）は、同じ奥行きならキャラや鉄球より後に描く。
## 手前のマスの奥側に立ったキャラが、木の前に出て見えないように。
func test_decorations_draw_after_units_at_same_depth():
	assert_gt(Terrain.DECO_BIAS, 3)  # プレイヤー 2・鉄球 3 より大きい

## 地形も主人公と同じ細かさ（1マス32×32の輪切り、ボクセル1つが本当の画面の1px）。輪切りの間はゲームの座標の1pxのままで、描く枚数は増やさない
func test_terrain_is_fine_but_keeps_layer_count():
	var m := Terrain.ground_model(2, 2, 0)
	assert_eq(m.size.x, 16 * Terrain.FINE)
	assert_eq(m.size.y, 16 * Terrain.FINE)
	assert_eq(m.size.z, 2 * StackSprite.LEVEL_PX + 1)  # 柱だけ（草むらは線で描く。2026-11-26）
	assert_eq(Terrain.ground_model(2, 2, 0, true).size.z, 2 * StackSprite.LEVEL_PX + 1 + 2, "花のマスは花の2枚")
	var map := HeightMap.new(Vector2i(3, 3))
	map.set_height(Vector2i(1, 1), 1)
	var cam := StackCamera.new()
	var root := Node2D.new()
	Terrain.build(map, cam, root)
	for c in root.get_children():
		var s: StackSprite = c
		assert_eq(s.voxel_scale, 1.0 / Terrain.FINE)
		assert_eq(s.layer_step(), 1.0)
	root.free()
	cam.free()

## 側面は向きで影が付く：光から遠い北の面は、正面の南の面より暗い
func test_cliff_sides_shaded_by_direction():
	var m := Terrain.ground_model(3, 3, 0)
	var n := m.size.x
	var south := m.get_voxel(Vector3i(n / 2, n - 1, 12))
	var north := m.get_voxel(Vector3i(n / 2, 0, 12))
	assert_lt(north.v, south.v)

## 同じ高さ以上の隣との境目だけ重ね幅を付けて、回転時の1px隙間を防ぐ
func test_interior_ground_tiles_bleed_only_toward_non_lower_neighbors():
	var m := _flat(2)
	assert_eq(Terrain.bleed_sides(m, Vector2i(2, 2)), 15)  # 4方向すべて同じ高さ
	assert_eq(Terrain.bleed_sides(m, Vector2i(0, 0)), 6)  # 東2＋南4（マップ外へは広げない）
	m.set_height(Vector2i(2, 3), 1)
	assert_eq(Terrain.bleed_sides(m, Vector2i(2, 2)) & 4, 0, "崖の南辺は外にはみ出さない")

## 家の戸は、南のふちの真ん中の1マスだけ（主人公の家の HomeArea の door と同じ列）。ほかは窓
func test_house_has_one_door():
	var deco := {}
	for x in range(3, 10):
		for y in range(3, 9):
			deco[Vector2i(x, y)] = "house"
	var doors := range(3, 10).filter(func(x): return Terrain._house_shape(deco, Vector2i(x, 8)).begins_with("0/"))
	assert_eq(doors, [6])
