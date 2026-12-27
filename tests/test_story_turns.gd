extends GutTest
## 平らな絵から立体へ変わるとき、人の立つ所を変えない（2026-12-27 01:32 のユーザーの指摘
## 「3Dに遷移したタイミングとダンの立ち位置が違いすぎて分かりにくい」）。決まりは docs/superpowers/specs/2026-12-27-story-policy.md。
## ・絵だけに出る人（paint）は使わない。絵の中の人は、立体でも同じ人
## ・立体で新しく見えてよい人（solid）は、家や戸のうら・まっくらな所（unseen）に かくれていた人だけ

const CTX := {"pages": ["あ", "い", "う", "え", "お", "か", "き", "く", "け", "こ", "さ"], "got": 12, "lava": "show", "again": false, "near": "奥の森"}

## [場面の id, 舞台の設定] を、平らな絵の舞台ごとに集める。
func _flat_stages() -> Array:
	var out := []
	for id: String in StoryScenes.all_ids():
		for s in StoryScenes.build(id, CTX)["steps"]:
			if s[0] == "stage" and s[1].has("flat"):
				out.append([id, s[1]])
	return out

func test_there_are_flat_stages():
	var ids := _flat_stages().map(func(r): return r[0])
	for id in ["prologue", "mt_after", "mt_memory", "cs_memory", "true_prelude", "end_break"]:
		assert_has(ids, id)

func test_nobody_is_only_in_the_picture():
	for r in _flat_stages():
		assert_false(r[1]["flat"].has("paint"), "%s：%s" % [r[0], r[1]["set"]])

func test_people_who_appear_only_in_the_round_were_hidden():
	for r in _flat_stages():
		var st: Dictionary = r[1]
		var flat: Dictionary = st["flat"]
		var deco: Dictionary = SceneSets.load_set(st["set"])[1]["deco"]
		for id in flat.get("solid", []):
			assert_has(st["actors"], id, r[0])
			var c := Vector2i((st["actors"][id][1] as Vector2).round())
			var dark: bool = flat.get("unseen", []).any(func(u: Rect2i) -> bool: return u.has_point(c))
			var behind := range(1, 4).any(func(i: int) -> bool: return deco.get(c + Vector2i(0, i), "") == "house")
			assert_true(dark or behind, "%s：%s は、見えない所にいる %s" % [r[0], id, c])

## 絵の中で、だれかと ぴったり重なって立っている人がいない（同じ人の2人目を置いていない）
func test_no_twins():
	for r in _flat_stages():
		var actors: Dictionary = r[1]["actors"]
		var twins := []
		for a in actors:
			for b in actors:
				if a < b and actors[a][0] == actors[b][0] and actors[a][0] in FlatMap.PEOPLE + ["giant", "king", "roland"] and (actors[a][1] as Vector2).distance_to(actors[b][1]) <= 0.9:
					twins.append([a, b])
		assert_eq(twins, [], r[0])

## 平らな絵で出てくる人や物には、みな 2Dの絵がある（ないと、村の男の絵で かかれてしまう）
func test_everything_in_the_picture_has_art():
	for id: String in StoryScenes.all_ids():
		var flat := {}
		for s in StoryScenes.build(id, CTX)["steps"]:
			var looks := []
			match String(s[0]):
				"stage":
					flat = s[1].get("flat", {})
					if not flat.is_empty():
						for who in s[1]["actors"]:
							if not who in flat.get("solid", []):
								looks.append(s[1]["actors"][who][0])
				"f_turn", "f_rise": flat = {}
				"spawn", "morph": looks = [s[2]]
			if not flat.is_empty():
				for look in looks:
					assert_true(look in FlatMap.PEOPLE or look in FlatMap.BIG or look == "fire", "%s：%s の 2Dの絵" % [id, look])

## 操作の案内（Q・E か 右ドラッグ）を出すのは、はじめて回す所（はじまりの裏口さがし）だけ（2026-12-27 05:18 のユーザーの決定「初回以外は操作のガイドいらない」）
func test_the_guide_is_shown_only_the_first_time():
	var shown := []
	var turns := 0
	for id: String in StoryScenes.all_ids():
		for s in StoryScenes.build(id, CTX)["steps"]:
			if s[0] in ["look", "f_turn"]:
				turns += 1
				if s.size() > 2 and s[2] != "":
					shown.append([id, s[2]])
	assert_gt(turns, 8)
	assert_eq(shown, [["prologue", Story.turn_hint()]])

## 裏口は、木の列の切れ目にぴったり はまる（2026-12-27 05:18 のユーザーの指摘「裏口のドアの位置ずれてるよ」）
func test_the_back_gate_stands_in_the_row_of_trees():
	for set_name in ["village_back", "ruin"]:
		var got: Array = SceneSets.load_set(set_name)
		var gate := VillagePlaces.GATE
		assert_false(got[0].is_wall(gate), "%s：裏口は通れる" % set_name)
		assert_false(got[0].is_wall(gate + Vector2i(0, -1)), "%s：外へ出られる" % set_name)
		for side in [-1, 1]:
			assert_has(got[1]["deco"], gate + Vector2i(side, 0), "%s：裏口のすぐとなりが木" % set_name)
