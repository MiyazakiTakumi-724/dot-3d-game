class_name StoryMina
extends RefCounted
## ミナとセナの物語（『俺は勇者じゃない！』。2027-01-02 の直しで書き直した）。
## ・第1部（mina_ask:1..3 / sena_ask:1..3）：町のふだんの日。スープ・狩りの話・柵の修理。町への思い入れが、少しずつ育つ。
##   残した手がかりは、スープの好みが変わったことだけ（だれも、わけは言わない）。2つ目からは、町の襲撃（StoryRaid）のあと。
## ・第2部（mina_guilt）：何も知らずに待っていたミナに、本当のことを言えない。
## ・最上階前（mina_gate → mina_vow）：塔の門の前でミナと話し、自分の気持ちで町を守ると決める（RegionMemory.RESOLVE → Story.TOP_DOOR）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD

const NAMES := {
	"hero": "主人公",
	"mina": "ミナ",
	"mina_gate": "ミナ",
	"sena": "狩人のセナ",
	"mayor": "町長のバルド",
	"miro": "弟子のミロ",
	"hana": "ハナ",
}
## 塔の門の前で待っているミナ（Story.PEOPLE の id）
const WHO := "mina_gate"
## 町のふだんの話は、地方のぬし1体ごとに1つ。3つまで
const ASK_MAX := 3
## 舞台（village）で見せる話。ほかは、その場で話す
const ON_STAGE := ["mina_ask:1", "mina_ask:3"]
## 場面 → 次に続けて流す場面
const NEXT := {"mina_gate": "mina_vow"}

const LINES := {
	# 1体目のあと：夕方のスープ
	"soup": "おかえり！ 無事だったんだね。\n……スープ、できてるよ。",
	"soup_hot": "……あれ。からいの、\n苦手じゃなかった？",
	"soup_good": "いや、うまい。",
	"soup_more": "……そっか。\nじゃあ、今日はたくさん作るね。",
	"soup_hero": "……人と飯を食うのは、\n悪くないな。",
	# 2体目（襲撃）のあと：ハナの絵
	"draw": "ハナちゃんがね、\nあなたの絵を描いてたよ。\n……剣が、三本あったけど。",
	"draw_hero": "……盛りすぎだろ。",
	"draw_keep": "宝物にするんだって。\n枕の下に、しまってた。",
	"draw_end": "……そうか。",
	# 3体目のあと：柵を直す
	"fence_day": "みんなで柵を直す日",
	"fence_miro": "釘、打てるのか？",
	"fence_hero": "……打ったことはない。たぶん。",
	"fence_bent": "あ、曲がってる。",
	"fence_hana": "勇者様、へたっぴ！",
	"fence_shut": "……うるさい。",
	"fence_mayor": "ほっほ。曲がっておるほうが、\nよう抜けんわい。",
	"fence_mina": "……次は、塔に行くの？",
	"fence_tower": "ああ。あの目を止めないと、\n何度直しても、また壊される。",
	"fence_ask": "記憶は？",
	"fence_side": "……ついでに、取り返す。",
	# セナ：1 狩り・2 襲撃の礼・3 塔へ行く理由
	"hunt": "鉤縄、使えてるようだな。",
	"hunt_wait": "崖の上で待つ。風下で待つ。\n狩りは、ほとんど待つ仕事だ。",
	"hunt_bored": "……退屈そうだな。",
	"hunt_meat": "慣れれば、悪くない。\n今度、肉の焼き方を教えてやる。",
	"hunt_learn": "……それは、習っとくか。",
	"thanks": "……礼を言う。\nわたしひとりでは、\n手が足りなかった。",
	"thanks_hero": "俺だって、ぎりぎりだった。",
	"thanks_know": "知っている。\n北の崖から、見えていた。",
	"thanks_end": "……なら手伝えよ。",
	"why": "前は、記憶を取り返すと\n言っていたな。",
	"why_hero": "……今もそうだ。\nただ、それだけじゃなくなった。",
	"why_sena": "そうか。\n……なら、死ぬなよ。",
	# 第2部：ミナは何も知らない
	"guilt_glad": "おかえり！\n……塔が急に光ったから、\nずっと門の所で待ってたんだよ。",
	"guilt_all": "ハナちゃんも、おばあさんも。\nみんな、あなたの帰りを\n待ってるからね。",
	"guilt_stop": "（……やめてくれ。\nそんな顔で、俺を待たないでくれ）",
	"guilt_truth": "（みんなが待ってた勇者は、\n俺が斬ったんだ。\n……言えない）",
	"guilt_mina": "……どうしたの？\nどこか、痛い？",
	"guilt_hero": "……なんでもない。\nまだ、終わってないだけだ。",
	# 最上階前
	"gate_stop": "待って！\n……いちばん上へ、行くんだね。",
	"gate_alone": "ずっと、なにか\nひとりで抱えてるでしょ。",
	"gate_noask": "言いたくないなら、聞かない。",
	"gate_you": "でもね。ここまで\n町を守ってくれたのは、\n今ここにいる、あなただよ。",
	"gate_back": "だから……スープが\n冷めないうちに、ね。",
	"vow_kill": "（……俺は、勇者じゃない。\nあいつを斬ったのは、俺だ）",
	"vow_want": "（それでも――\nあの町を守りたい。\nこれだけは、俺の気持ちだ）",
	"vow_seal": "塔の最上階の封印が、\n静かに開いた。",
	"vow_go": "……ああ。行ってくる。\nあの目を、終わらせてくる。",
	"vow_mina": "うん。\n……気をつけて。",
}

