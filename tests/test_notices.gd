extends GutTest
## お知らせの見た目（2027-01-02）：大事な知らせは上の帯、拾った物と小さな知らせは右の札、できない理由と操作の案内は手に持つ物の箱の上の小さな枠。

var f: Node

func before_each() -> void:
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	f._title_time = 0.0

func _n() -> Notices:
	return f.notices

func test_important_news_waits_its_turn_and_is_never_lost() -> void:
	f.notice("ひとつめ", 3.0, Notices.Kind.BAND)
	f.notice("ふたつめ\n下の行", 3.0, Notices.Kind.BAND)
	f.notice("ふたつめ\n下の行", 3.0, Notices.Kind.BAND)
	assert_eq(_n().band()["title"], "ひとつめ")
	_n().step(Notices.HURRY + 0.01)
	assert_eq(_n().band()["title"], "ふたつめ", "次が待っていれば、早めに替わる")
	assert_eq(_n().band()["subs"], ["下の行"])
	_n().step(2.0)
	assert_true(_n().band_on(), "最後の1つは、決めた秒だけ出す")
	_n().step(1.1)
	assert_false(_n().band_on(), "同じ知らせは、2回出さない")

func test_small_news_does_not_push_the_important_one_away() -> void:
	f.notice("ぬしを倒した！", 4.0, Notices.Kind.BAND)
	f._on_picked("potion", 1)
	f.notice("マナが足りない", 1.0)
	assert_eq(_n().band()["title"], "ぬしを倒した！")
	assert_eq(_n().cards().size(), 1)
	assert_eq(f.prompt_text(), "マナが足りない")

func test_the_same_thing_adds_up_in_one_card() -> void:
	f._on_picked(ItemCatalog.MONEY, 5)
	f._on_picked(ItemCatalog.MONEY, 7)
	assert_eq(_n().cards().size(), 1)
	assert_string_contains(_n().cards()[0]["text"], "12")

## ぬしを倒したときのように、いろいろな物を一度に拾っても、どれも一度は出る。
func test_cards_are_three_at_most_and_the_rest_wait() -> void:
	var ids := ["potion", "potion_m", "herb", "potion_l", "scale"]
	for id in ids:
		f._on_picked(id, 1)
	f.notice("岩が砕けた！", 1.5, Notices.Kind.CARD)
	var seen := {}
	for i in 200:
		assert_lte(_n().cards().size(), Notices.MAX_CARDS)
		for c in _n().cards():
			seen[c["text"]] = maxf(seen.get(c["text"], 0.0), c["t"])
		_n().step(0.1)
	assert_eq(_n().cards().size(), 0)
	assert_eq(seen.size(), ids.size() + 1)
	for t in seen:
		assert_gt(seen[t], 1.2, "%s：読めるだけ出ている" % t)

## 大きな帯や実績の知らせが出ている間も、札が下の箱や枠に重ならない。
func test_cards_keep_off_the_hotbar() -> void:
	for i in 3:
		f.notice("知らせ%d\n二行目" % i, 3.0, Notices.Kind.CARD)
	f.hud.toast("実績", "崖から落として 敵を倒す")
	_bottom_ok()
	f.notice("技能を覚えた！\n" + "あ".repeat(40), 4.0, Notices.Kind.BAND)
	_bottom_ok()

func _bottom_ok() -> void:
	var bottom: float = _n().column_top() + f.hud.toast_height()
	assert_gt(_n().cards().size(), 0)
	for c in _n().cards():
		bottom += Notices.card_height(c) + 2.0
	assert_lte(bottom - 2.0, Notices.CARDS_LOW)

