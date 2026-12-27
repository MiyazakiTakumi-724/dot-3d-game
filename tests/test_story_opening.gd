extends GutTest
## はじまりの場面（2026-12-26 作り直し）：灯りを受け継ぐまでは平らな2D、受け継ぐと立体。ミナと二人で逃げて、十年後の町へ。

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
	assert_string_contains(steps[look][2], Story.MOTTO)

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

## ガルドの合言葉「見える ものが、すべてじゃない」は、見つけたあとに出てくる。家のうらからの呼び声は「こっちだぞ」（ユーザーの決定）
func test_the_lesson_comes_back():
	var said := _said(StoryOpening.steps())
	assert_gt(said.split("すべてじゃない").size(), 2, "はじめに聞いて、裏口をさがすときに思い出す")
	assert_false("うらへ まわれ" in said, "合言葉を変えた（2026-12-26 22:30 のユーザーの決定）")
	var garde := StoryOpening.steps(1).filter(func(st): return st[0] == "say" and st[1] == "garde")
	assert_string_contains(garde[0][2], "こっちだぞ")
	assert_string_contains(said, "対の お守り")
	for at in [StoryOpening.HIDE, StoryOpening.GATE, StoryOpening.GATE + Vector2(0, 1)]:
		var map: HeightMap = SceneSets.load_set("village_back")[0]
		assert_false(map.is_wall(Vector2i(at)), "歩いて行ける所 %s" % at)

## ユーザーの決定（2026-12-26）：二回目のかくれんぼはなくし、向きを変えて裏口を見つけて逃げる
func test_the_back_gate_is_found_by_turning():
	var steps := StoryOpening.steps()
	var rise := _index(steps, "f_rise")
	var look := _index(steps, "look", rise)
	var go := _index(steps, "go", look)
	assert_gt(look, rise)
	assert_gt(go, look, "見つけてから、自分で歩いて行く")
	assert_string_contains(steps[go][2], "うらぐち")
	var gate := steps.filter(func(st): return st[0] == "spawn" and st[2] == "backgate")
	assert_eq(gate.size(), 1)
	assert_false(_said(steps).contains("わたしが おに"))
	assert_false(_said(steps).contains("かくれんぼ しよ"))

## 「兄さん、おそいね」から三日たって、黒い王が来る。入ってきたら、父だけでなく みんながそっちを見る（2026-12-26 22:30 のユーザーの指摘）
func test_the_king_comes_days_later_and_everyone_turns():
	var steps := StoryOpening.steps()
	var late := -1
	var king := _index(steps, "spawn", _index(steps, "f_glow"))
	for i in steps.size():
		if steps[i][0] == "say" and "おそいね" in steps[i][2]:
			late = i
		if String(steps[i][0]).begins_with("spawn") and steps[i][2] == "king" and king >= 0:
			king = i
			break
	assert_gt(late, 0)
	assert_gt(king, late)
	assert_true(steps.slice(late, king).any(func(st): return String(st[0]).begins_with("title") and "三日" in st[1]), "あいだに三日")
	assert_eq(steps[king + 1], ["watch", "king"], "入ってきたら、立っている人が みんな見る")

## 灯りをわたす前に、村のしきたりが分かり、母が別れを言う
func test_the_light_is_explained_before_it_is_passed_on():
	var steps := StoryOpening.steps()
	var before := _said(steps.slice(0, _index(steps, "f_orb")))
	for word in ["目を さまさせない", "灯り守", "わたしから\nあなたへ", "早く なっちゃった"]:
		assert_string_contains(before, word)
	assert_string_contains(StoryOpening.LEGEND, "受け継ぐ")
	var after := _said(steps.slice(_index(steps, "f_orb"), _index(steps, "f_rise")))
	assert_string_contains(after, "もっと")
	assert_string_contains(after, "生きて")

