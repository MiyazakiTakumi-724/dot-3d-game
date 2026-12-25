extends GutTest
## ストーリーの作りこみ（2026-12-26）：自分で回す・自分で歩く場面、カメラの寄り、顔の絵、山岳の話。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func _play(steps: Array) -> void:
	f.cutscene.play("test", {"steps": [["stage", {"set": "village", "cam": Vector2(9.5, 8), "angle": 0.0, "actors": {"hero": ["hero", Vector2(9.5, 10.5), Vector2.UP]}}]] + steps})
	for i in 60:
		if f.cutscene.free_camera:
			return
		f.cutscene.step(0.05)

func _run(limit := 1200) -> bool:
	for i in limit:
		if f.cutscene.mode == Cutscene.Mode.NONE:
			return true
		f.cutscene.step(0.1)
	return false

func _clean(label: String) -> void:
	assert_false(f.cutscene.free_camera, label)
	assert_false(f.cutscene._hint.visible, label + "：案内が消える")
	assert_null(f.cutscene.overlay.goal, label + "：矢印が消える")
	assert_almost_eq(f.camera.zoom, 1.0, 0.001, label + "：寄りが戻る")

func test_look_ends_when_the_player_turns_the_camera():
	_play([["look", 1.6, "回す", {"tol": 0.3, "sec": 60.0}], ["wait", 5.0]])
	assert_true(f.cutscene.free_camera, "自分でカメラを回せる")
	assert_true(f.cutscene._hint.visible)
	for i in 20:
		f.cutscene.step(0.1)
	assert_true(f.cutscene.free_camera, "回さないうちは待つ")
	f.camera.angle = 1.5
	for i in 12:
		f.cutscene.step(0.1)
	assert_almost_eq(f.camera.angle, 1.6, 0.01, "近い向きで止まり、ぴったりに合う")
	_clean("look")

func test_look_turns_by_itself_when_the_player_waits():
	_play([["look", 1.6, "回す", {"tol": 0.3, "sec": 3.0}], ["wait", 9.0]])
	for i in 80:
		f.cutscene.step(0.1)
	assert_almost_eq(f.camera.angle, 1.6, 0.01, "分からなくても先へ進む")
	_clean("look")

func test_go_is_walked_by_the_player():
	f.cutscene.drive_input = func() -> Vector2: return Vector2.UP
	_play([["go", Vector2(9.5, 9.2), "歩く", {"range": 12.0, "sec": 60.0}], ["wait", 9.0]])
	var hero: SceneActor = f.cutscene.actor("hero")
	var y := hero.pos.y
	f.cutscene.step(0.1)
	assert_lt(hero.pos.y, y, "入れた向きへ歩く")
	for i in 40:
		f.cutscene.step(0.1)
	_clean("go")
	assert_false(hero.driven)

func test_skipping_in_the_middle_puts_everything_back():
	for step in [["look", 1.6, "回す"], ["go", Vector2(9.5, 9.2), "歩く"]]:
		_play([["zoom", 2.0, 0.1], step])
		assert_almost_eq(f.camera.zoom, 2.0, 0.01)
		f.cutscene.skip_all()
		_clean(step[0])
		assert_eq(f.get_viewport().canvas_transform, Transform2D.IDENTITY)

func test_every_person_who_talks_has_a_face():
	for id in Story.PEOPLE:
		for p in Story.PEOPLE[id]:
			var look: String = p.get("look", "")
			if look == "" or Story.is_object(look):
				continue
			assert_true(Portrait.has(look), look + " の顔がある")
	for id in StoryScenes.FACES:
		assert_true(Portrait.has(StoryScenes.FACES[id]), id)
	for expr in ["smile", "sad", "surprise", "anger", "closed"]:
		assert_ne(Portrait.image("lina", expr).get_data(), Portrait.image("lina").get_data(), expr + " は別の絵")

func test_mountain_scenes_play_and_can_be_skipped():
	for row in [["mt_tale", "mt_2", 6], ["mt_truth", "mt_2", 6], ["giant_after", "mt_5", 2]]:
		f.enter_area(row[1], f.area.spawn_cell if "spawn_cell" in f.area else Vector2i(6, 6))
		var pages := []
		for i in row[2]:
			pages.append("言葉")
		var people: int = f._people.size()
		for skip in [false, true]:
			FieldScenes.play(f, row[0], {"pages": pages, "boss": Vector2(f.player.mover.pos)})
			assert_true(f.cutscene.is_playing(), row[0])
			if skip:
				for i in 20:
					f.cutscene.step(0.1)
				f.cutscene.skip_all()
			else:
				f.cutscene.auto = true
				assert_true(_run(4000), row[0] + " が終わる")
			f.cutscene.auto = false
			assert_true(f._area_root.visible, row[0] + "：元のエリアが見える")
			assert_true(f.player.controllable, row[0])
			assert_eq(f._people.size(), people, row[0] + "：人が減らない")
			_clean(row[0])

func test_the_mountain_traveler_changes_after_the_giant():
	assert_eq(StoryScenes.meet_scene("trav_mt", ""), "mt_tale")
	assert_eq(StoryScenes.meet_scene("trav_mt", "giant"), "mt_truth")
	assert_false(Story.flags(f.run).get("giant", false))
	f.run.on_boss_killed(Story.GIANT, 0)
	assert_true(Story.flags(f.run)["giant"])

func test_the_hut_in_the_mountains_is_a_log_hut():
	var a: VoxelModel = Terrain.house_model(0, 0, 1, true)
	var b: VoxelModel = Terrain.house_model(0, 0, 1)
	assert_ne(a.textures()[8].get_image().get_data(), b.textures()[8].get_image().get_data())
