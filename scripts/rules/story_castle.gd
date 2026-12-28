class_name StoryCastle
extends RefCounted
## 廃城：ローラン（毒の麦）の話（2026-12-28 作り直し。筋はユーザーの決定、言葉と動きは【提案】。設計は docs/superpowers/specs/2026-12-28-boss-stories.md の4章）。
## 塔の目が見た絵：飢えた人たちに騎士が剣をふり、鉄の格子を落として、麦を城の中へ閉じこめる。
## 本当のこと：だれも知らないうちに、麦は毒になっていた。みんなが「さいしょの ひとつは、王さまに」と届けたパンを、小さな王がよろこんで食べ、その夜に倒れた
## （毒見ではない。ユーザーの決定）。王は「みんなには、言わないで。みんなが くれた パンだもん」と頼み、騎士は わけを言えないまま、麦を城に閉じこめた
## （焼くのではなく隔離する。2026-12-28 15:32 のユーザーの決定）。夜、北の窓ぜんぶに灯りをともして魔物を引きよせ、南の道から みんなを逃がす。騎士は、毒の麦と城に のこった。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const NAMES := {"p1": "若い 兵士", "people": "城の 人たち", "king_kid": "小さな 王", "roland": "騎士 ローラン", "gord": "元兵士のゴード"}
## 塔の目から見えない所：壁のむこうの、王の部屋
const UNSEEN := Rect2i(-12, -12, 48, 18)
const KNIGHT_AT := Vector2(8.5, 8.8)
const BED_AT := Vector2(6.4, 3.4)
const WINDOW_AT := Vector2(10.8, 5.2)
const GRAVE_AT := Vector2(6, 3.4)
const SACKS := [Vector2(2.4, 7.4), Vector2(3.7, 7.5), Vector2(5.0, 7.4), Vector2(6.3, 7.5), Vector2(10.7, 7.5), Vector2(12.0, 7.4), Vector2(13.3, 7.5), Vector2(14.6, 7.4), Vector2(3.0, 8.3), Vector2(4.4, 8.4), Vector2(12.6, 8.4), Vector2(14.0, 8.3)]

const LINES := {
	"cs_hungry": "麦だ！ まだ こんなに\nあるじゃ ないか！",
	"cs_open": "たのむ、\n食べさせて くれ！",
	"cs_traitor": "ひとりじめ する 気か！\n……うらぎり者！",
	"cs_eye": "騎士は、飢えた 民から\n麦を 取りあげた。\n……それだけだ。",
	"cs_king": "かべの むこうで、\n小さな 王が\nねむって いた。",
	"cs_never": "……もう、\n目を さまさない。",
	"cs_siege": "城は 魔物に かこまれ、\n食べ物は、倉の 麦だけ\nだった。",
	"cs_first": "さいしょに 焼けた パンだ。\nひとつめは、王さまに！",
	"cs_yum": "おいしい！\nあしたは、みんなで\n食べようね。",
	"cs_poison": "塔の 光で、麦は\n毒に なって いた。\n……だれも、知らなかった。",
	"cs_dont": "ローラン。\n……みんなには、言わないで。",
	"cs_gift": "みんなが くれた\nパンだもん。",
	"cs_light": "まどの あかり、\nつけて おいてね。",
	"cs_look": "みんな、あれを 見て\nねむるんだ。",
	"cs_keep": "すてれば、だれかが 拾う。\nもやせば、毒の けむりに\nなる。",
	"cs_lock": "……しまって おくしか、\nない。だれの 手も、\nとどかない 所へ。",
	"cs_stop": "この 麦は、毒だ。\n……食べては ならん。",
	"cs_lie": "うそを つけ！\n王さまは、食べた\nじゃないか！",
	"cs_meet": "なら、王さまに\n会わせろ！",
	"cs_shut": "騎士は、なにも\n答えなかった。",
	"cs_window": "夜、騎士は 北の 窓に、\nありったけの 灯りを\nともした。",
	"cs_road": "魔物が、北の 灯りに\nあつまって いく。\n……南の 道が、あいた。",
	"cs_alive": "だれも 麦を 食べず、\nひとりも 死なずに\n城を 出た。",
	"cs_stay": "騎士は、毒の 麦と\n城に のこった。だれにも、\n食べさせない ために。",
	"cs_done": "陛下。\nみな、生きて おります。",
	"cs_crown": "小さな 墓に、小さな 王冠。\n窓の 灯りは、まだ ついていた。",
	"cs_ten": "塔の 光を あびた 騎士は、\n飢えも ねむりも わすれ、\n十年、立ちつづけた。",
	"cs_who": "さいしょの パンを\nとどけた 兵士は、宿場の\nゴードだった。",
	"cs_thing": "窓べの ランプに、\n油の 火では ない\n灯りが のこって いた。",
}

