extends GutTest
## 左上の目標の箱（2027-01-03）：出たとき（変わったとき）だけ数秒見せて、消える。J キーでいつでも出せる。

var f

func before_each() -> void:
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f.hud.set_process(false)
	f.notices.set_process(false)
	_settle()

## エリアの名前や知らせの帯が消えて、目標も出ていない所から始める。
func _settle() -> void:
	f._title_time = 0.0
	f.notices.clear()
	_wait(Hud.GOAL_SECONDS + 1.0)

func _wait(sec: float) -> void:
	for i in ceili(sec / 0.1):
		f.hud._step_goal(0.1)

func _press(key: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = true
	f._unhandled_input(ev)

func test_it_goes_away_after_a_few_seconds_and_comes_back_when_it_changes() -> void:
	assert_between(Hud.GOAL_SECONDS, 3.0, 7.0, "数秒")
	assert_false(f.hud.goal_on())
	f.run.on_boss_killed(Story.GIANT, 0)
	_wait(0.5)
	assert_true(f.hud.goal_on(), "変わったので出る")
	assert_eq(f.hud._goal, ["四つの地方のぬしを倒す 1/4"])
	_wait(Hud.GOAL_SECONDS)
	assert_false(f.hud.goal_on(), "数秒で消える")
	assert_eq(f.hud._goal_k, 0.0, "画面の外まで引っこむ")

func test_j_shows_it_any_time() -> void:
	_press(KEY_J)
	_wait(0.5)
	assert_true(f.hud.goal_on())
	assert_eq(f.hud._goal_k, 1.0)
	_wait(Hud.GOAL_SECONDS - 1.0)
	_press(KEY_J)
	_wait(1.0)
	assert_true(f.hud.goal_on(), "出ている間に押すと、のびる")
	_wait(Hud.GOAL_SECONDS)
	assert_false(f.hud.goal_on())

func test_j_works_while_a_band_is_out_and_keeps_below_it() -> void:
	f.notice("東から、魔物が来る\n気をつけろ", 20.0, Notices.Kind.BAND)
	_press(KEY_J)
	_wait(0.5)
	assert_true(f.hud.goal_on())
	assert_gte(f.hud.goal_top(0.0), f.notices.band_bottom(), "帯に重ならない")

func test_a_new_goal_waits_for_the_band() -> void:
	f.notice("ムートを倒した！", 3.0, Notices.Kind.BAND)
	f.run.on_boss_killed(Story.GIANT, 0)
	_wait(Hud.GOAL_SECONDS * 2.0)
	assert_false(f.hud.goal_on())
	f.notices.step(3.1)
	_wait(Hud.GOAL_SECONDS - 0.5)
	assert_true(f.hud.goal_on(), "帯のあとで、数秒見せる")

func test_time_does_not_run_while_it_cannot_be_seen() -> void:
	_press(KEY_J)
	_wait(0.5)
	FieldScenes.play(f, "raid_dinner")
	_wait(Hud.GOAL_SECONDS * 2.0)
	f.cutscene.skip_all()
	_settle_bands()
	assert_true(f.hud.goal_on(), "場面の間は数えない")
	f.open_inventory()
	_wait(Hud.GOAL_SECONDS * 2.0)
	f.close_inventory()
	_wait(0.1)
	assert_true(f.hud.goal_on(), "持ち物を開いている間も数えない")

func _settle_bands() -> void:
	f._title_time = 0.0
	f.notices.clear()
	_wait(0.1)

## 別の冒険を始めたら、言葉が同じでも、もう一度見せる。
func test_it_shows_again_when_an_adventure_starts() -> void:
	f._reset_session()
	_settle_bands()
	_wait(0.4)
	assert_true(f.hud.goal_on())

func test_after_the_story_j_says_there_is_no_goal() -> void:
	f.run.cleared = true
	_wait(0.2)
	_press(KEY_J)
	_wait(0.5)
	assert_false(f.hud.goal_on())
	assert_ne(f.notices.small(), "", "押しても何も起きない、にはしない")

func test_the_key_can_be_changed_and_has_a_pad_button() -> void:
	assert_eq(KeyBinds.new().key_at("goal", 0), KEY_J)
	assert_true(KeyBinds.PAD_BUTTONS.has("goal"))
	var used := {}
	for a in KeyBinds.PAD_BUTTONS:
		for b in KeyBinds.PAD_BUTTONS[a]:
			assert_false(used.has(b), "%s のボタンが重なっている" % a)
			used[b] = true
	for b in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_START]:
		assert_false(used.has(b))

## 前の版で J をほかの動作に使っていた人：その割り当てはそのままで、目標は空いているキーになる。
func test_an_old_save_that_uses_j_keeps_it() -> void:
	var old := KeyBinds.new().to_dict()
	old.erase("goal")
	old["interact"] = [KEY_J, 0]
	var k := KeyBinds.new()
	k.load_dict(old)
	assert_eq(k.key_at("interact", 0), KEY_J)
	assert_not_null(k.key_at("goal", 0))
	assert_ne(k.key_at("goal", 0), KEY_J)
	assert_ne(k.key_at("goal", 0), 0)
