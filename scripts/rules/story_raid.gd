class_name StoryRaid
extends RefCounted
## 町への襲撃の前とあとの場面（2027-01-02）【提案】。戦いそのものは TownRaid・FieldRaid。
## raid_dinner：夕食の途中、おばあさんを迎えに行ったハナが戻らない。そこへ魔物が来て、主人公は考えるより先に走り出す。
## raid_safe ：ハナとおばあさんは無事。「前のあなたも、きっとそうした」に、「俺が、そうしたかったんだ」と答える。
## 目が襲わせたわけは、ここでは言わない（セナが「妙だ」とだけ言う）。分かるのは、クロノのあと（StoryValley）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const IDS := ["raid_dinner", "raid_safe"]
const NAMES := {
	"hero": "主人公",
	"mina": "ミナ",
	"sena": "狩人のセナ",
	"mayor": "町長のバルド",
	"miro": "弟子のミロ",
	"hana": "ハナ",
	"granny": "おばあさん",
}

const LINES := {
	"when": "その日の夕方",
	"more": "おかわり、あるからね。",
	"third": "……もう三杯目だ。",
	"miro": "ぬしを二体も倒したんだろ？\nなあ、どうやったんだよ。",
	"ball": "……上から、\n鉄球を落としただけだ。",
	"late": "ハナとばあさまは、\nずいぶん遅いのう。",
	"gone": "おばあさんが、ひとりで\nどこかへ行っちゃって……。\nハナちゃんが迎えに出たの。",
	"near": "……魔物だ。近いぞ。",
	"fence": "柵が破られた！",
	"outside": "うそ……。\nふたりとも、まだ外に！",
	"north": "北は、わたしが止める！\nお前は、ふたりを頼む！",
	"high": "高さを使え！",
	"go": "分かってる！",
	# あと
	"safe": "ハナ。ハナや。\n……けがは、ないかい。",
	"name": "ばあちゃん……。\nハナのこと、わかるの？",
	"never": "何を言うんだい。\nおまえを忘れるもんかね。",
	"lost": "ばあちゃんね、\nおうちの場所を\n忘れちゃったの。",
	"fetch": "だから、ハナが\n迎えに行ったんだよ。",
	"good": "……そうか。\nえらかったな。",
	"mina": "ふたりとも……！\nよかった。よかったぁ……。",
	"sena": "北も片づいた。\n……だが、妙だ。",
	"never_came": "魔物が町の中まで来たことは、\n今まで、一度もない。",
	"ran": "すごい勢いで、\n飛び出していったよね。",
	"before": "……考える前に、走ってた。",
	"old_you": "前のあなたも、\nきっと、そうしたよ。",
	"mine": "……前の俺は、関係ない。\n俺が、そうしたかったんだ。",
	"yes": "……うん。",
}

static func has(id: String) -> bool:
	return id in IDS

## soup：ミナのスープの話（mina_ask:1）をまだ見ていないか（好みが変わった手がかりを、ここで見せる）。
static func steps(id: String, soup := false) -> Array:
	return _dinner(soup) if id == "raid_dinner" else _after()

