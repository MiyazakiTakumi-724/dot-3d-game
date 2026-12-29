extends GutTest
## 主人公の絵（HeroModel、art/sprites/hero）。手に持つ物と防具が、姿で分かる。

const HELD := ["", "ball_1", "sword_1", "bow_1", "staff_none_1", "heal"]

func _colors(m: DirModel) -> Dictionary:
	var img := m.sheet.tex.get_image()
	var pal := m.sheet.palette.get_image()
	var r := m.rects[0]
	var out := {}
	for y in r.size.y:
		for x in r.size.x:
			var i := roundi(img.get_pixel(int(r.position.x) + x, int(r.position.y) + y).r * 255.0)
			if i > 0:
				out[pal.get_pixel(i, 0).to_html(false)] = true
	return out

## 持ち物ごとに、立つ・歩く・しゃがむ・しのび足・のけぞる・回避の絵がある
func test_every_item_has_its_own_carry_poses():
	var s := HeroModel.sheet()
	for held in HELD:
		for pose: String in HeroModel.CARRY_POSES:
			var c := HeroModel.clip_of(held, pose)
			assert_true(s.has_clip(c), c)
			assert_true(c.begins_with(HeroModel.kind_of(held) + "_"), c)
	for k: String in HeroModel.ITEM_POSES:
		for p: String in HeroModel.ITEM_POSES[k]:
			assert_true(s.has_clip(p), p)
	for p: String in HeroModel.FREE_POSES:
		assert_true(s.has_clip(p), p)

## 持っていない物の動きは出ない（弓を持って剣を振る姿にならない）
func test_item_poses_need_the_item():
	assert_eq(HeroModel.clip_of("sword_1", "slash2"), "slash2")
	assert_eq(HeroModel.clip_of("bow_1", "slash2"), "bow_idle")
	assert_eq(HeroModel.clip_of("bow_1", "draw"), "draw")
	assert_eq(HeroModel.clip_of("sword_1", "climb"), "climb")

func test_kinds():
	assert_eq(["", "ball_star", "sword_king", "bow_sun", "staff_storm", "heal", "wall"].map(HeroModel.kind_of),
		["none", "ball", "sword", "bow", "staff", "heal", "none"])

## 絵の枚数：振る・歩く・立つは、向きが16、コマが2つ以上
func test_drawn_for_sixteen_directions():
	var s := HeroModel.sheet("sword_1")
	for c in ["sword_idle", "sword_walk", "slash", "slash2", "slash3", "die"]:
		assert_gt(s.count(c), 1, c)
		var m := s.frame(c, 0)
		assert_eq(m.rects.size(), DirModel.DIRS)
		assert_ne(m.rects[0], m.rects[4], c)

## 杖の先の玉の色が、杖の種類で違う。ランクが違っても、同じ種類なら同じ
func test_staff_orb_color():
	assert_eq(HeroModel.orb_color("staff_fire_2"), HeroModel.orb_color("staff_fire_3"))
	assert_ne(HeroModel.orb_color("staff_ice_2"), HeroModel.NONE_ORB)
	assert_eq(HeroModel.orb_color("staff_none_1"), HeroModel.NONE_ORB)
	assert_eq(HeroModel.skin_of("staff_fire_2", ""), HeroModel.skin_of("staff_fire_3", ""))
	assert_ne(HeroModel.skin_of("staff_fire_2", ""), HeroModel.skin_of("staff_ice_2", ""))
	assert_ne(_colors(HeroModel.build("staff_fire_3", "")), _colors(HeroModel.build("staff_ice_3", "")))

## 装備の品物は、どれも絵の色が用意してある（はじめの品物は、もとの色のまま）
func test_every_gear_has_its_colors():
	var plain := []
	for id: String in ItemCatalog.ITEMS:
		if ItemCatalog.slot(id) in [Equipment.Slot.BALL, Equipment.Slot.SWORD, Equipment.Slot.BOW, Equipment.Slot.STAFF, Equipment.Slot.ARMOR] and HeroModel.skin_of(id, "").is_empty() and HeroModel.skin_of("", id).is_empty():
			plain.append(id)
	assert_lte(plain.size(), 7, str(plain))

## 防具を着ると、服の色が変わる。同じ組み合わせの絵は使い回す
func test_armor_shows_on_body():
	assert_ne(_colors(HeroModel.build("", "")), _colors(HeroModel.build("", "armor_knight")))
	assert_same(HeroModel.build("bow_1", "armor_chain"), HeroModel.build("bow_1", "armor_chain"))
	assert_ne(HeroModel.build("bow_1", ""), HeroModel.build("bow_1", "armor_chain"))

## 鉄球の種類で色が違う。地面の鉄球は、手に持つ鉄球と同じ色
func test_ground_ball_matches_held_ball():
	assert_ne(_colors(HeroModel.build("ball_1", "")), _colors(HeroModel.build("ball_heavy", "")))
	assert_same(HeroModel.ball_model("ball_1"), HeroModel.ball_model("ball_1"))
	assert_ne(HeroModel.ball_model("ball_heavy"), HeroModel.ball_model("ball_1"))
	var ground := _colors(HeroModel.ball_model("ball_star"))
	var held := _colors(HeroModel.build("ball_star", ""))
	var same := ground.keys().filter(func(c): return held.has(c))
	assert_gte(same.size(), 3, "%s と %s" % [ground.keys(), held.keys()])

## 装い（★の挑戦のごほうび）は、どれも色が違う。名前に「勇者」を使わない（ユーザーの決定）
func test_every_style_looks_different():
	var keep := HeroModel.style
	var looks := []
	for st: String in HeroModel.STYLES:
		HeroModel.style = st
		looks.append(_colors(HeroModel.build("", "")))
		assert_false("勇者" in HeroModel.STYLES[st]["title"])
	HeroModel.style = keep
	for i in looks.size():
		for j in range(i + 1, looks.size()):
			assert_ne(looks[i], looks[j])

## 前の姿の名前（step_l など）でも、歩くコマが出る。倒れた姿は低い
func test_old_names_and_down():
	assert_eq((HeroModel.build("", "", "step_l") as DirModel).clip, "none_walk")
	assert_ne(HeroModel.build("", "", "step_l"), HeroModel.build("", "", "step_r"))
	assert_lt(HeroModel.build("", "", "down").size.z, HeroModel.build("", "").size.z)
