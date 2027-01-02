extends GutTest
## ボスの名前とタイトル・品物・操作名の表示。

func test_every_boss_has_its_own_name():
	var seen := {}
	for g in BossKind.DATA:
		var n := BossKind.given(g)
		assert_ne(n, "", g)
		assert_false(seen.has(n), n + " は1体だけの名前")
		seen[n] = true
		if not g in ["闇の王", "ブライト"]:
			assert_ne(n, g, g + " に名前がある")
			for c in n:
				assert_true(c.unicode_at(0) >= 0x30a0 and c.unicode_at(0) <= 0x30ff or c == "と", n + " はカタカナ")

func test_title_shows_the_kind_and_the_name():
	assert_eq(BossKind.title("岩転がしの巨人"), "岩転がしの巨人 ムート")
	assert_eq(BossKind.title("双子（左）"), "双子 ルクスとノクス")
	assert_eq(BossKind.title("らせん塔の番人"), "忘却の番人 クロノ")
	assert_eq(BossKind.title("ブライト"), "塔の目", "闇の騎士を倒すまでは、名前を出さない")
	assert_eq(BossKind.title("ブライト", true), "ブライト")
	assert_eq(BossKind.bar_text("ブライト", false, false, true), "ブライト")

func test_dark_knight_display_name_has_no_legacy_alias():
	assert_eq(BossKind.DISPLAY_KIND["闇の王"], "闇の騎士")
	assert_eq(BossKind.DISPLAY_KIND["らせん塔の番人"], "忘却の番人")
	assert_false(BossKind.NAMES.has("闇の王"))
	assert_eq(BossKind.title("闇の王"), "闇の騎士")
	assert_eq(BossKind.title("闇の王", true), "闇の騎士")
	assert_eq(BossKind.given("闇の王"), "闇の騎士")
	assert_eq(BossKind.given("闇の王", true), "闇の騎士")
	assert_eq(BossKind.bar_text("闇の王", false, false, true), "闇の騎士")
	assert_eq(BossKind.bar_text("らせん塔の番人", false, false), "忘却の番人 クロノ")

func test_names_fit_above_the_boss_bar():
	for g in BossKind.DATA:
		for text in [BossKind.bar_text(g, false, false, true), BossKind.bar_text(g, true, true, true)]:
			assert_lte(UiText.SMALL_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, 164.0, text)
	assert_eq(BossKind.bar_text("岩転がしの巨人", true, true), "ムート（怒り）　崩れた！")

func test_materials_tell_who_drops_them():
	assert_string_contains(ItemCatalog.describe("giant_core"), "ムート")
	assert_string_contains(ItemCatalog.describe("dark_crest"), "闇の騎士")
	assert_string_contains(ItemCatalog.describe("gear"), "忘却の番人 クロノ")

func test_rebranded_title_items_and_keybinds():
	assert_eq(TitleMenu.GAME_TITLE, "俺は勇者じゃない！")
	assert_eq(TitleMenu.GAME_SUBTITLE, "― I Am Not the Hero! ―")
	assert_eq(ProjectSettings.get_setting("application/config/name"), "俺は勇者じゃない！")
	assert_eq(ProjectSettings.get_setting("application/config/custom_user_dir_name"), "LanternEye")
	assert_eq(ItemCatalog.name_of("keepsake"), "黒騎士の割れた紋章")
	assert_eq(ItemCatalog.name_of("dark_crest"), "黒騎士の紋章")
	assert_eq(ItemCatalog.name_of("ember_stone"), "記憶石")
	assert_eq(ItemCatalog.name_of("charm_cup"), "勇者の杯")
	assert_false(ItemCatalog.describe("keepsake").contains("ガルド"))
	assert_false(SettingsPanel.PAD_LINES.any(func(l): return l.contains("おもかげ灯し")))
