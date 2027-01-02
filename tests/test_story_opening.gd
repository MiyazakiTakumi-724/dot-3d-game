extends GutTest
## プロローグ（ベッドの目覚めと旅立ち）および町での出発場面（wake）のテスト。

const FORBIDDEN_LEGACY := [
	"灯りの村", "灯りの瞳", "ガルド", "リナ", "ダン", "十年",
	"対のお守り", "こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ", "灯り守",
]
const FORBIDDEN_SPOILERS := [
	"魂を入れ替", "入れ替わ", "本物の勇者", "元・闇の騎士", "俺が闇の騎士", "闇の騎士だ",
]

func _said(steps: Array) -> String:
	var out := ""
	for st in steps:
		if String(st[0]).begins_with("say"):
			out += st[2] + "\n"
	return out

func _all_text(steps: Array) -> String:
	var out := _said(steps)
	for st in steps:
		if String(st[0]).begins_with("title"):
			out += st[1] + "\n"
	return out

func _valid_look(look: String) -> bool:
	return look in ["hero", "eye"] \
		or ActorModels.has_person(look) \
		or StoryProps.has(look) \
		or ActorSprite.KINGS.has(look) \
		or ActorSprite.BOSSES.has(look) \
		or ActorSprite.ENEMIES.has(look) \
		or look in ActorSprite.PROP_LOOKS

func test_bedroom_set_exists_and_loads():
	assert_true(SceneSets.has("bedroom"), "bedroom 舞台が登録されている")
	var loaded := SceneSets.load_set("bedroom")
	var map: HeightMap = loaded[0]
	var deco: Dictionary = loaded[1]["deco"]
	assert_eq(deco["theme"], "home", "木の床の室内テーマ")
	assert_gt(map.size.x, 8)
	assert_gt(map.size.y, 8)
	var walkable := 0
	for y in map.size.y:
		for x in map.size.x:
			var c := Vector2i(x, y)
			if not map.is_void(c) and not map.is_wall(c):
				walkable += 1
	assert_gt(walkable, 30, "ベッドと町人5人が十分に立てる広さ")

func test_opening_starts_in_bedroom_with_down_hero_and_five_townspeople():
	var part1 := StoryOpening.steps(1)
	assert_gt(part1.size(), 0)
	assert_eq(part1[0][0], "stage")
	var st: Dictionary = part1[0][1]
	assert_eq(st["set"], "bedroom", "ベッドの部屋から始まる")
	var actors: Dictionary = st["actors"]
	assert_has(actors, "bed", "ベッドがある")
	assert_has(actors, "lamp", "ランプがある")
	assert_has(actors, "hero", "主人公がいる")
	assert_gte(actors["hero"].size(), 4)
	assert_eq(actors["hero"][3], "down", "主人公はベッドに倒れたポーズで始まる")
	for who in ["mina", "sena", "mayor", "hana", "granny"]:
		assert_has(actors, who, "町人5人がベッドを囲んでいる（%s）" % who)

func test_opening_has_three_parts_and_valid_stages():
	assert_eq(StoryOpening.parts().size(), 3, "目覚め・町・数日後の模擬戦の3部")
	var sizes := 0
	for i in 3:
		var part := StoryOpening.steps(i + 1)
		sizes += part.size()
	assert_eq(sizes, StoryOpening.steps().size())
	var part2 := StoryOpening.steps(2)
	assert_eq(part2[0][0], "stage")
	assert_eq(part2[0][1]["set"], "village", "第2部ははじまりの町")
	for id in ["bad_end", "true_end"]:
		var sets: Array = StoryEnding.steps(id, {"got": 12}).filter(func(st): return st[0] == "stage").map(func(st): return st[1]["set"])
		assert_has(sets, part2[0][1]["set"], "%s の町も、はじまりと同じ町" % id)
	for st in StoryOpening.steps():
		if st[0] != "stage":
			continue
		var info: Dictionary = st[1]
		assert_true(SceneSets.has(info["set"]), "舞台が存在する：%s" % info["set"])
		var map: HeightMap = SceneSets.load_set(info["set"])[0]
		for id in info.get("actors", {}):
			var a: Array = info["actors"][id]
			assert_true(_valid_look(a[0]), "使える見た目：%s (%s)" % [a[0], id])
			var cell := Vector2i(a[1])
			assert_true(map.in_bounds(cell), "舞台の内側：%s @ %s" % [id, cell])
			assert_false(map.is_void(cell), "穴の上でない：%s @ %s" % [id, cell])
			assert_false(map.is_wall(cell), "壁の中でない：%s @ %s" % [id, cell])

## 目覚め：何も覚えていない → みんなが驚く → 目のしわざだと推測する → 主人公が、どういうことか尋ねる（2027-01-02 ユーザー）。
func test_waking_up_goes_from_surprise_to_a_guess_to_a_question():
	var steps := StoryOpening.steps(1)
	assert_ne(steps[1][0], "title", "はじめの『数日前…』の字幕は出さない")
	var said := _said(steps)
	assert_false("数日前" in said)
	assert_string_contains(said, "……ここはどこだ？\n頭が割れるみたいに痛い……。")
	var order := ["ここはどこだ", "誰だ？", "ミナだよ？", "勇者？", "まさか", "塔の目だ", "どういうことだ"]
	var at := -1
	for word in order:
		var i := said.find(word)
		assert_gt(i, at, "順番：%s" % word)
		at = i
	assert_true("息の仕方" in said, "命に関わる病として語られる")

