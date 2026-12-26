extends GutTest
## はじまりの場面（2026-12-26 作り直し）：灯りを受け継ぐまでは平らな2D、受け継ぐと立体。十年後に町で目がさめる。

func _index(steps: Array, op: String, from := 0) -> int:
	for i in range(from, steps.size()):
		if String(steps[i][0]).trim_suffix("&") == op:
			return i
	return -1

func _said(steps: Array) -> String:
	var out := ""
	for st in steps:
		if String(st[0]).begins_with("say"):
			out += st[2] + "\n"
	return out

func test_flat_until_the_light_is_passed_on():
	var steps := StoryOpening.steps()
	var rise := _index(steps, "f_rise")
	assert_gt(rise, 0)
	for i in rise:
		var op := String(steps[i][0]).trim_suffix("&")
		assert_false(op in ["look", "turn", "turn_to", "zoom"], "平らな絵の間は、向きを変えない（%s）" % op)
		if op == "stage":
			assert_true(steps[i][1].has("flat"), "平らな絵で始まる")
	var look := _index(steps, "look")
	assert_gt(look, rise, "立体になってから、自分で向きを変える")
	assert_string_contains(steps[look][2], "うらへ まわれ")

func test_everyone_in_the_flat_part_has_a_picture():
	var steps := StoryOpening.steps()
	var known: Array = FlatMap.PEOPLE + FlatMap.BIG + ["fire"]
	for i in _index(steps, "f_rise"):
		var st: Array = steps[i]
		if String(st[0]).begins_with("stage"):
			for id in st[1]["actors"]:
				assert_has(known, st[1]["actors"][id][0], id)
		elif String(st[0]).begins_with("spawn"):
			assert_has(known, st[2], st[1])

## ガルドの合言葉は、はじまりと、灯りを受け継いだあとの2回。隠れる場所も同じ
func test_the_lesson_comes_back():
	var said := _said(StoryOpening.steps())
	assert_string_contains(said, StoryOpening.LESSON)
	assert_string_contains(said, "対の お守り")
	assert_string_contains(said, "つぎは、わたしが おに")
	var map: HeightMap = SceneSets.load_set("village")[0]
	assert_false(map.is_wall(Vector2i(StoryOpening.HIDE)))

func test_four_lights_fall():
	var stars := StoryOpening.steps().filter(func(st): return String(st[0]).begins_with("f_star"))
	assert_eq(stars.size(), 4, "四つの地方へ落ちる光")

func test_parts_make_the_whole():
	var n := 0
	for i in StoryOpening.parts().size():
		var part := StoryOpening.steps(i + 1)
		n += part.size()
		if i < 3:
			assert_eq(part[0][0], "stage")
	assert_eq(n, StoryOpening.steps().size())

func test_ten_years_have_passed_in_town():
	var words := ""
	for p in Story.people("town"):
		words += "".join(Story.lines(p, {}))
	assert_string_contains(words, "十年")
	assert_false("この町の 町長" in words, "十年いっしょに暮らしたので、名のらない")

## セナは、黒い外とうのことを、かけら8つか砦の前で話す。町で聞いていれば、砦では別の話になる
func test_sena_tells_about_the_cloak_once():
	var sena: Dictionary = Story.people("town")[0]
	var fort: Dictionary = Story.people("mv_4")[0]
	assert_string_contains("".join(Story.lines(sena, {"frag8": true})), "外とう")
	assert_string_contains("".join(Story.lines(fort, {})), "外とう")
	var again := "".join(Story.lines(fort, {"told": true}))
	assert_false("外とう" in again)
	assert_string_contains(again, "うらへ まわってみろ")
	assert_eq(Story.lines(fort, {"told": true}).size(), Story.lines(fort, {}).size(), "場面のページの数は同じ")
