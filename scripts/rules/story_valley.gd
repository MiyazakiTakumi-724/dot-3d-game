class_name StoryValley
extends RefCounted
## 霧の谷・忘却の古砦（mv_5）で忘却の番人クロノを倒したあとの真実（『俺は勇者じゃない！』第2部。言葉は 2027-01-02 に作り直した）。
## ・霧の谷は、闇の騎士だった主人公の拠点で、目がいらない記憶を捨てていた『記憶の廃棄場』。そこに残った、ブライト自身の声を聞く。
## ・目の目的：4つの美徳と「本物の勇者の魂」で、『完璧な存在』へ生まれ変わること。
## ・なぜ入れ替えたのか：清らかな魂は守る力が残るうちは奪えないので、逆らえない黒鎧へ移して声を奪った。
##   その黒鎧を砕けるのは勇者の体だけなので、記憶を消した闇の騎士を勇者の体で外へ出し、斬りに来させた。
## ・なぜ町を襲わせたのか：町になじんで、塔へ来なくなるのを恐れた（TownRaid のあとだけ話す）。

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
	"voice": "残されたブライトの声",
}

const LINES := {
	"place": "……ここだ。\n俺は、ここから\n人の記憶を狩りに出ていた。",
	"rec_soul": "勇者の魂は、守る力が\n残るうちは奪えない。\n逆らえぬ黒鎧に、移せ。",
	"rec_cage": "声まで奪った。\nもう、だれにも\n助けは呼べぬ。",
	"rec_break": "鎧を砕けるのは、\n勇者の体が振るう剣だけ。\n……あの騎士に、やらせろ。",
	"rec_pawn": "記憶を消して、\n塔の外へ捨てておけ。\nどうせ、捨て駒だ。",
	"rec_raid": "騎士が、町になじんだ。\n……町へ魔物を放て。\n塔を、思い出させろ。",
	"hero_shock": "……俺があいつを斬るのも、\n全部、あの目の\n筋書きだったのか。",
	"hero_raid": "町を襲わせたのも、\n俺を塔へ来させるためか。",
	"hero_anger": "……ふざけるな。",
	"seal_hint": "捨てられた記憶が、\n塔のほうへ流れていく。\n……封印が、ゆるんだ。",
	# 霧の谷と四つの地方は、どちらを先に回ってもよい
	"hero_next": "もう、迷わない。\n塔の門へ戻る。",
	"hero_left": "まだ、見ていない所がある。\n四つの地方を確かめてから、\n塔へ行く。",
}

static func _dir(pts: Dictionary) -> Vector2:
	var d := Vector2(pts.get("before", Vector2i(0, 1))) - Vector2(pts.get("boss", Vector2i.ZERO))
	return d.normalized() if d.length() > 0.1 else S

## クロノ撃破後のカットシーン（mv_5 その場 → 霧の谷の廃棄記録 → mv_5 へ戻る）。
## mems は、四つの地方でしたことをもう全部思い出したか。raid は、町が襲われたか（前のセーブでは起きていないことがある）。
static func truth(pts := {}, mems := true, raid := true) -> Array:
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
		["title&", "記憶の廃棄場", 2.4],
		["light", "core", 64],
		["grains", "m1", DARK, 36, 30.0, 18.0, 2.0],
		["say", "hero", t["place"]],
		["sfx", "seal", -6.0],
		["flow", "m1", "core", DARK, 30],
		["flow", "m2", "core", DARK, 30],
		["say", "voice", p[1]],
		["grains", "core", GOLD, 50, 36.0, 24.0, 2.0],
		["say", "voice", t["rec_soul"]],
		["say", "voice", t["rec_cage"]],
		["shiver", "knight", 1.4],
		["say", "voice", t["rec_break"]],
		["say", "voice", t["rec_pawn"]],
	])
	if raid:
		out.append_array([["wait", 0.6], ["sfx", "growl", -8.0], ["say", "voice", t["rec_raid"]]])
	out.append_array([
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
	])
	if raid:
		out.append(["say", "hero", t["hero_raid"]])
	out.append_array([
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
