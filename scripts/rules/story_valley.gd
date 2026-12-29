class_name StoryValley
extends RefCounted
## 逃げた夜、谷で二人が助かったわけ（2026-12-27）。はじまり（StoryOpening._run）・記憶のかけら11・塔の門の前（StoryMina）で、
## 同じ夜を、同じ場所・同じ立ち位置（StoryOpening の FALL・MINA_AHEAD・KING_NEAR）から見せる。
##
## 灯りの記憶は、主人公が ひざをつき、王が目の前に来た所で とぎれている。大きな灯りが、のみこまれかけたから。
## つづきが のこっていたのは、二人をくるんだ黒い外とう。ミナが十年 だいじに しまっていたので、小さな灯りが ともった。
## ミナ自身は、目をぎゅっと つぶっていたので、なにも知らない。

const S := Vector2(0, 1)
const N := Vector2(0, -1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK

const FALL := StoryOpening.FALL
const AHEAD := StoryOpening.MINA_AHEAD
const KING := StoryOpening.KING_NEAR
const COVER := FALL + Vector2(0.75, 0.35)  ## ミナが、おおいかぶさる所
const REACH := FALL + Vector2(-1.7, -0.1)  ## 王の剣が とどく所
const SIDE := FALL + Vector2(-1.1, 0.0)  ## 王が、二人を くるむ所
## 谷の入口（セナが見つけた朝に、二人がいた所）
const DOOR_A := Vector2(5.4, 5.2)
const DOOR_B := Vector2(5.4, 6.2)

const LINES := {
	"dark": "黒い 光が、\n胸の 灯りを\nのみこもうと して いた。",
	"dim": "まぶしかった 灯りが、\nいまにも 消えそうに\nちいさく なっていく。",
	"alone": "ミナの うしろには、\nひとりで にげられる\n道が あった。",
	"stay": "……もう、\nはなさないもん！",
	"shut": "ミナは 目を ぎゅっと つぶって、\nおおいかぶさった。",
	"small": "灯りを 持たない ミナの 胸で、\nちいさな 灯りが 光って いた。",
	"put_out": "見つけた。\n……灯りを、消せ。",
	"king_no": "…………。",
	"where": "……どこだ。\n灯りが、見えない。",
	"nobody": "……ここには、\nだれも いない。",
	"warm": "黒い 外とうの 中は、\nあったかかった。",
	"asleep": "ふたりは そのまま、\nねむりに ついた。",
}

static func _stage(actors: Dictionary, o := {}) -> Array:
	var st := {"set": "mist", "air": "night", "cam": FALL + Vector2(0.0, -0.2), "angle": -0.2, "bgm": "mist", "actors": actors}
	st.merge(o, true)
	return ["stage", st]

## 塔の門の前で見る、あの夜のつづき。
static func truth() -> Array:
	var t := LINES
	return [
		# はじまりで とぎれた所から
		_stage({"hero": ["kid", FALL, E, "kneel"], "kid1": ["mina_kid", AHEAD, W], "king": ["king", KING, E]}),
		["light", "hero", 46], ["wait", 0.5], ["sfx", "growl", -4.0], ["fx", "dark", "hero"], ["grains", "hero", DARK, 60, 26.0, 24.0, 2.4], ["light", "hero", 28], ["shiver", "hero", 1.2], ["say", "", t["dark"]],
		["pose", "hero", "down"], ["sfx", "land", -8.0], ["grains", "hero", DARK, 50, 22.0, 20.0, 2.6], ["light", "hero", 10], ["say", "", t["dim"]],
		# にげられたのに、かけもどる
		["emote", "kid1", "!"], ["shiver", "kid1", 1.0], ["watch", "", ["kid1"]], ["still", ["kid1"]], ["cam&", Vector2(9.6, 5.5), 0.9], ["face", "kid1", E], ["say", "", t["alone"]], ["emote", "kid1", "tear", 1.4], ["face", "kid1", "hero"], ["wait", 0.3],
		["zoom&", 1.45, 0.9], ["cam&", FALL + Vector2(0.0, -0.75), 0.9], ["walk", "kid1", COVER, 96.0], ["pose", "kid1", "reach"], ["say", "kid1", t["stay"]], ["face", "kid1", "hero"], ["pose", "kid1", "kneel"], ["shiver&", "kid1", 2.4], ["say", "", t["shut"]],
		# 胸に、小さな灯り。黒い光が しりぞく
		["bgm", "lullaby"], ["ember", "kid1", 1.0], ["sfx", "seal"], ["light", "kid1", 50], ["wait", 0.9], ["flash", 0.15], ["grains", "hero", DARK, 50, 70.0, 40.0, 1.3], ["light", "hero", 34], ["ember", "hero", 0.7], ["wait", 0.8], ["say", "", t["small"]],
		# すぐ そこにいる黒い王に、塔の目が、消せと言う
		["bgm", "mist"], ["zoom&", 1.0, 1.0], ["cam&", FALL + Vector2(-0.9, -0.3), 1.0], ["say", "eye", t["put_out"]], ["sfx", "stomp", -4.0], ["shake", 1.0], ["walk", "king", REACH, 30.0], ["pose", "king", "raise"], ["sfx", "enemy_windup", -2.0], ["shiver", "king", 1.2], ["wait", 0.8],
	] + _hold(t["king_no"]) + cover_up() + [
		["say", "eye", t["where"]], ["wait", 0.5], ["pose", "king", ""], ["face", "king", W], ["wait", 0.4], ["say", "king", t["nobody"]], ["wait", 0.4], ["face", "king", "hero"], ["pose", "king", "kneel"], ["say", "", t["warm"]], ["say", "", t["asleep"]],
	] + _carry()

## 剣をふりあげた右うでを、左手が つかむ
static func _hold(words := "") -> Array:
	return [["bgm", ""], ["zoom&", 1.6, 0.9], ["cam&", REACH + Vector2(0.6, -0.8), 0.9], ["pose", "king", "hold"], ["sfx", "block", -4.0], ["shiver", "king", 2.0], ["wait", 1.4]] + ([["say", "king", words]] if words != "" else [])

## 外とうで、二人の灯りをかくす
static func cover_up() -> Array:
	return [["bgm", "lullaby_sad"], ["pose", "king", ""], ["walk", "king", SIDE, 20.0], ["face", "king", "hero"], ["pose", "king", "kneel"], ["wait", 0.6], ["morph", "hero", "bundle"], ["face", "hero", S], ["sfx", "rest", -8.0], ["light", "hero", 0], ["ember", "hero", 0.0], ["wait", 0.5],
		["morph", "kid1", "bundle2"], ["face", "kid1", S], ["sfx", "rest", -8.0], ["light", "kid1", 0], ["ember", "kid1", 0.0], ["morph", "king", "king_torn"], ["pose", "king", "kneel"], ["wait", 0.7]]  # 王の外とうは、ここで ちぎれる

## たおれた子と、おおいかぶさるミナの前で、王の左手が 右うでを つかんでいる所（ガルドの場面 StoryKing で、記憶が開くとき）
static func wrap_stage(o := {}) -> Array:
	return _stage({"hero": ["kid", FALL, E, "down"], "kid1": ["mina_kid", COVER, W, "kneel"], "king": ["king", REACH, E, "hold"]}, o)

## 夜明け前の、谷の入口。王が、二人を そっと おろした所（塔の上の五枚目の絵でも使う）
static func door_stage(o := {}) -> Array:
	var st := {"air": "mist", "cam": Vector2(6.4, 5.0), "bgm": "lullaby_sad", "angle": 0.1}
	st.merge(o, true)
	return _stage({"king": ["king_torn", Vector2(6.8, 5.6), W, "kneel"], "a": ["bundle", DOOR_A, S], "b": ["bundle2", DOOR_B, S]}, st)

## 谷の入口まで はこんで、王は もどっていく。夜が明けて、セナが見つける
static func _carry() -> Array:
	return [["zoom&", 1.0, 0.8], ["fade", 0.0, 0.9], door_stage(),
		["wait", 0.9], ["pose", "king", ""], ["face", "king", E], ["wait", 0.4], ["walk", "king", Vector2(10.4, 5.4), 30.0], ["face", "king", W], ["wait", 0.7], ["face", "king", E], ["walk", "king", Vector2(14, 5.2), 34.0], ["vanish&", "king", 0.8],
		["air", "dawn"], ["spawn", "sena", "hunter", Vector2(0.8, 5.6), E], ["walk", "sena", Vector2(3.6, 5.6), 56.0], ["emote", "sena", "!"], ["walk", "sena", Vector2(4.4, 5.6), 70.0], ["pose", "sena", "kneel"], ["emote&", "sena", "tear", 1.6], ["wait", 1.4]]

## 記憶のかけら11（ガルドの目から）。t は かけらの言葉（3行）、title は見出しの手。
static func fragment(t: String, title: Array) -> Array:
	return [
		_stage({"hero": ["kid", FALL, E, "down"], "kid1": ["mina_kid", COVER, W, "kneel"], "king": ["king", KING, E]}, {"air": "mist", "tone": 0.75, "bgm": "lullaby_sad"}), title,
		["light", "hero", 16], ["sfx", "stomp", -6.0], ["walk", "king", REACH, 28.0], ["say", "voice", t.get_slice("\n", 0)], ["pose", "king", "raise"], ["shiver", "king", 1.0], ["wait", 0.5],
	] + _hold() + [["say", "voice", t.get_slice("\n", 1)]] + cover_up() + [["say", "voice", t.get_slice("\n", 2)]] + _carry()
