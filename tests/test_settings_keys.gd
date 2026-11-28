extends GutTest
## 設定の「操作とキー」のページ（2026-11-29）

func _panel() -> SettingsPanel:
	var p := SettingsPanel.new()
	p.setup(GameSettings.new())
	add_child_autofree(p)
	p.show_controls(true)
	return p

func test_press_new_key_assigns_and_applies():
	var p := _panel()
	watch_signals(p)
	p.wait_key("interact", 0)
	assert_true(p.waiting_key())
	p.press_key(KEY_G)
	assert_false(p.waiting_key())
	assert_eq(p.settings.keys.key_at("interact", 0), KEY_G)
	assert_signal_emitted(p, "changed", "保存する")
	assert_eq(KeyBinds.label("interact"), "G", "画面の「G：開ける」も変わる")
	p.reset_keys()
	assert_eq(KeyBinds.label("interact"), "F")

func test_escape_cancels_and_backspace_clears():
	var p := _panel()
	p.wait_key("hook", 0)
	p.press_key(KEY_ESCAPE)
	assert_eq(p.settings.keys.key_at("hook", 0), KEY_R, "Esc はやめるだけ")
	p.wait_key("move_left", 1)
	p.press_key(KEY_BACKSPACE)
	assert_eq(p.settings.keys.key_at("move_left", 1), 0, "BS で外す")
	p.wait_key("move_left", 0)
	p.press_key(KEY_BACKSPACE)
	assert_eq(p.settings.keys.key_at("move_left", 0), KEY_A, "最後の1つは外せない")
	p.reset_keys()

func test_pad_page_toggles():
	var p := _panel()
	p.show_pad(true)
	p.wait_key("hook", 0)
	p.show_pad(false)
	assert_false(p.waiting_key(), "切りかえたら待つのをやめる")