static func has(id: String) -> bool:
	return id in all_ids()

static func all_ids() -> Array:
	return [
		"mina_ask:1", "mina_ask:2", "mina_ask:3",
		"sena_ask:1", "sena_ask:2", "sena_ask:3",
		"mina_guilt", "mina_gate", "mina_vow",
	]

## その場に立つ人（Story.PEOPLE の id）。
static func people(id: String) -> Array:
	if id in ON_STAGE:
		return []
	if id.begins_with("sena_ask"):
		return ["sena"]
	return [WHO] if id in ["mina_gate", "mina_vow"] else ["mina"]

## 黒い画面から始まる（前の場面から続く）か。
static func black(id: String) -> bool:
	return id in NEXT.values()

## いま話せる、町のふだんの話の id（なければ ""）。region は倒した地方のぬしの数。2つ目からは、町の襲撃のあと。
static func ask_due(person_id: String, seen: Dictionary, region: int) -> String:
	if not person_id in ["mina", "sena"] or region < 1 or seen.get(Story.REVEAL_FLAG, false):
		return ""
	if region >= TownRaid.REGION and not seen.get(TownRaid.DONE, false):
		return ""
	var id := "%s_ask:%d" % [person_id, mini(region, ASK_MAX)]
	return "" if seen.get(StoryScenes.seen_flag(id), false) else id

## 第2部（反転後、決意・クリア前）の罪悪感シーンがまだ再生されていないか。
static func guilt_due(person_id: String, seen: Dictionary, midpoint: bool, resolved := false, cleared := false) -> bool:
	return person_id == "mina" and midpoint and not resolved and not cleared and not seen.get(StoryScenes.seen_flag("mina_guilt"), false)

static func steps(id: String, _pages: Array) -> Array:
	match id:
		"mina_ask:1": return _soup()
		"mina_ask:2": return _drawing()
		"mina_ask:3": return _fence()
		"sena_ask:1": return _sena([["sena", "hunt"], ["sena", "hunt_wait"], ["hero", "hunt_bored"], ["sena", "hunt_meat"], ["hero", "hunt_learn"]])
		"sena_ask:2": return _sena([["sena", "thanks"], ["hero", "thanks_hero"], ["sena", "thanks_know"], ["hero", "thanks_end"]])
		"sena_ask:3": return _sena([["sena", "why"], ["hero", "why_hero"], ["sena", "why_sena"]])
		"mina_guilt": return _guilt()
		"mina_gate": return _gate()
	return _vow()

