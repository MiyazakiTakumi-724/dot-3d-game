extends GutTest
## たき火の断片記憶（StoryRecall 1〜5）：第1部でネタバレせず闇の騎士の伏線を張るフラッシュバックのテスト。

const FORBIDDEN_LEGACY := [
	"灯りの村", "灯りの瞳", "ガルド", "リナ", "ダン", "十年",
	"対のお守り", "こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ",
	"灯り守", "かたぐるま",
]
const FORBIDDEN_SPOILERS := [
	"魂を入れ替", "入れ替わ", "本物の勇者", "元・闇の騎士", "俺が闇の騎士", "闇の騎士だ", "お前が闇の騎士",
]

func _fl(seen: Array, last := 0) -> Dictionary:
	var out := {StoryRecall.LAST: last}
	for n in seen:
		out[StoryScenes.seen_flag("recall:%d" % n)] = true
	return out

func _said(id: String) -> String:
	var out := ""
	for o in StoryScenes.build(id)["steps"]:
		if String(o[0]).begins_with("say"):
			out += o[2] + "\n"
	return out

func _valid_look(look: String) -> bool:
	return look in ["hero", "eye", "eyelet"] \
		or ActorModels.has_person(look) \
		or StoryProps.has(look) \
		or ActorSprite.KINGS.has(look) \
		or ActorSprite.BOSSES.has(look) \
		or ActorSprite.ENEMIES.has(look) \
		or look in ActorSprite.PROP_LOOKS

func test_more_recalls_open_as_region_bosses_fall():
	assert_eq(StoryRecall.COUNT, 5)
	assert_eq(StoryRecall.open_count(0), 1)
	assert_eq(StoryRecall.open_count(1), 3)
	assert_eq(StoryRecall.open_count(4), StoryRecall.COUNT)

func test_goes_around_in_order():
	assert_eq(StoryRecall.next({}, 0), 1)
	assert_eq(StoryRecall.next(_fl([1], 1), 0), 1, "1つしかなければ、同じ断片")
	assert_eq(StoryRecall.next(_fl([1], 1), 1), 2)
	assert_eq(StoryRecall.next(_fl([1, 2, 3, 4, 5], 5), 4), 1)

func test_fresh_until_seen():
	assert_true(StoryRecall.fresh({}, 0))
	assert_false(StoryRecall.fresh(_fl([1], 1), 0))
	assert_true(StoryRecall.fresh(_fl([1], 1), 2))
	assert_false(StoryRecall.fresh(_fl([1, 2, 3, 4, 5], 5), 4))

func test_all_five_recalls_build_valid_stages_and_actors():
	var ids := StoryRecall.all_ids()
	assert_eq(ids.size(), 5)
	for id in ids:
		assert_true(StoryScenes.all_ids().has(id), id)
		var ops: Array = StoryScenes.build(id)["steps"]
		var stages := ops.filter(func(o): return o[0] == "stage")
		assert_gt(stages.size(), 0, "%s に舞台がある" % id)
		for s in stages:
			var info: Dictionary = s[1]
			assert_true(SceneSets.has(info["set"]), "%s の舞台が存在する：%s" % [id, info["set"]])
			var map: HeightMap = SceneSets.load_set(info["set"])[0]
			for aid in info.get("actors", {}):
				var a: Array = info["actors"][aid]
				assert_true(_valid_look(a[0]), "%s の見た目：%s (%s)" % [id, a[0], aid])
				var cell := Vector2i(a[1])
				assert_true(map.in_bounds(cell), "%s の位置が範囲内：%s @ %s" % [id, aid, cell])
				assert_false(map.is_void(cell), "%s の位置が穴でない：%s @ %s" % [id, aid, cell])
				assert_false(map.is_wall(cell), "%s の位置が壁でない：%s @ %s" % [id, aid, cell])

