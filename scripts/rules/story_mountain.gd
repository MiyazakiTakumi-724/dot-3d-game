class_name StoryMountain
extends RefCounted
## 山岳（mt）の話：巨人ムート（『俺は勇者じゃない！』。言葉は 2027-01-02 に作り直した）。
## ・第1部（echo・front）：吹雪で待つ子のそばにいる青年の記憶と、ムートから逃げる隊員たちを見た塔の目の言葉。
## ・第2部（back・now）：ムートは倒れた仲間をかばい、走れる者を逃がそうと吠えていた。その『勇気』を、闇の騎士（＝主人公）が奪った。
## ・第2部（truth）：あのあと勇者が来て、布（rag）を目印に置いていったと、山の旅人が話す。布を岩棚へ戻し、ムートにあやまる。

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
	"mt_echo_hero": "僕も、怖いよ。\nだから、一緒に待とう。",
	"mt_echo_warm": "……キミの手は、\n温かいね。",
	"mt_run": "ひっ……、逃げろ！\nムートがくるぞ！",
	"mt_leave": "置いていくな！\nおれはまだ……！",
	"mt_eye": "人は、仲間を見すてて\n巨人から逃げた。\n……それだけだ。",
	# 第2部（memory）
	"mt_place": "……この岩棚。\n俺は、ここに来た。",
	"mt_true1": "忘れの病で倒れた者を、\nムートは、背中で\nかばっていた。",
	"mt_true2": "吠えたのは、\nまだ走れる者だけでも\n逃がすためだった。",
	"mt_knight": "その『勇気』を、もらう。",
	"mt_order": "目の命令だった。\n俺は、わけも\n聞かなかった。",
	"mt_hollow": "ムートは仲間の顔も忘れて、\nただ暴れるだけになった。",
	"mt_now1": "……ムートを狂わせたのは、\n俺だったのか。",
	"mt_now2": "それを、勇者の顔で\n倒したのか。",
	"mt_now3": "この布は、\n山の旅人に届けよう。",
	# 第2部（truth）
	"mt_t0": "……そうか。\n逃げたんじゃ\nなかったのか。",
	"mt_t1": "あのあと、勇者様が来てな。\n『目印にしよう』って、\nあの布を置いていったんだ。",
	"mt_t2": "……あれは、あんただろ？\n倒れた連中も、みんな\n背負って下りてくれた。",
	"mt_t_hero": "……悪い。\n覚えていないんだ。",
	"mt_t_go": "いいさ。\n布を戻しに行こう。\nムートも、待ってる。",
	"mt_t_done": "ムート。もう、ひとりで\n守らなくていいんだぞ。",
	"mt_t_end": "……すまなかった。",
	"mt_t_ask": "なんで、\nあんたが謝るんだ？",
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
		["say", "", t["mt_true1"]],
		["say", "", t["mt_true2"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "foothill", "air": "omen", "tone": 0.35, "cam": Vector2(8.5, 9.2), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの日――", 2.0],
		["wait", 1.0],
		["walk", "knight", Vector2(8.5, 6.8), 40.0],
		["face", "knight", "mt_beast"],
		["face", "mt_climber", "knight"],
		["face", "mt_elder", "knight"],
		["emote&", "mt_climber", "!"],
		["emote&", "mt_elder", "!"],
		["pose", "knight", "sword"],
		["say", "knight", t["mt_knight"]],
		["sfx", "seal", -4.0],
		["flow", "mt_beast", "knight", StoryRegions.GOLD, 44],
		["grains", "mt_beast", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["say", "", t["mt_order"]],
		["morph", "mt_beast", "giant"],
		["sfx", "roar", -6.0],
		["shiver", "mt_beast", 1.2],
		["say", "", t["mt_hollow"]],
		["fade", 0.0, 0.7],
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
		["face", "hero", "rag"],
		["say", "hero", t["mt_now3"]],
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
		["emote&", "hero", "dots", 1.4],
		["say", "hero", t["mt_t_hero"]],
		["say", id, t["mt_t_go"]],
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
		["say", id, t["mt_t_done"]],
		["emote&", "mt_beast", "heart", 1.8],
		["pose", "hero", "kneel"],
		["say", "hero", t["mt_t_end"]],
		["face", id, "hero"],
		["emote&", id, "?", 1.2],
		["say", id, t["mt_t_ask"]],
		["emote", "hero", "dots", 1.6],
		["pose", "hero", ""],
		["zoom&", 1.0, 1.8],
		["turn", -0.35, 2.0],
	]