# ---------------------------------------------------------------- 塔の目が見た絵

static func sacks() -> Dictionary:
	var out := {}
	for i in SACKS.size():
		out["b%d" % i] = ["sack", SACKS[i]]
	return out

## 絵の中の人（立体でも、同じ所にいる）
static func people() -> Dictionary:
	var out := {"roland": ["roland", KNIGHT_AT, S], "p1": ["smith", Vector2(7.0, 11.6), N], "people": ["granny", Vector2(8.6, 12.2), N], "p3": ["miner", Vector2(10.2, 11.6), N], "p4": ["young", Vector2(5.4, 12.0), N], "p5": ["child", Vector2(11.8, 12.2), N]}
	out.merge(sacks())
	return out

## 塔の目から見えない所にいた人：ねむっている小さな王（ほんとうは、もう……）
static func hidden() -> Dictionary:
	return {"bed": ["bed", BED_AT], "king_kid": ["king_kid", BED_AT + Vector2(0.05, 0.1), E, "down", 9.0], "window": ["lamp_off", WINDOW_AT], "crumb": ["plate", Vector2(7.8, 3.6)]}

static func stage() -> Dictionary:
	return {"set": "wheat_yard", "air": "castle", "cam": Vector2(8.5, 9.6)}

## 剣をひとふりして、人をさがらせる（だれにも 当たっていない）。
static func _swing() -> Array:
	return [["pose", "roland", "raise"], ["wait", 0.45], ["pose", "roland", "sword"], ["sfx", "enemy_swing"], ["flash", 0.1], ["shake", 2.0], ["emote&", "p1", "!"], ["emote&", "p3", "!"],
		["walk&", "p1", Vector2(6.8, 12.3), 70.0], ["walk&", "p3", Vector2(10.4, 12.3), 70.0], ["walk&", "people", Vector2(8.6, 12.8), 60.0], ["sync"], ["face", "p1", N], ["face", "p3", N], ["face", "people", N], ["pose", "roland", ""]]

## 柱のあいだに ならぶ、鉄の格子。騎士と麦は城の中、人は外。
const GATE_Y := 10.0
const GATE_X := [0, 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 16, 17]

static func bars() -> Dictionary:
	var out := {}
	for x: int in GATE_X:
		out["g%d" % x] = ["bars", Vector2(x, GATE_Y)]
	return out

## 格子が、上から いっせいに落ちて、道をふさぐ。
static func _lock() -> Array:
	var out: Array = [["pose", "roland", "raise"], ["wait", 0.3], ["sfx", "chain"]]
	for x: int in GATE_X:
		out.append_array([["spawn", "g%d" % x, "bars", Vector2(x, GATE_Y)], ["float", "g%d" % x, 56.0, 0.01], ["float&", "g%d" % x, 0.0, 0.35]])
	return out + [["sync"], ["sfx", "stomp"], ["shake", 3.0], ["pose", "roland", ""], ["emote&", "p1", "!"], ["emote&", "p3", "!"]]

## 人が格子に かけよって、ゆさぶる。
static func _rattle() -> Array:
	return [["walk&", "p1", Vector2(7.0, 11.0), 70.0], ["walk&", "p3", Vector2(10.0, 11.0), 70.0], ["walk&", "people", Vector2(8.6, 11.4), 60.0], ["sync"], ["face", "p1", N], ["face", "p3", N], ["face", "people", N], ["pose", "p1", "reach"], ["sfx", "chain", -4.0], ["shiver&", "g7", 0.6], ["shiver&", "g10", 0.6], ["emote&", "p1", "anger", 1.6], ["emote&", "p3", "anger", 1.6], ["hop&", "p1"], ["say", "p1", LINES["cs_traitor"]], ["pose", "p1", ""]]

## みんな、怒ったまま 南へ出ていく。
static func _leave() -> Array:
	return [["walk&", "p1", Vector2(6, 17), 70.0], ["walk&", "p3", Vector2(11, 17), 70.0], ["walk&", "p4", Vector2(6.6, 18), 74.0], ["walk&", "p5", Vector2(9.6, 17), 60.0], ["walk", "people", Vector2(8.6, 17), 60.0]]

## 麦の袋から、黒いものが にじむ。
static func _poison() -> Array:
	var out := []
	for i in [2, 3, 4, 5]:
		out.append(["grains", "b%d" % i, StoryScenes.DARK, 26, 14.0, 22.0, 1.8])
	return out

