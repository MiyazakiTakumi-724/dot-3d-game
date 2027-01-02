class_name StoryMountain
extends RefCounted
## 山岳（mt）：美徳『勇気』の調査エピソード（『俺は勇者じゃない！』完全新規）。
## ・第1部（echo・front）：吹雪で遭難しかけた子を過去の青年（僕・キミ）が励ます断片と、
##   ムートから逃げ惑う隊員たちを見たブライトの冷たい言葉（ネタバレなし）。
## ・第2部（back・now・truth）：忘却の病で倒れた仲間を救おうとした隊員たちの『勇気』を、
##   目の嘘に騙された闇の騎士（＝主人公）が奪った真相と、本物の勇者が残した布（rag）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const UNSEEN := Rect2i(-12, -12, 48, 17)
const BEAST_AT := Vector2(8.5, 9.6)
const LEDGE_BEAST := Vector2(10.0, 10.6)
const RAG_AT := Vector2(7.6, 10.6)

const NAMES := {
	"mt_climber": "山守の隊員",
	"mt_elder": "山の案内人",
	"mt_kid": "里の子",
	"mt_lost": "倒れた村人",
	"mt_beast": "ムート",
	"trav_mt": "山の旅人",
}

const LINES := {
	# 第1部（ネタバレなし）
	"mt_echo_kid": "こわいよ……。\nみんな、帰ってこない。",
	"mt_echo_hero": "大丈夫だよ。\n僕だって、怖いんだ。",
	"mt_echo_warm": "でも、キミの手は温かい。\n一緒に待とう。",
	"mt_run": "ひっ……、逃げろ！\nムートがくるぞ！",
	"mt_leave": "置いていくな！\nおれはまだ……！",
	"mt_eye": "人は、仲間を見すてて\n巨人から逃げた。\n……それだけだ。",
	# 第2部（memory：忘却の病・『勇気』・闇の騎士の加担・本物の勇者）
	"mt_thing": "すりきれた布に、\nかすかな記憶が\n残っていた。",
	"mt_plague": "北の吹雪のむこうで、\n村人が忘れの病に\n倒れていた。",
	"mt_forgot": "自分の名も、帰り道も\n忘れ、息さえ細く\nなりかけていた。",
	"mt_guard": "ムートも隊員も、\n恐怖に震えながら\n仲間を守っていた。",
	"mt_why": "ムートが吠えたのは、\n動ける者だけでも先に\n逃がすためだった。",
	"mt_order": "『反抗する心を消せ』\n目の命令に従い、\n闇の騎士は山を断った。",
	"mt_virtue": "――狙われたのは、\n立ち向かう『勇気』だった。",
	"mt_knight": "『勇気』を奪えば、\n人は立ち向かわない。\n……そう、信じていた。",
	"mt_hollow": "『勇気』を抜かれた\nムートは霧に呑まれ、\n暴走するだけになった。",
	"mt_after": "あとから来た本物の勇者が、\n倒れた者のそばで\n静かに膝をついた。",
	"mt_real1": "キミたちが守ろうとした\n気持ちは、消えていない。",
	"mt_real2": "塔の目は、僕が止める。\nそれまで、この布を\n希望の目印にしよう。",
	"mt_now1": "……あの山の『勇気』を\n奪ったのは、俺だ。",
	"mt_now2": "俺が霧へ落としたのに、\nあいつは優しい声で\nみんなを励ましてたのか。",
	# 第2部（truth）
	"mt_t0": "……そうか。\nあいつらは、仲間を\n見捨てたんじゃなかったんだな。",
	"mt_t1": "ムートは仲間の名を忘れながら、\n最後まで前を向いた。\n……あの布は、その証だ。",
	"mt_t2": "あんたも、つらそうだな。\n……一緒に、岩棚へ\n戻しに行ってくれ。",
	"mt_t_done": "ほら、ムート。\nあんたの『勇気』の証だ。\nもうひとりで守らなくていい。",
	"mt_t_end": "……俺も、\nもう目をそらさない。",
}

