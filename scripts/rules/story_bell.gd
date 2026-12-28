class_name StoryBell
extends RefCounted
## 溶岩：イグナ（町の下の 生きた溶岩）と鐘の男の話（2026-12-28 作り直し。筋はユーザーの決定、言葉と動きは【提案】。設計は docs/superpowers/specs/2026-12-28-boss-stories.md の3章）。
## 塔の目が見た絵：毎晩、朝まで鐘を鳴らす男を、町の人たちが追い出す。
## 本当のこと：鐘は、町の下でねむる溶岩への子守歌だった。だが、わけは とうに わすれられ、男も「おやじとの約束」としか知らなかった。昼間に わけを聞かれても、答えられない
## （2026-12-28 15:32 のユーザーの指摘「真相を昼間に話せばいいだけ」への直し）。追い出されて 鐘がとまり、溶岩が起きる。男は走って戻り、鐘のわけを はじめて知って、最後のひとりが逃げるまで 鳴らしつづけた。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const NAMES := {"bell_man": "鐘つきの 男", "bell_dad": "鐘つきの 父", "wife": "鐘つきの 妻", "n1": "町の 男", "n3": "町の 坑夫", "n2": "町の 女", "trav_lv": "溶岩の旅人"}
## 塔の目から見えない所：町の下の火口
const UNSEEN := Rect2i(-12, -12, 48, 19)
const BELL_AT := Vector2(8.4, 8.8)
const MAN_AT := Vector2(9.9, 9.4)  ## 鐘の となり（うらから見ても、鐘に かくれない）
const IGNA_AT := Vector2(9.5, 3.4)

const LINES := {
	"lv_loud": "うるさい！\n眠れや しない！",
	"lv_every": "毎晩、朝まで……\nもう がまん できない！",
	"lv_out": "出て いけ！",
	"lv_eye": "人は、気に 入らぬ 者を\n追い出した。\n……それだけだ。",
	"lv_sleep": "町の 下では、生きた\n溶岩が ねむって いた。",
	"lv_turn": "今夜から、おまえの 番だ。\nひと晩も 休むなよ。",
	"lv_rule": "ゆれる 夜は、ゆれが\nやむまで 鳴らせ。",
	"lv_why": "おやじ。\nどうして 鳴らすんだ？",
	"lv_dad": "さあな。わしも、\nおやじと 約束 したんだ。",
	"lv_song": "鐘は、溶岩を ねむらせる\n子守歌。……その わけは、\nとうに わすれられて いた。",
	"lv_shallow": "塔の 光が 落ちて、\n溶岩の ねむりは\n浅く なった。",
	"lv_night": "毎晩、地面が ゆれた。\n男は 約束どおり、\n朝まで 鳴らした。",
	"lv_quake": "あんたが 鳴らす 夜は、\nきまって 地面が ゆれる！",
	"lv_ask": "どうして 鳴らすんだ。\nわけを 言え。",
	"lv_dunno": "……おやじとの 約束だ。\nわけは、おれも 知らない。",
	"lv_so": "わけも ないのに、\n朝まで 鳴らすのか！",
	"lv_rest": "今夜くらい、\n休んだら？",
	"lv_vow": "……約束、だからな。",
	"lv_stop": "鐘が、とまった。",
	"lv_wake": "子守歌が やんで、\n溶岩が 目を さました。",
	"lv_call": "あいつ……！\n鐘で 溶岩を よんだ のか！",
	"lv_know": "……そうか。\nおまえを、ねむらせて\nいたのか。",
	"lv_good": "いい子だ。\n……まだ、ねむって いろ。",
	"lv_stay": "手を とめれば、\n溶岩は また 起きる。",
	"lv_last": "さいごの ひとりが\n門を 出るまで、\n鐘は 鳴って いた。",
	"lv_gone": "男は、帰って\nこなかった。",
	"lv_think": "町の 人は、いまも\n思って いる。\n鐘つきの 仕返しだ、と。",
	"lv_who": "……溶岩の 旅人も、\nその ひとりだ。",
	"lv_thing": "手の 形に すりへった\nひもに、ちいさな\n灯りが のこって いた。",
}

# ---------------------------------------------------------------- 塔の目が見た絵

