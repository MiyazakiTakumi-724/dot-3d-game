class_name StoryCastle
extends RefCounted
## 廃城（cs）：美徳『誇り』の調査エピソード（『俺は勇者じゃない！』完全新規）。
## ・第1部（echo・front）：震える城の民を過去の青年（僕・キミ）が励ます断片と、
##   民を城から追い立てる城主ローランを見たブライトの冷たい言葉（ネタバレなし）。
## ・第2部（back・now・truth）：忘却の病に侵された城で最後まで誓いの記録と灯りを守った
##   ローランたちの『誇り』を、目の嘘に騙された闇の騎士（＝主人公）が奪った真相と、本物の勇者の約束。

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
	"cs_echo_c": "城の誓いも、名も……\nぜんぶ薄れていく。",
	"cs_echo_h": "大丈夫だよ、僕も一緒だ。\nキミたちの歩んだ道は、\n僕が必ず守るから。",
	"cs_drive": "さがれ！\nここから先へは入れるな！",
	"cs_ask": "城主さま……！\nなぜ俺たちを追うんだ！",
	"cs_eye": "城主は、民を城から\n追い立てた。\n……それだけだ。",
	# 第2部（memory：忘却の病・『誇り』・闇の騎士の加担・本物の勇者）
	"cs_thing": "消えたランプに、\nかすかな記憶が\n残っていた。",
	"cs_plague": "壁のむこうでは、記録官が\n自分の誓いを忘れたまま\n息絶えていた。",
	"cs_oath": "ローランは民を守るため、\n消えた灯りのそばで\nひとり踏みとどまった。",
	"cs_why": "城にはもう霧が満ち、\n理由を話せば、だれも\n城主を置いて出なかった。",
	"cs_order": "『気高い心を折れ』\n目の命令に従い、\n闇の騎士が城へ踏み込んだ。",
	"cs_virtue": "――狙われたのは、\n誓いを貫く『誇り』だった。",
	"cs_knight": "『誇り』さえ砕けば、\n誰も盾を構えない。\n……そう教えられていた。",
	"cs_hollow": "『誇り』を奪われた城主は、\n霧に縛られ、空っぽの城を\n守る亡霊に変えられた。",
	"cs_after": "あとから来た本物の勇者が、\n冷たいランプを手に取り、\n誓いの名を呼び戻した。",
	"cs_real1": "キミが護りたかったものは、\n今もちゃんと残っている。",
	"cs_real2": "今度は僕が、キミを解放する。\n必ず、塔の目を止めるから。",
	"cs_now1": "……あの城の『誇り』を\n踏みにじったのは、俺だ。",
	"cs_now2": "あいつは最後まで守った。\n俺は、奪うことしか\nしてこなかった……。",
	# 第2部（truth）
	"cs_t0": "……城主さまは、俺たちを\n見放したんじゃなかった。",
	"cs_t1": "自分が記憶を失っても、\n最後のランプを守って\n立っていたんだな。",
	"cs_t2": "一緒に、奥の部屋へ\n行ってくれ。あの灯りを\n静かに休ませてやりたい。",
	"cs_t_done": "城主さまの『誇り』は、\nようやく霧からほどけた。",
	"cs_t_end": "……ああ。今度こそ、\n俺が背負って歩く。",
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
		["say", "", t["cs_plague"]],
		["say", "", t["cs_oath"]],
		["say", "", t["cs_why"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "wheat_yard", "air": "omen", "tone": 0.35, "cam": Vector2(8.5, 8.8), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの朝――", 2.0],
		["wait", 0.5],
		["walk", "knight", Vector2(8.5, 7.2), 40.0],
		["face", "knight", "cs_lord"],
		["pose", "knight", "sword"],
		["sfx", "seal", -4.0],
		["flow", "cs_lord", "knight", StoryRegions.GOLD, 44],
		["grains", "cs_lord", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["say", "", t["cs_order"]],
		["say", "", t["cs_virtue"]],
		["say", "knight", t["cs_knight"]],
		["pose", "cs_lord", "kneel"],
		["shiver", "cs_lord", 1.2],
		["say", "", t["cs_hollow"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "king_room", "air": "dawn", "tone": 0.3, "cam": Vector2(8.5, 3.6), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "lullaby",
			"actors": {
				"real_hero": ["hero", Vector2(8.2, 3.8), E],
				"cs_lamp": ["lamp_off", LAMP_AT],
				"cs_grave": ["grave", GRAVE_AT],
			},
		}],
		["light", "cs_lamp", 44],
		["say", "", t["cs_after"]],
		["pose", "real_hero", "kneel"],
		["say", "real_hero", t["cs_real1"]],
		["say", "real_hero", t["cs_real2"]],
		["wait", 0.5],
	]

static func short_back() -> Array:
	return [
		["still", ["cs_lord", "cs_guard", "cs_citizen"], true],
		["bgm", "lullaby_sad"],
		["cam", Vector2(8.5, 3.6), 0.9],
		["light", "cs_scribe", 44],
		["emote&", "cs_lord", "tear", 2.0],
		["wait", 0.8],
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
		["stage", {
			"set": "king_room", "air": "night", "cam": Vector2(8.5, 3.8), "angle": StoryRegions.BACK, "bgm": "lullaby",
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
		["say", id, t["cs_t_done"]],
		["say", "hero", t["cs_t_end"]],
		["zoom&", 1.0, 1.8],
		["turn", 0.3, 2.0],
	]
