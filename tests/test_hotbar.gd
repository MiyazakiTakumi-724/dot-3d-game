extends GutTest
## 手に持つアイテム：1 鉄球、2 剣、3 弓、4 杖、5 道具。持っていない武器は選べない。

func test_default_is_iron_ball():
	assert_eq(Hotbar.new().selected, Hotbar.Item.IRON_BALL)

func test_select_tool_and_back():
	var h := Hotbar.new()
	assert_true(h.select_slot(5))
	assert_eq(h.selected, Hotbar.Item.TOOL)
	assert_true(h.select_slot(1))
	assert_eq(h.selected, Hotbar.Item.IRON_BALL)

func test_out_of_range_slot_ignored():
	var h := Hotbar.new()
	h.select_slot(5)
	assert_false(h.select_slot(0))
	assert_false(h.select_slot(6))
	assert_eq(h.selected, Hotbar.Item.TOOL)

func test_weapon_needs_ownership():
	var h := Hotbar.new()
	var eq := Equipment.new()
	assert_false(h.select_slot(2, eq))
	assert_eq(h.selected, Hotbar.Item.IRON_BALL)
	eq.gain("sword_1")
	assert_true(h.select_slot(2, eq))
	assert_eq(h.selected, Hotbar.Item.SWORD)

## ゲームパッドの十字キー下で、持っている物だけを順に持ちかえる（2026-11-29）
func test_step_skips_weapons_not_owned():
	var h := Hotbar.new()
	var eq := Equipment.new()
	assert_true(h.step(1, eq))
	assert_eq(h.selected, Hotbar.Item.TOOL, "剣・弓・杖を持っていなければ、鉄球の次は道具")
	assert_true(h.step(1, eq))
	assert_eq(h.selected, Hotbar.Item.IRON_BALL, "最後の次は最初")
	assert_true(h.step(-1, eq))
	assert_eq(h.selected, Hotbar.Item.TOOL)