## 絵の中の人（立体でも、同じ所にいる）
static func people() -> Dictionary:
	return {"bell": ["bell", BELL_AT], "bell_man": ["foreman", MAN_AT, W], "n1": ["traveler", Vector2(8.0, 12.8), N], "n2": ["young", Vector2(11.0, 12.9), N], "n3": ["miner", Vector2(6.4, 12.2), E], "n4": ["granny", Vector2(12.6, 12.2), W], "n5": ["child", Vector2(9.6, 13.8), N]}

## 塔の目から見えない所にいたもの：火口で ねむる溶岩
static func hidden() -> Dictionary:
	return {"igna": ["magma", IGNA_AT, S, "kneel"]}

static func stage() -> Dictionary:
	return {"set": "bell_town", "air": "night", "cam": Vector2(9.5, 10.2)}

## 鐘を鳴らす（n 回）。
static func ring(who: String, times := 2, db := 0.0) -> Array:
	var out := [["face", who, "bell"]]
	for i in times:
		out.append_array([["pose", who, "raise"], ["wait", 0.25], ["sfx", "bell", db], ["shiver&", "bell", 0.5], ["pose", who, ""], ["wait", 0.75]])
	return out

static func front() -> Array:
	var t := LINES
	return [["watch", "bell_man"]] + ring("bell_man", 2) + [
		["emote&", "n3", "anger", 1.6], ["emote&", "n2", "anger", 1.6], ["hop&", "n2"], ["say", "n2", t["lv_loud"]], ["say", "n1", t["lv_every"]], ["face", "bell_man", S], ["wait", 0.3], ["emote", "bell_man", "dots", 1.4], ["walk&", "n1", Vector2(8.6, 11.2), 50.0], ["walk&", "n3", Vector2(7.2, 10.8), 50.0], ["walk&", "n2", Vector2(10.8, 11.3), 50.0], ["walk&", "n4", Vector2(12.2, 10.6), 50.0], ["sync"],
		["hop&", "n1"], ["hop&", "n2"], ["shake", 1.0], ["say", "n1", t["lv_out"]], ["emote", "bell_man", "dots", 1.2], ["walk", "bell_man", Vector2(9.6, 12.4), 40.0], ["walk&", "n5", Vector2(8.2, 13.4), 60.0], ["walk", "bell_man", Vector2(9.6, 19), 50.0]]

static func short_front() -> Array:
	return [["emote&", "n3", "anger", 1.6], ["emote&", "n2", "anger", 1.6], ["hop&", "n2"], ["hop&", "n1"], ["sfx", "enemy_swing", -6.0], ["shake", 1.0], ["face", "bell_man", S], ["wait", 0.8]]

# ---------------------------------------------------------------- うら