static func front() -> Array:
	var t := LINES
	return [["watch", "roland"], ["hop&", "p5"], ["say", "p1", t["cs_hungry"]], ["say", "people", t["cs_open"]], ["walk&", "p1", Vector2(7.0, 10.6), 40.0], ["walk&", "p3", Vector2(10.0, 10.6), 40.0], ["walk", "people", Vector2(8.6, 11.0), 40.0], ["wait", 0.2]] + _swing() + _lock() + [["wait", 0.4]] + _rattle() + [["watch", ""]] + _leave() + [["wait", 0.3]]

static func short_front() -> Array:
	return _swing() + _lock() + [["wait", 0.5]]

# ---------------------------------------------------------------- うら

static func back() -> Array:
	var t := LINES
	var crowd := ["p1", "people", "p3", "p4", "p5"]
	var there := people()
	there.merge(hidden())
	var room := {"bed": ["bed", BED_AT], "window": ["lamp", WINDOW_AT], "king_kid": ["king_kid", Vector2(8.0, 4.2), S], "roland": ["roland", Vector2(10.0, 3.6), W]}
	var first := room.duplicate()
	first["roland"] = ["roland", Vector2(10.4, 3.4), W]
	first.merge(sacks())
	first.merge({"gord": ["smith", Vector2(8.6, 9.0), N], "g3": ["miner", Vector2(9.8, 9.6), N], "bread": ["bread", Vector2(8.5, 8.6)]})
	var ill := room.duplicate()
	ill["king_kid"] = ["king_kid", BED_AT + Vector2(0.05, 0.1), E, "kneel", 9.0]
	ill["roland"] = ["roland", Vector2(9.0, 3.8), W, "kneel"]
	ill["crumb"] = ["plate", Vector2(7.8, 3.0)]
	return [
		# 同じ とき、壁のむこうの 王の部屋
		["still", crowd + ["roland"], true], ["bgm", "lullaby_sad"], ["zoom&", 1.8, 1.0], ["cam", Vector2(7.4, 3.3), 1.2], ["light", "king_kid", 40], ["wait", 0.4], ["say", "", t["cs_king"]], ["wait", 0.7], ["say", "", t["cs_never"]], ["fade", 0.0, 0.8],
		# 前の日：みんなの パン
		["stage", {"set": "wheat_yard", "air": "dusk", "cam": Vector2(8.6, 4.8), "angle": StoryRegions.BACK, "zoom": 1.6, "bgm": "lullaby", "actors": first}],
		["title&", "その 前の 日――", 2.0], ["wait", 0.6], ["say", "", t["cs_siege"]], ["walk&", "g3", Vector2(9.7, 7.6), 34.0], ["place", "bread", Vector2(8.5, 8.4)], ["walk", "gord", Vector2(8.4, 5.6), 34.0], ["face", "gord", "king_kid"], ["place", "bread", Vector2(8.3, 4.9)], ["say", "gord", t["cs_first"]], ["emote", "king_kid", "!"], ["hop", "king_kid", 2], ["pose", "king_kid", "reach"], ["hide", "bread"], ["wait", 0.7], ["pose", "king_kid", ""], ["emote&", "king_kid", "heart", 1.8], ["say", "king_kid", t["cs_yum"]], ["emote&", "gord", "note", 1.6], ["emote&", "roland", "dots", 1.4], ["wait", 0.6],
		["bgm", ""], ["cam", Vector2(8.6, 6.6), 1.2], ["sfx", "seal", -8.0]] + _poison() + [["wait", 0.4], ["say", "", t["cs_poison"]], ["fade", 0.0, 0.8],
		# その夜：王の たのみ
		["stage", {"set": "wheat_yard", "air": "night", "tone": 0.4, "cam": Vector2(7.7, 3.0), "angle": StoryRegions.BACK, "zoom": 1.5, "bgm": "lullaby_sad", "actors": ill}],
		["title&", "その 夜――", 1.8], ["light", "window", 60], ["shiver", "king_kid", 1.0], ["wait", 0.7], ["emote&", "roland", "!"], ["say", "king_kid", t["cs_dont"]], ["say", "king_kid", t["cs_gift"]], ["face", "king_kid", "window"], ["wait", 0.3], ["say", "king_kid", t["cs_light"]], ["say", "king_kid", t["cs_look"]], ["face", "king_kid", "roland"], ["shiver", "king_kid", 0.8], ["wait", 0.6], ["pose", "king_kid", "down"], ["ember", "king_kid", 0.0], ["wait", 0.5], ["emote", "roland", "dots", 2.0], ["pose", "roland", ""], ["wait", 0.3], ["face", "roland", N], ["say", "roland", t["cs_keep"]], ["say", "roland", t["cs_lock"]], ["fade", 0.0, 0.8],
		# 絵と同じ朝
		["stage", {"set": "wheat_yard", "air": "castle", "tone": 0.3, "cam": Vector2(8.5, 10.5), "angle": StoryRegions.BACK, "zoom": 1.3, "bgm": "lullaby_sad", "actors": there}],
		["title&", "そして、あの朝――", 2.0], ["watch", "roland", crowd], ["wait", 0.5], ["say", "p1", t["cs_hungry"]], ["say", "roland", t["cs_stop"]], ["emote&", "p1", "anger", 1.6], ["say", "p1", t["cs_lie"]], ["say", "people", t["cs_meet"]], ["emote", "roland", "dots", 2.0], ["say", "", t["cs_shut"]]] + _swing() + _lock() + [["wait", 0.3]] + _rattle() + [["watch", ""], ["emote", "roland", "dots", 1.6], ["fade", 0.0, 0.8],
		# その夜：北の窓に灯りをともして、魔物を引きよせる
		["stage", {"set": "king_room", "air": "night", "cam": Vector2(8.5, 1.5), "angle": StoryRegions.BACK, "zoom": 1.2, "bgm": "", "actors": _windows()}],
		["title&", "その 夜――", 1.8], ["wait", 0.4], ["say", "", t["cs_window"]]] + _light_up() + [["sfx", "howl", -8.0], ["wait", 0.5], ["sfx", "howl", -3.0], ["shake", 1.2], ["face", "roland", N], ["wait", 0.4], ["fade", 0.0, 0.6],
		["stage", {"set": "wheat_yard", "air": "night", "cam": Vector2(8.5, 11.4), "angle": StoryRegions.BACK, "zoom": 1.2, "bgm": "lullaby_sad", "actors": _outside()}],
		["wait", 0.4], ["say", "", t["cs_road"]]] + _leave() + [["say", "", t["cs_alive"]], ["fade", 0.0, 0.8],
		# みんなが出ていったあと、王の部屋で
		["stage", {"set": "king_room", "air": "night", "cam": Vector2(8.0, 4.7), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "lullaby_sad", "actors": {"grave": ["grave", GRAVE_AT], "crown": ["crown", GRAVE_AT + Vector2(0, 0.05), S, "", 22.0], "window": ["lamp_off", WINDOW_AT], "roland": ["roland", Vector2(9.6, 4.4), E]}}],
		["pose", "roland", "reach"], ["wait", 0.6], ["morph", "window", "lamp"], ["light", "window", 60], ["sfx", "seal", -6.0], ["pose", "roland", ""], ["wait", 0.5], ["walk", "roland", Vector2(8.0, 4.0), 24.0], ["face", "roland", "grave"], ["pose", "roland", "kneel"], ["ember", "roland", 0.8], ["say", "roland", t["cs_done"]], ["wait", 0.4], ["say", "", t["cs_stay"]], ["wait", 0.6],
	]

