class_name StorySnake
extends RefCounted
## 草原：シルヴァ（守り神の大蛇）の話（2026-12-28 作り直し。筋はユーザーの決定、言葉と動きは【提案】。設計は docs/superpowers/specs/2026-12-28-boss-stories.md の2章）。
## 塔の目が見た絵：母が、七日ごちそうを食べさせた子を、とつぜん突き飛ばして 村から追い出す。
## 本当のこと：人の味が気になりはじめた守り神が、その子を「太らせて おけ」とほしがった。わけを話せば、あの子は「ぼくが 行く」と言う。
## だから母は、わけを話さず、きらわれて追い出した。蛇は 村へ続く道の草むらで、十年 待ちつづけた。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const NAMES := {"mom": "母", "son": "むすこ", "old_mom": "年を とった 母", "elder": "村の 長老", "god": "シルヴァ", "trav_gr": "草原の旅人", "man": "村の 男"}
## 塔の目から見えない所：土手のむこうの村
const UNSEEN := Rect2i(-12, -12, 48, 21)
const MOM_AT := Vector2(11.5, 9.8)
const SON_AT := Vector2(11.5, 11)
const SON_DOWN := Vector2(11.5, 13)  ## つきとばされた所
const WRAP_AT := Vector2(13.0, 13.4)
const GOD_AT := Vector2(14.6, 6.7)  ## 守り神の いる所（村の広場）

const LINES := {
	"gr_eat": "さあ、もっと お食べ。",
	"gr_yum": "きょうも、ごちそう？\nやったあ！",
	"gr_out": "……出て いけ。",
	"gr_why": "かあ……ちゃん？",
	"gr_never": "二度と、\n帰って くるな！",
	"gr_eye": "七日 食べさせて、\n母は、子を 捨てた。\n……それだけだ。",
	"gr_cry": "土手の うらで、\n村の 大人が みな、\n泣いて いた。",
	"gr_god": "シルヴァは、村の\n守り神 だった。",
	"gr_egg": "はい、シルヴァ。\nきょうは、たまごだよ。",
	"gr_deal": "村は 食べ物を はこび、\n大蛇は 魔物を\n追いはらって くれた。",
	"gr_taste": "……人は、どんな\n味が するのだろう。",
	"gr_give": "あの むすこを よこせ。",
	"gr_week": "七日 したら、また 来る。\n……太らせて おけ。",
	"gr_refuse": "……渡せる ものか。\n守って もらえなく\nなってもだ。",
	"gr_tell": "わけを 話せば、\nあの子は『ぼくが 行く』\nと 言います。",
	"gr_hate": "だから、話しません。\n……きらわれて、\n追い出します。",
	"gr_feast": "七日の ごちそうは、\n大蛇を だます ため。\nそして、さいごの 食事。",
	"gr_sew": "大きく なっても\n着られる ように、\n大きめに 縫った 着がえ。",
	"gr_where": "むすこは、どこだ。",
	"gr_gone": "もう、いないよ。\nおまえには、渡さない。",
	"gr_wait": "……まつ。\n帰って くるまで、まつ。",
	"gr_grass": "守り神は 村を 捨て、\n道の 草むらで\n待ちつづけた。",
	"gr_stand": "母は 十年、毎日、\n村の 入口に\n立って いた。",
	"gr_chase": "まつ ためでは ない。\n帰って きたら、\n追い返す ためだ。",
	"gr_who": "あの子は、いま\n草原を 旅して いる。\n……笛を 持った、あの人だ。",
	"gr_thing": "大きめに 縫った\n着がえに、ちいさな\n灯りが のこって いた。",
}

# ---------------------------------------------------------------- 塔の目が見た絵

## 絵の中の人（立体でも、同じ所にいる）
static func people() -> Dictionary:
	return {"mom": ["young", MOM_AT, S], "son": ["gr_kid", SON_AT, N], "p1": ["plate", Vector2(12.6, 10.7)], "p2": ["plate", Vector2(10.4, 10.7)], "p3": ["plate", Vector2(12.7, 11.6)]}

