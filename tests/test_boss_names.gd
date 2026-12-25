extends GutTest
## ボスの名前（2026-12-26、ユーザーの「ボスそれぞれにも名前を付けて、ブライト、ガルドのような形」）。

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
	assert_eq(BossKind.title("ブライト"), "ブライト")

func test_the_dark_king_keeps_his_secret():
	assert_eq(BossKind.title("闇の王"), "闇の王", "正体は記憶のかけらで分かる")
	assert_eq(BossKind.title("闇の王", true), "闇の王 ガルド")

func test_names_fit_above_the_boss_bar():
	for g in BossKind.DATA:
		for text in [BossKind.bar_text(g, false, false, true), BossKind.bar_text(g, true, true, true)]:
			assert_lte(UiText.SMALL_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, 164.0, text)
	assert_eq(BossKind.bar_text("岩転がしの巨人", true, true), "ムート（怒り）　崩れた！")

func test_materials_tell_who_drops_them():
	assert_string_contains(ItemCatalog.describe("giant_core"), "ムート")