## 1体目のあと：夕方、たき火のそばでスープを食べる。好みが変わっていることに、ミナだけが気づきかける。
static func _soup() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "village", "air": "dusk", "bgm": "town", "cam": Vector2(14.5, 8.6), "angle": 0.1,
			"actors": {
				"f": ["fire", Vector2(14.5, 7.8)],
				"hero": ["hero", Vector2(10.8, 9.2), E],
				"mina": ["mina", Vector2(15.8, 8.8), W],
				"hana": ["child", Vector2(18.2, 9.6), W],
				"granny": ["granny", Vector2(17.2, 8.0), W],
			},
		}],
		["light", "f", 95],
		["walk&", "hero", Vector2(13.2, 8.8), 46.0],
		["wait", 0.5],
		["emote", "mina", "!"],
		["hop&", "mina"],
		["sync"],
		["face", "hero", "mina"],
		["say", "mina", t["soup"]],
		["fade", 0.0, 0.5],
		["pose", "hero", "kneel"],
		["pose", "mina", "kneel"],
		["zoom", 2.0, 0.01],
		["wait", 0.4],
		["fade", 1.0, 0.6],
		["wait", 0.5],
		["emote", "mina", "?", 1.1],
		["say", "mina", t["soup_hot"]],
		["say", "hero", t["soup_good"]],
		["emote", "mina", "dots", 1.3],
		["say", "mina", t["soup_more"]],
		["zoom", 1.0, 0.8],
		["hop&", "hana", 2],
		["pose", "hero", ""],
		["face", "hero", "hana"],
		["wait", 0.9],
		["face", "hero", "f"],
		["wait", 0.4],
		["say", "hero", t["soup_hero"]],
		["fade", 0.0, 0.8],
	]

## 2体目（襲撃）のあと：ハナがかいた絵の話（その場）。
static func _drawing() -> Array:
	var t := LINES
	return [
		["emote", "mina", "!"],
		["walk", "mina", "hero", 78.0],
		["face", "hero", "mina"],
		["zoom&", 2.0, 0.8],
		["cam&", "hero", 0.8],
		["say", "mina", t["draw"]],
		["emote&", "hero", "dots", 1.2],
		["say", "hero", t["draw_hero"]],
		["hop&", "mina"],
		["say", "mina", t["draw_keep"]],
		["face", "hero", S],
		["wait", 0.5],
		["say", "hero", t["draw_end"]],
		["zoom", 1.0, 0.6],
	]

## 3体目のあと：襲撃で壊れた柵を、町の人と直す。ここから、塔を目指すわけが変わる。
static func _fence() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "village", "air": "dawn", "bgm": "town", "cam": Vector2(14.7, 12.2), "angle": 0.0, "dark": true,
			"actors": {
				"f1": ["fence", Vector2(11.5, 11.5)],
				"f2": ["fence", Vector2(12.5, 11.5)],
				"f3": ["fence_broken", Vector2(13.5, 11.5)],
				"f4": ["fence_broken", Vector2(16.5, 11.5)],
				"f5": ["fence", Vector2(17.5, 11.5)],
				"hero": ["hero", Vector2(13.5, 12.6), N, "kneel"],
				"miro": ["smith", Vector2(12.0, 12.6), E],
				"hana": ["child", Vector2(15.0, 12.9), W],
				"mayor": ["elder", Vector2(16.4, 12.6), W],
				"mina": ["mina", Vector2(18.4, 13.0), W],
			},
		}],
		["title&", t["fence_day"], 2.0],
		["fade", 1.0, 0.8],
		["wait", 1.4],
		["zoom&", 2.0, 0.8],
		["wait", 0.6],
		["say", "miro", t["fence_miro"]],
		["say", "hero", t["fence_hero"]],
		["pose", "hero", "reach"],
		["sfx", "block", -6.0],
		["wait", 0.35],
		["sfx", "block", -6.0],
		["wait", 0.35],
		["sfx", "crack", -6.0],
		["pose", "hero", ""],
		["emote", "hero", "!"],
		["say", "miro", t["fence_bent"]],
		["hop&", "hana", 2],
		["say", "hana", t["fence_hana"]],
		["face", "hero", "hana"],
		["say", "hero", t["fence_shut"]],
		["say", "mayor", t["fence_mayor"]],
		["fade", 0.0, 0.5],
		["hide", "f3"],
		["hide", "f4"],
		["spawn", "g3", "fence", Vector2(13.5, 11.5)],
		["spawn", "g4", "fence", Vector2(16.5, 11.5)],
		["place", "hero", Vector2(14.4, 12.8)],
		["place", "mina", Vector2(16.0, 12.8)],
		["face", "mina", "hero"],
		["face", "hero", N],
		["hide", "miro"],
		["hide", "hana"],
		["hide", "mayor"],
		["air", "dusk"],
		["wait", 0.5],
		["fade", 1.0, 0.7],
		["wait", 0.5],
		["say", "mina", t["fence_mina"]],
		["face", "hero", "mina"],
		["say", "hero", t["fence_tower"]],
		["say", "mina", t["fence_ask"]],
		["emote", "hero", "dots", 1.2],
		["face", "hero", N],
		["say", "hero", t["fence_side"]],
		["emote&", "mina", "heart", 1.4],
		["wait", 0.8],
		["fade", 0.0, 0.8],
	]

