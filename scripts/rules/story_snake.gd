class_name StorySnake
extends RefCounted
## 草原（gr）の話：薬師と大蛇シルヴァ（『俺は勇者じゃない！』。言葉は 2027-01-02 に作り直した）。
## ・第1部（echo・front）：薬を運ぶ若者を手伝う青年の記憶と、病の里から走って出ていく薬師を見た塔の目の言葉。
## ・第2部（back・now）：薬師は薬草を探しに出て、帰り道を忘れた。道を聞かれた闇の騎士（＝主人公）は答えず、『慈愛』を奪った。
## ・第2部（truth）：あのあと勇者が薬師を里へ連れ帰ったと、草原の旅人が話す。包み（wrap）を返すと、薬師は仕事を思い出す。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

## 塔の目から見えない所：土手のむこう（北側 y <= 8）
const UNSEEN := Rect2i(-12, -12, 48, 21)
const HEALER_AT := Vector2(11.4, 11.4)
const WRAP_AT := Vector2(12.2, 12.2)

const NAMES := {
	"gr_healer": "薬師の女",
	"gr_villager": "里の若者",
	"gr_sick": "病に伏す人",
	"gr_snake": "シルヴァ",
	"trav_gr": "草原の旅人",
}

const LINES := {
	# 第1部（ネタバレなし）
	"gr_echo_v": "薬が足りなくて……。\nみんな、食べ方も忘れてく。",
	"gr_echo_h": "ひとりで背負わないで。\n僕も運ぶよ。",
	"gr_echo_k": "……ところで、キミは\nちゃんと食べてる？",
	"gr_flee": "いやだ……もう、\n戻れない……！",
	"gr_call": "待ってくれ！\nみんなを置いていくのか！",
	"gr_eye": "人は、病に倒れた者を\n見すてて走った。\n……それだけだ。",
	# 第2部（memory）
	"gr_place": "……この土手。\n俺は、ここに来た。",
	"gr_true1": "土手のむこうで、薬師は\n眠らずに、忘れの病の\n人たちを看ていた。",
	"gr_true2": "薬が尽きて、草を探しに\n走った。……そして、\n帰り道を忘れてしまった。",
	"gr_ask": "ねえ、そこの人。\nわたしは、どこへ\n帰ればいいの……？",
	"gr_knight": "その『慈愛』を、もらう。",
	"gr_order": "道を聞かれたのに、\n俺は、答えなかった。",
	"gr_hollow": "里を守っていた大蛇も、\n霧に狂って、\n人を襲うようになった。",
	"gr_now1": "……帰り道くらい、\n教えてやれば\nよかったんだ。",
	"gr_now2": "この包みは、\n草原の旅人に届けよう。",
	# 第2部（truth）
	"gr_t0": "……あの薬師さんは、\n逃げたんじゃ\nなかったのか。",
	"gr_t1": "あのあと、勇者様が来てさ。\n草むらで泣いてた薬師さんを\n里へ連れて帰ってくれた。",
	"gr_t2": "……あんたのことだぞ？\nでもあの人、里に着いても\n仕事を思い出せなくてな。",
	"gr_t_hero": "……生きてるのか。",
	"gr_t_go": "ああ。その包み、\nあんたの手で\n返してやってくれ。",
	"gr_t_smell": "……この匂い。\nそうだ、わたし、\n薬を届けなくちゃ。",
	"gr_t_way": "でも……。\nみんなの家は、\nどっちだったかしら。",
	"gr_t_end": "……あっちだ。\n一緒に行こう。",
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
		["say", "", t["gr_true1"]],
		["say", "", t["gr_true2"]],
		["fade", 0.0, 0.7],
		["stage", {
			"set": "snake_village", "air": "omen", "tone": 0.35, "cam": Vector2(11.5, 9.6), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "mist",
			"actors": same,
		}],
		["title&", "そして、あの朝――", 2.0],
		["wait", 1.0],
		["face", "gr_healer", "knight"],
		["emote&", "gr_healer", "?"],
		["say", "gr_healer", t["gr_ask"]],
		["wait", 0.6],
		["pose", "knight", "sword"],
		["say", "knight", t["gr_knight"]],
		["sfx", "seal", -4.0],
		["flow", "gr_healer", "knight", StoryRegions.GOLD, 44],
		["pose", "gr_healer", "kneel"],
		["say", "", t["gr_order"]],
		["grains", "gr_snake", StoryRegions.DARK, 48, 36.0, 30.0, 1.8],
		["sfx", "growl", -6.0],
		["shiver", "gr_snake", 1.2],
		["say", "", t["gr_hollow"]],
		["fade", 0.0, 0.7],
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
		["pose", "hero", "kneel"],
		["emote", "hero", "dots", 1.6],
		["wait", 0.6],
		["say", "hero", t["gr_now1"]],
		["pose", "hero", ""],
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
		["emote&", "hero", "!"],
		["say", "hero", t["gr_t_hero"]],
		["say", id, t["gr_t_go"]],
		["stage", {
			"set": "snake_village", "air": "dawn", "cam": Vector2(11.5, 11.2), "angle": 0.35, "bgm": "lullaby",
			"actors": {
				"gr_healer": ["granny", HEALER_AT, S, "kneel"],
				id: ["traveler", Vector2(9.4, 12.2), E],
				"hero": ["hero", Vector2(11.4, 14.0), N],
				"fl": ["flowers", Vector2(12.6, 11.0)],
			},
		}],
		["go", Vector2(11.4, 12.6), "薬師のそばへ", {"range": 12.0, "sec": 20.0}],
		["face", "hero", "gr_healer"],
		["pose", "hero", "reach"],
		["spawn", "wrap", "wrap", Vector2(11.9, 12.0)],
		["sfx", "item", -8.0],
		["wait", 0.5],
		["pose", "hero", ""],
		["emote", "gr_healer", "dots", 1.4],
		["light", "gr_healer", 46],
		["say", "gr_healer", t["gr_t_smell"]],
		["pose", "gr_healer", ""],
		["hide", "wrap"],
		["emote&", id, "!"],
		["face", "gr_healer", "hero"],
		["say", "gr_healer", t["gr_t_way"]],
		["wait", 0.5],
		["face", "hero", N],
		["pose", "hero", "reach"],
		["say", "hero", t["gr_t_end"]],
		["pose", "hero", ""],
		["walk&", "hero", Vector2(10.6, 9.6), 30.0],
		["walk&", "gr_healer", Vector2(11.6, 9.4), 28.0],
		["emote&", id, "heart", 1.8],
		["zoom&", 1.0, 1.8],
		["turn", 0.3, 2.0],
	]
