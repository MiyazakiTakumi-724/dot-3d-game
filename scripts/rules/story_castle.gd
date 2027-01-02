class_name StoryCastle
extends RefCounted
## 廃城（cs）の話：城主ローラン（『俺は勇者じゃない！』。言葉は 2027-01-02 に作り直した）。
## ・第1部（echo・front）：名前を忘れていく民のそばにいる青年の記憶と、民を城から追い立てるローランを見た塔の目の言葉。
## ・第2部（back・now）：ローランは民を逃がして、ひとりで残った。闇の騎士（＝主人公）が『誇り』を奪った。
## ・第2部（truth）：あのあと勇者がランプに火をつけたと、ゴードが話す。主人公は本当のことを言いかけて、言えない。灯りを消して、ローランを休ませる。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

## 塔の目から見えない所：壁（row 6）のむこうの部屋（y <= 5）
const UNSEEN := Rect2i(-12, -12, 48, 18)
const LORD_AT := Vector2(8.5, 8.8)
const LAMP_AT := Vector2(10.6, 3.6)
const GRAVE_AT := Vector2(6.6, 3.4)

const NAMES := {
	"cs_lord": "城主ローラン",
	"cs_guard": "城の衛兵",
	"cs_scribe": "老記録官",
	"cs_citizen": "逃れた民",
	"gord": "宿場のゴード",
}

const LINES := {
	# 第1部（ネタバレなし）
	"cs_echo_c": "自分の名前も、もう\n思い出せないんだ……。",
	"cs_echo_h": "大丈夫。忘れても、\n僕が覚えているよ。",
	"cs_drive": "さがれ！\nここから先へは入れるな！",
	"cs_ask": "城主さま……！\nなぜ俺たちを追うんだ！",
	"cs_eye": "城主は、民を城から\n追い立てた。\n……それだけだ。",
	# 第2部（memory）
	"cs_place": "……この城。\n俺は、ここに来た。",
	"cs_true1": "城の奥には、もう\n忘れの霧が満ちて、\n倒れた者もいた。",
	"cs_true2": "わけを話せば、だれも\nローランを置いては\n逃げなかっただろう。",
	"cs_lord2": "……来たか、黒い騎士。\nこの先へは、\n一歩も行かせん。",
	"cs_knight": "その『誇り』を、もらう。",
	"cs_order": "たったひとりで\n立っていた男を、\n俺は斬った。",
	"cs_hollow": "ローランは、空っぽの城を\n守りつづける\n亡霊になった。",
	"cs_now1": "……何も、\n思わなかったんだ。\nあのときの俺は。",
	"cs_now2": "宿場に、この城の兵士が\nいるらしい。\nランプを、届けよう。",
	# 第2部（truth）
	"cs_t0": "……城主さまは、俺たちを\n逃がすために\n追い出したのか。",
	"cs_t1": "あのあと、勇者様が\n城へ入って、このランプに\n火をつけてくれた。",
	"cs_t2": "あんたがつけた灯りだ。\nあれが窓に見えたから、\n俺は、ここを離れなかった。",
	"cs_t_hero": "……ゴード、俺は――",
	"cs_t_go": "いいんだ、病なんだろ。\n一緒に来てくれ。\nもう、休ませてやりたい。",
	"cs_t_done": "城主さま。\nもう、朝です。",
	"cs_t_thanks": "ありがとうな、勇者様。",
	"cs_t_end": "……その呼び方は、\nよしてくれ。",
}

static func echo_stage() -> Dictionary:
	return {
		"set": "wheat_yard", "air": "dusk", "cam": Vector2(8.5, 10.6), "bgm": "lullaby",
		"actors": {
			"past_hero": ["hero", Vector2(7.0, 10.8), E],
			"cs_citizen": ["young", Vector2(9.8, 10.8), W],
			"cs_guard": ["smith", Vector2(11.6, 11.4), W],
		},
	}

static func echo() -> Array:
	var t := LINES
	return [
		["emote", "cs_citizen", "tear", 1.4],
		["say", "cs_citizen", t["cs_echo_c"]],
		["walk", "past_hero", Vector2(8.4, 10.8), 34.0],
		["face", "past_hero", "cs_citizen"],
		["say", "past_hero", t["cs_echo_h"]],
		["emote", "cs_citizen", "heart", 1.4],
		["fade", 0.0, 0.5],
		["bgm", ""],
	]

static func people() -> Dictionary:
	return {
		"cs_lord": ["roland", LORD_AT, S],
		"cs_guard": ["smith", Vector2(6.8, 11.6), N],
		"cs_citizen": ["young", Vector2(10.2, 11.6), N],
	}

static func hidden() -> Dictionary:
	return {
		"cs_scribe": ["elder", Vector2(6.4, 3.6), E, "down"],
		"cs_lamp": ["lamp_off", LAMP_AT],
		"knight": ["king", Vector2(8.8, 3.4), S],
	}

static func stage() -> Dictionary:
	return {"set": "wheat_yard", "air": "castle", "cam": Vector2(8.5, 10.4)}

static func front() -> Array:
	var t := LINES
	return [
		["watch", "cs_lord"],
		["pose", "cs_lord", "sword"],
		["sfx", "enemy_swing", -6.0],
		["shake", 1.4],
		["say", "cs_lord", t["cs_drive"]],
		["emote&", "cs_guard", "!"],
		["emote&", "cs_citizen", "!"],
		["say", "cs_guard", t["cs_ask"]],
		["walk&", "cs_guard", Vector2(6.4, 14.0), 66.0],
		["walk&", "cs_citizen", Vector2(10.6, 14.0), 66.0],
		["sync"],
		["pose", "cs_lord", ""],
		["watch", ""],
	]

