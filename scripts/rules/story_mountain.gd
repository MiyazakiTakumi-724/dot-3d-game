class_name StoryMountain
extends RefCounted
## 山岳：ムート（くさりの巨人）の話（2026-12-28 作り直し。筋はユーザーの決定、言葉と動きは【提案】。設計は docs/superpowers/specs/2026-12-28-boss-stories.md の1章）。
## 塔の目が見た絵：昼、ふもとの人たちと巨人が なかよく遊んでいる（friends。2026-12-28 15:32 のユーザーの決定）。なん日かあと、その友だちを くさりで引いていく。
## 本当のこと：塔の光で、夜になると暴れるようになった巨人が、友だちを傷つけないために、自分から「しばって くれ」と頼んだ。
## 友だちの子が、かわいそうで くさりをゆるめ、その夜に けがをした。巨人は ひとりで岩棚へ登り、岩を投げて だれも近づかせなかった。
## StoryRegions から使う（後ろの絵の形は、あちらの picture・memory）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const NAMES := {"voice": "だれかの 声", "v1": "ふもとの 男", "f_kid": "友だちの 子", "beast": "ムート", "trav_mt": "山の旅人"}
## 塔の目から見えない所：広場より おく（北）
const UNSEEN := Rect2i(-12, -12, 48, 17)
const GIANT_AT := Vector2(8.5, 11.4)
const PULL := 1.2  ## 引いて進むマスの数
const HOME_AT := Vector2(3, 5.6)  ## 子の家（あの夜に こわれる）
const HOLLOW := Vector2(6.4, 6.6)  ## 岩棚の、布をしまった くぼみ

const LINES := {
	"mt_day": "人と 巨人は、\n友だち だった。",
	"mt_play": "ムート、あそぼ！",
	"mt_thanks": "ムート、たすかるよ！",
	"mt_more": "もっと、きつく。",
	"mt_pull": "ひけ！ はなすな！",
	"mt_eye": "人は、友を\nくさりで つないだ。\n……それだけだ。",
	"mt_cry": "くさりを ひく 人は、\nみな、泣いて いた。",
	"mt_fence": "くさりの 先には、\nこわれた 柵が あった。",
	"mt_friend": "ムートは、ふもとの\nみんなの 友だち だった。",
	"mt_lift": "ムート！\nもっと たかく！",
	"mt_light": "塔の 光が 胸に\n落ちてから、ムートは\n夜に なると 暴れた。",
	"mt_forget": "朝に なると、\nなにも おぼえて いない。",
	"mt_you": "……これ、おまえが\nやったの？",
	"mt_bind": "……しばって くれ。",
	"mt_no": "いやだよ！\nともだち だもん。",
	"mt_so": "ともだち だから、だ。",
	"mt_sorry": "……すまん。\nすまんな、ムート。",
	"mt_wrist": "手首、いたいよね。",
	"mt_loose": "すこしだけ、\nゆるめて おくね。",
	"mt_broke": "その 夜、くさりが\nはずれた。",
	"mt_me": "……おれが、やった。",
	"mt_climb": "つぎの 朝、ムートは\nひとりで 岩棚へ 登った。",
	"mt_rocks": "だれかが 近づくと、\n岩を 投げた。\n……近づかせない ために。",
	"mt_keep": "あの 布だけは、\n岩の くぼみに\nだいじに しまって。",
	"mt_left": "くさりは、いまも\n手首に のこって いる。",
	"mt_who": "布を 巻いた 子は、\n十年 たって、\n山の 旅人に なって いた。",
	"mt_thing": "すりきれた 布に、\nちいさな 灯りが\nのこって いた。",
}

# ---------------------------------------------------------------- 塔の目が見た絵

## くさりの列（左右の2本。巨人の手から、引く人の手まで）
static func chains(beast := GIANT_AT) -> Dictionary:
	var out := {}
	for i in 4:
		out["c%d" % i] = ["chain", beast + Vector2(-1.9, -0.1 - i), N]
		out["d%d" % i] = ["chain", beast + Vector2(1.9, -0.1 - i), N]
	return out

