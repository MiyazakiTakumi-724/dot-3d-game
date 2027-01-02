extends GutTest
## イベントシーンを、画面の中で確かめる（2026-12-22）：全部の場面が最後まで進む・とばせる・終わると元に戻る。

var f

func before_each():
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.run.flags[Story.LORD_FRAGMENT] = true  # 1体目のぬしのかけらは test_the_first_lord_leaves_a_fragment で見る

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
	return StoryScenes.all_ids().filter(func(id): return id.contains(":") or id in ["prologue", "bad_end", "true_end"])

func test_stage_scenes_play_to_the_end():
	for id in _stage_ids():
		FieldScenes.play(f, id)
		assert_false(f.player.controllable)
		assert_true(_run_to_end(), id + " が終わる")
		_back_to_play(id)

## 舞台から戻ったそのフレームに、地面の絵がもう元のカメラの場所に並んでいる（前は1フレームだけ割れた地面が見えた）
func test_ground_is_in_place_on_the_frame_we_return():
	f.camera.locked = true
	FieldScenes.play(f, "voice:6")
	for i in 200:
		if f.cutscene.mode == Cutscene.Mode.PLAYING and f.cutscene._on_set:
			break
		f.cutscene.step(0.1)
	f.camera.angle = 0.8
	await get_tree().process_frame
	f.cutscene.skip_all()
	assert_lt(f.cutscene.process_priority, 0)
	await get_tree().process_frame
	var tile: StackSprite = f._terrain_root.get_children().filter(func(c): return c is StackSprite)[0]
	assert_almost_eq(tile.position, f.camera.world_to_screen(tile.world_pos, tile.base_height * StackSprite.LEVEL_PX + tile.lift_px), Vector2.ONE * 0.01)

## ひざをつく姿は、体を地面に沈めるのではなく、足を曲げた模型
func test_people_really_kneel():
	for look in ["hero", "mina", "ancient_red"]:
		var m := ActorSprite.model_for(look, "kneel")
		assert_ne(m, ActorSprite.model_for(look, ""), look)
		assert_lt(m.non_empty()[-1], ActorSprite.model_for(look, "").non_empty()[-1], look)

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
	if area == "tw_3":
		for b in RunState.REGION_BOSSES + [Story.DARK_KING, Story.GUARDIAN]:
			f.run.on_boss_killed(b, 0)
		for r in RegionMemory.PLACES:
			f.run.flags[RegionMemory.memory_flag(r)] = true
		f.run.flags[RegionMemory.RESOLVE] = true
	f.enter_area(area, Vector2i(1, 1))
	var p := FieldScenes.person(f, id)
	assert_false(p.is_empty(), id + " が待っている")
	return p

func test_sena_calls_out_when_the_hero_comes_near():
	var p := _wait_for_sena("sena_tower", "tw_3")
	f.scenes_on = true
	f.player.mover.place(FieldScenes.beside(f, p["cell"]))
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "sena_tower")
	assert_true(_run_to_end(), "sena_tower")
	_back_to_play("sena_tower")
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "1回だけ")
	f.scenes_on = false

func test_boss_scenes_play_to_the_end():
	f.enter_area("tw_3", Vector2i(18, 6))
	for id in ["king_intro", "king_reveal", "boss_beat"]:
		FieldScenes.play(f, id, {"pages": ["一", "二", "三"]})
		assert_true(_run_to_end(), id)
		_back_to_play(id)
	f.enter_area("mv_5", Vector2i(22, 24))
	FieldScenes.play(f, "valley_truth")
	assert_true(_run_to_end(), "valley_truth")
	_back_to_play("valley_truth")
	f.enter_area("tw_4", Vector2i(15, 6))
	FieldScenes.play(f, "bright_intro")
	assert_true(_run_to_end())
	_back_to_play("bright_intro")

func test_king_reveal_is_followed_by_brights_voice():
	f.enter_area("tw_3", Vector2i(18, 6))
	f.bosses[0].walker.take_damage(99999)
	var seen := []
	for i in 80:
		f._process(0.1)
		if f.cutscene.is_playing():
			seen.append(f.cutscene.scene_id)
			f.cutscene.skip_all()
	assert_eq(seen, ["king_reveal", "voice:6", "king_alone"], "闇の騎士を倒すと、反転シーン、ブライトの声、ひとりでひざをつく場面へ続く")

## ぬしを低い所から倒すと、場面の中で高い段へ歩く。そのあと昔の絵へ移って終わっても、主人公の高さは立っている床と同じ（前は低いままで、床にうまった）
func test_hero_stands_on_the_floor_after_walking_to_another_level():
	f.enter_area("tw_3", Vector2i(8, 4))
	var low: int = f.player.mover.height
	FieldScenes.play(f, "king_reveal")
	assert_true(_run_to_end())
	var mv: PlayerMover = f.player.mover
	assert_gt(f.map.get_height(mv.cell()), low, "高い段へ歩いた")
	assert_eq(mv.height, f.map.get_height(mv.cell()))

