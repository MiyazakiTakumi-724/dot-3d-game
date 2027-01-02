extends GutTest
## たき火で見る悪い夢（StoryRecall 1〜5）。だれの記憶なのかは、できるだけ分からないようにする（2027-01-02 ユーザー）。

const FORBIDDEN_LEGACY := [
	"灯りの村", "灯りの瞳", "ガルド", "リナ", "ダン", "十年",
	"対のお守り", "こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ",
	"灯り守", "かたぐるま",
]
## 夢の持ち主に気づかせる言葉
const GIVEAWAYS := [
	"騎士", "鎧", "籠手", "兜", "剣", "刃", "黒い", "命令", "刈", "狩", "奪", "塔の目", "ブライト", "石段", "入れ替", "勇者",
	"俺の記憶", "俺が、あんなこと", "見下ろ",
]

func _fl(seen: Array) -> Dictionary:
	var out := {}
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
	return look in ["hero", "eye"] \
		or ActorModels.has_person(look) \
		or StoryProps.has(look) \
		or ActorSprite.KINGS.has(look) \
		or ActorSprite.BOSSES.has(look) \
		or ActorSprite.ENEMIES.has(look) \
		or look in ActorSprite.PROP_LOOKS

func test_one_new_dream_after_each_lord():
	assert_eq(StoryRecall.COUNT, 5)
	assert_eq(StoryRecall.due({}, 0, true), 1)
	assert_eq(StoryRecall.due(_fl([1]), 0, true), 0, "ぬしを倒すまで、次の夢は見ない")
	assert_eq(StoryRecall.due(_fl([1]), 1, true), 2)
	assert_eq(StoryRecall.due(_fl([1, 2, 3]), 4, true), 4, "見ていない夢を、順番に1つずつ")
	assert_eq(StoryRecall.due(_fl([1, 2, 3, 4, 5]), 4, true), 0)

func test_the_first_dream_comes_away_from_the_town():
	assert_eq(StoryRecall.due({}, 0, false), 0, "旅立つ前の町では見ない")
	assert_eq(StoryRecall.due(_fl([1]), 1, false), 2, "あとの夢は、町のたき火でも見る")

func test_no_more_dreams_once_he_remembers():
	assert_eq(StoryRecall.due({Story.REVEAL_FLAG: true}, 4, true), 0)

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

func test_the_dreamer_is_never_shown():
	for id in StoryRecall.all_ids():
		var steps: Array = StoryScenes.build(id)["steps"]
		for st in steps:
			if st[0] != "stage":
				continue
			for aid in st[1].get("actors", {}):
				var look: String = st[1]["actors"][aid][0]
				assert_false(ActorSprite.KINGS.has(look), id + "：闇の騎士の姿を見せない")
				assert_false(look in ["hero", "real_hero", "eye"], "%s：主人公・勇者・塔の目の姿も見せない（%s）" % [id, look])

func test_nothing_tells_whose_dream_it_is():
	for id in StoryRecall.all_ids():
		var said := _said(id)
		for word in GIVEAWAYS + FORBIDDEN_LEGACY:
			assert_false(word in said, "%s：答えを言わない（%s）" % [id, word])
		for st in StoryScenes.build(id)["steps"]:
			if String(st[0]).begins_with("say"):
				assert_true(st[1] in ["", "hero"], "%s：夢の中で、だれかの名前を出して話させない" % id)

func test_he_wakes_up_and_wonders():
	for id in StoryRecall.all_ids():
		var steps: Array = StoryScenes.build(id)["steps"]
		var dark := -1
		for i in steps.size():
			if String(steps[i][0]).begins_with("fade") and steps[i][1] == 0.0:
				dark = i
		assert_gt(dark, 0, id + "：夢は、暗くなって終わる")
		for i in steps.size():
			if String(steps[i][0]).begins_with("say"):
				assert_eq(steps[i][1] == "hero", i > dark, id + "：夢の間は地の文、目がさめてから主人公")
		assert_true(steps.slice(dark).any(func(o): return String(o[0]).begins_with("say")), id)

func test_he_blames_the_curse_of_the_eye():
	var all_said := ""
	for id in StoryRecall.all_ids():
		all_said += _said(id)
	assert_string_contains(all_said, "目の呪い", "目の呪いの悪い夢だと思っている")
	assert_string_contains(all_said, "返して", "あとで、奪った側の記憶だったと分かる手がかり")
	assert_string_contains(all_said, "やめるんだ", "あとで、本物の勇者の声だったと分かる手がかり")

func test_recall_dialogue_fits_box_limits():
	for id in StoryRecall.all_ids():
		for st in StoryScenes.build(id)["steps"]:
			if not String(st[0]).begins_with("say"):
				continue
			var lines: PackedStringArray = String(st[2]).split("\n")
			assert_lte(lines.size(), 3, "%s 3行以内：%s" % [id, st[2]])
			for line in lines:
				assert_lte(line.length(), 28, "%s 28文字以内：%s" % [id, line])