static func back() -> Array:
	var t := LINES
	var there := people()
	there.merge(hidden())
	var calm := {"bell": ["bell", BELL_AT], "bell_man": ["foreman", MAN_AT, W], "igna": ["magma", IGNA_AT, S, "kneel"]}
	var old := calm.duplicate()
	old["bell_man"] = ["foreman", Vector2(10.9, 10.2), W]
	old["bell_dad"] = ["elder", MAN_AT, W]
	var noon := calm.duplicate()
	noon.merge({"wife": ["young", Vector2(11.4, 9.6), W], "n1": ["traveler", Vector2(8.2, 12.4), N], "n3": ["miner", Vector2(10.4, 12.6), N]})
	return [
		# 同じ とき、町の下の火口
		["still", ["bell_man", "n1", "n2", "n3", "n4", "n5"], true], ["bgm", "lullaby_sad"], ["cam", Vector2(9.5, 4.8), 1.2, 1], ["light", "igna", 80], ["emote", "igna", "zzz", 2.2], ["say", "", t["lv_sleep"]], ["fade", 0.0, 0.7],
		# 父から子へ：約束だけが のこった
		["stage", {"set": "bell_town", "air": "night", "tone": 0.4, "cam": Vector2(10.2, 10.6), "angle": StoryRegions.BACK, "zoom": 1.7, "bgm": "", "actors": old}],
		["title&", "ずっと 前の 夜――", 2.0], ["wait", 0.5]] + ring("bell_dad", 1, -4.0) + [
		["face", "bell_dad", "bell_man"], ["say", "bell_dad", t["lv_turn"]], ["say", "bell_dad", t["lv_rule"]], ["emote", "bell_man", "?", 1.0], ["say", "bell_man", t["lv_why"]], ["emote", "bell_dad", "dots", 1.2], ["say", "bell_dad", t["lv_dad"]], ["bgm", "lullaby"], ["zoom&", 1.0, 1.4], ["cam", Vector2(9.5, 6.0), 1.6, 1], ["emote&", "igna", "zzz", 2.4], ["say", "", t["lv_song"]], ["fade", 0.0, 0.7],
		# 光が落ちた夜から、毎晩 ゆれる
		["stage", {"set": "bell_town", "air": "night", "cam": Vector2(9.5, 5.0), "angle": StoryRegions.BACK, "zoom": 1.0, "bgm": "", "actors": calm}],
		["title&", "光が 落ちた 夜――", 2.0], ["wait", 0.6], ["sfx", "flash"], ["fx", "beam", "igna"], ["flash", 0.25], ["emote&", "bell_man", "!"], ["grains", "igna", StoryScenes.DARK, 60, 50.0, 40.0, 2.0], ["shiver", "igna", 1.4], ["sfx", "rumble"], ["shake", 1.5], ["wait", 0.6], ["say", "", t["lv_shallow"]], ["zoom&", 1.8, 1.0], ["cam", Vector2(9.8, 8.6), 1.0], ["sfx", "rumble", -4.0], ["shake", 1.2]] + ring("bell_man", 2, -4.0) + [["say", "", t["lv_night"]], ["fade", 0.0, 0.7],
		# 昼間：わけを聞かれる。でも、男も知らない
		["stage", {"set": "bell_town", "air": "dawn", "cam": Vector2(9.8, 11.4), "angle": StoryRegions.BACK, "zoom": 1.4, "bgm": "", "actors": noon}],
		["title&", "ある 日の 昼――", 2.0], ["wait", 0.4], ["walk&", "n1", Vector2(8.8, 11.4), 40.0], ["walk&", "n3", Vector2(10.4, 11.6), 40.0], ["sync"], ["face", "bell_man", S], ["face", "n1", "bell_man"], ["face", "n3", "bell_man"], ["say", "n3", t["lv_quake"]], ["say", "n1", t["lv_ask"]], ["emote", "bell_man", "dots", 1.4], ["say", "bell_man", t["lv_dunno"]], ["emote&", "n3", "anger", 1.4], ["say", "n1", t["lv_so"]], ["walk&", "n1", Vector2(8.6, 19), 50.0], ["walk&", "n3", Vector2(10.4, 19), 50.0], ["wait", 0.8], ["face", "bell_man", "wife"], ["say", "wife", t["lv_rest"]], ["wait", 0.3], ["face", "bell_man", "bell"], ["say", "bell_man", t["lv_vow"]], ["fade", 0.0, 0.7],
		# 絵と同じ夜
		["stage", {"set": "bell_town", "air": "night", "tone": 0.3, "cam": Vector2(9.5, 11.8), "angle": StoryRegions.BACK, "zoom": 1.1, "bgm": "mist", "actors": there}],
		["title&", "そして、あの夜――", 2.0], ["watch", "bell_man"], ["wait", 0.5], ["emote&", "n3", "anger", 1.6], ["say", "n2", t["lv_loud"]], ["face", "bell_man", S], ["hop&", "n1"], ["hop&", "n2"], ["hop&", "n3"], ["shake", 1.4], ["say", "n1", t["lv_out"]], ["emote", "bell_man", "dots", 1.0], ["walk", "bell_man", Vector2(9.6, 13.4), 50.0], ["bgm", ""], ["wait", 0.5], ["say", "", t["lv_stop"]], ["watch", ""],
		["zoom&", 1.0, 1.0], ["cam", Vector2(9.5, 5.6), 1.2, 1], ["wait", 0.5], ["emote", "igna", "!"], ["say", "", t["lv_wake"]], ["pose", "igna", ""], ["wait", 0.3], ["pose", "igna", "raise"], ["bgm", "last"], ["sfx", "roar"], ["sfx", "quake"], ["shake", 4.0], ["air", "burn"], ["watch", "igna"], ["cam", Vector2(9.5, 9.6), 0.8], ["emote&", "n1", "!"], ["emote&", "n2", "!"], ["emote&", "n4", "!"],
		["spawn", "f1", "fire", Vector2(4.4, 7.6)], ["spawn", "f2", "fire", Vector2(14.6, 7.6)], ["spawn", "f3", "fire", Vector2(7.0, 6.6)], ["spawn", "f4", "fire", Vector2(12.2, 6.6)], ["light", "f1", 70], ["light", "f2", 70], ["wait", 0.4], ["watch", ""],
		["walk&", "n2", Vector2(10.6, 19), 80.0], ["walk&", "n4", Vector2(11.4, 19), 60.0], ["walk&", "n3", Vector2(8.0, 19), 80.0], ["face", "bell_man", N], ["emote", "bell_man", "!"], ["still", ["bell_man"], false], ["walk", "bell_man", MAN_AT, 100.0]] + ring("bell_man", 1) + [
		# 遠くからは、鐘が溶岩をよんだように見える
		["cam", Vector2(9.5, 10.4), 0.4], ["sfx", "roar", -4.0], ["shake", 3.0], ["hide", "n2"], ["hide", "n3"], ["hide", "n4"], ["face", "n1", N], ["pose", "n1", "raise"], ["say", "n1", t["lv_call"]], ["pose", "n1", ""], ["walk&", "n1", Vector2(8.8, 19), 80.0]] + ring("bell_man", 2) + [
		["pose", "igna", ""], ["emote", "igna", "dots", 1.2], ["zoom&", 1.8, 1.0], ["cam&", Vector2(9.6, 8.8), 1.0], ["emote", "bell_man", "!"], ["say", "bell_man", t["lv_know"]], ["ember", "bell_man", 0.9], ["bgm", "lullaby_sad"], ["say", "bell_man", t["lv_good"]]] + ring("bell_man", 1) + [["say", "", t["lv_stay"]],
		["zoom&", 1.0, 1.2], ["cam&", Vector2(9.5, 12.4), 1.6], ["walk", "n5", Vector2(9.4, 19), 60.0], ["fade", 0.0, 1.0], ["bgm", ""], ["sfx", "bell", -4.0], ["wait", 1.4], ["sfx", "bell", -9.0], ["wait", 0.6], ["say", "", t["lv_last"]], ["sfx", "bell", -16.0], ["wait", 1.6],
	]

