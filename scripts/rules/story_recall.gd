class_name StoryRecall
extends RefCounted
## たき火で見る悪い夢（recall:1〜5。2026-12-26 の「思い出」→ 2027-01-02 に作り直した）。
## たき火で休むと、ひとりでに始まる（1回の休みに1つ）。1つ目は旅立って最初の休み、あとは地方のぬしを1体倒すごとに1つ。
## だれの夢なのかは、できるだけ分からないようにする（2027-01-02 ユーザー）：
## 塔の目・騎士の姿・鎧・剣・命令は出さず、言葉にもしない。主人公は「目の呪いの悪い夢」だと思っている。
## 闇の騎士を倒したあとで、奪った側の記憶だったと分かる（StoryKing の king_alone）。そのあとは見ない。

const TONE := 0.42
const COUNT := 5
## 何体の地方のぬしを倒したら、その夢を見るか
const UNLOCK := [0, 1, 2, 3, 4]

const NAMES := {"hero": "主人公"}

const LINES := {
	"title": "その夜、夢を見た。",
	# 1. 遠くから見る、町の火
	"r1_cold": "寒い。\n遠くに、町の火が見える。",
	"r1_far": "みんな、笑っている。\n……あそこへは、行けない。",
	"r1_hero": "……変な夢だな。\n俺の家は、あそこにあるのに。",
	# 2. 逃げていく人たち
	"r2_run": "みんなが、走って逃げていく。",
	"r2_hand": "手をのばしても、\nだれも振り返らない。",
	"r2_hero1": "……なんだ、今の。",
	"r2_hero2": "これも、目の呪いなのか。\n……みんな、何から\n逃げてたんだ。",
	# 3. まぶしい光
	"r3_light": "まぶしくて、何も見えない。",
	"r3_name": "だれかに名前を呼ばれた。\n知らない名前なのに、\n返事をした。",
	"r3_hero": "……おかしな夢だ。\nみんなに教わった名前とも、\n違ってた。",
	# 4. 手の中の光
	"r4_warm": "手の中に、\nあたたかい光がある。",
	"r4_cry": "だれかが泣いている。\n『返して』と言っている。",
	"r4_hero": "……だれの物だったんだ、あれは。\n……手が、まだあたたかい。",
	# 5. 白い光と、声
	"r5_white": "何かがぶつかって、\n目の前が、まっ白になった。",
	"r5_voice": "『――やめるんだ！\nそれ以上は……！』",
	"r5_hero": "……知らない声だ。\nなのに、なんで\nこんなに苦しいんだ。",
}

static func has(id: String) -> bool:
	return id.begins_with("recall:")

static func all_ids() -> Array:
	return range(1, COUNT + 1).map(func(n): return "recall:%d" % n)

static func seen(flags: Dictionary, n: int) -> bool:
	return flags.get(StoryScenes.seen_flag("recall:%d" % n), false)

## 夢を1つでも見たか。
static func any_seen(flags: Dictionary) -> bool:
	return range(1, COUNT + 1).any(func(n): return seen(flags, n))

## いま たき火で休んだら見る夢の番号（なければ 0）。region は倒した地方のぬしの数、away は町の外のたき火か。
static func due(flags: Dictionary, region: int, away: bool) -> int:
	if flags.get(Story.REVEAL_FLAG, false):
		return 0
	for n in range(1, COUNT + 1):
		if not seen(flags, n):
			return n if region >= UNLOCK[n - 1] and (n > 1 or away) else 0
	return 0

static func steps(id: String) -> Array:
	match int(id.get_slice(":", 1)):
		1: return _dream(_far_fire(), ["r1_hero"])
		2: return _dream(_running(), ["r2_hero1", "r2_hero2"])
		3: return _dream(_called(), ["r3_hero"])
		4: return _dream(_warm_light(), ["r4_hero"])
	return _dream(_white_flash(), ["r5_hero"])

## どの夢も同じ形：黒い画面に「夢を見た」→ 夢 → 暗くなって目がさめる → 主人公のひとこと。
static func _dream(inside: Array, wake: Array) -> Array:
	var stage: Dictionary = inside[0][1]
	stage.merge({"tone": TONE, "angle": 0.0, "dark": true})
	return [inside[0], ["title", LINES["title"], 1.8], ["fade", 1.0, 1.0]] + inside.slice(1) \
		+ [["bgm", ""], ["fade", 0.0, 0.8], ["wait", 0.5]] + wake.map(func(k): return ["say", "hero", LINES[k]])

