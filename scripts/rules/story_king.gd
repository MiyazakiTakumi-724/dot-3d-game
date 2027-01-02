class_name StoryKing
extends RefCounted
## 闇の騎士（tw_3 塔の最上階前）の場面（『俺は勇者じゃない！』中盤クライマックス）。
## 正面からは冷酷に剣を振りかぶる黒鎧だが、裏へ回ると左手が剣を持つ右腕を必死に掴んで止めている（hold 姿）。
## ・戦う前（intro、その場 tw_3）：カメラを裏へ回して hold 姿に違和感を覚える（正体は明かさない）。
## ・50% HP 抵抗（FieldScenes.king_struggle）：左手がさらに強く右腕を抑える短い抵抗演出（ネタバレなし）。
## ・撃破後（reveal、tw_3 → 記憶の tower_top → 現在の tower_top）：
##   トドメの一撃 → 黒鎧から掠れた優しい声（「キミ」） → 記憶が戻り、主人公がはじめて「ブライト」の名を口にする（2027-01-02）
##   → 目の魂入れ替え回想（カットシーン専用、12個の PHANTOM_REWARDS 宝箱とは別管理）
##   → 本物の勇者の魂が最上階の目へ吸い上げられ、tower_top の扉に闇の封印が下りる。
##   何のために魂を欲しがったのかは、ここでは言わない（クロノを倒したあとの StoryValley で明かす）。
## ・そのあと（alone、その場 tw_3）：目の声がやんで、割れた兜の前にひとり残る。
## 場所（FieldScenes.points）：boss・before・behind・side・step_in・level・angle。

const S := Vector2(0, 1)
const N := Vector2(0, -1)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE

## 戦う前：声は奪われているため、うめき声のみ
const INTRO := "……ぐ……っ……！"
const LEFT_HAND := "左手が、右腕を\nつかんでいる……？\nなんで、自分を止める？"
## 戦う前の主人公（町のために塔を登っている。記憶が目の前の鎧の中にあるとは知らない）
const ASK := "どけ。\nその上に、みんなの記憶が\nあるんだ。"
## 50% HP 抵抗演出の通知（ネタバレなし）
const STRUGGLE_NOTICE := "闇の騎士の動きが止まった！\n左手が、剣を握る右腕を押さえこんでいる"
const LINES := {
	"voice": "……今の声。\n記憶のかけらで聞いた、\n俺の声……？",
	"eye_take": "勇者よ。\nその清らかな魂を、もらう。",
	"real_cry": "あっ……体が……！\nやめてくれ……っ！",
	"swap": "あいつと俺の魂を、\nブライトが入れ替えた。",
	"thrown": "俺は記憶を消されて、\n勇者の体で、\n塔の外に捨てられた。",
	"soul": "勇者の魂が、\nブライトに吸いこまれていく。",
	"seal": "最上階の扉が、\n闇の封印で閉ざされた。",
}
## 真相を知った直後のせりふ（3つ目は、悪い夢を見ていたときだけ）
const LINES_ALONE := [
	"……俺が、斬ったのか。",
	"温かいほうの記憶は、\n全部、あいつのものだった。",
	"……悪い夢のほうが、\n俺だったのか。",
	"みんなが待ってる勇者は、\nもう、どこにもいない。",
	"……四つの地方へ行く。\n俺が何をしたのか、\nこの目で確かめる。",
]
const NAMES := {
	"king": "闇の騎士",
	"knight": "闇の騎士",
	"hero": "主人公",
	"real_hero": "本物の勇者",
	"eye": "ブライト",
	"voice": "記憶の声",
	"far": "？？？",
}

## その側（v：見る物から見た向き）に立って見るときの、カメラの角度。
static func angle_from(v: Vector2) -> float:
	return atan2(-v.x, v.y)

static func _dir(pts: Dictionary) -> Vector2:
	var d := Vector2(pts.get("before", Vector2i(0, 1))) - Vector2(pts.get("boss", Vector2i.ZERO))
	return d.normalized() if d.length() > 0.1 else S