## 絵の中の人（立体でも、同じ所にいる）
static func people() -> Dictionary:
	var out := {"beast": ["giant", GIANT_AT, N], "v1": ["smith", Vector2(6.6, 7.6), N], "v3": ["young", Vector2(6.6, 6.6), N], "v2": ["miner", Vector2(10.4, 7.6), N], "v4": ["granny", Vector2(10.4, 6.6), N], "f_kid": ["mt_kid", Vector2(8.5, 7.9), N]}
	out.merge(chains())
	return out

## 塔の目から見えない所にいた人や物：こわされた柵
static func hidden() -> Dictionary:
	return {"w1": ["fence_broken", Vector2(6.8, 3.0), S], "w2": ["fence_broken", Vector2(8.7, 2.7), S], "w3": ["fence_broken", Vector2(10.6, 3.1), S]}

static func stage() -> Dictionary:
	return {"set": "foothill", "air": "dusk", "cam": Vector2(8.5, 7.8)}

## 塔の目が見た、もうひとつの絵：くさりの前の昼。みんなで薪をはこび、子を高く持ち上げて遊んでいる（ぬしを倒したあとの絵の はじめだけ）。
static func friends_stage() -> Dictionary:
	return {"set": "foothill", "air": "", "cam": Vector2(8.5, 8.4), "bgm": "lullaby", "actors": {
		"beast": ["giant_free", Vector2(9.0, 8.4), S], "f_kid": ["mt_kid", Vector2(5.8, 10.2), E], "v1": ["smith", Vector2(12.4, 9.8), W], "v3": ["young", Vector2(6.8, 11.8), N], "v4": ["granny", Vector2(4.8, 7.8), E], "v2": ["miner", Vector2(12.6, 7.6), W]}}

static func friends() -> Array:
	var t := LINES
	return [["walk", "beast", Vector2(10.2, 9.8), 26.0], ["pose", "beast", "raise"], ["wait", 0.3], ["spawn", "wood", "firewood", Vector2(11.4, 10.8)], ["pose", "beast", ""], ["sfx", "land"], ["emote&", "v1", "note", 1.6], ["hop&", "v1"], ["say", "v1", t["mt_thanks"]], ["emote&", "beast", "heart", 1.6], ["walk", "f_kid", Vector2(8.4, 10.6), 60.0], ["hop", "f_kid", 2], ["say", "f_kid", t["mt_play"]], ["face", "beast", "f_kid"], ["mount", "f_kid", "beast"], ["float", "f_kid", 38.0, 0.5], ["emote&", "f_kid", "note", 1.8], ["walk&", "f_kid", Vector2(8.0, 9.4), 30.0], ["walk&", "beast", Vector2(8.0, 9.4), 30.0], ["hop&", "v3", 2], ["hop&", "v4"], ["sync"], ["emote", "beast", "heart", 1.6], ["say", "eye", t["mt_day"]], ["fade", 0.0, 0.7], ["bgm", ""]]

## みんなで いっせいに引く（n 回に分けて）。
static func pull(times := 2) -> Array:
	var out := []
	for i in times:
		var by := N * PULL * (i + 1) / times
		out.append_array([["sfx", "chain"], ["shake", 0.6]])
		var all := people()
		for id in all:
			out.append(["walk&", id, all[id][1] + by, 11.0])
		out.append_array([["sync"], ["wait", 0.35]])
	return out

static func front() -> Array:
	return [["watch", "beast"], ["sfx", "chain"], ["shiver", "beast", 0.7], ["wait", 0.4], ["say", "voice", LINES["mt_more"]], ["watch", ""],
		["face", "v1", N], ["face", "v2", N], ["face", "v3", N], ["face", "v4", N], ["face", "f_kid", N], ["hop&", "v1"], ["say", "v1", LINES["mt_pull"]], ["face", "v2", N], ["face", "v3", N], ["face", "v4", N], ["face", "f_kid", N]] + pull(3)