## 父がたおれたら、みんなが声を上げ、主人公がかけよる
func test_everyone_reacts_when_father_falls():
	var steps := StoryOpening.steps()
	var fall := -1
	for i in steps.size():
		if steps[i][0] == "pose" and steps[i][1] == "dan" and steps[i][2] == "down":
			fall = i
			break
	assert_gt(fall, 0)
	var next := steps.slice(fall, _index(steps, "f_orb"))
	for who in ["lina", "kid1", "granny"]:
		assert_true(next.any(func(st): return String(st[0]).begins_with("say") and st[1] == who), who + " が声を上げる")
	# たおれるときに、みんなが父のほうを見ている（ユーザーの感想 18:51）
	var watch := steps.slice(0, fall).filter(func(st): return st[0] == "watch")
	assert_eq(watch.back()[1], "dan")
	for who in ["lina", "kid1", "hero", "baker", "granny"]:
		assert_has(watch.back()[2], who, who + " が父を目で追っている")
	# ユーザーの決定（2026-12-26 夜）：主人公が近づくと、もう息絶えている
	assert_false(next.any(func(st): return String(st[0]).begins_with("say") and st[1] == "dan"), "父は もう話さない")
	assert_false(next.any(func(st): return String(st[0]).begins_with("say") and st[1] == "man"), "若者の言葉はなくした（ユーザーの決定）")
	var told := next.filter(func(st): return st[0] == "say" and st[1] == "").map(func(st): return st[2])
	assert_eq(told.size(), 2, "主人公が たしかめて、ナレーションで知らせる")
	assert_string_contains(told[0], "胸に")
	assert_string_contains(told[1], "息を していなかった")
	assert_true(next.any(func(st): return st[0] == "walk" and st[1] == "hero"), "主人公が父のそばへ")
	assert_true(next.any(func(st): return String(st[0]).begins_with("emote") and st[1] == "hero" and st[2] == "tear"))

## ユーザーの決定（2026-12-26 夜）：ミナも いっしょに逃げる。「ただ がむしゃらに 走った」のあと、そのまま十年後の町でセナと話す
func test_mina_runs_away_with_the_hero():
	var steps := StoryOpening.steps()
	var gate := _index(steps, "go", _index(steps, "f_rise"))
	var after := steps.slice(gate)
	for who in ["hero", "kid1"]:
		assert_true(after.any(func(st): return String(st[0]).trim_suffix("&") == "vanish" and st[1] == who), who + " が裏口から出る")
	var run := after.filter(func(st): return st[0] == "stage")
	assert_eq(run.size(), 4, "走る場面と、灯りの中に見る 町での日々（三つ）。十年後は、町でそのまま始まる")
	assert_string_contains(_said(after), "どうして たすかったのか", "黒い王が すぐうしろにいたのに 生きている。わけは StoryMina の _valley で見せる")
	assert_has(run[0][1]["actors"], "hero")
	assert_has(run[0][1]["actors"], "kid1")
	assert_string_contains(_said(after), "ただ がむしゃらに 走った")
	assert_string_contains(_said(after), "覚えて いない")
	# 主人公が ひざをつき、王が目の前に来た所で、灯りの記憶がとぎれる（2026-12-27。続きは StoryMina の _valley、同じ場所から）
	var steps_run := StoryOpening.steps(4)
	var knee := _index(steps_run, "pose")
	assert_eq(steps_run[knee], ["pose", "hero", "kneel"])
	assert_gt(_index(steps_run, "fade", knee), knee)
	assert_lt(StoryOpening.KING_NEAR.distance_to(StoryOpening.FALL), 3.0, "王は、すぐ うしろまで来ている")
	var wake := StoryScenes.build("wake", {"pages": Story.lines(Story.people("town")[0], {}), "gift": true})
	assert_false(wake["steps"].any(func(st): return st[0] == "pose" and st[2] == "down"), "町では、もう起きている")
	assert_has(wake["people"], "mina")
	assert_false("三日" in _said(wake["steps"]))

## ユーザーの決定（18:51）：さいごに、母が 子どもたちの出ていった裏口を ふりかえる
func test_mother_looks_back():
	var part := StoryOpening.steps(3)
	var gone := -1
	for i in part.size():
		if part[i][0] == "vanish" and part[i][1] == "hero":
			gone = i
	var back := part.slice(gone).filter(func(st): return st[0] == "face" and st[1] == "lina")
	assert_eq(back.map(func(st): return st[2]), ["gate", "king"], "裏口を見て、また王へ向きなおる")

func test_four_lights_fall():
	var night := StoryOpening.steps(2)
	var behind := _index(night, "stage", 1)  # 家のうらの ふたりの場面から
	var stars := night.slice(behind).filter(func(st): return String(st[0]).begins_with("f_star"))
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
	assert_false("三日" in words, "三日 ねむっていた話は なくした")

## セナは、黒い外とうがガルドのものだと知っていて、戦う前は言えない。主人公がお守りを見て知ってから、打ち明ける（2026-12-28）
func test_sena_keeps_the_cloak_to_herself_until_he_knows():
	var sena: Dictionary = Story.people("town")[0]
	var fort: Dictionary = Story.people("mv_4")[0]
	for f in [{}, {"frag4": true}, {"frag8": true}]:
		assert_false("外とう" in "".join(Story.lines(sena, f)))
	assert_string_contains("".join(Story.lines(sena, {"frag8": true})), "言えない")
	var before := "".join(Story.lines(fort, {}))
	assert_false("外とう" in before)
	assert_string_contains(before, "帰って きたら、話す")
	assert_string_contains("".join(Story.lines(fort, {"garde_known": true})), "札")
	var after := "".join(Story.lines(sena, {"garde_known": true, "dark_king": true}))
	assert_string_contains(after, "ガルドの 外とう")
	assert_string_contains(after, "ふたりとも", "ミナも いっしょに くるまれていた")