static func echo_stage() -> Dictionary:
	return {
		"set": "foothill", "air": "", "cam": Vector2(8.5, 9.8), "bgm": "lullaby",
		"actors": {
			"past_hero": ["hero", Vector2(7.2, 9.8), E],
			"mt_kid": ["mt_kid", Vector2(9.2, 9.8), W],
			"mt_elder": ["elder", Vector2(11.4, 10.6), W],
		},
	}

static func echo() -> Array:
	var t := LINES
	return [
		["emote", "mt_kid", "tear", 1.4],
		["say", "mt_kid", t["mt_echo_kid"]],
		["walk", "past_hero", Vector2(8.2, 9.8), 34.0],
		["face", "past_hero", "mt_kid"],
		["say", "past_hero", t["mt_echo_hero"]],
		["emote&", "mt_kid", "dots", 1.2],
		["say", "past_hero", t["mt_echo_warm"]],
		["emote", "mt_kid", "heart", 1.4],
		["fade", 0.0, 0.5],
		["bgm", ""],
	]

static func people() -> Dictionary:
	return {
		"mt_beast": ["giant", BEAST_AT, N],
		"mt_climber": ["smith", Vector2(6.8, 7.6), S],
		"mt_elder": ["elder", Vector2(10.2, 7.6), S],
		"mt_kid": ["mt_kid", Vector2(8.5, 12.2), N],
	}

static func hidden() -> Dictionary:
	return {
		"mt_lost": ["young", Vector2(7.4, 3.2), E, "down"],
		"knight": ["king", Vector2(10.0, 3.2), W],
	}

static func stage() -> Dictionary:
	return {"set": "foothill", "air": "dusk", "cam": Vector2(8.5, 8.8)}

static func front() -> Array:
	var t := LINES
	return [
		["watch", "mt_beast"],
		["pose", "mt_beast", "raise"],
		["sfx", "roar", -6.0],
		["shake", 1.6],
		["emote&", "mt_climber", "!"],
		["emote&", "mt_elder", "!"],
		["say", "mt_climber", t["mt_run"]],
		["walk&", "mt_climber", Vector2(5.2, 11.4), 66.0],
		["walk&", "mt_elder", Vector2(11.8, 11.6), 64.0],
		["say", "mt_kid", t["mt_leave"]],
		["sync"],
		["pose", "mt_beast", ""],
		["watch", ""],
	]

static func short_front() -> Array:
	return [
		["pose", "mt_beast", "raise"],
		["sfx", "growl", -6.0],
		["shake", 1.2],
		["emote&", "mt_climber", "!"],
		["emote&", "mt_elder", "!"],
		["wait", 0.5],
	]