static func short_front() -> Array:
	return pull(1)

# ---------------------------------------------------------------- うら

static func back() -> Array:
	var t := LINES
	var crowd := ["v1", "v2", "v3", "v4", "f_kid"]
	# 光が落ちる前と、その夜
	var play := {"beast": ["giant_free", Vector2(8.6, 6.4), W], "f_kid": ["mt_kid", Vector2(6.0, 6.5), E], "v3": ["young", Vector2(4.6, 7.8), E], "v1": ["smith", Vector2(11.4, 7.2), W]}
	var morning := {"beast": ["giant_free", Vector2(9.4, 6.0), W, "kneel"], "f_kid": ["mt_kid", Vector2(6.4, 6.2), E], "w1": ["fence_broken", Vector2(6.8, 4.0), S], "w2": ["fence_broken", Vector2(9.0, 3.7), S], "chain": ["chain", Vector2(8.0, 7.6), E]}
	var day := people()
	day.merge(hidden())
	var night := {"beast": ["giant", Vector2(9.0, 6.4), S, "kneel"], "f_kid": ["mt_kid", Vector2(4.6, 7.6), E], "c1": ["chain", Vector2(7.5, 5.6), W], "c2": ["chain", Vector2(6.4, 5.6), W], "c3": ["chain", Vector2(10.6, 5.6), E], "c4": ["chain", Vector2(11.7, 5.6), E]}
	return [
		# 同じ とき、同じ所を、引く人の前から
		["still", crowd, true], ["bgm", "lullaby_sad"], ["zoom&", 1.6, 1.0], ["cam", Vector2(8.5, 6.8), 1.0], ["emote&", "v1", "tear", 2.4], ["emote&", "v4", "tear", 2.4], ["emote&", "v3", "tear", 2.4], ["emote&", "f_kid", "tear", 2.4], ["wait", 0.8], ["say", "", t["mt_cry"]],
		["cam", Vector2(8.6, 3.0), 1.4], ["light", "w2", 44], ["wait", 0.3], ["say", "", t["mt_fence"]], ["fade", 0.0, 0.7],
		["stage", {"set": "foothill", "air": "dusk", "cam": Vector2(7.8, 7.4), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "lullaby", "actors": play}],
		["title&", "光が 落ちる 前の 日――", 2.0], ["wait", 0.6], ["say", "", t["mt_friend"]], ["walk", "f_kid", Vector2(7.2, 6.5), 40.0], ["hop", "f_kid", 2], ["pose&", "beast", "reach"], ["emote&", "beast", "heart", 1.6], ["mount", "f_kid", "beast"], ["float", "f_kid", 50.0, 0.7], ["say", "f_kid", t["mt_lift"]], ["emote&", "f_kid", "note", 1.6], ["hop&", "v3"], ["wait", 0.8],
		["float", "f_kid", 0.0, 0.5], ["place", "f_kid", Vector2(6.8, 6.8)], ["face", "f_kid", E], ["pose", "beast", ""], ["wait", 0.3],
		["bgm", ""], ["air", "night"], ["sfx", "flash"], ["fx", "beam", "beast"], ["flash", 0.25], ["emote&", "f_kid", "!"], ["grains", "beast", StoryScenes.DARK, 70, 50.0, 40.0, 2.0], ["shiver", "beast", 1.4], ["wait", 1.0], ["say", "", t["mt_light"]], ["walk&", "f_kid", Vector2(2.4, 8.6), 80.0], ["walk&", "v3", Vector2(2.0, 9.4), 80.0], ["walk&", "v1", Vector2(15.4, 9.4), 80.0],
		["pose", "beast", "raise"], ["sfx", "roar"], ["shake", 3.0], ["wait", 0.5], ["pose", "beast", "sword"], ["sfx", "stomp"], ["shake", 4.0], ["wait", 0.3], ["fade", 0.0, 0.5], ["sfx", "break"], ["wait", 0.7],
		["stage", {"set": "foothill", "air": "dawn", "cam": Vector2(7.8, 6.8), "angle": StoryRegions.BACK, "zoom": 1.3, "bgm": "lullaby_sad", "actors": morning}],
		["wait", 0.5], ["say", "", t["mt_forget"]], ["emote", "beast", "?", 1.4], ["walk", "f_kid", Vector2(7.0, 5.4), 34.0], ["face", "f_kid", "w2"], ["wait", 0.5], ["face", "f_kid", "beast"], ["say", "f_kid", t["mt_you"]], ["emote", "beast", "dots", 1.8],
		["pose", "beast", "reach"], ["sfx", "chain"], ["cam&", Vector2(8.0, 6.7), 0.8], ["wait", 0.5], ["say", "beast", t["mt_bind"]], ["emote", "f_kid", "!"], ["say", "f_kid", t["mt_no"]], ["emote&", "f_kid", "tear", 1.6], ["wait", 0.4], ["say", "beast", t["mt_so"]], ["wait", 0.5], ["fade", 0.0, 0.7],
		# 絵と同じ日を、引く人の前から
		["stage", {"set": "foothill", "air": "dusk", "tone": 0.4, "cam": Vector2(8.5, 7.6), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "lullaby_sad", "actors": day}],
		["title&", "そして、あの日――", 2.0], ["wait", 0.6], ["still", crowd, true], ["cam", Vector2(8.5, 9.6), 1.0], ["shiver", "beast", 0.7], ["say", "beast", t["mt_more"]], ["cam&", Vector2(8.5, 7.4), 1.0], ["emote", "v1", "tear", 1.6], ["say", "v1", t["mt_sorry"]], ["emote&", "f_kid", "tear", 2.0]] + pull(2) + [["fade", 0.0, 0.7],
		# 数日あとの夜：子が、くさりを ゆるめる
		["stage", {"set": "foothill", "air": "night", "tone": 0.4, "cam": Vector2(8.0, 6.4), "angle": StoryRegions.BACK, "zoom": 2.0, "bgm": "lullaby", "actors": night}],
		["title&", "なん日か あとの 夜――", 2.0], ["light", "f_kid", 60], ["emote&", "beast", "zzz", 2.6], ["walk", "f_kid", Vector2(7.2, 6.8), 34.0], ["face", "f_kid", "beast"], ["say", "f_kid", t["mt_wrist"]], ["pose", "f_kid", "kneel"], ["spawn", "rag", "rag", Vector2(7.7, 7.2)], ["ember", "f_kid", 0.8], ["wait", 0.8], ["say", "f_kid", t["mt_loose"]], ["sfx", "chain", -6.0], ["wait", 0.5], ["pose", "f_kid", ""], ["walk", "f_kid", Vector2(3.4, 7.4), 34.0], ["fade", 0.0, 0.7],
		["bgm", ""], ["sfx", "unchain"], ["wait", 0.7], ["say", "", t["mt_broke"]], ["sfx", "roar"], ["shake", 3.0], ["wait", 0.5], ["sfx", "break"], ["shake", 4.0], ["wait", 0.9],
		["stage", {"set": "foothill_broken", "air": "dawn", "tone": 0.4, "cam": Vector2(6.2, 8.3), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "lullaby_sad", "actors": {"home": ["rubble", HOME_AT], "f_kid": ["mt_kid", Vector2(4.2, 7.6), E, "down"], "beast": ["giant", Vector2(7.6, 6.8), W], "v3": ["young", Vector2(10.6, 9.0), W], "v1": ["smith", Vector2(11.6, 8.0), W]}}],
		["wait", 0.5], ["emote", "beast", "?", 1.2], ["wait", 0.3], ["shiver", "beast", 0.8], ["pose", "beast", "kneel"], ["say", "beast", t["mt_me"]], ["walk&", "v3", Vector2(4.8, 8.4), 70.0], ["walk&", "v1", Vector2(3.4, 8.6), 70.0], ["pose", "beast", ""], ["walk", "beast", Vector2(11.2, 3.2), 30.0], ["wait", 0.3], ["fade", 0.0, 0.7],
		# 岩棚
		["stage", {"set": "ledge", "air": "dusk", "tone": 0.3, "cam": Vector2(8.5, 8.4), "cam_h": 13, "angle": 0.35, "bgm": "lullaby_sad", "actors": {"beast": ["giant", Vector2(8.5, 7.4), S], "t1": ["smith", Vector2(6.8, 13.4), N], "t2": ["miner", Vector2(9.2, 13.6), N]}}],
		["wait", 0.4], ["say", "", t["mt_climb"]], ["walk&", "t1", Vector2(7.0, 11.8), 30.0], ["walk&", "t2", Vector2(9.0, 12.0), 30.0], ["wait", 0.8], ["emote", "beast", "!"], ["pose", "beast", "raise"], ["wait", 0.4], ["throw", "beast", Vector2(8, 10.4), "boulder", 0.6], ["wait", 0.6], ["fx", "ring", Vector2(8, 10.4)], ["sfx", "stomp"], ["shake", 3.0], ["pose", "beast", ""], ["walk&", "t1", Vector2(3, 13.4), 90.0], ["walk&", "t2", Vector2(14, 13.4), 90.0], ["say", "", t["mt_rocks"]],
		["spawn", "rag", "rag", HOLLOW], ["zoom&", 2.0, 1.2], ["cam&", Vector2(7.2, 6.8), 1.2], ["pose", "beast", "kneel"], ["face", "beast", "rag"], ["ember", "beast", 0.8], ["light", "rag", 40], ["wait", 0.8], ["say", "", t["mt_keep"]], ["wait", 0.4],
	]