## 塔の上で見せる みじかい うら（言葉なし）：鐘は、町の下の溶岩を ねむらせていた
static func short_back() -> Array:
	return [["still", ["bell_man", "n1", "n2", "n3", "n4", "n5"], true], ["bgm", "lullaby_sad"], ["cam", Vector2(9.5, 5.6), 1.0, 1], ["light", "igna", 80], ["emote", "igna", "!", 1.0], ["cam&", Vector2(9.5, 7.6), 0.8]] + ring("bell_man", 1, -2.0) + [["emote", "igna", "zzz", 1.8]]

# ---------------------------------------------------------------- 今

static func now() -> Array:
	var t := LINES
	return [
		["stage", {"set": "bell_town_cold", "air": "dusk", "cam": Vector2(9.5, 10.0), "angle": 0.35, "bgm": "lullaby_sad", "actors": {"hero": ["hero", Vector2(9.5, 15.0), N], "bell": ["bell_tilted", BELL_AT]}}],
		["title&", "いま――", 1.8], ["walk", "hero", Vector2(9.8, 10.2), 44.0], ["face", "hero", "bell"], ["zoom&", 1.5, 1.2], ["cam", Vector2(9.0, 8.7), 1.2], ["wait", 0.4], ["say", "", t["lv_gone"]], ["emote", "hero", "dots", 1.4], ["say", "", t["lv_think"]], ["wait", 0.3], ["say", "", t["lv_who"]], ["wait", 0.4],
	]

# ---------------------------------------------------------------- 話の続き

## 溶岩の旅人（追い出した側のひとり）の話を聞く。終わったら、見たことを話すか、首をふるかを選ぶ（FieldScenes）。
static func truth(p: Array) -> Array:
	var id := "trav_lv"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["say", id, p[0]], ["bgm", "lullaby_sad"], ["face", id, S], ["emote", id, "dots", 1.4], ["say", id, p[1]],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["wait", 0.4], ["face", id, "hero"], ["say", id, p[2]], ["emote", "hero", "dots", 1.4],
	]

const CHOICES := ["見た ことを 話す", "だまって 首を ふる"]
const SHOW := ["見て きた ことを、\nぜんぶ 話した。", "じゃあ……あの 鐘が、\n溶岩を ねむらせて いた。\n……それを、おれたちが。", "あいつは、もどって きて……\nおれたちを、逃がして くれた\nのか。", "おれは 十年、\nあいつを うらんで……。", "……鳴らして くれ。\nあいつの かわりに。", "……おやすみ。"]
const HIDE := ["……そうか。\nなにも、なかったか。", "な、なんだ！？\n火口が……！", "……しずまった。\n鐘で、しずまるのか。", "じゃあ、あの 夜も……。\n……いや、まさかな。", "つぎの 夜から、\n旅人が 鐘を\n鳴らしはじめた。"]