static func back() -> Array:
	var t := LINES
	var same := people()
	same.merge(hidden())
	same["mt_beast"] = ["giant_free", BEAST_AT, S]
	return [
		["still", ["mt_climber", "mt_elder", "mt_kid", "mt_beast"], true],
		["bgm", "lullaby_sad"],
		["cam", Vector2(8.5, 5.0), 1.1],
		["light", "mt_lost", 48],
		["say", "", t["mt_plague"]],
		["say", "", t["mt_forgot"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "foothill", "air": "omen", "tone": 0.35, "cam": Vector2(8.5, 9.2), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの日――", 2.0],
		["wait", 0.5],
		["say", "", t["mt_guard"]],
		["say", "", t["mt_why"]],
		["walk", "knight", Vector2(8.5, 6.8), 40.0],
		["face", "knight", "mt_beast"],
		["face", "mt_climber", "knight"],
		["face", "mt_elder", "knight"],
		["emote&", "mt_climber", "!"],
		["emote&", "mt_elder", "!"],
		["pose", "knight", "sword"],
		["sfx", "seal", -4.0],
		["flow", "mt_beast", "knight", StoryRegions.GOLD, 44],
		["grains", "mt_beast", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["say", "", t["mt_order"]],
		["say", "", t["mt_virtue"]],
		["say", "knight", t["mt_knight"]],
		["morph", "mt_beast", "giant"],
		["shiver", "mt_beast", 1.2],
		["say", "", t["mt_hollow"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "foothill", "air": "dawn", "tone": 0.3, "cam": Vector2(8.2, 9.2), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "lullaby",
			"actors": {
				"real_hero": ["hero", Vector2(6.8, 9.6), E],
				"mt_lost": ["young", Vector2(8.6, 9.4), W, "down"],
				"mt_kid": ["mt_kid", Vector2(9.8, 10.2), W],
				"rag": ["rag", Vector2(8.0, 10.2)],
			},
		}],
		["light", "rag", 44],
		["say", "", t["mt_after"]],
		["pose", "real_hero", "kneel"],
		["say", "real_hero", t["mt_real1"]],
		["emote&", "mt_kid", "tear", 1.8],
		["say", "real_hero", t["mt_real2"]],
		["wait", 0.5],
	]

static func short_back() -> Array:
	return [
		["still", ["mt_climber", "mt_elder", "mt_kid", "mt_beast"], true],
		["bgm", "lullaby_sad"],
		["cam", Vector2(8.5, 4.0), 0.9],
		["light", "mt_lost", 44],
		["emote&", "mt_kid", "tear", 2.0],
		["wait", 0.8],
	]

static func now() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "ledge", "air": "dusk", "cam": Vector2(8.6, 10.4), "angle": 0.35, "bgm": "lullaby_sad",
			"actors": {
				"hero": ["hero", Vector2(6.2, 10.8), E],
				"mt_beast": ["giant", LEDGE_BEAST, W, "kneel"],
				"rag": ["rag", RAG_AT],
			},
		}],
		["title&", "いま――", 1.8],
		["walk", "hero", Vector2(7.0, 10.8), 34.0],
		["face", "hero", "rag"],
		["light", "rag", 40],
		["emote", "hero", "dots", 1.6],
		["say", "hero", t["mt_now1"]],
		["face", "hero", "mt_beast"],
		["say", "hero", t["mt_now2"]],
		["zoom&", 1.0, 1.6],
		["turn", 0.25, 1.8],
	]

static func truth(pages: Array) -> Array:
	var id := "trav_mt"
	var t := LINES
	return [
		["emote", id, "!"],
		["cam&", id, 0.6],
		["face", id, "hero"],
		["walk", "hero", id, 44.0],
		["face", "hero", id],
		["say", "", StoryRegions.LINES["told_trav"]],
		["bgm", "lullaby_sad"],
		["emote", id, "dots", 1.4],
		["say", id, StoryRegions.page(pages, 0, t["mt_t0"])],
		["say", id, StoryRegions.page(pages, 1, t["mt_t1"])],
		["say", id, StoryRegions.page(pages, 2, t["mt_t2"])],
		["stage", {
			"set": "ledge", "air": "dawn", "cam": Vector2(8.5, 10.6), "angle": 0.35, "bgm": "lullaby",
			"actors": {
				"mt_beast": ["giant_free", LEDGE_BEAST, W, "kneel"],
				id: ["traveler", Vector2(5.6, 10.2), E],
				"hero": ["hero", Vector2(5.6, 11.4), E],
				"rag": ["rag", RAG_AT],
			},
		}],
		["light", "rag", 48],
		["go", Vector2(7.4, 11.2), "布のそばへ", {"range": 12.0, "sec": 20.0}],
		["face", "hero", "mt_beast"],
		["pose", "hero", "kneel"],
		["sfx", "seal", -6.0],
		["ember", "rag", 1.0],
		["wait", 0.6],
		["pose", "hero", ""],
		["emote&", "mt_beast", "heart", 1.8],
		["say", id, t["mt_t_done"]],
		["say", "hero", t["mt_t_end"]],
		["zoom&", 1.0, 1.8],
		["turn", -0.35, 2.0],
	]