const WINDOWS := [2.8, 5.0, 7.2, 9.4, 11.6, 13.8]

static func _windows() -> Dictionary:
	var out := {"roland": ["roland", Vector2(2.8, 2.6), N]}
	for i in WINDOWS.size():
		out["l%d" % i] = ["lamp_off", Vector2(WINDOWS[i], 1.2)]
	return out

## 騎士が 歩きながら、北の窓の灯りを ひとつずつ ともしていく。
static func _light_up() -> Array:
	var out := []
	for i in WINDOWS.size():
		out.append_array([["walk", "roland", Vector2(WINDOWS[i], 2.6), 60.0], ["face", "roland", N], ["morph", "l%d" % i, "lamp"], ["light", "l%d" % i, 60], ["sfx", "fire", -8.0], ["wait", 0.12]])
	return out

## 格子の外の みんな（まだ怒って、うずくまっている）と、中の麦
static func _outside() -> Dictionary:
	var out := {"p1": ["smith", Vector2(7.0, 11.8), S], "people": ["granny", Vector2(8.6, 12.4), S], "p3": ["miner", Vector2(10.2, 11.8), S], "p4": ["young", Vector2(5.4, 12.2), S], "p5": ["child", Vector2(11.8, 12.4), S]}
	out.merge(sacks())
	out.merge(bars())
	return out

## 塔の上で見せる みじかい うら（言葉なし）：壁のむこうに、麦を食べて 目をさまさない王
static func short_back() -> Array:
	return [["still", ["p1", "people", "p3", "p4", "p5", "roland"], true], ["bgm", "lullaby_sad"], ["zoom&", 1.8, 0.9], ["cam", Vector2(7.6, 4.6), 1.0], ["light", "king_kid", 40], ["wait", 1.4], ["cam", Vector2(8.5, 7.8), 1.0], ["emote", "roland", "tear", 2.0]]

