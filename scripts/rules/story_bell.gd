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
	"lv_lead": "救護の隊長",
	"lv_worker": "坑道の男",
	"lv_girl": "里の娘",
	"lv_fallen": "動けぬ老人",
	"lv_igna": "イグナ",
	"trav_lv": "溶岩の旅人",
}

const LINES := {
	# 第1部（ネタバレなし）
	"lv_echo_g": "煙で、息が……。\nもう走れないよ。",
	"lv_echo_h": "大丈夫だよ、僕も一緒だ。\nキミを置いてはいかない。",
	"lv_echo_h2": "ゆっくりでいい。\n出口まで、僕が支えるよ。",
	"lv_cut": "来るな！\nこの先は俺のものだ！",
	"lv_run": "な、なんだって……！\n逃げろ、崩れるぞ！",
	"lv_eye": "人は、仲間から\n命綱を奪って残った。\n……それだけだ。",
	# 第2部（memory：忘却の病・『献身』・闇の騎士の加担・本物の勇者）
	"lv_thing": "焼け焦げた縄に、\nかすかな記憶が\n残っていた。",
	"lv_plague": "火口の縁で、人々は\n走り方も息の仕方も\n忘れかけていた。",
	"lv_hold": "隊長はひとり残り、\n最後のひとりが抜けるまで\n縄を離さなかった。",
	"lv_why": "ああ言わなければ、仲間は\n助けに戻ってきてしまう。\nだから嘘をついた。",
	"lv_order": "『尽くす心を断て』\n目の命令に従い、\n闇の騎士が火口を封じた。",
	"lv_virtue": "――狙われたのは、\n身を投げ出す『献身』だった。",
	"lv_knight": "『献身』を砕けば、\n誰も誰かを庇わない。\n……そう、言い聞かせた。",
	"lv_hollow": "溶岩のぬしイグナは\n霧に焦がされ、ただ\nすべてを呑む炎になった。",
	"lv_after": "あとから来た本物の勇者が、\n切れた縄を両手で\nそっと抱きしめた。",
	"lv_real1": "キミが命がけで守った\nこの道を、無駄にはしない。",
	"lv_real2": "僕は必ず塔へ登る。\n二度と、こんな夜は\n来させないよ。",
	"lv_now": "あいつが守りぬいた所を、\n俺が炎に沈めたのか……。",
	# 第2部（truth）
	"lv_t0": "……あいつは、ひとりで\n生き残ろうとしたんじゃ\nなかったんだな。",
	"lv_t1": "逃げ遅れた老人の手を、\n最後まで握ってたのか。\n……縄が証だな。",
	"lv_t2": "冷えた火口のそばに、\nその縄を供えに行こう。\n……あんたも頼む。",
	"lv_t_done": "隊長の『献身』は、\n俺たちが確かに覚えてる。",
	"lv_t_end": "……ああ。俺はもう、\n逃げない。",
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
		["say", "", t["lv_why"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "bell_town", "air": "omen", "tone": 0.35, "cam": Vector2(9.5, 8.6), "angle": StoryRegions.BACK, "zoom": 1.2, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの夜――", 2.0],
		["wait", 0.5],
		["face", "lv_lead", "knight"],
		["emote&", "lv_lead", "!"],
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
		["pose", "hero", "reach"],
		["wait", 0.8],
		["pose", "hero", ""],
		["say", "hero", t["lv_now"]],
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
		["go", Vector2(9.5, 9.9), "縄のそばへ", {"range": 12.0, "sec": 20.0}],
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
