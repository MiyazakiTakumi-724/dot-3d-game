extends GutTest
## 向きごとの絵（DirSheet・DirModel）と、コマの進め方（DirAnim）。2026-12-29

func test_facing_the_viewer_uses_the_front_picture():
	# 模型の前（+y）が画面の手前を向くとき（rot 0）が 0 番。画面の右を向くと 4 番（時計まわりに 1/4）
	assert_eq(DirModel.dir_of(0.0), 0)
	assert_eq(DirModel.dir_of(-PI / 2), 4, "右を向く")
	assert_eq(DirModel.dir_of(PI), 8, "うしろ向き")
	assert_eq(DirModel.dir_of(PI / 2), 12, "左を向く")
	assert_eq(DirModel.dir_of(-TAU - 0.05), 0, "1回転しても同じ")

func test_direction_does_not_flicker_at_the_border():
	var border := -TAU / 16.0 * 0.5
	assert_eq(DirModel.steady(border - 0.01, 0), 0, "さかいを少し越えただけでは変わらない")
	assert_eq(DirModel.steady(border - 0.08, 0), 1, "はっきり越えたら変わる")
	assert_eq(DirModel.steady(border + 0.01, 1), 1)
	assert_eq(DirModel.steady(PI, 0), 8, "大きく回ったら、すぐ変わる")
	assert_eq(DirModel.steady(PI, -1), 8, "はじめは、そのまま")

func test_sheet_has_every_direction():
	var s := DirSheet.of("goblin")
	assert_true(s.has_clip("walk"))
	var m := s.frame("walk", 2)
	assert_eq(m.rects.size(), 16)
	for k in 16:
		assert_gt(m.rects[k].size.x, 8.0)
		assert_true(Rect2(Vector2.ZERO, s.tex.get_size()).encloses(m.rects[k]), "絵の中にある")
		assert_lt(m.offs[k].y, -20.0, "足もとより上に立つ")
	assert_same(s.frame("walk", 2), m, "同じコマは使い回す")
	assert_eq(s.frame("walk", s.count("walk") + 2), m, "まわる")
	assert_gt(m.size.z, 25, "高さが分かる")
	assert_eq(m.non_empty()[-1], m.size.z - 1)

func test_picture_is_one_byte_a_dot():
	var img := DirSheet.of("goblin").tex.get_image()
	assert_eq(img.get_format(), Image.FORMAT_L8, "色の番号の絵のまま読めている")

func test_colours_come_from_the_palette():
	var s := DirSheet.of("goblin")
	assert_eq(s.palette.get_width(), 256)
	assert_eq(s.palette.get_image().get_pixel(0, 0).a, 0.0, "0番は何もない")
	assert_eq(s.palette.get_image().get_pixel(1, 0).a, 1.0)

func test_reach_follows_the_picture():
	var m := DirSheet.of("goblin").frame("idle", 0)
	var r := m.reach_at(0)
	assert_eq(r.size(), 16)
	assert_eq(r[12], 0.0, "画面の上（うしろ）へは、地面にかからない")
	assert_gt(r[0], 3.0, "右")
	assert_gt(r[8], 3.0, "左")

func test_stack_sprite_draws_a_dir_model():
	var cam := StackCamera.new()
	add_child_autofree(cam)
	var s := StackSprite.new()
	add_child_autofree(s)
	s.camera = cam
	s.voxel_scale = 0.5
	s.set_model(DirSheet.of("goblin").frame("idle", 0))
	assert_not_null(s.material, "色の表を使う材質が付く")
	s.white_flash = 1.0
	assert_eq((s.material as ShaderMaterial).get_shader_parameter("flash"), 1.0)
	var lit := s.material
	s.white_flash = 0.0
	assert_ne(s.material, lit, "光り終わったら、みんなで使う材質に戻る")
	s.set_model(VoxelModel.box(Vector3i(2, 2, 2), Color.RED))
	assert_null(s.material, "ふつうの模型に戻したら、材質もない")
	await wait_process_frames(2)

func test_frames_play_by_their_own_time():
	var ms := PackedInt32Array([100, 50, 200, 40, 130])
	assert_eq(DirAnim.at(ms, 0, 4, 0.0), 0)
	assert_eq(DirAnim.at(ms, 0, 4, 0.12), 1)
	assert_eq(DirAnim.at(ms, 0, 4, 9.0), 4, "さいごのコマで止まる")
	assert_eq(DirAnim.at(ms, 3, 4, 0.05), 4, "とちゅうから")
	assert_eq(DirAnim.at(ms, 0, 4, 0.52 + 0.12, true), 1, "くり返す")

func test_attack_is_split_into_wind_hit_follow():
	var s := DirSheet.of("goblin")
	var a := DirAnim.new()
	a.step("wind", 0.0)
	var first := a.pick(s)
	assert_eq(first.clip, "attack")
	for i in 30:
		a.step("wind", 0.05)
	assert_eq(a.pick(s).index, s.cut("attack").x - 1, "構えは、振り出す前のコマで止まる")
	a.step("hit", 0.016)
	assert_eq(a.pick(s).index, s.cut("attack").x, "当てる姿は、振り出すコマから")
	a.step("follow", 0.016)
	assert_gt(a.pick(s).index, s.cut("attack").x)
	a.step("walk", 0.016)
	assert_eq(a.pick(s, 0.5).index, int(s.count("walk") * 0.5), "歩きは、進んだ距離で決まる")