## 塔の目から見えない所にいた人：土手のうらの、村の大人たち
static func hidden() -> Dictionary:
	return {"elder": ["elder", Vector2(8.8, 7.4), E], "man": ["smith", Vector2(14.6, 7.5), W], "g3": ["granny", Vector2(7.4, 7.0), E], "g4": ["miner", Vector2(16.0, 7.1), W]}

static func stage() -> Dictionary:
	return {"set": "snake_village", "air": "dusk", "cam": Vector2(11.5, 11.6)}

static func front() -> Array:
	var t := LINES
	return [
		["hide", "p2"], ["hide", "p3"], ["title&", "一日目", 1.4], ["say", "mom", t["gr_eat"]], ["hop&", "son", 2], ["emote", "son", "heart", 1.2], ["fade", 0.0, 0.35],
		["show", "p2"], ["title&", "三日目", 1.4], ["fade", 1.0, 0.35], ["hop&", "son", 2], ["say", "son", t["gr_yum"]], ["fade", 0.0, 0.35],
		["show", "p3"], ["title&", "七日目", 1.4], ["fade", 1.0, 0.35], ["wait", 0.5], ["emote", "mom", "dots", 1.6], ["say", "mom", t["gr_out"]], ["emote", "son", "?", 1.0]] + _push() + [
		["say", "son", t["gr_why"]], ["pose", "mom", "raise"], ["throw", "mom", WRAP_AT, "wrap", 0.6], ["wait", 0.3], ["pose", "mom", ""], ["wait", 0.35], ["spawn", "wrap", "wrap", WRAP_AT, S], ["sfx", "land", -8.0], ["say", "mom", t["gr_never"]],
		["face", "mom", N], ["wait", 0.6], ["pose", "son", ""], ["emote", "son", "tear", 1.6], ["walk&", "mom", Vector2(11.5, 9.0), 20.0], ["walk", "son", Vector2(11.5, 19), 60.0]]

static func _push() -> Array:
	return [["pose", "mom", "raise"], ["wait", 0.35], ["sfx", "land"], ["shake", 0.8], ["pose", "mom", ""], ["walk", "son", SON_DOWN, 150.0], ["face", "son", N], ["pose", "son", "down"], ["wait", 0.3]]

static func short_front() -> Array:
	return _push()

# ---------------------------------------------------------------- うら