func test_first_press_shows_all_the_words_and_second_goes_on():
	FieldScenes.play(f, "voice:6")
	for i in 200:
		if f.cutscene.box.is_open():
			break
		f.cutscene.step(0.05)
	assert_true(f.cutscene.box.is_revealing())
	f.cutscene.press()
	assert_false(f.cutscene.box.is_revealing())
	assert_true(f.cutscene.box.is_open())
	f.cutscene.press()
	for i in 200:  # 間の動きをはさんで
		f.cutscene.step(0.05)
		if f.cutscene.box.is_revealing():
			break
	assert_true(f.cutscene.box.is_revealing(), "次の言葉を出しはじめる")
	f.cutscene.skip_all()

func test_true_ending_plays_through_without_choice_and_warps_to_town():
	f.enter_area("tw_4", Vector2i(15, 6))
	FieldScenes.start_queued(f, "true_end", {"got": Story.FRAGMENTS.size()})
	assert_true(_run_to_end())
	assert_eq(f.cutscene.mode, Cutscene.Mode.NONE, "選択肢で止まらない")
	assert_false(f.dialogue.is_choosing())
	assert_true(bool(f.run.flags.get(Story.TRUE_END_FLAG, false)))
	assert_true(f.run.cleared)
	assert_eq(f.area.id, "town")
	_back_to_play("true_end")

## 今の防具を着るのは主人公だけ。本物の勇者は、いつもの姿（B-9）
func test_only_the_hero_wears_the_equipped_armor():
	f.run.inventory.equipment.gain("armor_chain")
	f.run.inventory.equipment.equip("armor_chain")
	f.cutscene.play("test", {"steps": [["stage", {"set": "void", "cam": Vector2(8, 8), "angle": 0.0, "actors": {
		"hero": ["hero", Vector2(7, 8), Vector2.RIGHT], "real_hero": ["hero", Vector2(9, 8), Vector2.LEFT]}}], ["wait", 9.0]]})
	for i in 60:
		if f.cutscene.on_set() and f.cutscene._actors.has("real_hero"):
			break
		f.cutscene.step(0.1)
	assert_eq(f.cutscene._actors["hero"].armor, "armor_chain")
	assert_eq(f.cutscene._actors["real_hero"].armor, "")
	f.cutscene.skip_all()

## たき火で休むと、悪い夢を1つ見る（2027-01-02）。1回の休みに1つだけ。
func test_resting_at_a_campfire_brings_one_bad_dream():
	f.scenes_on = true
	f.enter_area("town", f.run.respawn_cell())
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "町のたき火では、まだ見ない")
	f.run.on_boss_killed(Story.GIANT, 0)
	f.run.on_boss_killed(Story.SNAKE, 0)
	f.run.flags[StoryScenes.seen_flag("recall:1")] = true
	for who in ["mina", "sena"]:
		f.run.flags[StoryScenes.seen_flag("%s_ask:1" % who)] = true
		f.run.flags[StoryScenes.seen_flag("%s_ask:2" % who)] = true
	f.player.mover.place(f._campfire_cell + Vector2i(4, 4))
	FieldScenes.dream(f)
	f.player.mover.place(f.run.respawn_cell())
	FieldScenes.dream(f)
	assert_eq(f.cutscene.scene_id, "recall:2")
	f.cutscene.skip_all()
	FieldScenes.dream(f)
	assert_false(f.cutscene.is_playing(), "1回の休みに、夢は1つ")
	f.player.mover.place(f._campfire_cell + Vector2i(4, 4))
	FieldScenes.dream(f)
	assert_false(f.cutscene.is_playing(), "たき火から離れていれば、見ない")
	f.player.mover.place(f.run.respawn_cell())
	FieldScenes.dream(f)
	assert_eq(f.cutscene.scene_id, "recall:3", "次に休んだとき、次の夢")
	f.cutscene.skip_all()
	f.scenes_on = false

## 1体目のぬしのあと、その場で記憶のかけらを拾って見る（2027-01-02）
func test_the_first_lord_leaves_a_fragment() -> void:
	f.run.flags.erase(Story.LORD_FRAGMENT)
	f.scenes_on = true
	f.enter_area("gr_5", f.world.area("gr_4").bosses[0][0] if not f.world.area("gr_4").bosses.is_empty() else Vector2i(12, 12))
	f.run.on_boss_killed(Story.SNAKE, 0)
	f._last_boss_cell = FieldScenes.beside(f, f.player.mover.cell())
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "lord_shard")
	assert_true(f.run.flags.get(Story.fragment_flag(1), false), "とばしても、かけらは手に入っている")
	assert_true(_run_to_end())
	assert_eq(f.cutscene.scene_id, "frag:1")
	assert_true(_run_to_end())
	assert_true(f.player.controllable)
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "1回だけ")
	f.scenes_on = false
