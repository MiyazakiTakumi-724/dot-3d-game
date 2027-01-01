class_name StorySnake
extends RefCounted
## 草原（gr）：美徳『慈愛』の調査エピソード（『俺は勇者じゃない！』完全新規）。
## ・第1部（echo・front）：薬を抱えた里の若者を過去の青年（僕・キミ）が労う断片と、
##   病の里から包みを落として走る薬師を見たブライトの冷たい言葉（ネタバレなし）。
## ・第2部（back・now・truth）：忘却の病に伏す人々を看病し続けた薬師の『慈愛』を、
##   目の嘘に騙された闇の騎士（＝主人公）が奪った真相と、本物の勇者が整えた薬の包み（wrap）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

## 塔の目から見えない所：土手のむこう（北側 y <= 8）
const UNSEEN := Rect2i(-12, -12, 48, 21)
const HEALER_AT := Vector2(11.4, 11.4)
const WRAP_AT := Vector2(12.2, 12.2)

const NAMES := {
	"gr_healer": "薬師の 女",
	"gr_villager": "里の 若者",
	"gr_sick": "病に 伏す 人",
	"gr_snake": "シルヴァ",
	"trav_gr": "草原の旅人",
}

const LINES := {
	# 第1部（ネタバレなし）
	"gr_echo_v": "薬が 足りなくて……。\nみんな、食べ方も 忘れてく。",
	"gr_echo_h": "ひとりで 背負わないで。\n僕が 運ぶのを 手伝うよ。",
	"gr_echo_k": "キミの 優しさが、\nこの里を 支えて いるんだね。",
	"gr_flee": "いやだ……もう、\n戻れない……！",
	"gr_call": "待って くれ！\nみんなを 置いて いくのか！",
	"gr_eye": "人は、病に 倒れた者を\n見すてて 走った。\n……それだけだ。",
	# 第2部（memory：忘却の病・『慈愛』・闇の騎士の加担・本物の勇者）
	"gr_thing": "薬の 染みた 包みに、\nかすかな 記憶が\n残って いた。",
	"gr_plague": "土手の むこうでは、\n忘れの 病で 眠る者が\nあとを 絶たなかった。",
	"gr_care": "薬師は 自分の 眠りさえ\n削って、食べさせ、\n名前を 呼びつづけた。",
	"gr_order": "『支え合う 心を 断て』\n目の 命令に 従い、\n闇の騎士が 里へ 降りた。",
	"gr_virtue": "――狙われたのは、\n傷に 寄り添う『慈愛』だった。",
	"gr_knight": "『慈愛』が 消えれば、\n人は たやすく 孤立する。\n……それが 俺の 仕事だった。",
	"gr_hollow": "大蛇は 霧に 狂わされ、\n人を 遠ざけるだけの\n牙へと 変えられた。",
	"gr_after": "あとから 来た 本物の勇者が、\n残された 薬の 包みを\n静かに 拾い上げた。",
	"gr_real1": "キミが 誰かを 思う心まで、\nあの 目には 奪わせない。",
	"gr_real2": "僕が きっと 取り戻す。\nだから、どうか 生きて。",
	"gr_now1": "……あの 里の『慈愛』を\n奪ったのは、俺だ。",
	"gr_now2": "泣きながら 看病してた 人を、\n俺が 切り裂いたのか……。",
	# 第2部（truth）
	"gr_t0": "……あの 薬師さんは、\n逃げたわけじゃ なかった。",
	"gr_t1": "最後の一滴まで 絞って、\n俺たちを 守ろうと\nして くれて たんだな。",
	"gr_t2": "包みを、土手の むこうへ\n戻しに 行こう。\n……あんたも 来てくれ。",
	"gr_t_done": "この 里の『慈愛』は、\nいまも 消えて いない。",
	"gr_t_end": "……ああ。俺は これを、\n二度と 踏みにじらない。",
}

static func echo_stage() -> Dictionary:
	return {
		"set": "snake_village", "air": "", "cam": Vector2(11.5, 12.6), "bgm": "lullaby",
		"actors": {
			"past_hero": ["hero", Vector2(9.6, 12.6), E],
			"gr_villager": ["young", Vector2(12.2, 12.6), W],
			"wrap": ["wrap", Vector2(11.2, 13.0)],
		},
	}

static func echo() -> Array:
	var t := LINES
	return [
		["say", "gr_villager", t["gr_echo_v"]],
		["walk", "past_hero", Vector2(10.8, 12.6), 34.0],
		["face", "past_hero", "gr_villager"],
		["say", "past_hero", t["gr_echo_h"]],
		["emote&", "gr_villager", "dots", 1.2],
		["say", "past_hero", t["gr_echo_k"]],
		["emote", "gr_villager", "heart", 1.4],
		["fade", 0.0, 0.5],
		["bgm", ""],
	]

static func people() -> Dictionary:
	return {
		"gr_healer": ["granny", HEALER_AT, S],
		"gr_villager": ["young", Vector2(9.6, 12.8), E],
		"wrap": ["wrap", WRAP_AT],
	}