static func back() -> Array:
	var t := LINES
	var grown := ["elder", "man", "g3", "g4"]
	var dawn := people()
	dawn.merge(hidden())
	dawn["wrap"] = ["wrap", MOM_AT + Vector2(0.8, -0.2), S]
	return [
		# 同じ とき、土手のうらの 村の大人たち
		["still", grown + ["mom"], true], ["bgm", "lullaby_sad"], ["cam", Vector2(11.5, 7.8), 1.0], ["emote&", "elder", "tear", 2.4], ["emote&", "man", "tear", 2.4], ["emote&", "g3", "tear", 2.4], ["wait", 0.7], ["say", "", t["gr_cry"]], ["fade", 0.0, 0.7],
		["stage", {"set": "snake_village", "air": "dusk", "cam": Vector2(12.6, 7.3), "angle": StoryRegions.BACK, "zoom": 1.5, "bgm": "lullaby", "actors": {"god": ["snake", GOD_AT, W], "son": ["gr_kid", Vector2(9.4, 6.9), E], "elder": ["elder", Vector2(9.0, 5.6), E], "mom": ["young", Vector2(8.2, 6.4), E], "man": ["smith", Vector2(17.4, 7.3), W], "bread": ["bread", Vector2(12.0, 7.4)]}}],
		["title&", "光が 落ちる 前の 日――", 2.0], ["wait", 0.7], ["say", "", t["gr_god"]], ["walk", "son", Vector2(11.6, 6.8), 40.0], ["spawn", "egg", "egg", Vector2(12.6, 6.8)], ["sfx", "pickup", -8.0], ["say", "son", t["gr_egg"]], ["emote", "god", "heart", 1.6], ["hop&", "son", 2], ["say", "", t["gr_deal"]],
		["bgm", ""], ["air", "night"], ["sfx", "flash"], ["fx", "beam", "god"], ["flash", 0.25], ["emote&", "elder", "!"], ["emote&", "mom", "!"], ["grains", "god", StoryScenes.DARK, 70, 50.0, 40.0, 2.0], ["shiver", "god", 1.4], ["wait", 1.0], ["face", "god", "son"], ["bgm", "mist"], ["say", "god", t["gr_taste"]], ["emote", "son", "?", 1.2], ["fade", 0.0, 0.7],
		# その夜：むすこを よこせ
		["stage", {"set": "snake_village", "air": "omen", "tone": 0.3, "cam": Vector2(12.4, 6.6), "angle": StoryRegions.BACK, "zoom": 1.5, "bgm": "mist", "actors": {"god": ["snake", GOD_AT, W], "elder": ["elder", Vector2(10.8, 6.6), E], "mom": ["young", Vector2(9.4, 7.2), E], "man": ["smith", Vector2(9.8, 5.7), E], "g3": ["granny", Vector2(8.4, 6.2), E]}}],
		["title&", "その 夜――", 1.8], ["wait", 0.6], ["pose", "god", "raise"], ["sfx", "growl"], ["shake", 1.5], ["say", "god", t["gr_give"]], ["emote&", "mom", "!"], ["emote&", "elder", "!"], ["say", "god", t["gr_week"]], ["pose", "god", ""], ["walk", "god", Vector2(21.5, 7.2), 60.0], ["hide", "god"], ["bgm", "lullaby_sad"], ["cam&", Vector2(9.8, 6.4), 0.9], ["zoom&", 2.0, 0.9], ["wait", 0.7],
		["say", "elder", t["gr_refuse"]], ["emote", "mom", "dots", 1.8], ["say", "mom", t["gr_tell"]], ["wait", 0.3], ["say", "mom", t["gr_hate"]], ["emote&", "elder", "tear", 1.8], ["emote", "mom", "tear", 1.8], ["fade", 0.0, 0.7],
		# 六日目の夜：さいごの したく
		["stage", {"set": "snake_village", "air": "night", "tone": 0.4, "cam": Vector2(8.6, 6.8), "angle": StoryRegions.BACK, "zoom": 2.0, "bgm": "lullaby", "actors": {"mom": ["young", Vector2(9.4, 6.8), W, "kneel"], "son": ["gr_kid", Vector2(7.4, 7.0), S, "down"], "wrap": ["wrap", Vector2(8.6, 7.4), S], "p1": ["plate", Vector2(10.6, 7.4)], "p2": ["plate", Vector2(10.8, 6.5)], "f": ["fire", Vector2(9.0, 5.6)]}}],
		["title&", "六日目の 夜――", 2.0], ["light", "f", 90], ["emote&", "son", "zzz", 2.6], ["wait", 0.9], ["say", "", t["gr_feast"]], ["ember", "mom", 0.9], ["cam&", Vector2(8.7, 7.0), 0.8], ["wait", 0.4], ["say", "", t["gr_sew"]], ["wait", 0.4], ["fade", 0.0, 0.7],
		# 絵と同じ朝
		["stage", {"set": "snake_village", "air": "dawn", "tone": 0.4, "cam": Vector2(11.5, 10.4), "angle": StoryRegions.BACK, "zoom": 1.8, "bgm": "lullaby_sad", "actors": dawn}],
		["title&", "そして、あの朝――", 2.2], ["still", grown, true], ["wait", 0.8], ["emote", "mom", "dots", 1.6], ["say", "mom", t["gr_out"]]] + _push() + [
		["hide", "wrap"], ["pose", "mom", "raise"], ["throw", "mom", WRAP_AT, "wrap", 0.6], ["wait", 0.3], ["pose", "mom", ""], ["wait", 0.3], ["spawn", "wrap2", "wrap", WRAP_AT, S], ["sfx", "land", -8.0], ["ember", "mom", 0.9], ["say", "mom", t["gr_never"]], ["face", "mom", N], ["emote", "mom", "tear", 2.2], ["pose", "son", ""], ["walk&", "son", Vector2(11.5, 19), 60.0], ["wait", 1.6], ["fade", 0.0, 0.6],
		# 七日目の夕方：蛇が むかえに来る
		["stage", {"set": "snake_village", "air": "omen", "tone": 0.3, "cam": Vector2(11.8, 7.2), "angle": StoryRegions.BACK, "zoom": 1.5, "bgm": "mist", "actors": {"god": ["snake", Vector2(18.4, 7.2), W], "mom": ["young", Vector2(10.4, 7.0), E], "elder": ["elder", Vector2(9.0, 7.8), E], "man": ["smith", Vector2(8.6, 6.2), E]}}],
		["title&", "その 日の 夕方――", 1.8], ["walk", "god", Vector2(14.4, 7.0), 60.0], ["sfx", "growl"], ["shake", 1.5], ["say", "god", t["gr_where"]], ["say", "mom", t["gr_gone"]], ["pose", "god", "raise"], ["sfx", "roar"], ["shake", 3.0], ["emote&", "elder", "!"], ["wait", 0.7], ["pose", "god", ""], ["wait", 0.5], ["say", "god", t["gr_wait"]],
		["zoom&", 1.0, 1.4], ["cam&", Vector2(11.6, 12.4), 2.4], ["walk", "god", Vector2(11.6, 13.8), 50.0], ["wait", 0.3], ["say", "", t["gr_grass"]], ["wait", 0.3],
	]