# ---------------------------------------------------------------- 2026-12-27 の決定（docs/superpowers/specs/2026-12-27-story-policy.md）

func _find(steps: Array, want: Callable, from := 0) -> int:
	for i in range(from, steps.size()):
		if want.call(steps[i]):
			return i
	return -1

## 対のお守りを渡すわけ：旅に出る人と待つ人が、半分ずつ持つ しきたり。そでをつかんで放さないので、その場で割って渡す
func test_the_charm_is_a_promise_to_come_back():
	var day := StoryOpening.steps(1)
	var grab := _find(day, func(st): return st[0] == "pose" and st[1] == "hero" and st[2] == "reach")
	var why := _find(day, func(st): return st[0] == "say" and "はんぶんずつ" in st[2])
	var whole := _find(day, func(st): return st[0] == "spawn" and st[2] == "charm_whole")
	var half := _find(day, func(st): return st[0] == "spawn" and st[2] == "charm")
	assert_gt(grab, 0)
	assert_gt(why, grab, "そでをつかまれてから、しきたりを話す")
	assert_gt(whole, grab)
	assert_gt(half, whole, "一つの札を、目の前で割る")
	assert_gt(_find(day, func(st): return st[0] == "spawn" and st[2] == "charm_b"), whole, "もう半分は ガルドが持つ")
	assert_string_contains(_said(day), "もとの ひとつに 戻す")
	assert_string_contains(_said(day), "かならず 帰って くる")

## 塔を上るガルドを、リナが心配する。四つの星が落ちるのは、塔の目がひらいたから
func test_lina_watches_the_climb():
	assert_string_contains(_said(StoryOpening.steps(1)), "本当に のぼるの")
	var night := StoryOpening.steps(2)
	var torch := night.filter(func(st): return st[0] == "f_torch").map(func(st): return st[1])
	assert_eq(torch, [0, 1, 2, 3, 4, 5, -1], "窓を一つずつ上って、てっぺんで消える")
	var out := _find(night, func(st): return st[0] == "f_torch" and st[1] == -1)
	var eye := _find(night, func(st): return st[0] == "f_eye" and st[1] == 1)
	var star := _find(night, func(st): return String(st[0]).begins_with("f_star"))
	assert_gt(eye, out)
	assert_gt(star, eye, "目がひらいてから、星が落ちる")
	assert_eq(night.filter(func(st): return String(st[0]).begins_with("f_star")).size(), 5, "塔から一つ落ちるのが見えて、家のうらで四つ見る")
	assert_string_contains(_said(night), "気をつけて")
	assert_string_contains(_said(night), "……兄さん")
	assert_false(night.any(func(st): return String(st[0]).begins_with("emote") and st[1] == "lina" and st[2] in ["heart", "note"]), "リナだけは、よろこばない")

## 灯りの話をはじめて聞く夕ぐれに、忘れていくことも教わる
func test_forgetting_is_told_before_the_light_is_passed_on():
	var said := _said(StoryOpening.steps(3).slice(0, _index(StoryOpening.steps(3), "f_orb")))
	for word in ["見えるように なるの", "わすれて いくの", "ミナの ことも", "そばに いる 人に\n聞く", "ダンに 聞いて ばっかり"]:
		assert_string_contains(said, word)

## 母は、忘れられるつもりで灯りをわたす（灯りに残るとは知らない）
func test_mother_thinks_she_will_be_forgotten():
	var part := StoryOpening.steps(3)
	var after := _said(part.slice(_index(part, "f_orb"), _index(part, "f_rise")))
	assert_string_contains(after, "わすれちゃう")
	assert_string_contains(after, "生きてて くれたら")
	assert_false("ずっと そこに" in _said(StoryOpening.steps()))

## ミナの父は、パン屋。「その子の 手を、はなすな」と、ミナを送り出す
func test_minas_father_sends_them_off():
	var part := StoryOpening.steps(3)
	assert_eq(StoryOpening.NAMES["baker"], "ミナの 父")
	var go := _find(part, func(st): return st[0] == "say" and st[1] == "baker" and "はなすな" in st[2])
	assert_gt(go, _find(part, func(st): return st[0] == "say" and "息を" in st[2]), "父がたおれたあと")
	assert_string_contains(_said(part.slice(go)), "おとうさん")
	assert_gt(_find(part, func(st): return st[0] == "say" and st[1] == "baker" and "パン" in st[2]), 0, "襲われる前に、ミナの父のパン屋だと分かる")