## 塔の上で見せる みじかい うら（言葉なし）：引く人は みな泣いていて、巨人は うなずいている
static func short_back() -> Array:
	return [["still", ["v1", "v2", "v3", "v4", "f_kid"], true], ["bgm", "lullaby_sad"], ["zoom&", 1.5, 0.9], ["cam", Vector2(8.5, 7.6), 0.9], ["emote&", "v1", "tear", 2.0], ["emote&", "v3", "tear", 2.0], ["emote&", "v4", "tear", 2.0], ["emote&", "f_kid", "tear", 2.0], ["wait", 0.6], ["cam", Vector2(8.5, 9.6), 0.9], ["emote", "beast", "dots", 1.6]]

# ---------------------------------------------------------------- 今

static func now() -> Array:
	var t := LINES
	return [
		["stage", {"set": "ledge", "air": "dusk", "cam": Vector2(8.0, 7.3), "angle": 0.35, "bgm": "lullaby", "actors": {"hero": ["hero", Vector2(5.6, 7.8), E], "beast": ["giant", Vector2(9.2, 7.2), W, "kneel"], "rag": ["rag", HOLLOW]}}],
		["title&", "いま――", 1.8], ["zoom&", 1.4, 1.2], ["walk", "hero", Vector2(7.0, 7.8), 34.0], ["face", "hero", "beast"], ["wait", 0.4], ["emote", "beast", "dots", 1.6], ["sfx", "chain", -10.0], ["say", "", t["mt_left"]], ["face", "hero", "rag"], ["ember", "beast", 0.8], ["light", "rag", 36], ["wait", 0.5], ["say", "", t["mt_who"]],
		["zoom&", 1.0, 2.0], ["turn", 0.3, 2.2],
	]

