class_name StoryValley
extends RefCounted
## 霧の谷・忘却の古砦（mv_5）で忘却の番人クロノを倒したあとの真実（『俺は勇者じゃない！』第2部）。
## ・霧の谷は、かつて闇の騎士の拠点であり、目が不要な記憶を捨てていた『記憶の廃棄場』。
## ・目の真の目的：4つの美徳と「本物の勇者の魂と記憶」を継ぎ接ぎして、自ら『完璧な存在』へ生まれ変わること。
## ・なぜ入れ替えたのか：清らかな魂は守る力が残るうちは奪えないので、逆らえない黒鎧へ移して声を奪った。
##   その黒鎧を砕けるのは勇者の体だけなので、記憶を奪った闇の騎士を勇者の体で外へ出し、斬りに来させた（2027-01-02）。
## ・闇の騎士への命令（「反抗心を消して世界を支配する」）は嘘で、最初から用済みの捨て駒だった。
## ・廃棄された記録から、最上階の封印を揺らす糸口をつかむ。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE

const NAMES := {
	"chrono": "忘却の番人 クロノ",
	"hero": "主人公",
	"knight": "闇の騎士",
	"eye": "ブライト",
	"voice": "廃棄された記録",
}

const LINES := {
	"place": "ここは、かつて俺の拠点であり――\n『目』が不要な記憶を捨てていた\n『記憶の廃棄場』だったのか。",
	"rec_lie": "『反抗する心を消し、\n世界を支配する』――\nそれは、配下へ聞かせた嘘だ。",
	"rec_soul": "だが清廉な魂は、\n守る力が残るうちは奪えない。",
	"rec_cage": "だから逆らえぬ黒鎧へ\n魂を閉じ込め、\n声まで奪った。",
	"rec_break": "その黒鎧を砕けるのは、\n勇者の体が振るう剣だけ。",
	"rec_pawn": "そのための捨て駒が、闇の騎士だ。\n記憶を消され、勇者の体で\n塔の外へ放り出された。",
	"hero_shock": "……くそっ。\n俺が塔へ戻って、あいつを斬る。\n全部、あの目の筋書きだったのか。",
	"hero_anger": "本物の勇者の魂まで奪って、\n完璧な存在、だと？\nふざけるな……。",
	"seal_hint": "廃棄された記録が共鳴し、\n塔の最上階の封印を破る\n手がかりが浮かび上がった。",
	# 霧の谷と四つの地方は、どちらを先に回ってもよい
	"hero_next": "四つの記憶と、この真実。\n……もう、迷う理由はねえ。\n塔の門へ戻るぞ。",
	"hero_left": "まだ、確かめてねえ記憶がある。\n四つの地方を見届けてから、\n塔の門へ戻るぞ。",
}

static func _dir(pts: Dictionary) -> Vector2:
	var d := Vector2(pts.get("before", Vector2i(0, 1))) - Vector2(pts.get("boss", Vector2i.ZERO))
	return d.normalized() if d.length() > 0.1 else S

## クロノ撃破後のカットシーン（mv_5 その場 → 霧の谷の廃棄記録 → mv_5 へ戻る）。
## mems は、四つの地方の記憶の断片をもう全部見たか。
static func truth(pts := {}, mems := true) -> Array:
	var t := LINES
	var p: Array = Story.BOSS_BEATS[Story.GUARDIAN]
	var has_boss := pts.has("boss")
	var out: Array = []
	if has_boss:
		out.append_array([
			["bgm", ""],
			["spawn", "chrono", "chrono", "boss", _dir(pts)],
			["pose", "chrono", "kneel"],
			["face", "hero", "boss"],
			["cam", "boss", 0.9],
			["shiver", "chrono", 1.4],
			["grains", "chrono", PALE, 40, 26.0, 34.0, 1.8],
			["sfx", "boss_die"],
			["vanish&", "chrono", 1.2],
			["shake", 1.8],
			["wait", 0.6],
			["say", "", p[0]],
			["fade", 0.0, 0.6],
		])
	else:
		out.append_array([
			["bgm", ""],
			["fade", 0.0, 0.4],
			["say", "", p[0]],
		])
	out.append_array([
		["stage", {
			"set": "mist", "air": "night", "tone": 0.6, "bgm": "mist",
			"cam": Vector2(8.0, 5.4), "angle": 0.0, "dark": true,
			"actors": {
				"knight": ["king", Vector2(6.0, 6.2), E, "kneel"],
				"m1": ["mote_dark", Vector2(9.6, 5.2), S, "", 10.0],
				"m2": ["mote_dark", Vector2(10.8, 6.2), S, "", 6.0],
				"core": ["mote_light", Vector2(8.0, 4.0), S, "", 14.0],
			},
		}],
		["fade", 1.0, 0.6],
		["title&", "記憶の廃棄場――残された記録", 2.4],
		["light", "core", 64],
		["grains", "m1", DARK, 36, 30.0, 18.0, 2.0],
		["say", "hero", t["place"]],
		["sfx", "seal", -6.0],
		["flow", "m1", "core", DARK, 30],
		["flow", "m2", "core", DARK, 30],
		["say", "voice", t["rec_lie"]],
		["grains", "core", GOLD, 50, 36.0, 24.0, 2.0],
		["say", "", p[1]],
		["say", "voice", t["rec_soul"]],
		["say", "voice", t["rec_cage"]],
		["shiver", "knight", 1.4],
		["say", "voice", t["rec_break"]],
		["say", "voice", t["rec_pawn"]],
		["flash", 0.25],
		["fade", 0.0, 0.6],
		["stage", {
			"set": "mist", "air": "mist", "tone": 0.0, "bgm": "lullaby_sad",
			"cam": Vector2(8.0, 5.6), "angle": 0.0,
			"actors": {
				"hero": ["hero", Vector2(8.0, 6.0), N],
				"seal": ["mote_light", Vector2(8.0, 3.8), S, "", 12.0],
			},
		}],
		["fade", 1.0, 0.6],
		["light", "hero", 46],
		["light", "seal", 54],
		["emote", "hero", "dots", 1.4],
		["say", "hero", t["hero_shock"]],
		["pose", "hero", "sword"],
		["sfx", "sword", -8.0],
		["say", "hero", t["hero_anger"]],
		["pose", "hero", ""],
		["flow", "seal", "hero", GOLD, 36],
		["sfx", "seal"],
		["say", "", t["seal_hint"]],
		["say", "hero", t["hero_next" if mems else "hero_left"]],
		["wait", 0.4],
		["fade", 0.0, 0.6],
	])
	return out