## 実績の知らせは、上の帯と一緒には出さない（主人公にかぶさる）。帯のあとに、決めた秒だけ出す。
func test_the_achievement_waits_for_the_band() -> void:
	f.notice("ぬしを倒した！", 3.0, Notices.Kind.BAND)
	f.hud.toast("実績", "岩転がしの巨人 ムートを倒す")
	assert_false(f.hud.toast_on())
	f.hud._step_toast(2.9)
	_n().step(3.1)
	assert_true(f.hud.toast_on())
	f.hud._step_toast(Hud.TOAST_SECONDS - 0.1)
	assert_true(f.hud.toast_on())
	f.hud._step_toast(0.2)
	assert_false(f.hud.toast_on())

func test_the_key_is_boxed() -> void:
	assert_eq(Notices.split_key("F：話す（ミナ）", "F"), ["F", "話す（ミナ）"])
	assert_eq(Notices.split_key("矢がない", "F"), ["", "矢がない"])
	assert_eq(Notices.split_key("Ａボタン：門を開ける", "Ａボタン"), ["Ａボタン", "門を開ける"])

func test_the_goal_hides_while_the_band_is_out() -> void:
	assert_false(_n().band_on())
	assert_true(f.hud.shows_goal())
	f.notice("東から、魔物が来る", 2.0, Notices.Kind.BAND)
	assert_false(f.hud.shows_goal())
	_n().step(2.1)
	assert_true(f.hud.shows_goal())

func test_news_waits_while_a_scene_is_playing() -> void:
	f.notice("塔の封印が解けた", 3.0, Notices.Kind.BAND)
	FieldScenes.play(f, "raid_dinner")
	for i in 50:
		_n()._process(0.1)
	assert_true(_n().band_on(), "場面の間は時間が進まない")
	assert_false(_n().visible)
	f.cutscene.skip_all()
	_n()._process(0.0)
	assert_true(_n().visible)

## ぬしを倒してすぐ場面が始まる：読めた「倒した！」は、場面のあとに残さない。続きのある知らせは残す。
func test_a_line_already_read_does_not_come_back_after_the_scene() -> void:
	f.notice("ブライトを倒した！", 4.0, Notices.Kind.BAND)
	_n()._process(1.0)
	FieldScenes.play(f, "raid_dinner")
	_n()._process(0.1)
	assert_false(_n().band_on())
	f.cutscene.skip_all()
	f.notice("闇の騎士を倒した！\n霧が薄くなった", 4.0, Notices.Kind.BAND)
	_n()._process(1.0)
	FieldScenes.play(f, "raid_dinner")
	_n()._process(0.1)
	assert_true(_n().band_on())

func test_the_area_name_uses_the_band_when_it_is_free() -> void:
	f._title_time = 2.0
	assert_eq(_n().shown()["title"], f.area.title)
	f.notice("大事な知らせ", 2.0, Notices.Kind.BAND)
	assert_eq(_n().shown()["title"], "大事な知らせ")

func test_long_lines_are_folded_to_fit_the_screen() -> void:
	for text in ["回避ステップを覚えた！\n移動しながら Ctrl か C：回避ステップ（止まって押すとしゃがみ）のように、とても長い説明", "あ".repeat(60)]:
		var b := Notices.band_of(text, 3.0)
		assert_lte(Notices.band_size(b).x, 312.0)
		assert_eq(String(b["title"]) + "".join(b["subs"]), text.replace("\n", ""), "言葉は落とさない")
	for id in BossKind.DATA:
		assert_lte(Notices.band_size(Notices.band_of("%sを倒した！\n霧の谷の霧が薄くなった（草原・沼の小道の南）" % BossKind.title(id, true), 3.0)).x, 312.0)

## どの知らせも、種類を決めてある（書き忘れると、できない理由と同じ小さな枠に出てしまう）。
func test_big_news_is_marked_as_big() -> void:
	f._on_boss_part_died(_boss("mt_5"))
	assert_true(_n().band_on())
	assert_string_contains(_n().band()["title"], "ムートを倒した")

func _boss(area_id: String) -> Boss:
	f.enter_area(area_id, Vector2i(6, 6))
	f._title_time = 0.0
	f.bosses[0].walker.alive = false
	return f.bosses[0]