## 町：ハナの顔を見て、さっきのミナも同じ顔をしていたと気づく。こわがらない。守るとはまだ言わない。
func test_the_town_shows_him_minas_face_not_fear():
	var said := _said(StoryOpening.steps(2))
	assert_string_contains(said, "どこの子だい？")
	assert_string_contains(said, "さっきのお前も、")
	assert_string_contains(said, "……悪かった。")
	for word in ["守る", "守りたい", "町のため", "救"]:
		assert_false(word in _said(StoryOpening.steps()), "まだ町を守るとは言わない：%s" % word)

## 数日後の模擬戦：自信がある → セナの手が一瞬止まる → 黒い画面に、歯が立たなかったと出る → 俺は勇者なんかじゃない。
func test_the_mock_fight_is_lost_on_a_black_screen():
	var steps := StoryOpening.steps(3)
	var titles := steps.filter(func(st): return String(st[0]).begins_with("title")).map(func(st): return st[1])
	assert_has(titles, "数日後")
	assert_has(titles, "まったく、歯が立たなかった。")
	var lost := steps.find_custom(func(st): return st[0] == "title" and st[1] == "まったく、歯が立たなかった。")
	var dark := false
	for i in lost:
		if String(steps[i][0]).begins_with("fade"):
			dark = steps[i][1] == 0.0
		if steps[i][0] == "stage":
			dark = false
	assert_true(dark, "黒い画面に出す")
	assert_true(steps.slice(0, lost).any(func(st): return String(st[0]).begins_with("emote") and st[1] == "sena" and st[2] == "dots"), "セナの手が一瞬止まる")
	assert_string_contains(_said(steps.slice(lost)), "俺は勇者なんかじゃない")
	assert_string_contains(_said(steps.slice(lost)), "三人だけの話")
	var on_stage: Dictionary = steps.filter(func(st): return st[0] == "stage")[0][1]["actors"]
	assert_false(on_stage.has("mayor") or on_stage.has("hana"), "負けたのを知るのは、セナとミナだけ")

## 旅立ちは自分の記憶と力のため。セナは町を離れられず、鉤縄と『高さを使え』をくれる。
func test_he_leaves_to_take_back_what_was_his():
	var run := RunState.new("town", Vector2i(10, 10))
	var sena: Dictionary = Story.people("town").filter(func(p): return p["id"] == "sena")[0]
	var said := _said(StoryScenes.build("wake", {"pages": Story.lines(sena, Story.flags(run)), "gift": true})["steps"])
	assert_string_contains(said, "取り返しに行く")
	assert_string_contains(said, "町を離れられない")
	assert_string_contains(said, "高さを使え")
	assert_string_contains(said, "四つの地方のぬし")

func test_opening_has_zero_legacy_lore_and_no_act1_spoilers():
	var text := _all_text(StoryOpening.steps())
	for name_val in StoryOpening.NAMES.values():
		text += "\n" + String(name_val)
	for word in FORBIDDEN_LEGACY:
		assert_false(word in text, "旧設定語が混入していない：%s" % word)
	for word in FORBIDDEN_SPOILERS:
		assert_false(word in text, "第1部ネタバレが混入していない：%s" % word)

func test_opening_and_wake_dialogue_fit_box_limits():
	var wake := StoryScenes.build("wake", {"pages": Story.HOOK_GIFT_PAGES, "gift": true})
	for group in [StoryOpening.steps(), wake["steps"]]:
		for st in group:
			if not String(st[0]).begins_with("say"):
				continue
			var lines: PackedStringArray = String(st[2]).split("\n")
			assert_lte(lines.size(), 3, "3行以内：%s" % st[2])
			for line in lines:
				assert_lte(line.length(), 28, "28文字以内：%s" % line)

func test_wake_scene_gives_hook_and_uses_new_names():
	assert_eq(StoryScenes.NAMES.get("hero"), "主人公")
	assert_eq(StoryScenes.NAMES.get("real_hero"), "本物の勇者")
	assert_eq(StoryScenes.NAMES.get("knight"), "闇の騎士")
	assert_eq(StoryOpening.NAMES.get("eye", "塔の目"), "塔の目")
	for name_val in StoryScenes.NAMES.values():
		for word in FORBIDDEN_LEGACY:
			assert_false(word in String(name_val), "NAMESに旧設定語なし：%s" % name_val)
	var wake := StoryScenes.build("wake", {"pages": Story.HOOK_GIFT_PAGES, "gift": true})
	var steps: Array = wake["steps"]
	assert_has(wake["people"], "sena")
	assert_has(wake["people"], "mina")
	assert_true(steps.any(func(st): return st[0] == "sfx" and st[1] == "chest"), "鉤縄を受け取る演出")
	assert_true(steps.any(func(st): return st[0] == "say" and st[1] == "sena" and "鉤縄" in st[2]), "セナが鉤縄を渡す")
	assert_true(steps.any(func(st): return st[0] == "say" and st[1] == "mina"), "ミナが見送る")
	var wake_text := _all_text(steps)
	for word in FORBIDDEN_LEGACY + ["ながれぼし", "胸の灯り"]:
		assert_false(word in wake_text, "wakeに旧設定語なし：%s" % word)
