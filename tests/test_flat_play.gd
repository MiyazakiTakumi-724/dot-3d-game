extends GutTest
## 平らなドット絵の場面（2026-12-26）：同じ舞台と人を、真上から見た絵で映し、灯りを受け継ぐと立体に変わる。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func _run(limit: int, stop: Callable) -> bool:
	f.cutscene.auto = true
	for i in limit:
		if stop.call():
			return true
		f.cutscene.step(0.1)
	return false

func _ended() -> bool:
	return f.cutscene.mode in [Cutscene.Mode.NONE, Cutscene.Mode.HOLDING]

## 昔のRPGの人は、ななめに歩かない
func test_people_walk_square():
	var path: Array[Vector2] = [Vector2(40, 20), Vector2(40, 60)]
	var out := FlatPlay.square(Vector2(8, 8), path)
	assert_eq(out[-1], Vector2(40, 60))
	var p := Vector2(8, 8)
	for q in out:
		assert_true(absf(q.x - p.x) < 1.01 or absf(q.y - p.y) < 1.01, "%s から %s" % [p, q])
		p = q

func test_retro_text_has_name_and_quotes():
	assert_eq(DialogueBox.retro_text("母 リナ", "生きて。\n見てあげて。"), "母 リナ「生きて。\n　見てあげて。」")
	assert_eq(DialogueBox.retro_text("", "……目が さめると"), "……目が さめると")

func test_every_picture_exists():
	for look in FlatMap.PEOPLE:
		assert_not_null(FlatMap.tex("who_" + look), look)
		assert_eq(FlatMap.tex("who_" + look).get_size(), Vector2(FlatMap.FRAME.x * 8, FlatMap.FRAME.y), look)
	for look in FlatMap.BIG:
		assert_not_null(FlatMap.tex("big_%s_f" % look), look)
	for look in ["king", "giant", "snake", "magma", "roland", "knight"]:  # 横・うしろ・手を上げる
		for side in ["s", "b", "r", "rb"]:
			assert_not_null(FlatMap.tex("big_%s_%s" % [look, side]), look + side)
	for th in ["grass", "snow"]:
		for n in [th + "0", th + "1", th + "2", "out_" + th, "face_" + th]:
			assert_not_null(FlatMap.tex("tile_" + n), n)
	for n in ["flower", "paving", "tree", "pine", "pine_snow", "rock", "bush", "fire0", "fire1", "house_4_3", "house_3_3", "hut_3_2"]:
		assert_not_null(FlatMap.tex("tile_" + n), n)

## 平らな絵と立体の世界は、カメラの向き0でぴったり重なる（だから、その場で立体に変われる）
func test_flat_map_lines_up_with_the_world():
	FieldScenes.play(f, "prologue")
	assert_true(_run(200, func(): return f.cutscene.flat.is_on()))
	f.cutscene.step(0.1)
	var cam: StackCamera = f.cutscene.camera
	for p in [Vector2(40, 60), Vector2(160, 128)]:
		assert_almost_eq(f.cutscene.flat.card.stage.at(p, 16.0), cam.world_to_screen(p, 16.0), Vector2.ONE * 0.6)

func test_opening_plays_to_the_end():
	FieldScenes.play(f, "prologue")
	assert_true(_run(200, func(): return f.cutscene.flat.is_on()))
	assert_true(f.cutscene.box.retro)
	assert_true(_run(5000, _ended))
	assert_false(f.cutscene.flat.is_on())
	assert_false(f.cutscene.box.retro)
	assert_eq(f.camera.rise_r, INF)
	assert_true(f.player.controllable)

func test_opening_can_be_skipped():
	FieldScenes.play(f, "prologue")
	assert_true(_run(200, func(): return f.cutscene.flat.is_on()))
	f.cutscene.skip_all()
	assert_true(_run(200, _ended))
	assert_false(f.cutscene.flat.is_on())
	assert_false(f.cutscene.box.retro)
	assert_eq(f.camera.rise_r, INF)
