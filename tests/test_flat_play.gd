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

## ユーザーの感想（2026-12-26 18:51）：ガルドのところから出てくる主人公が、家の壁をすり抜けていた
func test_people_walk_round_houses():
	var map: HeightMap = SceneSets.load_set("village")[0]
	for leg in [[Vector2(11.3, 2), Vector2(13, 6)], [Vector2(9.3, 2), Vector2(13, 5)], [Vector2(13, 6), Vector2(10, 2)], [Vector2(7, 5), Vector2(14, 4)]]:
		var from := SceneActor.center(leg[0])
		var to := SceneActor.center(leg[1])
		var p := from
		for q in FlatPlay.square(from, SceneActor.plan(map, from, to), map):
			assert_true(absf(q.x - p.x) < 1.01 or absf(q.y - p.y) < 1.01, "ななめに歩かない %s から %s" % [p, q])
			for i in 9:
				var c := HeightMap.world_to_cell(p.lerp(q, i / 8.0))
				assert_false(map.is_wall(c), "%s から %s へ行くとき、壁 %s を通る" % [leg[0], leg[1], c])
			p = q
		assert_eq(p, to)

## はじまりと、ブライトの目線の2Dの場面で、だれも家や木をすり抜けない（舞台の外から出入りする人はのぞく）
func test_nobody_walks_through_walls_on_the_flat_stage():
	for id in ["prologue", "voice:1", "voice:2", "voice:3", "voice:4", "voice:5"]:
		FieldScenes.play(f, id)
		f.cutscene.auto = true
		var bad := {}
		for i in 8000:
			if _ended():
				break
			f.cutscene.step(0.05)
			if not f.cutscene.flat.is_on():
				continue
			for who in f.cutscene._actors:
				var a: SceneActor = f.cutscene.actor(who)
				if a.is_walking() and not a.hidden and f.cutscene._map.is_wall(HeightMap.world_to_cell(a.pos)):
					var c := HeightMap.world_to_cell(a.pos)
					if c.x > 0 and c.y > 0 and c.x < f.cutscene._map.size.x - 1 and c.y < f.cutscene._map.size.y - 1:
						bad["%s %s" % [who, c]] = true
		assert_eq(bad.keys(), [], id)
		f.cutscene.skip_all()

func test_retro_text_has_name_and_quotes():
	assert_eq(DialogueBox.retro_text("ミナ", "生きて。\n待ってるから。"), "ミナ「生きて。\n　待ってるから。」")
	assert_eq(DialogueBox.retro_text("", "……目が さめると"), "……目が さめると")

## 平らな場面の言葉の箱は、名前とかぎかっこを入れて1行20文字まで（こえると、変な所で折れる）
func test_words_fit_the_retro_box():
	for id in StoryScenes.all_ids():
		var scene := StoryScenes.build(id, {"pages": ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二", "十三", "十四", "十五", "十六"], "voice": 4})
		var names: Dictionary = StoryScenes.NAMES.duplicate()
		names.merge(scene.get("names", {}), true)
		var on := false
		for st in scene["steps"]:
			match String(st[0]).trim_suffix("&"):
				"stage": on = st[1].has("flat")
				"f_rise", "f_turn": on = false
				"say":
					if on:
						for row in DialogueBox.retro_text(names.get(st[1], ""), st[2]).split("\n"):
							assert_lte(row.length(), 20 if not row.ends_with("」") else 21, "%s：%s" % [id, row])

func test_every_picture_exists():
	for look in FlatMap.PEOPLE:
		assert_not_null(FlatMap.tex("who_" + look), look)
		assert_eq(FlatMap.tex("who_" + look).get_size(), Vector2(FlatMap.FRAME.x * 9, FlatMap.FRAME.y), look)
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
## 向きごとの絵を写した大きい物は、足もとの点から下へ出ている高さを持つ（2026-12-29。ないと、下げた剣の分だけ体が浮く）
func test_drawn_big_things_know_their_feet():
	for look in ["king", "king_torn", "giant", "giant_free", "snake", "magma", "roland", "knight"]:
		for side in ["f", "s", "b", "r", "rb"]:
			var name_: String = "%s_%s" % [look, side]
			assert_has(FlatMap.feet(), name_, name_)
			assert_lt(float(FlatMap.feet().get(name_, 99.0)), FlatMap.tex("big_" + name_).get_height() * 0.5, name_ + " の足もとは、絵の下の半分")

## 平らな絵の人は、立体の人にもいる（同じ人が、灯りを受け継いだ所で立体に変わる）
func test_flat_people_have_a_solid_look():
	for look in FlatMap.PEOPLE:
		assert_not_null(ActorSprite.sheet_for(look), look)

## 子どものころのミナは、町の子ハナと別の絵（2026-12-29。髪の色が、いまのミナと同じ）
func test_little_mina_is_not_hana():
	assert_ne(ActorSprite.sheet_for("mina_kid"), ActorSprite.sheet_for("child"))
	for script in [StoryOpening, StoryValley, StoryRecall, StoryMina, StoryScenes]:
		assert_false('"kid1": ["child"' in (script as GDScript).source_code, script.resource_path)

func test_flat_map_lines_up_with_the_world():
	f.enter_area("mt_4", Vector2i(6, 6))
	FieldScenes.play(f, "mt_memory")
	assert_true(_run(400, func(): return f.cutscene.flat.is_on()))
	f.cutscene.step(0.1)
	var cam: StackCamera = f.cutscene.camera
	for p in [Vector2(40, 60), Vector2(160, 128)]:
		assert_almost_eq(f.cutscene.flat.card.stage.at(p, 16.0), cam.world_to_screen(p, 16.0), Vector2.ONE * 0.6)
	f.cutscene.skip_all()
	assert_true(_run(200, _ended))
	assert_false(f.cutscene.flat.is_on())
	assert_false(f.cutscene.box.retro)

func test_opening_plays_to_the_end():
	FieldScenes.play(f, "prologue")
	assert_true(_run(50, func(): return f.cutscene.mode == Cutscene.Mode.PLAYING))
	assert_false(f.cutscene.flat.is_on(), "新プロローグは立体の寝室・町シーン")
	assert_true(_run(5000, _ended))
	assert_false(f.cutscene.flat.is_on())
	assert_false(f.cutscene.box.retro)
	assert_eq(f.camera.rise_r, INF)
	assert_true(f.player.controllable)

func test_opening_can_be_skipped():
	FieldScenes.play(f, "prologue")
	assert_true(_run(50, func(): return f.cutscene.mode == Cutscene.Mode.PLAYING))
	f.cutscene.skip_all()
	assert_true(_run(200, _ended))
	assert_false(f.cutscene.flat.is_on())
	assert_false(f.cutscene.box.retro)
	assert_eq(f.camera.rise_r, INF)