static func _dinner(soup: bool) -> Array:
	var t := LINES
	var out: Array = [
		["stage", {
			"set": "village", "air": "dusk", "bgm": "town", "cam": Vector2(14.7, 8.8), "angle": 0.1, "dark": true,
			"actors": {
				"f": ["fire", Vector2(14.5, 7.8)],
				"hero": ["hero", Vector2(13.2, 8.8), E, "kneel"],
				"mina": ["mina", Vector2(15.8, 8.8), W],
				"miro": ["smith", Vector2(12.0, 7.6), E],
				"mayor": ["elder", Vector2(17.0, 7.8), W],
				"sena": ["hunter", Vector2(17.6, 9.2), W],
			},
		}],
		["light", "f", 110],
		["title&", t["when"], 2.0],
		["fade", 1.0, 0.9],
		["wait", 1.2],
		["zoom&", 2.0, 0.9],
		["wait", 0.5],
	]
	if soup:
		out.append_array([
			["say", "mina", "スープ、できてるよ。\n……はい、どうぞ。"],
			["wait", 0.5],
			["emote", "mina", "?", 1.1],
			["say", "mina", StoryMina.LINES["soup_hot"]],
			["say", "hero", StoryMina.LINES["soup_good"]],
			["emote", "mina", "dots", 1.3],
		])
	else:
		out.append_array([
			["say", "mina", t["more"]],
			["say", "hero", t["third"]],
		])
	return out + [
		["hop&", "miro"],
		["say", "miro", t["miro"]],
		["face", "hero", "miro"],
		["say", "hero", t["ball"]],
		["emote&", "miro", "!"],
		["wait", 0.6],
		["face", "mayor", S],
		["say", "mayor", t["late"]],
		["face", "hero", "mayor"],
		["face", "mina", "mayor"],
		["say", "mina", t["gone"]],
		["bgm", ""],
		["sfx", "growl"],
		["shake", 2.0],
		["emote&", "hero", "!"],
		["emote&", "miro", "!"],
		["emote&", "mayor", "!"],
		["emote", "mina", "!"],
		["face", "sena", E],
		["say", "sena", t["near"]],
		["zoom&", 1.0, 0.5],
		["sfx", "crack"],
		["shake", 3.0],
		["wait", 0.5],
		["bgm", "boss"],
		["say", "miro", t["fence"]],
		["face", "mina", E],
		["say", "mina", t["outside"]],
		["pose", "hero", ""],
		["walk&", "hero", Vector2(20.0, 9.0), 130.0],
		["face", "sena", "hero"],
		["wait", 0.5],
		["say", "sena", t["north"]],
		["say", "sena", t["high"]],
		["say", "hero", t["go"]],
		["fade", 0.0, 0.5],
	]

static func _after() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "village", "air": "night", "bgm": "lullaby", "cam": Vector2(14.9, 9.0), "angle": 0.0, "dark": true,
			"actors": {
				"f": ["fire", Vector2(14.5, 7.8)],
				"hero": ["hero", Vector2(12.6, 8.9), E],
				"hana": ["child", Vector2(15.4, 8.9), E],
				"granny": ["granny", Vector2(16.8, 8.9), W],
				"mina": ["mina", Vector2(9.0, 8.9), E],
				"sena": ["hunter", Vector2(21.0, 9.2), W],
			},
		}],
		["zoom", 2.0, 0.01],
		["light", "f", 110],
		["fade", 1.0, 1.0],
		["wait", 0.5],
		["say", "granny", t["safe"]],
		["emote", "hana", "!"],
		["say", "hana", t["name"]],
		["say", "granny", t["never"]],
		["walk", "hana", Vector2(16.2, 8.9), 60.0],
		["emote&", "hana", "tear", 1.8],
		["pose", "granny", "kneel"],
		["wait", 1.0],
		["face", "hana", "hero"],
		["say", "hana", t["lost"]],
		["say", "hana", t["fetch"]],
		["walk", "hero", Vector2(14.6, 8.9), 44.0],
		["say", "hero", t["good"]],
		["pose", "granny", ""],
		["walk", "mina", Vector2(13.1, 9.1), 110.0],
		["hop&", "mina"],
		["say", "mina", t["mina"]],
		["walk", "sena", Vector2(18.2, 9.2), 60.0],
		["say", "sena", t["sena"]],
		["say", "sena", t["never_came"]],
		["face", "hero", "mina"],
		["say", "mina", t["ran"]],
		["face", "hero", S],
		["emote", "hero", "dots", 1.3],
		["say", "hero", t["before"]],
		["say", "mina", t["old_you"]],
		["wait", 0.5],
		["face", "hero", "mina"],
		["say", "hero", t["mine"]],
		["emote", "mina", "!"],
		["wait", 0.4],
		["say", "mina", t["yes"]],
		["wait", 0.5],
		["fade", 0.0, 0.9],
	]