# ---------------------------------------------------------------- 話の続き

## 山小屋の旅人がする、巨人のうわさ。はじめは その場、途中から舞台。
static func tale(p: Array) -> Array:
	var id := "trav_mt"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk&", "hero", id, 40.0], ["say", id, p[0]], ["sync"], ["emote&", id, "dots", 1.4],
		["stage", {"set": "ledge", "air": "omen", "cam": Vector2(8.5, 9.6), "cam_h": 17, "angle": 0.0, "bgm": "mountain", "actors": {
			"giant": ["giant", Vector2(8.5, 8.2), S], "t1": ["merchant0", Vector2(6.6, 13.2), N], "t2": ["smith", Vector2(8.2, 13.6), N]}}],
		["walk&", "t1", Vector2(6.8, 11.6), 26.0], ["walk&", "t2", Vector2(8.4, 11.9), 26.0], ["wait", 0.9], ["sfx", "growl"], ["shake", 2.0], ["pose", "giant", "raise"], ["wait", 0.6], ["pose", "giant", "sword"],
		["throw", "giant", Vector2(8, 10.8), "boulder", 0.6], ["emote&", "t1", "!"], ["emote&", "t2", "!"], ["wait", 0.6], ["fx", "ring", Vector2(8, 10.8)], ["shake", 3.5], ["sfx", "stomp"],
		["walk&", "t1", Vector2(2, 13), 90.0], ["walk&", "t2", Vector2(15, 13), 90.0], ["pose", "giant", ""], ["say", id, p[1]], ["turn&", 0.3, 4.0], ["emote&", "giant", "dots", 1.8], ["say", id, p[2]],
	]

