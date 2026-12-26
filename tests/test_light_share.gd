extends GutTest
## 灯りわけ（2026-12-26 夜）：終盤に目覚める、足もとに灯りを置く力。

func _map(rows: Array) -> HeightMap:
	var m := HeightMap.new(Vector2i(rows[0].length(), rows.size()))
	for y in rows.size():
		for x in rows[y].length():
			m.set_height(Vector2i(x, y), int(rows[y][x]))
	return m

func test_wider_from_high_ground():
	var flat := _map(["000000000", "000000000", "000000000", "000000000", "000000000"])
	var cliff := _map(["000033333", "000033333", "000033333", "000033333", "000033333"])
	assert_eq(LightShare.overlook(flat, Vector2i(4, 2)), 0)
	assert_eq(LightShare.overlook(cliff, Vector2i(4, 2)), 3)
	assert_eq(LightShare.overlook(cliff, Vector2i(3, 2)), 0, "下からは、見おろしていない")
	assert_gt(LightShare.radius_for(3), LightShare.radius_for(0))

func test_place_costs_mana_and_waits():
	var m := _map(["000", "000", "000"])
	var l := LightShare.new()
	var mana := Mana.new()
	assert_true(l.place(m, HeightMap.cell_center(Vector2i(1, 1)), 0, mana))
	assert_eq(mana.value, float(Mana.BASE_MAX - LightShare.COST))
	assert_false(l.place(m, Vector2.ZERO, 0, mana), "待ち時間")
	assert_eq(mana.value, float(Mana.BASE_MAX - LightShare.COST), "置けなければ減らない")
	assert_false(l.update(LightShare.SECONDS - 0.1))
	assert_true(l.active)
	assert_true(l.update(0.2), "消えた合図")
	assert_false(l.active)
	l.update(LightShare.WAIT)
	mana.value = 3.0
	assert_false(l.place(m, Vector2.ZERO, 0, mana), "マナが足りない")

func test_does_not_light_higher_ground():
	var m := _map(["000", "000", "000"])
	var l := LightShare.new()
	l.place(m, Vector2(24, 24), 1, Mana.new())
	assert_true(l.lights(Vector2(30, 24), 0))
	assert_true(l.lights(Vector2(30, 24), 1))
	assert_false(l.lights(Vector2(30, 24), 2), "灯りより高い所は照らせない")
	assert_false(l.lights(Vector2(24 + LightShare.RADIUS + 60, 24), 0))

func test_holds_a_bridge_only_after_it_is_seen():
	var m := _map(["33000333", "33000333"])
	var b := PhantomBridge.make(m, Vector2i(1, 0), Vector2i.RIGHT, 3)
	var l := LightShare.new()
	l.place(m, HeightMap.cell_center(b.start), 3, Mana.new())
	assert_false(l.holds(b), "まだ見つけていない橋は、照らしても出ない")
	b.update(m, b.view_angle(), b.start, 0.1, 3)
	assert_true(b.solid)
	b.held = l.holds(b)
	assert_true(b.held)
	assert_false(b.update(m, b.view_angle() + PI, b.start, 2.0, 3), "向きを変えても消えない")
	assert_true(b.solid)
	assert_eq(b.alpha(b.view_angle() + PI), 1.0, "絵も消えない")
	l.put_out()
	b.held = l.holds(b)
	assert_true(b.update(m, b.view_angle() + PI, b.start, 0.1, 3))
	assert_false(b.solid)

## 前の割り当てを保存していても、新しい動作のキーが重なって ぜんぶ元に戻ったりしない
func test_new_key_does_not_reset_saved_binds():
	var k := KeyBinds.new()
	assert_eq(k.key_at("light", 0), KEY_G)
	var old := k.to_dict()
	old.erase("light")
	old["hook"] = [KEY_G]
	old["spin"] = [KEY_X]
	var n := KeyBinds.new()
	n.load_dict(old)
	assert_eq(n.key_at("hook", 0), KEY_G)
	assert_eq(n.key_at("spin", 0), KEY_X, "変えたキーは残る")
	assert_ne(n.key_at("light", 0), KEY_G)
	assert_ne(n.key_at("light", 0), 0, "灯りわけにも、空いているキーが付く")