## 火口で ねむる、小さくなった溶岩（鐘の音で、しずまる）
static func _cold(who: Dictionary, bgm: String) -> Array:
	var actors := {"bell": ["bell_tilted", BELL_AT], "igna": ["magmalet", Vector2(9.5, 5.6), S]}
	actors.merge(who)
	return ["stage", {"set": "bell_town_cold", "air": "dusk", "cam": Vector2(9.2, 9.0), "angle": 0.35, "bgm": bgm, "actors": actors}]

static func show(p: Array) -> Array:
	var id := "trav_lv"
	return [
		["cam", id, 0.4], ["bgm", "lullaby_sad"], ["emote&", "hero", "light", 1.6], ["say", "", p[0]], ["emote", id, "!"], ["face", id, S], ["emote", id, "dots", 1.8], ["say", id, p[1]], ["fade", 0.0, 0.7],
		_cold({id: ["traveler", Vector2(8.4, 12.4), N], "hero": ["hero", Vector2(10.9, 11.4), N]}, "lullaby_sad"),
		["walk", id, Vector2(8.2, 10.4), 30.0], ["face", id, "bell"], ["wait", 0.5], ["zoom&", 1.4, 1.2], ["cam&", Vector2(9.2, 8.9), 1.2], ["say", id, p[2]], ["pose", id, "kneel"], ["emote", id, "tear", 2.0], ["say", id, p[3]], ["wait", 0.6], ["zoom&", 1.0, 1.0], ["sfx", "rumble", -6.0], ["shake", 1.0], ["emote&", "igna", "!"], ["say", id, p[4]],
		["light", "bell", 56], ["go", MAN_AT, "鐘の そばへ", {"range": 11.0, "sec": 20.0}],
		["face", "hero", "bell"]] + ring("hero", 2) + [["emote", "igna", "dots", 1.4], ["pose", id, ""], ["walk", id, Vector2(8.7, 10.1), 26.0], ["face", id, "bell"], ["wait", 0.3]] + ring(id, 1) + [["air", "night"], ["bgm", "lullaby"], ["pose", "igna", "kneel"], ["emote&", "igna", "zzz", 3.0], ["wait", 0.6], ["say", id, p[5]], ["emote&", id, "tear", 1.8], ["wait", 0.8],
		["zoom&", 1.0, 1.6], ["cam&", Vector2(9.2, 7.4), 1.6], ["turn", 0.3, 2.2],
	]

static func hide(p: Array) -> Array:
	var id := "trav_lv"
	return [
		["cam", id, 0.4], ["face", "hero", S], ["wait", 0.2], ["face", "hero", E], ["wait", 0.2], ["face", "hero", id], ["bgm", "lullaby_sad"], ["say", id, p[0]], ["face", id, S], ["emote", id, "dots", 1.6], ["sfx", "rumble"], ["shake", 2.5], ["emote&", "hero", "!"], ["emote", id, "!"], ["say", id, p[1]], ["fade", 0.0, 0.6],
		_cold({id: ["traveler", Vector2(8.4, 16.4), N], "hero": ["hero", Vector2(9.8, 14.4), N]}, "mist"),
		["pose", "igna", "raise"], ["sfx", "rumble"], ["shake", 2.0], ["wait", 0.5],
		["light", "bell", 56], ["go", MAN_AT, "鐘の そばへ", {"range": 11.0, "sec": 20.0}],
		["face", "hero", "bell"], ["zoom&", 1.3, 1.0], ["cam&", Vector2(9.2, 8.4), 1.0]] + ring("hero", 2) + [["air", "night"], ["bgm", "lullaby"], ["pose", "igna", ""], ["emote", "igna", "dots", 1.4], ["pose", "igna", "kneel"], ["emote&", "igna", "zzz", 3.0], ["walk", id, Vector2(8.6, 11.0), 44.0], ["face", id, "bell"], ["emote", id, "!"], ["say", id, p[2]], ["wait", 0.3], ["emote", id, "dots", 1.8], ["say", id, p[3]], ["wait", 0.5], ["fade", 0.0, 0.8], ["say", "", p[4]], ["sfx", "bell", -6.0], ["wait", 1.4],
	]