## 1. 暗い外れから、町の火と笑っている人たちを見る。近づけない。
static func _far_fire() -> Array:
	return [
		["stage", {
			"set": "village", "air": "night", "bgm": "mist", "cam": Vector2(21.0, 11.0),
			"actors": {
				"f": ["fire", Vector2(14.5, 7.8)],
				"mina": ["mina", Vector2(13.2, 8.4), Vector2(1, 0)],
				"mayor": ["elder", Vector2(15.8, 8.4), Vector2(-1, 0)],
				"boy": ["child", Vector2(14.5, 9.4), Vector2(0, -1)],
			},
		}],
		["light", "f", 90],
		["wait", 0.4],
		["cam", Vector2(17.0, 9.4), 2.6],
		["say", "", LINES["r1_cold"]],
		["emote&", "mina", "note", 1.2],
		["hop", "boy", 2],
		["cam&", Vector2(20.0, 10.6), 2.4],
		["say", "", LINES["r1_far"]],
	]

## 2. 人々が、こちらに背を向けて逃げていく。
static func _running() -> Array:
	return [
		["stage", {
			"set": "plain", "air": "dusk", "bgm": "mist", "cam": Vector2(8.5, 8.4),
			"actors": {
				"man": ["traveler", Vector2(5.8, 8.2), Vector2(0, 1)],
				"p1": ["young", Vector2(4.2, 8.6), Vector2(0, 1)],
				"p2": ["granny", Vector2(11.8, 8.4), Vector2(0, 1)],
			},
		}],
		["wait", 0.3],
		["emote&", "man", "!"],
		["shiver", "man", 0.6],
		["walk&", "man", Vector2(5.4, 4.2), 44.0],
		["walk&", "p1", Vector2(3.2, 4.8), 42.0],
		["walk&", "p2", Vector2(12.6, 5.2), 32.0],
		["cam&", Vector2(8.5, 6.6), 1.8],
		["say", "", LINES["r2_run"]],
		["wait", 0.5],
		["say", "", LINES["r2_hand"]],
	]

## 3. まぶしい光の中で、だれかに名前を呼ばれる。
static func _called() -> Array:
	return [
		["stage", {"set": "void", "air": "night", "bgm": "mist", "cam": Vector2(8.0, 6.0), "actors": {"glow": ["mote_light", Vector2(8.0, 6.0)]}}],
		["light", "glow", 50],
		["float&", "glow", 10.0],
		["wait", 0.6],
		["light", "glow", 130],
		["flash", 0.6],
		["say", "", LINES["r3_light"]],
		["sfx", "seal", -10.0],
		["wait", 0.5],
		["say", "", LINES["r3_name"]],
		["light", "glow", 30],
	]

## 4. 手の中のあたたかい光。うずくまって泣いている人がいる。
static func _warm_light() -> Array:
	return [
		["stage", {
			"set": "plain", "air": "dusk", "bgm": "mist", "cam": Vector2(8.5, 7.4),
			"actors": {
				"glow": ["mote_light", Vector2(8.5, 8.0)],
				"p1": ["young", Vector2(7.2, 6.4), Vector2(0, 1)],
				"p2": ["granny", Vector2(9.8, 6.2), Vector2(0, 1)],
			},
		}],
		["float&", "glow", 8.0],
		["light", "glow", 52],
		["wait", 0.5],
		["say", "", LINES["r4_warm"]],
		["pose", "p1", "kneel"],
		["emote&", "p1", "tear", 1.6],
		["emote&", "p2", "tear", 1.6],
		["shiver", "p1", 1.0],
		["say", "", LINES["r4_cry"]],
	]

## 5. ぶつかる音と白い光。声だけが聞こえる。
static func _white_flash() -> Array:
	return [
		["stage", {"set": "mist", "air": "night", "bgm": "mist", "cam": Vector2(8.0, 5.6), "actors": {}}],
		["wait", 0.8],
		["sfx", "strike"],
		["flash", 0.9],
		["shake", 2.4],
		["say", "", LINES["r5_white"]],
		["wait", 0.5],
		["say", "", LINES["r5_voice"]],
		["sfx", "seal", -6.0],
		["flash", 0.6],
	]