func test_recall_1_keeps_hero_sprite_out_of_past_stage():
	var steps: Array = StoryScenes.build("recall:1")["steps"]
	var stages := steps.filter(func(o): return o[0] == "stage")
	assert_gt(stages.size(), 0)
	for s in stages:
		var actors: Dictionary = s[1].get("actors", {})
		assert_false(actors.has("hero"), "魂入れ替え前の回想舞台に主人公の体を出さない")
		for aid in actors:
			assert_ne(actors[aid][0], "hero", "魂入れ替え前の回想舞台に hero 見た目を使わない")
	var fade_idx := -1
	for i in steps.size():
		if String(steps[i][0]).begins_with("fade"):
			fade_idx = i
			break
	assert_gt(fade_idx, 0, "暗転してから現在の反応に移る")
	for i in fade_idx:
		if String(steps[i][0]).begins_with("say"):
			assert_ne(steps[i][1], "hero", "暗転前の過去独白は主人公スプライトではなく地の文で語る")
	assert_true(steps.slice(fade_idx).any(func(o): return String(o[0]).begins_with("say") and o[1] == "hero"), "暗転後に現在の主人公の反応がある")

func test_recall_2_triggers_heros_doubt():
	assert_eq(StoryRecall.NOTICE, 2)
	assert_false(StoryRecall.notice_due({}, 0), "地方ボスを倒すまでは自動発火しない")
	assert_true(StoryRecall.notice_due({}, 1), "地方ボス1体撃破で自動発火する")
	assert_false(StoryRecall.notice_due(_fl([StoryRecall.NOTICE]), 1), "1回見たら再発火しない")
	assert_false(StoryRecall.notice_due({LightMemory.FLAG: true}, 1), "第2部以降は自動発火しない")
	var steps: Array = StoryScenes.build("recall:%d" % StoryRecall.NOTICE)["steps"]
	var said := _said("recall:%d" % StoryRecall.NOTICE)
	assert_true(steps.any(func(o): return String(o[0]).begins_with("say") and o[1] == "hero"), "主人公自身が違和感を口にする")
	assert_true("なんだ、今の" in said and "夢" in said, "recall:2 で主人公の疑問が芽生える（目の呪いの夢だと思いこむ）")

func test_recalls_plant_clues_without_act1_spoilers_or_legacy_lore():
	var all_said := ""
	for id in StoryRecall.all_ids():
		all_said += _said(id)
	for name_val in StoryRecall.NAMES.values():
		all_said += "\n" + String(name_val)
	for word in FORBIDDEN_LEGACY:
		assert_false(word in all_said, "旧設定語が混入していない：%s" % word)
	for word in FORBIDDEN_SPOILERS:
		assert_false(word in all_said, "第1部ネタバレが混入していない：%s" % word)
	# 不穏な伏線要素が含まれる（黒い籠手・目の声・俺口調）
	assert_true("黒い" in all_said, "黒い鎧・籠手の伏線")
	assert_true("俺" in all_said, "粗暴な俺口調の独白")

func test_recall_dialogue_fits_box_limits():
	for id in StoryRecall.all_ids():
		for st in StoryScenes.build(id)["steps"]:
			if not String(st[0]).begins_with("say"):
				continue
			var lines: PackedStringArray = String(st[2]).split("\n")
			assert_lte(lines.size(), 3, "%s 3行以内：%s" % [id, st[2]])
			for line in lines:
				assert_lte(line.length(), 28, "%s 28文字以内：%s" % [id, line])

## 第1部の断片で「主人公＝闇の騎士」と分かってしまわないこと（2027-01-02 レビュー）
func test_recalls_do_not_give_the_answer_away():
	for n in range(1, 5):
		var id := "recall:%d" % n
		for st in StoryScenes.build(id)["steps"]:
			if st[0] == "stage":
				for a in st[1].get("actors", {}).values():
					assert_false(ActorSprite.KINGS.has(a[0]), id + "：闇の騎士の姿を見せない")
		var said := _said(id)
		for giveaway in ["俺の剣", "見下ろしてる", "俺の記憶なのか", "俺が、あんなこと"]:
			assert_false(giveaway in said, "%s：答えを言わない（%s）" % [id, giveaway])