static func short_front() -> Array:
	return [
		["pose", "cs_lord", "sword"],
		["sfx", "enemy_swing", -6.0],
		["shake", 1.2],
		["emote&", "cs_guard", "!"],
		["wait", 0.5],
	]

static func back() -> Array:
	var t := LINES
	var same := people()
	same.merge(hidden())
	return [
		["still", ["cs_lord", "cs_guard", "cs_citizen"], true],
		["bgm", "lullaby_sad"],
		["zoom&", 1.5, 1.0],
		["cam", Vector2(8.5, 3.6), 1.1],
		["light", "cs_scribe", 48],
		["say", "", t["cs_true1"]],
		["say", "", t["cs_true2"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "wheat_yard", "air": "omen", "tone": 0.35, "cam": Vector2(8.5, 8.8), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの朝――", 2.0],
		["wait", 1.0],
		["walk", "knight", Vector2(8.5, 7.2), 40.0],
		["face", "knight", "cs_lord"],
		["face", "cs_lord", "knight"],
		["say", "cs_lord", t["cs_lord2"]],
		["pose", "cs_lord", "sword"],
		["still", ["cs_guard", "cs_citizen"], false],
		["walk&", "cs_guard", Vector2(6.4, 15.0), 66.0],
		["walk", "cs_citizen", Vector2(10.6, 15.0), 66.0],
		["hide", "cs_guard"],
		["hide", "cs_citizen"],
		["pose", "knight", "sword"],
		["say", "knight", t["cs_knight"]],
		["sfx", "sword"],
		["flash", 0.15],
		["sfx", "seal", -4.0],
		["flow", "cs_lord", "knight", StoryRegions.GOLD, 44],
		["pose", "cs_lord", "kneel"],
		["say", "", t["cs_order"]],
		["grains", "cs_lord", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["shiver", "cs_lord", 1.2],
		["say", "", t["cs_hollow"]],
		["fade", 0.0, 0.7],
	]

static func now() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "king_room", "air": "castle", "cam": Vector2(8.5, 3.8), "angle": StoryRegions.BACK, "bgm": "lullaby_sad",
			"actors": {
				"cs_grave": ["grave", GRAVE_AT],
				"cs_lamp": ["lamp", LAMP_AT],
				"cs_lord": ["roland", Vector2(8.8, 3.6), S, "kneel"],
				"hero": ["hero", Vector2(7.6, 4.4), N],
			},
		}],
		["title&", "いま――", 1.8],
		["light", "cs_lamp", 56],
		["face", "hero", "cs_lord"],
		["emote", "hero", "dots", 1.6],
		["say", "hero", t["cs_now1"]],
		["say", "hero", t["cs_now2"]],
		["zoom&", 1.0, 1.6],
		["turn", 0.25, 1.8],
	]

static func truth(pages: Array) -> Array:
	var id := "gord"
	var t := LINES
	return [
		["emote", id, "!"],
		["cam&", id, 0.6],
		["face", id, "hero"],
		["walk", "hero", id, 44.0],
		["face", "hero", id],
		["say", "", StoryRegions.LINES["told_gord"]],
		["bgm", "lullaby_sad"],
		["emote", id, "dots", 1.4],
		["say", id, StoryRegions.page(pages, 0, t["cs_t0"])],
		["say", id, StoryRegions.page(pages, 1, t["cs_t1"])],
		["say", id, StoryRegions.page(pages, 2, t["cs_t2"])],
		["emote&", "hero", "dots", 1.4],
		["say", "hero", t["cs_t_hero"]],
		["say", id, t["cs_t_go"]],
		["stage", {
			"set": "king_room", "air": "dawn", "cam": Vector2(8.5, 3.8), "angle": StoryRegions.BACK, "bgm": "lullaby",
			"actors": {
				"cs_grave": ["grave", GRAVE_AT],
				"cs_lamp": ["lamp", LAMP_AT],
				"cs_lord": ["roland", Vector2(8.6, 3.2), S, "kneel"],
				id: ["smith", Vector2(6.4, 4.2), E],
				"hero": ["hero", Vector2(7.8, 4.6), E],
			},
		}],
		["light", "cs_lamp", 60],
		["go", Vector2(10.6, 4.6), "ランプのそばへ", {"range": 12.0, "sec": 20.0}],
		["face", "hero", "cs_lamp"],
		["say", id, t["cs_t_done"]],
		["pose", "hero", "reach"],
		["wait", 0.5],
		["morph", "cs_lamp", "lamp_off"],
		["light", "cs_lamp", 0],
		["sfx", "rest"],
		["pose", "hero", ""],
		["face", "hero", "cs_lord"],
		["morph", "cs_lord", "roland_rest"],
		["spawn", "sword", "sword_down", Vector2(9.8, 3.2), Vector2(1, 0.4)],
		["emote&", id, "tear", 1.8],
		["wait", 0.8],
		["say", id, t["cs_t_thanks"]],
		["face", "hero", S],
		["say", "hero", t["cs_t_end"]],
		["zoom&", 1.0, 1.8],
		["turn", 0.3, 2.0],
	]