## セナとの話（その場）。talk：[話す人, LINES の名前]
static func _sena(talk: Array) -> Array:
	var out: Array = [
		["face", "sena", "hero"],
		["walk", "hero", "sena", 44.0],
		["face", "hero", "sena"],
		["zoom&", 2.0, 0.8],
		["cam&", "sena", 0.8],
	]
	for i in talk.size():
		if talk[i][0] == "hero":
			out.append(["emote", "hero", "dots", 1.0])
		out.append(["say", talk[i][0], LINES[talk[i][1]]])
	return out + [["zoom&", 1.0, 0.6], ["cam", "hero", 0.6]]

static func _guilt() -> Array:
	var t := LINES
	return [
		["emote", "mina", "!"],
		["walk", "mina", "hero", 78.0],
		["face", "hero", "mina"],
		["zoom&", 2.0, 0.8],
		["cam&", "hero", 0.8],
		["hop&", "mina"],
		["say", "mina", t["guilt_glad"]],
		["say", "mina", t["guilt_all"]],
		["face", "hero", S],
		["shiver", "hero", 0.9],
		["emote", "hero", "dots", 1.4],
		["say", "hero", t["guilt_stop"]],
		["say", "hero", t["guilt_truth"]],
		["emote", "mina", "?", 1.0],
		["say", "mina", t["guilt_mina"]],
		["face", "hero", "mina"],
		["say", "hero", t["guilt_hero"]],
		["zoom", 1.0, 0.6],
	]

static func _gate() -> Array:
	var t := LINES
	return [
		["emote", WHO, "!"],
		["follow", WHO],
		["walk", WHO, "hero", 70.0],
		["face", "hero", WHO],
		["zoom&", 2.0, 0.8],
		["cam&", "hero", 0.8],
		["say", WHO, t["gate_stop"]],
		["emote", WHO, "dots", 1.2],
		["say", WHO, t["gate_alone"]],
		["face", "hero", S],
		["emote", "hero", "dots", 1.2],
		["say", WHO, t["gate_noask"]],
		["say", WHO, t["gate_you"]],
		["face", "hero", WHO],
		["say", WHO, t["gate_back"]],
		["fade", 0.0, 0.6],
	]

static func _vow() -> Array:
	var t := LINES
	return [
		["air", "dusk"],
		["walk", WHO, "hero", 240.0],
		["cam", "hero", 0.01],
		["zoom", 2.0, 0.01],
		["face", "hero", WHO],
		["face", WHO, "hero"],
		["bgm", "lullaby"],
		["fade", 1.0, 0.8],
		["light", "hero", 42],
		["say", "hero", t["vow_kill"]],
		["face", "hero", "gate"],
		["zoom&", 1.0, 0.9],
		["say", "hero", t["vow_want"]],
		["bgm", "title"],
		["pose", "hero", "raise"],
		["fx", "ring", "hero"],
		["sfx", "flash", -4.0],
		["flash", 0.25],
		["light", "hero", 120],
		["grains", "hero", GOLD, 60, 40.0, 40.0, 2.2],
		["say", "", t["vow_seal"]],
		["pose", "hero", ""],
		["light", "hero", 60],
		["face", "hero", WHO],
		["say", "hero", t["vow_go"]],
		["hop&", WHO, 2],
		["say", WHO, t["vow_mina"]],
		["emote", "hero", "heart", 1.4],
	]