static func _front(pts: Dictionary) -> float:
	return angle_from(_dir(pts)) + 0.16

static func _back(pts: Dictionary) -> float:
	return angle_from(-_dir(pts)) - 0.42

## 大きな闇の騎士が、寄っても画面に収まるように、頭の高さを見る。
static func _aim(pts: Dictionary, sec := 0.8, up := 1.6) -> Array:
	return ["cam&", "boss", sec, float(pts.get("level", 0)) + up]

## 戦う前：目を庇う仕草 → 振りかぶる → カメラを裏へ回すと、左手が右腕を止めている。
static func intro(pts: Dictionary) -> Array:
	return [
		["spawn", "king", "king_torn", "boss", _dir(pts)],
		["bgm", ""],
		["walk", "hero", "step_in", 34.0],
		["face", "hero", "king"],
		["emote", "hero", "!"],
		["say", "hero", ASK],
		["cam&", "boss", 1.3],
		["turn_to", _front(pts), 1.3],
		["wait", 0.3],
		["sfx", "growl"],
		["shake", 2.0],
		["grains", "king", DARK, 36, 34.0, 26.0],
		["say", "king", INTRO],
		["pose", "king", "cover"],
		["wait", 0.9],
		["pose", "king", "hold"],
		["sfx", "growl"],
		["shake", 2.0],
		["grains", "king", DARK, 30, 40.0, 30.0],
		_aim(pts, 0.8, 2.6),
		["wait", 0.3],
		["zoom&", 2.0, 0.8],
		["wait", 0.7],
		["look", _back(pts)],
		["shiver", "king", 1.8],
		["say", "hero", LEFT_HAND],
		["zoom&", 1.0, 0.7],
		["turn_to", pts.get("angle", 0.0), 0.9],
		["bgm", "last"],
		["sfx", "roar"],
		["fx", "ring", "king"],
		["shake", 3.5],
		["wait", 0.7],
		["cam", "hero", 0.6],
		["light", "hero", 46],
		["emote&", "hero", "?", 0.8],
		["hop", "hero"],
	]

