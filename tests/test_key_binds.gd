extends GutTest
## キーの割り当て（2026-11-29、桜井さんの原則 #195）

func test_defaults():
	var k := KeyBinds.new()
	assert_eq(k.key_at("move_left", 0), KEY_A)
	assert_eq(k.key_at("move_left", 1), KEY_LEFT)
	assert_eq(k.key_at("interact", 0), KEY_F)
	assert_eq(k.key_at("interact", 1), 0, "2つめは空き")
	assert_eq(k.action_of(KEY_TAB), "inventory")
	assert_eq(k.action_of(KEY_ESCAPE), "")

func test_assign_free_key():
	var k := KeyBinds.new()
	assert_true(k.assign("interact", 1, KEY_G))
	assert_eq(k.key_at("interact", 1), KEY_G)
	assert_eq(k.action_of(KEY_G), "interact")

## ほかの動作が使っているキーを入れると、入れかわる（同じキーが2つの動作に付かない）
func test_assign_used_key_swaps():
	var k := KeyBinds.new()
	assert_true(k.assign("interact", 0, KEY_R))
	assert_eq(k.key_at("interact", 0), KEY_R)
	assert_eq(k.key_at("hook", 0), KEY_F, "鉤縄には調べるの前のキー")
	assert_true(k.assign("move_left", 1, KEY_A), "同じ動作のもう1つのキーなら、2つを入れかえる")
	assert_eq(k.key_at("move_left", 0), KEY_LEFT)
	assert_eq(k.key_at("move_left", 1), KEY_A)

## 入れかえで、ほかの動作のキーがなくなるときは入れない
func test_assign_refuses_to_leave_action_without_key():
	var k := KeyBinds.new()
	assert_false(k.assign("interact", 1, KEY_R), "調べるの2つめは空きなので、鉤縄のキーがなくなる")
	assert_eq(k.key_at("hook", 0), KEY_R)
	assert_eq(k.key_at("interact", 1), 0)

func test_fixed_keys_cannot_be_assigned():
	var k := KeyBinds.new()
	for key in [KEY_ESCAPE, KEY_F11, KEY_1, KEY_5]:
		assert_false(k.assign("interact", 0, key))
	assert_eq(k.key_at("interact", 0), KEY_F)

func test_clear_keeps_at_least_one_key():
	var k := KeyBinds.new()
	assert_true(k.clear("move_left", 0))
	assert_eq(k.key_at("move_left", 0), KEY_LEFT, "残ったキーが前へ")
	assert_eq(k.key_at("move_left", 1), 0)
	assert_false(k.clear("move_left", 0), "最後の1つは消せない")

func test_save_and_load_roundtrip():
	var k := KeyBinds.new()
	k.assign("interact", 0, KEY_G)
	k.assign("cam_left", 1, KEY_Z)
	var k2 := KeyBinds.new()
	k2.load_dict(k.to_dict())
	assert_eq(k2.key_at("interact", 0), KEY_G)
	assert_eq(k2.key_at("cam_left", 1), KEY_Z)
	assert_eq(k2.to_dict(), k.to_dict())

func test_broken_save_falls_back_to_defaults():
	var k := KeyBinds.new()
	k.load_dict({"interact": [KEY_R], "hook": [KEY_R], "spin": "x", "move_up": [KEY_ESCAPE]})
	assert_eq(k.key_at("spin", 0), KEY_SPACE, "壊れた値は前のまま")
	assert_eq(k.key_at("move_up", 0), KEY_W, "割り当てられないキーは入れない")
	assert_eq(k.to_dict(), KeyBinds.new().to_dict(), "同じキーが2つあれば、はじめに戻す")

## settings.json に一緒に保存する
func test_settings_keep_keys():
	var s := GameSettings.new()
	s.keys.assign("map", 0, KEY_N)
	var s2 := GameSettings.new()
	s2.load_dict(s.to_dict())
	assert_eq(s2.keys.key_at("map", 0), KEY_N)

## InputMap に入れると、そのキーで動作が起きる
func test_apply_to_input_map():
	var k := KeyBinds.new()
	k.assign("interact", 0, KEY_G)
	k.apply()
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_G
	ev.pressed = true
	assert_true(ev.is_action_pressed("interact"))
	assert_true(KeyBinds.event_is(ev, "interact"))
	ev.physical_keycode = KEY_F
	assert_false(KeyBinds.event_is(ev, "interact"), "前のキーはもう効かない")
	KeyBinds.new().apply()

func test_key_names_are_short():
	assert_eq(KeyBinds.key_name(KEY_UP), "↑")
	assert_eq(KeyBinds.key_name(KEY_F), "F")
	assert_eq(KeyBinds.key_name(0), "－")
	for a in KeyBinds.ACTIONS:
		for key in a[2]:
			assert_lte(KeyBinds.key_name(key).length(), 6, "%s" % key)