## 見たことを、山の旅人（くさりを ゆるめた子）に話す → 岩棚へ行き、遊ぶ人といっしょに くさりを外す。
static func truth(p: Array) -> Array:
	var id := "trav_mt"
	var beast := Vector2(9.2, 7.2)
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["emote&", "hero", "light", 1.6], ["say", "", StoryRegions.LINES["told_trav"]], ["bgm", "lullaby_sad"], ["emote", id, "!"], ["say", id, p[0]], ["face", id, S],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["emote", id, "dots", 1.6], ["say", id, p[1]], ["say", id, p[2]], ["say", id, p[3]], ["emote", id, "tear", 1.6], ["say", id, p[4]], ["wait", 0.3],
		["stage", {"set": "ledge", "air": "dusk", "cam": Vector2(8.2, 6.6), "angle": 0.35, "bgm": "", "actors": {"beast": ["giant", beast, W, "kneel"], id: ["traveler", Vector2(4.6, 7.6), E], "hero": ["hero", Vector2(4.4, 8.4), E], "rag": ["rag", HOLLOW]}}],
		["zoom&", 1.2, 1.2], ["emote", "beast", "!"], ["wait", 0.6], ["walk", id, Vector2(6.2, 7.4), 30.0], ["face", id, "beast"], ["emote", "beast", "dots", 1.6], ["wait", 0.4], ["say", id, p[5]], ["walk", id, Vector2(7.4, 7.0), 26.0], ["face", id, "beast"], ["pose", id, "reach"],
		["go", Vector2(7.7, 8.1), "手首の くさりへ", {"range": 11.0, "sec": 20.0}],
		["face", "hero", "beast"], ["pose", "hero", "reach"], ["pose", id, "reach"], ["cam&", Vector2(8.4, 6.4), 0.8], ["zoom&", 1.4, 0.8], ["sfx", "chain"], ["shiver", "beast", 0.5], ["wait", 0.8], ["sfx", "unchain"], ["flash", 0.15], ["shake", 1.2], ["morph", "beast", "giant_free"], ["pose", "beast", "kneel"], ["spawn", "k1", "cuff", Vector2(9.6, 8.0)], ["spawn", "k2", "cuff", Vector2(10.5, 7.2)], ["pose", "hero", ""], ["pose", id, ""],
		["bgm", "lullaby"], ["wait", 0.8], ["emote", "beast", "?", 1.4], ["say", id, p[6]], ["pose", "beast", "reach"], ["wait", 0.5], ["emote&", id, "tear", 1.8], ["emote", "beast", "heart", 1.8], ["say", id, p[7]], ["emote&", id, "note", 1.6], ["wait", 0.5],
		["zoom&", 1.0, 2.4], ["turn", -0.5, 2.8],
	]