## 撃破後の真相発覚（tw_3 でのトドメ → 魂入れ替え回想 → 本物の勇者の魂吸収と tower_top 封印）。
## 記憶の回想はカットシーン専用で、12個の PHANTOM_REWARDS 宝箱や frag_1..12 には触らない。
static func reveal(pts: Dictionary) -> Array:
	var p: Array = Story.BOSS_BEATS[Story.DARK_KING]
	return [
		# 1. tw_3：トドメの一撃と、黒鎧の奥の掠れた優しい声
		["spawn", "king", "king_torn", "boss", _dir(pts)],
		["pose", "king", "kneel"],
		["cam&", "boss", 0.7],
		["shake", 2.5],
		["sfx", "stomp"],
		["walk&", "hero", "before", 60.0],
		["turn_to", _front(pts), 1.1],
		["sync"],
		["face", "hero", "king"],
		["pose", "hero", "sword"],
		["sfx", "sword"],
		["flash", 0.15],
		["shake", 3.0],
		["shiver", "king", 1.2],
		["sfx", "crack"],
		["pose", "hero", ""],
		["grains", "king", DARK, 36, 40.0, 26.0],
		["say", "", p[0]],
		["pose", "king", "grip"],
		["light", "king", 36],
		["shiver", "king", 1.4],
		["say", "far", p[1]],
		["emote", "hero", "!"],
		["say", "hero", LINES["voice"]],
		["pose", "king", "kneel"],
		["grains", "king", DARK, 70, 70.0, 34.0, 2.2],
		["sfx", "boss_die"],
		["vanish&", "king", 1.6],
		["shake", 2.5],
		["wait", 0.8],
		["spawn", "helmet", "helmet", "boss", _dir(pts)],
		["spawn", "soul", "mote_light", "boss", S],
		["light", "soul", 48],
		["float&", "soul", 18.0, 0.8],
		["sfx", "land"],
		["say", "", p[2]],
		# 2. カットシーン専用回想（tower_top）：ブライトが二人の魂を入れ替えた真実
		["fade", 0.0, 0.5],
		["stage", {
			"set": "tower_top", "air": "omen", "tone": 0.72, "bgm": "lullaby_sad",
			"cam": Vector2(6, 5.2), "angle": 0.0, "dark": true,
			"actors": {
				"eye": ["eye", Vector2(6, 4), S, "open", 6.0],
				"real_hero": ["hero", Vector2(4.6, 6.8), N, "sword"],
				"knight": ["king", Vector2(7.4, 6.8), N, "kneel"],
			},
		}],
		["fade", 1.0, 0.6],
		["light", "eye", 76],
		["say", "", p[3]],
		["sfx", "seal"],
		["say", "eye", LINES["eye_take"]],
		["flow", "eye", "real_hero", DARK, 45],
		["flow", "eye", "knight", GOLD, 45],
		["sfx", "flash"],
		["flash", 0.3],
		["shake", 3.0],
		["emote&", "real_hero", "!"],
		["say", "real_hero", LINES["real_cry"]],
		["flow", "real_hero", "knight", GOLD, 50],
		["flow", "knight", "real_hero", DARK, 50],
		["flash", 0.25],
		["shake", 2.5],
		["morph", "knight", "king_torn"],
		["pose", "knight", "hold"],
		["shiver", "knight", 1.4],
		["pose", "real_hero", "down"],
		["vanish&", "real_hero", 1.2],
		["say", "", LINES["swap"]],
		["say", "", LINES["thrown"]],
		["say", "", p[4]],
		# 3. 現在（tower_top）：本物の勇者の魂が目へ吸い上げられ、tower_top が封印される
		["fade", 0.0, 0.5],
		["stage", {
			"set": "tower_top", "air": "omen", "tone": 0.0, "bgm": "last",
			"cam": Vector2(6, 5.2), "angle": 0.0, "dark": true,
			"actors": {
				"eye": ["eye", Vector2(6, 4), S, "half", 6.0],
				"soul": ["mote_light", Vector2(6, 9.2), N, "", 8.0],
			},
		}],
		["fade", 1.0, 0.5],
		["light", "soul", 56],
		["grains", "soul", GOLD, 40, 22.0, 48.0, 1.8],
		["walk&", "soul", Vector2(6, 4.6), 44.0],
		["float&", "soul", 24.0, 1.6],
		["flow", "soul", "eye", GOLD, 60],
		["sync"],
		["hide", "soul"],
		["light", "soul", 0],
		["pose", "eye", "open"],
		["light", "eye", 95],
		["fx", "beam", "eye"],
		["sfx", "roar"],
		["flash", 0.3],
		["shake", 4.0],
		["say", "", LINES["soul"]],
		["say", "", LINES["seal"]],
		["wait", 0.6],
	]

## 真相を知った直後（tw_3 のその場）：割れた兜の前で、自分のしたことを口にする。dreams は、たき火の悪い夢を見ていたか。
static func alone(pts: Dictionary, dreams := true) -> Array:
	var t := LINES_ALONE
	var out: Array = [
		["bgm", ""],
		["spawn", "helmet", "helmet", "boss", _dir(pts)],
		["light", "helmet", 34],
		["cam&", "boss", 0.8],
		["walk", "hero", "before", 26.0],
		["face", "hero", "helmet"],
		["wait", 1.0],
		["pose", "hero", "kneel"],
		["bgm", "lullaby_sad"],
		["wait", 1.0],
		["say", "hero", t[0]],
		["wait", 0.9],
		["say", "hero", t[1]],
	]
	if dreams:
		out.append_array([["emote", "hero", "dots", 1.2], ["say", "hero", t[2]]])
	out.append_array([
		["wait", 0.6],
		["say", "hero", t[3]],
		["wait", 1.0],
		["pose", "hero", ""],
		["wait", 0.5],
		["say", "hero", t[4]],
		["wait", 0.4],
	])
	return out