static func hidden() -> Dictionary:
	return {
		"gr_sick": ["elder", Vector2(9.4, 6.8), E, "down"],
		"gr_snake": ["snake", Vector2(13.6, 6.8), W],
		"knight": ["king", Vector2(11.5, 6.4), S],
	}

static func stage() -> Dictionary:
	return {"set": "snake_village", "air": "dusk", "cam": Vector2(11.5, 11.4)}

static func front() -> Array:
	var t := LINES
	return [
		["emote", "gr_healer", "!"],
		["say", "gr_healer", t["gr_flee"]],
		["walk&", "gr_healer", Vector2(11.4, 15.2), 62.0],
		["say", "gr_villager", t["gr_call"]],
		["sync"],
	]

static func short_front() -> Array:
	return [
		["emote", "gr_healer", "!"],
		["walk", "gr_healer", Vector2(11.4, 13.8), 54.0],
		["wait", 0.3],
	]

static func back() -> Array:
	var t := LINES
	var same := people()
	same.merge(hidden())
	return [
		["still", ["gr_healer", "gr_villager"], true],
		["bgm", "lullaby_sad"],
		["cam", Vector2(11.5, 7.2), 1.1],
		["light", "gr_sick", 48],
		["say", "", t["gr_plague"]],
		["say", "", t["gr_care"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "snake_village", "air": "omen", "tone": 0.35, "cam": Vector2(11.5, 9.6), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの朝――", 2.0],
		["wait", 0.5],
		["pose", "knight", "sword"],
		["sfx", "seal", -4.0],
		["flow", "wrap", "knight", StoryRegions.GOLD, 44],
		["grains", "gr_snake", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["say", "", t["gr_order"]],
		["say", "", t["gr_virtue"]],
		["say", "knight", t["gr_knight"]],
		["shiver", "gr_snake", 1.2],
		["say", "", t["gr_hollow"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "snake_village", "air": "dawn", "tone": 0.3, "cam": Vector2(11.2, 7.2), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "lullaby",
			"actors": {
				"real_hero": ["hero", Vector2(10.0, 7.6), E],
				"gr_sick": ["elder", Vector2(8.6, 7.2), E, "down"],
				"gr_villager": ["young", Vector2(12.6, 7.4), W],
				"wrap": ["wrap", Vector2(11.0, 7.8)],
			},
		}],
		["light", "wrap", 44],
		["say", "", t["gr_after"]],
		["pose", "real_hero", "kneel"],
		["say", "real_hero", t["gr_real1"]],
		["emote&", "gr_villager", "tear", 1.8],
		["say", "real_hero", t["gr_real2"]],
		["wait", 0.5],
	]

static func short_back() -> Array:
	return [
		["still", ["gr_healer", "gr_villager"], true],
		["bgm", "lullaby_sad"],
		["cam", Vector2(11.5, 7.2), 0.9],
		["light", "gr_sick", 44],
		["emote&", "gr_villager", "tear", 2.0],
		["wait", 0.8],
	]

static func now() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "snake_village", "air": "dawn", "cam": Vector2(11.5, 7.8), "angle": StoryRegions.BACK, "bgm": "lullaby_sad",
			"actors": {
				"hero": ["hero", Vector2(10.2, 7.6), E],
				"wrap": ["wrap", Vector2(11.6, 7.6)],
				"gr_villager": ["young", Vector2(13.2, 7.4), W],
			},
		}],
		["title&", "いま――", 1.8],
		["walk", "hero", Vector2(10.9, 7.6), 34.0],
		["face", "hero", "wrap"],
		["light", "wrap", 40],
		["emote", "hero", "dots", 1.6],
		["say", "hero", t["gr_now1"]],
		["say", "hero", t["gr_now2"]],
		["zoom&", 1.0, 1.6],
		["turn", 0.25, 1.8],
	]

static func truth(pages: Array) -> Array:
	var id := "trav_gr"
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
		["say", id, StoryRegions.page(pages, 0, t["gr_t0"])],
		["say", id, StoryRegions.page(pages, 1, t["gr_t1"])],
		["say", id, StoryRegions.page(pages, 2, t["gr_t2"])],
		["stage", {
			"set": "snake_village", "air": "dawn", "cam": Vector2(11.5, 7.6), "angle": 0.35, "bgm": "lullaby",
			"actors": {
				id: ["traveler", Vector2(12.8, 7.2), W],
				"hero": ["hero", Vector2(10.0, 8.2), N],
				"wrap": ["wrap", Vector2(11.5, 6.9)],
				"fl": ["flowers", Vector2(10.8, 6.8)],
			},
		}],
		["light", "wrap", 48],
		["go", Vector2(11.5, 7.5), "包みの そばへ", {"range": 12.0, "sec": 20.0}],
		["face", "hero", "wrap"],
		["pose", "hero", "kneel"],
		["sfx", "seal", -6.0],
		["ember", "wrap", 1.0],
		["wait", 0.6],
		["pose", "hero", ""],
		["emote&", id, "tear", 1.8],
		["say", id, t["gr_t_done"]],
		["say", "hero", t["gr_t_end"]],
		["zoom&", 1.0, 1.8],
		["turn", 0.3, 2.0],
	]
