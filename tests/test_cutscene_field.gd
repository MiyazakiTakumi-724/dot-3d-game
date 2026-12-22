extends GutTest
## イベントシーンを、画面の中で確かめる（2026-12-22）：全部の場面が最後まで進む・とばせる・終わると元に戻る。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func _run_to_end(limit := 4000) -> bool:
	f.cutscene.auto = true
	for i in limit:
		if f.cutscene.mode in [Cutscene.Mode.NONE, Cutscene.Mode.HOLDING]:
			return true
		f.cutscene.step(0.1)
	return false

func _back_to_play(id: String) -> void:
	assert_true(f._area_root.visible, id + "：元のエリアが見える")
	assert_false(f.player.force_hidden, id)
	assert_true(f.player.controllable, id)
	assert_true(f.hud.visible, id)
	assert_eq(f.atmosphere.theme, f.area.theme, id)
	assert_eq(f.cutscene.sprites().size(), 0, id)

func _stage_ids() -> Array:
	return StoryScenes.all_ids().filter(func(id): return id.contains(":") or id in ["prologue", "home", "bad_end", "end_break", "end_sleep"])

func test_stage_scenes_play_to_the_end():
	for id in _stage_ids():
		FieldScenes.play(f, id)
		assert_false(f.player.controllable)
		assert_true(_run_to_end(), id + " が終わる")
		_back_to_play(id)

func test_stage_scenes_can_be_skipped():
	var angle: float = f.camera.angle
	for id in _stage_ids():
		FieldScenes.play(f, id)
		for i in 15:
			f.cutscene.step(0.1)
		f.cutscene.skip_all()
		_back_to_play(id)
		assert_almost_eq(f.camera.angle, angle, 0.01, "カメラの向きは元のまま")

func test_world_stops_while_a_scene_plays():
	FieldScenes.play(f, "frag:1")
	var p: Vector2 = f.player.mover.pos
	f._process(0.1)
	assert_true(f.camera.locked)
	assert_eq(f.ui_message(), "")
	assert_eq(f.player.mover.pos, p)
	f.cutscene.skip_all()
	f._process(0.01)
	assert_false(f.camera.locked)

func test_wake_gives_the_hook_and_sena_walks_over():
	FieldScenes.play_wake(f)
	assert_true(_run_to_end())
	assert_eq(f.run.inventory.count(Hook.ID), 1)
	var sena := FieldScenes.person(f, "sena")
	assert_lt(sena["node"].world_pos.distance_to(f.player.mover.pos), 40.0, "セナは そばに来ている")
	assert_eq(f.map.get_blocker(sena["cell"]), HeightMap.Blocker.NPC)
	assert_false(sena["node"].force_hidden)
	_back_to_play("wake")

func _wait_for_sena(id: String, area: String) -> Dictionary:
	f.run.inventory.add(Story.KEEPSAKE, 1)
	if area == "tw_1":
		for b in RunState.REGION_BOSSES + [Story.DARK_KING]:
			f.run.on_boss_killed(b, 0)
	f.enter_area(area, Vector2i(1, 1))
	var p := FieldScenes.person(f, id)
	assert_false(p.is_empty(), id + " が待っている")
	return p

func test_sena_calls_out_when_the_hero_comes_near():
	for row in [["sena_fort", "mv_4"], ["sena_tower", "tw_1"]]:
		var p := _wait_for_sena(row[0], row[1])
		f.scenes_on = true
		f.player.mover.place(FieldScenes.beside(f, p["cell"]))
		FieldScenes.step(f)
		assert_eq(f.cutscene.scene_id, row[0])
		assert_true(_run_to_end(), row[0])
		_back_to_play(row[0])
		FieldScenes.step(f)
		assert_false(f.cutscene.is_playing(), "1回だけ")
		f.scenes_on = false

func test_boss_scenes_play_to_the_end():
	f.enter_area("mv_5", Vector2i(18, 6))
	for id in ["king_intro", "king_fall", "garde", "garde_late", "boss_beat"]:
		FieldScenes.play(f, id, {"pages": ["一", "二", "三"]})
		assert_true(_run_to_end(), id)
		_back_to_play(id)
	f.enter_area("tw_4", Vector2i(15, 6))
	FieldScenes.play(f, "bright_intro")
	assert_true(_run_to_end())
	_back_to_play("bright_intro")

func test_king_fall_is_followed_by_brights_voice():
	f.enter_area("mv_5", Vector2i(18, 6))
	f.bosses[0].walker.take_damage(99999)
	var seen := []
	for i in 80:
		f._process(0.1)
		if f.cutscene.is_playing():
			seen.append(f.cutscene.scene_id)
			f.cutscene.skip_all()
	assert_eq(seen, ["king_fall", "voice:1"])

func test_first_press_shows_all_the_words_and_second_goes_on():
	FieldScenes.play(f, "frag:12")
	for i in 200:
		if f.cutscene.box.is_open():
			break
		f.cutscene.step(0.05)
	assert_true(f.cutscene.box.is_revealing())
	f.cutscene.press()
	assert_false(f.cutscene.box.is_revealing())
	assert_true(f.cutscene.box.is_open())
	f.cutscene.press()
	f.cutscene.step(0.05)
	assert_true(f.cutscene.box.is_revealing(), "次の言葉を出しはじめる")
	f.cutscene.skip_all()

func test_true_ending_choice_shows_over_the_last_picture():
	f.enter_area("tw_4", Vector2i(15, 6))
	FieldScenes.start_queued(f, "true_prelude", {})
	assert_true(_run_to_end())
	assert_eq(f.cutscene.mode, Cutscene.Mode.HOLDING)
	assert_true(f.cutscene.on_set(), "目の前に立ったまま選ぶ")
	assert_true(f.dialogue.is_choosing())
	f.dialogue.choose(0)
	assert_eq(f.cutscene.scene_id, "end_break")
	assert_true(_run_to_end())
	_back_to_play("end_break")
