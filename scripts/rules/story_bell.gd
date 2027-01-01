class_name StoryBell
extends RefCounted
## 溶岩（lv）：美徳『献身』の調査エピソード（『俺は勇者じゃない！』完全新規）。
## ・第1部（echo・front）：噴火の煙に怯える娘を過去の青年（僕・キミ）が支える断片と、
##   仲間から離れて火口に残る救護隊長を見たブライトの冷たい言葉（ネタバレなし）。
## ・第2部（back・now・truth）：忘れの病で動けない者を逃がすため、最後まで焼け焦げた縄（rope）を
##   握り続けた隊長の『献身』を、目の嘘に騙された闇の騎士（＝主人公）が奪った真相と、本物の勇者の誓い。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

## 塔の目から見えない所：町の下の火口と縁（y <= 6）
const UNSEEN := Rect2i(-12, -12, 48, 19)
const IGNA_AT := Vector2(9.5, 3.0)
const LEAD_AT := Vector2(9.5, 8.6)
const ROPE_AT := Vector2(9.5, 9.2)

const NAMES := {
	"lv_lead": "救護の 隊長",
	"lv_worker": "坑道の 男",
	"lv_girl": "里の 娘",
	"lv_fallen": "動けぬ 老人",
	"lv_igna": "イグナ",
	"trav_lv": "溶岩の旅人",
}

const LINES := {
	# 第1部（ネタバレなし）
	"lv_echo_g": "煙で、息が……。\nもう 走れないよ。",
	"lv_echo_h": "大丈夫だよ、僕も 一緒だ。\nキミを 置いては いかない。",
	"lv_echo_h2": "ゆっくりで いい。\n出口まで、僕が 支えるよ。",
	"lv_cut": "来るな！\nこの先は 俺の ものだ！",
	"lv_run": "な、なんだって……！\n逃げろ、崩れるぞ！",
	"lv_eye": "人は、仲間から\n命綱を 奪って 残った。\n……それだけだ。",
	# 第2部（memory：忘却の病・『献身』・闇の騎士の加担・本物の勇者）
	"lv_thing": "焼け焦げた 縄に、\nかすかな 記憶が\n残って いた。",
	"lv_plague": "火口の 縁で、人々は\n走り方も 息の 仕方も\n忘れかけて いた。",
	"lv_hold": "隊長は ひとり 残り、\n最後の ひとりが 抜けるまで\n縄を 離さなかった。",
	"lv_order": "『尽くす 心を 断て』\n目の 命令に 従い、\n闇の騎士が 火口を 封じた。",
	"lv_virtue": "――狙われたのは、\n身を 投げ出す『献身』だった。",
	"lv_knight": "『献身』を 砕けば、\n誰も 誰かを 庇わない。\n……そう、言い聞かせた。",
	"lv_hollow": "溶岩の ぬし イグナは\n霧に 焦がされ、ただ\nすべてを 呑む 炎に なった。",
	"lv_after": "あとから 来た 本物の勇者が、\n切れた 縄を 両手で\nそっと 抱きしめた。",
	"lv_real1": "キミが 命がけで 守った\nこの 道を、無駄には しない。",
	"lv_real2": "僕は 必ず 塔へ 登る。\n二度と、こんな 夜は\n来させないよ。",
	"lv_now1": "……あの 谷の『献身』を\n奪ったのは、俺だ。",
	"lv_now2": "全員を 逃がした あとを、\n俺が 炎に 沈めたのか……。",
	# 第2部（truth）
	"lv_t0": "……あいつは、ひとりで\n生き残ろうとしたんじゃ\nなかったんだな。",
	"lv_t1": "逃げ遅れた 老人の 手を、\n最後まで 握って たのか。\n……縄が 証だな。",
	"lv_t2": "冷えた 火口の そばに、\nその 縄を 供えに 行こう。\n……あんたも 頼む。",
	"lv_t_done": "隊長の『献身』は、\n俺たちが 確かに 覚えてる。",
	"lv_t_end": "……ああ。俺は もう、\n逃げない。",
}

static func echo_stage() -> Dictionary:
	return {
		"set": "bell_town", "air": "dusk", "cam": Vector2(9.5, 11.4), "bgm": "lullaby",
		"actors": {
			"past_hero": ["hero", Vector2(7.8, 11.6), E],
			"lv_girl": ["child", Vector2(10.6, 11.6), W],
			"lv_worker": ["miner", Vector2(12.4, 12.2), W],
		},
	}

static func echo() -> Array:
	var t := LINES
	return [
		["emote", "lv_girl", "tear", 1.4],
		["say", "lv_girl", t["lv_echo_g"]],
		["walk", "past_hero", Vector2(9.4, 11.6), 34.0],
		["face", "past_hero", "lv_girl"],
		["say", "past_hero", t["lv_echo_h"]],
		["say", "past_hero", t["lv_echo_h2"]],
		["emote", "lv_girl", "heart", 1.4],
		["fade", 0.0, 0.5],
		["bgm", ""],
	]

static func people() -> Dictionary:
	return {
		"lv_lead": ["foreman", LEAD_AT, S],
		"lv_worker": ["miner", Vector2(7.8, 12.0), N],
		"lv_girl": ["child", Vector2(11.2, 12.2), N],
	}

static func hidden() -> Dictionary:
	return {
		"lv_igna": ["magma", IGNA_AT, S, "kneel"],
		"lv_fallen": ["elder", Vector2(7.4, 6.4), E, "down"],
		"knight": ["king", Vector2(11.6, 6.4), W],
	}