## 塔の上で見せる みじかい うら（言葉なし）：背を向けた母も、土手のうらの大人たちも、泣いている
static func short_back() -> Array:
	return [["still", ["elder", "man", "g3", "g4", "mom"], true], ["bgm", "lullaby_sad"], ["cam&", Vector2(11.5, 8.6), 0.9], ["face", "mom", N], ["emote&", "elder", "tear", 2.0], ["emote&", "man", "tear", 2.0], ["wait", 0.4], ["emote", "mom", "tear", 2.0], ["wait", 0.4]]

# ---------------------------------------------------------------- 今

static func now() -> Array:
	var t := LINES
	return [
		["stage", {"set": "snake_village", "air": "dawn", "cam": Vector2(11.5, 9.6), "angle": StoryRegions.BACK, "bgm": "lullaby_sad", "actors": {"hero": ["hero", Vector2(12.8, 7.4), S], "old_mom": ["granny", Vector2(11.2, 10.4), S], "elder": ["elder", Vector2(8.6, 6.6), E], "man": ["miner", Vector2(15.4, 6.4), W]}}],
		["title&", "いま――", 1.8], ["still", ["old_mom"], true], ["walk", "hero", Vector2(12.3, 9.0), 34.0], ["face", "hero", "old_mom"], ["zoom&", 1.8, 1.2], ["cam", Vector2(11.6, 10.2), 1.2], ["wait", 0.4], ["say", "", t["gr_stand"]], ["ember", "old_mom", 0.8], ["wait", 0.5], ["say", "", t["gr_chase"]], ["emote", "hero", "!"], ["wait", 0.4],
		["zoom&", 1.0, 1.6], ["cam", Vector2(11.5, 12.2), 1.6], ["say", "", t["gr_who"]],
	]

# ---------------------------------------------------------------- 話の続き

