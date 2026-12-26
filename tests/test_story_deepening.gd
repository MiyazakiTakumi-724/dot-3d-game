extends GutTest
## ストーリーの作りこみ（2026-12-26）：自分で回す・自分で歩く場面、カメラの寄り、4つの地方の話。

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

func test_the_hut_in_the_mountains_is_a_log_hut():
	var a: VoxelModel = Terrain.house_model(0, 0, 1, true)
	var b: VoxelModel = Terrain.house_model(0, 0, 1)
	assert_ne(a.textures()[8].get_image().get_data(), b.textures()[8].get_image().get_data())

## 案内を出さない所（2回目から）では、触らなければ すぐ ひとりでに回る
func test_look_without_a_guide_turns_soon():
	_play([["look", 1.6], ["wait", 9.0]])
	assert_false(f.cutscene._hint.visible, "案内は出ない")
	for i in 62:
		f.cutscene.step(0.1)
	assert_almost_eq(f.camera.angle, 1.6, 0.01, "%s秒 待ってから回る" % Cutscene.LOOK_SEC.y)
	_clean("look")

## 舞台に出てくるとき、大きな体が崖や家にめりこんでいない（2026-12-27 05:18 のユーザーの指摘「壁に埋まってしまっている」）。
## 動いたあとは tools/scene_audit.gd の --buried で見る。
func test_big_bodies_are_not_buried_in_the_ground():
	var audit = load("res://tools/scene_audit.gd")
	var n := 0
	for id in ["mt_memory", "gr_memory", "cs_memory", "lv_memory", "king_intro"]:
		for s in StoryScenes.build(id, {"pages": ["あ", "い", "う", "え"], "got": 12})["steps"]:
			if s[0] != "stage":
				continue
			f.cutscene.play("test", {"steps": [s, ["wait", 9.0]]})
			for i in 20:
				f.cutscene.step(0.1)
			for who in f.cutscene._actors:
				n += 1
				assert_lt(audit.buried_px(f.cutscene._actors[who], f.cutscene._map), 3.5, "%s（%s）の %s" % [id, s[1]["set"], who])
			f.cutscene.skip_all()
	assert_gt(n, 40)

## 頭の上の感情の印は、画面の外に出たまま始まらない。カメラがよけてから、ぽんと出る（2026-12-27 05:18 のユーザーの指摘「リナのリアクションが上に見切れてた」）
func test_an_emote_waits_until_it_fits_in_the_picture():
	f.cutscene.play("test", {"steps": [["stage", {"set": "village", "cam": Vector2(9.5, 14.4), "angle": 0.0, "actors": {"hero": ["hero", Vector2(9.5, 10.5), Vector2.UP]}}], ["wait", 0.1], ["emote", "hero", "!", 2.0], ["wait", 9.0]]})
	var shown := 0
	var held := 0
	for i in 120:
		f.cutscene.step(0.05)
		for e in f.cutscene.overlay._emotes:
			held += int(e[2] == 0.0)
			if e[2] > 0.0:
				shown += 1
				assert_false(f.cutscene._emote_cut(e[0]), "%d 回目" % i)
	assert_gt(held, 0, "カメラがよけるのを待つ")
	assert_gt(shown, 30, "待っても、印は ちゃんと出る")
