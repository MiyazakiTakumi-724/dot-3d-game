extends GutTest
## ボスを倒した直後（場面が始まる前）にやめても、読み直せば場面が流れる（2027-01-02）。
## 進み具合の印は倒した瞬間に付けて自動セーブし、まだ流していない場面のボスを StoryPending で覚えておく。

var f

func before_each() -> void:
	SaveGame.dir = "user://test_pending/"
	SaveGame.erase(1)
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.start_new_game(1)
	f.cutscene.skip_all()
	for g in RunState.REGION_BOSSES:
		f.run.on_boss_killed(g, 0)

func after_each() -> void:
	f._story_queue.clear()
	get_tree().paused = false

func after_all() -> void:
	SaveGame.erase(1)
	SaveGame.dir = SaveGame.DEFAULT_DIR

func _kill(area: String, g: String) -> void:
	f.enter_area(area, f.world.area(area).bosses[0][0])
	f._story_queue.clear()
	f._on_boss_part_died(f.bosses[0])
	assert_eq(StoryPending.group(f.run.flags), g)

func _quit_and_load() -> void:
	f._pause_to_title()
	assert_true(f._story_queue.is_empty())
	assert_true(f.load_game(1))

## 並んだ場面を、とばしながら全部流す。流れた場面の id を返す。
func _play_all() -> Array:
	var got := []
	for i in 400:
		f._process(0.05)
		if FieldScenes.playing(f):
			got.append(f.cutscene.scene_id)
			f.cutscene.skip_all()
		if f._story_queue.is_empty() and not FieldScenes.playing(f) and StoryPending.group(f.run.flags) == "":
			break
	return got

func test_king_reveal_plays_after_quitting_right_after_the_kill():
	_kill("tw_3", Story.DARK_KING)
	_quit_and_load()
	assert_eq(f.area.id, "tw_3", "倒した場所から続ける")
	assert_eq(_play_all(), ["king_reveal", "voice:6", "king_alone"])
	assert_eq(StoryPending.group(f.run.flags), "")
	# 流し終えたことがセーブされ、もう一度読んでも くり返さない
	f.show_title()
	assert_true(f.load_game(1))
	assert_true(f._story_queue.is_empty())
	assert_eq(f.area.id, f.run.checkpoint_area)

func test_valley_truth_plays_after_quitting():
	f.run.on_boss_killed(Story.DARK_KING, 0)
	_kill("mv_5", Story.GUARDIAN)
	_quit_and_load()
	assert_eq(f.area.id, "mv_5")
	assert_eq(_play_all(), ["valley_truth", "voice:7"])

func test_region_scene_keeps_its_voice_number():
	f.run.undo_boss("廃城の主")
	var at := ""
	for id in f.world.ids():
		for b in f.world.area(id).bosses:
			if b[1] == "廃城の主":
				at = id
	_kill(at, "廃城の主")
	var before: Array = f._story_queue.duplicate(true)
	_quit_and_load()
	assert_eq(f.area.id, at)
	assert_eq(f._story_queue, before, "声の番号も言葉も同じ")

func _beat_bright(frags: int) -> void:
	for g in [Story.DARK_KING, "双子", Story.GUARDIAN]:
		f.run.on_boss_killed(g, 0)
	for n in frags:
		f.run.flags[Story.fragment_flag(n + 1)] = true
	_kill("tw_4", Story.BRIGHT)

func test_true_end_plays_after_quitting():
	_beat_bright(12)
	_quit_and_load()
	assert_eq(_play_all(), ["true_end"])
	assert_true(f.run.cleared)
	assert_true(f.run.flags.get(Story.TRUE_END_FLAG, false))

func test_bad_end_is_not_saved_as_a_clear_after_quitting():
	_beat_bright(5)
	_quit_and_load()
	assert_false(f.run.flags.get(Story.TRUE_END_FLAG, false), "かけら不足なのに真エンドの印が付かない")
	assert_eq(_play_all().front(), "bad_end")
	assert_false(f.run.cleared, "ブライトとは もう一度戦う")
	assert_false(f.run.is_boss_defeated(Story.BRIGHT))
	assert_eq(StoryPending.group(f.run.flags), "")

func test_scene_goes_back_to_the_place_when_the_hero_fell_right_after_winning():
	_kill("tw_3", Story.DARK_KING)
	f.respawn()
	assert_ne(f.area.id, "tw_3")
	assert_eq(_play_all(), ["king_reveal", "voice:6", "king_alone"])
	assert_eq(f.area.id, "tw_3", "町ではなく、倒した場所で流れる")

func test_load_drops_a_pending_scene_whose_boss_is_alive():
	f.run.flags[StoryPending.KEY] = Story.DARK_KING
	f.autosave()
	assert_true(f.load_game(1))
	assert_eq(StoryPending.group(f.run.flags), "")
	assert_true(f._story_queue.is_empty())

# ---------------------------------------------------------------- ブライトを倒しただけではクリアにしない（B-1）

## 神秘の塔の踏破率を、ブライト以外は100%にする。
func _walk_the_tower() -> void:
	for id in f.world.ids():
		var a: AreaDef = f.world.area(id)
		if a.region != "神秘の塔":
			continue
		f.run.visit(id)
		for i in a.pickups.size():
			f.run.collect(a.pickup_id(i), ItemCatalog.MONEY, 1)
		for g in a.gimmicks:
			f.run.open_gimmick(g.id)
		f.run.flags["phantom:" + id] = true

func test_waiting_for_the_bad_end_unlocks_nothing():
	_walk_the_tower()
	_beat_bright(5)
	FieldAfter.step(f, FieldAfter.CHECK * 2.0)
	assert_false(f.run.cleared, "倒しただけでは、クリアにならない")
	assert_false(f.run.can_start_cycle())
	assert_false(f.achievements.unlocked.has("CLEAR"), "場面が始まる前に CLEAR を解除しない")
	assert_false(Completion.is_done(f.run, "神秘の塔"), "場面が始まる前に 踏破にしない")
	_play_all()
	f._switch_phase = 0
	FieldAfter.step(f, FieldAfter.CHECK * 2.0)
	assert_false(f.achievements.unlocked.has("CLEAR"))
	assert_false(Completion.is_done(f.run, "神秘の塔"), "ブライトとはもう一度戦うので、踏破にならない")

func test_true_end_unlocks_clear_only_after_the_scene():
	_walk_the_tower()
	_beat_bright(12)
	FieldAfter.step(f, FieldAfter.CHECK * 2.0)
	assert_false(f.achievements.unlocked.has("CLEAR"))
	assert_eq(_play_all(), ["true_end"])
	FieldAfter.step(f, FieldAfter.CHECK * 2.0)
	assert_true(f.run.can_start_cycle())
	assert_true(f.achievements.unlocked.has("CLEAR"))
	assert_true(Completion.is_done(f.run, "神秘の塔"))

func test_closing_the_window_during_the_bad_end_never_becomes_a_clear():
	_beat_bright(11)
	for i in 80:
		f._process(0.05)
		if FieldScenes.playing(f):
			break
	assert_eq(f.cutscene.scene_id, "bad_end")
	f.autosave()  # ×で閉じたとき（NOTIFICATION_WM_CLOSE_REQUEST）と同じ
	assert_true(f.load_game(1))
	assert_false(f.run.cleared)
	assert_false(f.run.flags.has(Story.TRUE_END_FLAG))
	assert_eq(_play_all().front(), "bad_end", "見ていない終わりを、もう一度はじめから流す")
	assert_false(f.run.is_boss_defeated(Story.BRIGHT))
	assert_true(f.run.flags.get(Story.BAD_END_FLAG, false))
