extends GutTest
## 品物の説明の箱（2026-11-30 ユーザーの指摘：文字が画面の外へはみ出し、黒い背景の大きさが文字と合っていない。
## カーソルをしばらく合わせてから出す）。

func _tip() -> ItemTip:
	var t := ItemTip.new()
	add_child_autofree(t)
	return t

func _anchor() -> Button:
	var b := Button.new()
	b.size = Vector2(20, 20)
	add_child_autofree(b)
	return b

## 箱の中に文字が収まり、箱は画面（320×180）の中にある。
func _assert_fits(t: ItemTip) -> void:
	var box := Rect2(t.position, t.size)
	assert_gte(box.position.x, 0.0, "左にはみ出さない")
	assert_lte(box.end.x, 320.0, "右にはみ出さない")
	assert_lte(box.end.y, 180.0, "下にはみ出さない")
	for l in [t._title, t._body]:
		var r := Rect2(t.position + l.position, l.get_combined_minimum_size().max(l.size))
		assert_lte(r.end.x, box.end.x + 0.5, "文字が箱の右からはみ出さない：%s" % l.text)
		assert_lte(r.end.y, box.end.y + 0.5, "文字が箱の下からはみ出さない：%s" % l.text)

func test_tip_at_right_edge_stays_on_screen():
	var t := _tip()
	t.show_item("ether", 3, Vector2(300, 40))
	_assert_fits(t)

func test_box_fits_short_text():
	var t := _tip()
	t.show_item("potion", 2, Vector2(40, 40))
	_assert_fits(t)
	assert_lt(t.size.x, ItemTip.MAX_W - 20.0, "短い説明なら箱もせまい")

func test_long_text_wraps_inside_box():
	var t := _tip()
	t.show_item("money", 0, Vector2(250, 150))
	_assert_fits(t)
	assert_lte(t.size.x, ItemTip.MAX_W + 0.5)

func test_equipment_tip_fits_at_bottom_right():
	var t := _tip()
	t.show_item("staff_fire_3", 1, Vector2(316, 176))
	_assert_fits(t)

func test_tip_waits_before_showing():
	var t := _tip()
	var b := _anchor()
	t.hover("potion", 2, b, func(): return Vector2(40, 40))
	assert_false(t.visible, "すぐには出ない")
	t._process(ItemTip.HOVER_DELAY * 0.5)
	assert_false(t.visible, "少しでは出ない")
	t._process(ItemTip.HOVER_DELAY * 0.6)
	assert_true(t.visible, "しばらく合わせると出る")
	assert_eq(t.item_id, "potion")

func test_leaving_before_delay_cancels():
	var t := _tip()
	var b := _anchor()
	t.hover("potion", 2, b, func(): return Vector2(40, 40))
	t._process(ItemTip.HOVER_DELAY * 0.5)
	t.unhover(b)
	t._process(ItemTip.HOVER_DELAY)
	assert_false(t.visible)

func test_moving_to_another_item_restarts_wait():
	var t := _tip()
	var b := _anchor()
	var b2 := _anchor()
	t.hover("potion", 2, b, func(): return Vector2(40, 40))
	t._process(ItemTip.HOVER_DELAY * 0.8)
	t.unhover(b)
	t.hover("ether", 1, b2, func(): return Vector2(60, 40))
	t._process(ItemTip.HOVER_DELAY * 0.5)
	assert_false(t.visible, "別の品物に移ると待ち直す")
	t._process(ItemTip.HOVER_DELAY * 0.6)
	assert_true(t.visible)
	assert_eq(t.item_id, "ether")

## 装備のページは、ボタンの左に出す（右に出すとボタンに重なる）。
func test_left_side_tip_is_left_of_anchor():
	var t := _tip()
	var b := _anchor()
	b.position = Vector2(200, 60)
	t.hover("sword_flame", 1, b, func(): return b.global_position, true)
	t._process(ItemTip.HOVER_DELAY + 0.05)
	assert_true(t.visible)
	assert_lte(t.position.x + t.size.x, 200.0)
	_assert_fits(t)

## カタログにあるすべての品物で、文字が黒い背景からはみ出さないこと
func test_all_catalog_items_fit_inside_box():
	var t := _tip()
	var ids: Array = [ItemCatalog.MONEY]
	ids.append_array(ItemCatalog.ITEMS.keys())
	ids.append_array(ItemCatalog.MATERIALS.keys())
	ids.append_array(ItemCatalog.TOOLS.keys())
	ids.append_array(ItemCatalog.ARROWS.keys())
	ids.append_array(ItemCatalog.KEYS.keys())
	for id in ids:
		t.show_item(id, 99, Vector2(180, 90))
		_assert_fits(t)
		assert_lte(t.size.x, ItemTip.MAX_W + 2.0, id)