# ---------------------------------------------------------------- 今

static func now() -> Array:
	var t := LINES
	return [
		["stage", {"set": "king_room", "air": "castle", "cam": Vector2(9.0, 5.0), "angle": StoryRegions.BACK, "bgm": "lullaby_sad", "actors": {"grave": ["grave", GRAVE_AT], "crown": ["crown", GRAVE_AT + Vector2(0, 0.05), S, "", 22.0], "window": ["lamp", WINDOW_AT], "roland": ["roland", Vector2(9.9, 4.0), Vector2(0.6, 1), "kneel"], "hero": ["hero", Vector2(8.5, 5.4), N]}}],
		["title&", "いま――", 1.8], ["light", "window", 64], ["walk", "hero", Vector2(7.4, 4.6), 30.0], ["face", "hero", "grave"], ["zoom&", 1.15, 1.2], ["cam", Vector2(8.4, 5.0), 1.2], ["say", "", t["cs_crown"]], ["face", "hero", "roland"], ["ember", "roland", 0.8], ["emote", "roland", "dots", 1.6], ["say", "", t["cs_ten"]], ["wait", 0.3], ["say", "", t["cs_who"]], ["wait", 0.4],
	]

# ---------------------------------------------------------------- 話の続き

## 見たことを、元兵士のゴード（さいしょのパンを とどけた本人）に話す → 王の部屋で、遊ぶ人が 十年ともっていた灯りを消す。
static func truth(p: Array) -> Array:
	var id := "gord"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["emote&", "hero", "light", 1.4], ["say", "", StoryRegions.LINES["told_gord"]], ["bgm", "lullaby_sad"], ["emote", id, "?"], ["say", id, p[0]], ["emote", id, "dots", 1.6],
		["zoom&", 1.7, 1.0], ["cam", id, 0.8], ["face", id, S], ["say", id, p[1]], ["say", id, p[2]], ["wait", 0.4], ["face", id, "hero"], ["say", id, p[3]], ["wait", 0.3],
		["stage", {"set": "king_room", "air": "night", "cam": Vector2(9.0, 5.2), "angle": StoryRegions.BACK, "bgm": "", "actors": {"grave": ["grave", GRAVE_AT], "crown": ["crown", GRAVE_AT + Vector2(0, 0.05), S, "", 22.0], "window": ["lamp", WINDOW_AT], "roland": ["roland", Vector2(8.4, 3.2), S, "kneel"], id: ["smith", Vector2(8.5, 9.4), N], "hero": ["hero", Vector2(8.5, 10.6), N]}}],
		["light", "window", 70], ["walk&", "hero", Vector2(7.35, 5.1), 34.0], ["walk", id, Vector2(8.2, 5.2), 34.0], ["sync"], ["face", id, "roland"], ["wait", 0.4], ["zoom&", 1.25, 1.2], ["cam", Vector2(8.6, 4.1), 1.2], ["say", id, p[4]], ["emote", "roland", "!"], ["say", id, p[5]], ["emote", "roland", "dots", 1.8], ["say", id, p[6]], ["face", "roland", "window"], ["wait", 0.5],
		["go", Vector2(10.2, 4.6), "窓の 灯りへ", {"range": 10.0, "sec": 20.0}],
		["face", "hero", "window"], ["pose", "hero", "reach"], ["watch", "window", [id]], ["wait", 0.7], ["morph", "window", "lamp_off"], ["light", "window", 0], ["sfx", "rest"], ["wait", 0.8], ["pose", "hero", ""], ["watch", ""], ["face", "hero", "roland"], ["face", id, "roland"], ["pose", id, "raise"], ["wait", 0.4], ["say", id, p[7]], ["pose", id, ""], ["wait", 0.4],
		["bgm", "lullaby"], ["air", "dawn"], ["zoom&", 1.4, 1.0], ["cam&", Vector2(8.7, 4.1), 1.0], ["morph", "roland", "roland_rest"], ["spawn", "sword", "sword_down", Vector2(9.9, 3.5), Vector2(1, 0.4)], ["sfx", "stomp", -6.0], ["shake", 1.0], ["ember", "roland", 0.9], ["wait", 0.5], ["emote&", "roland", "zzz", 3.0], ["say", "", p[8]], ["emote&", id, "tear", 1.8], ["wait", 0.8],
		["zoom&", 1.0, 1.6], ["turn", 0.3, 2.4],
	]
