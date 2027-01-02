class_name StoryBell
extends RefCounted
## 溶岩（lv）の話：救護の隊長とイグナ（『俺は勇者じゃない！』。言葉は 2027-01-02 に作り直した）。
## ・第1部（echo・front）：噴火の煙の中で娘を支える青年の記憶と、仲間から縄を奪って火口に残る隊長を見た塔の目の言葉。
## ・第2部（back・now）：隊長は仲間を戻らせないために嘘をついた。闇の騎士（＝主人公）にまで逃げろと言い、『献身』を奪われた。
## ・第2部（truth）：あのあと勇者だけが「悪い人じゃない」と言っていたと、溶岩の旅人が話す。縄（rope）を隊長に返す。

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
	"lv_echo_h": "僕も一緒だ。\nキミを置いてはいかない。",
	"lv_echo_h2": "ゆっくりでいい。\nほら、つかまって。",
	"lv_cut": "来るな！\nこの先は俺のものだ！",
	"lv_run": "な、なんだって……！\n逃げろ、崩れるぞ！",
	"lv_eye": "人は、仲間から\n命綱を奪って残った。\n……それだけだ。",
	# 第2部（memory）
	"lv_place": "……この熱さ。\n俺は、ここに来た。",
	"lv_true1": "隊長のうしろには、\n忘れの病で歩けない\n老人がいた。",
	"lv_true2": "助けを呼べば、仲間は\n火の中へ戻ってくる。\nだから、嘘をついた。",
	"lv_ask": "おい、そこの騎士！\n危ないぞ、\nあんたも逃げろ！",
	"lv_knight": "その『献身』を、もらう。",
	"lv_order": "敵の俺にまで、\nあいつは\n逃げろと言ったんだ。",
	"lv_hollow": "火口のイグナも霧に狂い、\n何もかも呑みこむ\n炎になった。",
	"lv_now1": "……俺まで、\n助けようとしたのか。",
	"lv_now2": "この縄は、\n溶岩の旅人に届けよう。",
	# 第2部（truth）
	"lv_t0": "……隊長は、縄を\nひとりじめしたんじゃ\nなかったのか。",
	"lv_t1": "あのあと、勇者様だけは\n言ってたんだ。『この人は、\n悪い人じゃないよ』って。",
	"lv_t2": "だれも信じなかった。\n……あんたの言うとおり\nだったんだな。",
	"lv_t_hero": "……俺は、\n何も言ってない。",
	"lv_t_go": "はは、忘れちまったか。\nさあ、この縄を\n隊長に返しに行こう。",
	"lv_t_done": "隊長。\nあんたの縄、\n返しにきたぞ。",
	"lv_t_end": "……『逃げろ』って声は、\nちゃんと聞こえてた。",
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
		["say", "", t["lv_true1"]],
		["say", "", t["lv_true2"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "bell_town", "air": "omen", "tone": 0.35, "cam": Vector2(9.5, 8.6), "angle": StoryRegions.BACK, "zoom": 1.2, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの夜――", 2.0],
		["wait", 1.0],
		["face", "lv_lead", "knight"],
		["emote&", "lv_lead", "!"],
		["say", "lv_lead", t["lv_ask"]],
		["wait", 0.6],
		["pose", "knight", "sword"],
		["say", "knight", t["lv_knight"]],
		["sfx", "seal", -4.0],
		["flow", "lv_lead", "knight", StoryRegions.GOLD, 44],
		["pose", "lv_lead", "kneel"],
		["say", "", t["lv_order"]],
		["grains", "lv_igna", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["pose", "lv_igna", "raise"],
		["sfx", "roar", -6.0],
		["shake", 1.8],
		["say", "", t["lv_hollow"]],
		["fade", 0.0, 0.7],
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
		["wait", 0.5],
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
		["emote&", "hero", "dots", 1.4],
		["say", "hero", t["lv_t_hero"]],
		["say", id, t["lv_t_go"]],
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
		["say", id, t["lv_t_done"]],
		["wait", 0.6],
		["say", "hero", t["lv_t_end"]],
		["pose", "hero", ""],
		["emote&", id, "?", 1.4],
		["zoom&", 1.0, 1.8],
		["turn", 0.3, 2.0],
	]
