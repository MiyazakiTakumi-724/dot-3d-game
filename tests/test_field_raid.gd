extends GutTest
## 町への襲撃を、遊ぶ画面（field.tscn）の中で確かめる（2027-01-02）。

var f

func before_each() -> void:
	SaveGame.dir = "user://test_raid/"
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.run.flags[Story.LORD_FRAGMENT] = true

func after_each() -> void:
	SaveGame.dir = SaveGame.DEFAULT_DIR
	Engine.time_scale = 1.0

func _beat(n: int) -> void:
	for b in RunState.REGION_BOSSES.slice(0, n):
		if not f.run.is_boss_defeated(b):
			f.run.on_boss_killed(b, 0)

func _pump(n := 40, d := 0.05) -> void:
	for i in n:
		f._process(d)
		if not f.is_switching():
			for e in _foes():
				e._process(d)

func _end_scene() -> void:
	for i in 10:
		if not f.cutscene.is_playing():
			return
		f.cutscene.skip_all()

## 町へ戻って、夕食の場面のあと、戦いが始まったところ
func _begin() -> void:
	_beat(2)
	f.scenes_on = true
	f.enter_area("town", Vector2i(10, 16))
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "raid_dinner")
	_end_scene()

func _kill_all() -> void:
	for i in 4:
		for e in f.enemies:
			if is_instance_valid(e) and e.walker.alive:
				e.walker.take_damage(999999)
		f._process(0.01)

func _foes() -> Array:
	return f.enemies.filter(func(e): return is_instance_valid(e) and e.walker.alive)

func _win() -> void:
	for i in 3000:
		if f.raid == null:
			return
		_kill_all()
		f._process(0.1)

func test_going_home_after_the_second_lord_starts_the_raid() -> void:
	_beat(1)
	f.scenes_on = true
	f.run.flags[StoryScenes.seen_flag("mina_ask:1")] = true
	f.enter_area("town", Vector2i(10, 16))
	FieldScenes.step(f)
	assert_false(f.cutscene.is_playing(), "1体だけでは起きない")
	_begin()
	assert_not_null(f.raid)
	assert_eq(f.area.id, "town")
	assert_eq(f.player.mover.cell(), TownRaid.START)
	assert_true(f.player.controllable)
	assert_eq(f.run.checkpoint_area, "town", "つづきからも、町から")
	assert_true(f._people.is_empty(), "ほかの人は家の中")
	assert_true(f._talkers.is_empty(), "お店も閉まっている")
	assert_eq(f.hud.story_goal(), ["ハナとおばあさんを守る"])
	assert_eq(f.music_track(), "boss")

func test_foes_come_for_the_two_unless_he_draws_them_off() -> void:
	_begin()
	f.player.mover.place(Vector2i(2, 27))  # 町のすみに隠れて見ている
	for i in 400:
		_pump(1)
		if f.raid.rate() < 1.0:
			break
	assert_lt(f.raid.rate(), 1.0, "放っておくと、ふたりが囲まれる")
	# 気づかれる所まで近づくと、主人公へ向かってくる
	var e: Enemy = _foes()[0]
	f.player.mover.place(e.walker.cell() + Vector2i(-1, 1))
	_pump(4)
	assert_true(e.aware.alert)

## 町を出て鍛えられないので、やり直すたびに魔物を少し弱くする（だれでも先へ進めるように）。
func test_each_retry_is_a_little_easier() -> void:
	_begin()
	_pump(60)
	var first: int = _foes()[0].level
	assert_gt(first, 1)
	f.raid.press(1000.0, 1)
	_pump(100)
	assert_eq(_foes()[0].level, first - 1, "守りきれなかったあと")
	f.kill_player(false)
	_pump(100)
	assert_eq(_foes()[0].level, maxi(1, first - 2), "やられたあと")
	f._reset_session()
	FieldRaid.restart(f)
	_pump(60)
	assert_eq(_foes()[0].level, first, "つづきから始めたら、もとの強さ")