static func stage() -> Dictionary:
	return {"set": "bell_town", "air": "night", "cam": Vector2(9.5, 10.6)}

static func front() -> Array:
	var t := LINES
	return [
		["watch", "lv_lead"],
		["pose", "lv_lead", "raise"],
		["sfx", "rumble", -6.0],
		["shake", 1.4],
		["say", "lv_lead", t["lv_cut"]],
		["emote&", "lv_worker", "!"],
		["emote&", "lv_girl", "!"],
		["say", "lv_worker", t["lv_run"]],
		["walk&", "lv_worker", Vector2(7.6, 15.0), 66.0],
		["walk&", "lv_girl", Vector2(11.4, 15.0), 62.0],
		["sync"],
		["pose", "lv_lead", ""],
		["watch", ""],
	]

static func short_front() -> Array:
	return [
		["pose", "lv_lead", "raise"],
		["sfx", "rumble", -6.0],
		["shake", 1.2],
		["emote&", "lv_worker", "!"],
		["wait", 0.5],
	]

static func back() -> Array:
	var t := LINES
	var same := people()
	same.merge(hidden())
	same["rope"] = ["rope", ROPE_AT]
	return [
		["still", ["lv_lead", "lv_worker", "lv_girl"], true],
		["bgm", "lullaby_sad"],
		["cam", Vector2(9.5, 6.2), 1.2, 3],
		["light", "lv_fallen", 48],
		["light", "lv_igna", 70],
		["say", "", t["lv_plague"]],
		["say", "", t["lv_hold"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "bell_town", "air": "omen", "tone": 0.35, "cam": Vector2(9.5, 8.6), "angle": StoryRegions.BACK, "zoom": 1.2, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの夜――", 2.0],
		["wait", 0.5],
		["pose", "knight", "sword"],
		["sfx", "seal", -4.0],
		["flow", "rope", "knight", StoryRegions.GOLD, 44],
		["grains", "lv_igna", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["say", "", t["lv_order"]],
		["say", "", t["lv_virtue"]],
		["say", "knight", t["lv_knight"]],
		["pose", "lv_igna", "raise"],
		["sfx", "roar", -6.0],
		["shake", 1.8],
		["say", "", t["lv_hollow"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "bell_town_cold", "air": "dawn", "tone": 0.3, "cam": Vector2(9.5, 9.2), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "lullaby",
			"actors": {
				"real_hero": ["hero", Vector2(8.2, 9.4), E],
				"rope": ["rope", ROPE_AT],
				"lv_worker": ["miner", Vector2(11.4, 9.4), W],
			},
		}],
		["light", "rope", 44],
		["say", "", t["lv_after"]],
		["pose", "real_hero", "kneel"],
		["say", "real_hero", t["lv_real1"]],
		["emote&", "lv_worker", "tear", 1.8],
		["say", "real_hero", t["lv_real2"]],
		["wait", 0.5],
	]

static func short_back() -> Array:
	return [
		["still", ["lv_lead", "lv_worker", "lv_girl"], true],
		["bgm", "lullaby_sad"],
		["cam", Vector2(9.5, 5.2), 1.0, 1],
		["light", "lv_fallen", 44],
		["emote&", "lv_worker", "tear", 2.0],
		["wait", 0.8],
	]

static func now() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "bell_town_cold", "air": "dusk", "cam": Vector2(9.5, 9.4), "angle": 0.35, "bgm": "lullaby_sad",
			"actors": {
				"hero": ["hero", Vector2(8.0, 9.6), E],
				"rope": ["rope", ROPE_AT],
			},
		}],
		["title&", "いま――", 1.8],
		["walk", "hero", Vector2(8.8, 9.6), 34.0],
		["face", "hero", "rope"],
		["light", "rope", 40],
		["emote", "hero", "dots", 1.6],
		["say", "hero", t["lv_now1"]],
		["say", "hero", t["lv_now2"]],
		["zoom&", 1.0, 1.6],
		["turn", 0.25, 1.8],
	]

static func truth(pages: Array) -> Array:
	var id := "trav_lv"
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
		["say", id, StoryRegions.page(pages, 0, t["lv_t0"])],
		["say", id, StoryRegions.page(pages, 1, t["lv_t1"])],
		["say", id, StoryRegions.page(pages, 2, t["lv_t2"])],
		["stage", {
			"set": "bell_town_cold", "air": "dawn", "cam": Vector2(9.5, 9.6), "angle": 0.35, "bgm": "lullaby",
			"actors": {
				id: ["traveler", Vector2(11.0, 9.4), W],
				"hero": ["hero", Vector2(8.2, 10.6), N],
				"rope": ["rope", ROPE_AT],
				"fl": ["flowers", Vector2(10.0, 8.8)],
			},
		}],
		["light", "rope", 48],
		["go", Vector2(9.5, 9.9), "縄の そばへ", {"range": 12.0, "sec": 20.0}],
		["face", "hero", "rope"],
		["pose", "hero", "kneel"],
		["sfx", "seal", -6.0],
		["ember", "rope", 1.0],
		["wait", 0.6],
		["pose", "hero", ""],
		["emote&", id, "tear", 1.8],
		["say", id, t["lv_t_done"]],
		["say", "hero", t["lv_t_end"]],
		["zoom&", 1.0, 1.8],
		["turn", 0.3, 2.0],
	]