## 見たことを、草原の旅人（追い出された子）に話す → 村へ帰る。遊ぶ人は、小さな蛇に たまごを 置く。
static func truth(p: Array) -> Array:
	var id := "trav_gr"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["emote&", "hero", "light", 1.6], ["say", "", StoryRegions.LINES["told_trav"]], ["bgm", "lullaby_sad"], ["emote", id, "!"], ["say", id, p[0]], ["face", id, S], ["emote", id, "dots", 1.6],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["say", id, p[1]], ["say", id, p[2]], ["wait", 0.3], ["face", id, "hero"], ["say", id, p[3]], ["wait", 0.3],
		# 村の入口
		["stage", {"set": "snake_village", "air": "dawn", "cam": Vector2(11.5, 12.0), "angle": 0.35, "bgm": "", "actors": {id: ["traveler", Vector2(11.4, 15.4), N], "hero": ["hero", Vector2(12.6, 16.0), N], "old_mom": ["granny", Vector2(11.4, 9.6), S]}}],
		["walk&", "hero", Vector2(12.8, 13.6), 34.0], ["walk", id, Vector2(11.4, 13.0), 34.0], ["emote", "old_mom", "!"], ["pose", "old_mom", "raise"], ["say", "old_mom", p[4]], ["pose", "old_mom", ""], ["emote", "old_mom", "?", 1.4], ["cam&", Vector2(12.4, 13.6), 1.2], ["face", "old_mom", Vector2(0.5, 1)], ["wait", 0.9], ["say", "", p[5]], ["cam&", Vector2(11.5, 11.0), 1.2], ["wait", 0.8], ["bgm", "lullaby"],
		["walk", "old_mom", Vector2(11.4, 11.4), 20.0], ["face", "old_mom", id], ["zoom&", 2.0, 1.2], ["cam", Vector2(11.5, 12.2), 1.0], ["emote", "old_mom", "tear", 1.8], ["say", "old_mom", p[6]], ["emote", id, "tear", 1.6], ["say", id, p[7]], ["emote", "old_mom", "dots", 1.6], ["say", "old_mom", p[8]], ["walk", id, "old_mom", 26.0], ["emote&", "old_mom", "heart", 1.8], ["wait", 1.0], ["fade", 0.0, 0.7],
		# 村の広場：小さくもどった蛇
		["stage", {"set": "snake_village", "air": "dawn", "cam": Vector2(12.0, 7.0), "angle": 0.35, "zoom": 1.4, "bgm": "lullaby", "actors": {"god": ["snakelet", Vector2(12.6, 5.6), S], "old_mom": ["granny", Vector2(9.8, 5.6), E], "broom": ["broom", Vector2(10.15, 5.75), E], id: ["traveler", Vector2(13.7, 6.9), N], "hero": ["hero", Vector2(11.6, 8.8), N], "elder": ["elder", Vector2(14.6, 5.2), W], "man": ["miner", Vector2(15.4, 6.6), W]}}],
		["wait", 0.5], ["watch", "god", ["old_mom", id, "elder", "man"]], ["say", "", p[9]], ["emote&", "old_mom", "anger", 1.4], ["hop&", "old_mom"], ["emote", "god", "dots", 1.6],
		["go", Vector2(12.2, 7.0), "小さな 蛇の 前へ", {"range": 11.0, "sec": 20.0}],
		["face", "hero", "god"], ["pose", "hero", "reach"], ["wait", 0.4], ["spawn", "egg", "egg", Vector2(12.5, 6.4)], ["sfx", "pickup", -6.0], ["pose", "hero", ""], ["zoom&", 2.0, 1.0], ["cam&", Vector2(12.6, 5.8), 1.0], ["emote", "god", "!"], ["wait", 0.5], ["say", id, p[10]], ["hop", "god", 2], ["emote", "god", "heart", 1.8], ["emote&", "old_mom", "dots", 1.6], ["wait", 0.8],
		["zoom&", 1.0, 1.4], ["turn", 0.3, 2.2],
	]