## 波をしのぐたびに、ミナが薬を投げてくれる（休めないので）。
func test_mina_throws_medicine_between_the_waves() -> void:
	_begin()
	_pump(60)
	assert_eq(f.raid.wave, 0)
	f.player.set_hp(1)
	for i in 400:
		_kill_all()
		f._process(0.05)
		if f.raid.wave == 1:
			break
	assert_eq(f.player.hp, mini(f.player.max_hp, 1 + ceili(f.player.max_hp * TownRaid.MEDICINE)))

func test_losing_the_two_starts_the_fight_again() -> void:
	_begin()
	_pump(60)
	f.raid.press(1000.0, 1)
	_pump(40)
	assert_not_null(f.raid)
	assert_false(f.raid.lost(), "はじめからやり直す")
	assert_eq(f.raid.rate(), 1.0)
	assert_eq(f.player.mover.cell(), TownRaid.START)
	assert_false(f.run.flags.get(TownRaid.DONE, false))

func test_falling_in_the_fight_costs_no_money_and_starts_it_again() -> void:
	_begin()
	f.run.inventory.money = 200
	_pump(60)
	f.kill_player(false)
	assert_string_contains(f.ui_message(), "もう一度")
	_pump(60)
	assert_eq(f.run.inventory.money, 200)
	assert_eq(f.area.id, "town")
	assert_not_null(f.raid)
	assert_eq(f.raid.rate(), 1.0)
	assert_eq(f.player.hp, f.player.max_hp)

func test_he_cannot_walk_away_rest_shop_or_warp() -> void:
	_begin()
	for e in _foes():
		e.queue_free()
	f.player.mover.place(Vector2i(35, 16))
	f.player.mover.edge_push = Vector2i.RIGHT
	f._play_step()
	assert_false(f.is_switching(), "町を出られない")
	f.player.mover.place(Vector2i(18, 16))
	f.player.set_hp(3)
	f._play_step()
	assert_eq(f.player.hp, 3, "戦いの間は、たき火で休めない")
	assert_true(FieldRaid.busy(f), "F は、戦いの間は効かない")
	f.run.inventory.add("feather", 1)
	f.run.inventory.select_tool("feather")
	FieldMagic.use_tool(f)
	assert_false(f.is_switching(), "帰りの羽も使えない")

func test_winning_plays_the_scene_and_brings_the_town_back() -> void:
	_begin()
	_win()
	assert_true(f.run.flags.get(TownRaid.DONE, false))
	assert_eq(f.cutscene.scene_id, "raid_safe")
	_end_scene()
	assert_null(f.raid)
	assert_true(f.player.controllable)
	assert_false(f._people.is_empty(), "町の人が戻る")
	assert_false(f._talkers.is_empty())
	assert_ne(f.hud.story_goal(), ["ハナとおばあさんを守る"])
	f.enter_area("town", Vector2i(10, 16))
	FieldScenes.step(f)
	assert_ne(f.cutscene.scene_id, "raid_dinner", "1回だけ")

func test_quitting_halfway_starts_from_the_fight_next_time() -> void:
	_begin()
	_pump(60)
	var saved: Dictionary = f.run.to_dict()
	f.show_title()
	assert_null(f.raid)
	f.run.load_dict(saved)
	f._leave_title()
	f.player.controllable = true
	f.enter_area(f.run.checkpoint_area, f.run.respawn_cell())
	_pump(30)
	FieldScenes.step(f)
	assert_not_null(f.raid, "夕食の場面はとばして、戦いから")
	assert_eq(f.raid.wave, -1, "1つ目の波から")

func test_no_dream_and_no_daily_talk_before_the_raid() -> void:
	_beat(2)
	f.scenes_on = true
	f.enter_area("town", Vector2i(18, 16))
	f.player.mover.place(Vector2i(18, 16))
	FieldScenes.step(f)
	assert_eq(f.cutscene.scene_id, "raid_dinner")

func test_the_soup_is_shown_once() -> void:
	var with_soup := str(StoryScenes.build("raid_dinner", {"soup": true})["steps"])
	var without := str(StoryScenes.build("raid_dinner", {"soup": false})["steps"])
	assert_true(with_soup.contains("苦手"))
	assert_false(without.contains("苦手"))
	_begin()
	assert_true(f.run.flags.get(StoryScenes.seen_flag("mina_ask:1"), false))
