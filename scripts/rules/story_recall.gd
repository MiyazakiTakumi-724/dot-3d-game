class_name StoryRecall
extends RefCounted
## 主人公が、胸の灯りの中に見る「自分の記憶」（2026-12-26 夜）。ユーザーの決定：
## ・主人公は、はじめから、灯りにある記憶を見ることができる（おもかげ灯し）。たまに自分の記憶を見て、なつかしんでいる。
## ・灯りを受け継ぐ前の日まで見えるのを、ふしぎに思っていた。本当は、もとから胸にあった小さな灯りと、受け継いだ灯りが まざったから
##   （わけが分かるのは StoryMina の mina_last）。
## 思い出の中身と言葉は【提案】。灯りを受け継ぐ前の日なので、はじまりと同じ、上から見た2Dのドット絵で見せる。
##
## たき火のそばで使う（G）と、recall:1〜3 を順に見る。地方のぬしを倒すと増える。どれも、あとの話につながっている：
## 1 父の「むかし、もらったからな」→ パンをぬすんだ少年（_dan）／2 母の「おやすみ、母さん」→ 灯りの中の昔の灯り守（_behind）／
## 3 はんぶんこの おだんご → 灯りは わけられない。だから、ほかの ものを わける。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const TONE := 0.32  ## 昔の日の色

const COUNT := 3
## 何体の地方のぬしを倒したら、その思い出が増えるか
const UNLOCK := [0, 1, 2]
## さいごに見た思い出の番号を覚える run.flags のキー
const LAST := "recall_last"

const NAMES := {"kid1": "ミナ"}

const LINES := {
	# はじまりのおわり（十年後、町で思い出している）
	"ride_dan": "ほら、どうだ。\n塔まで 見えるだろう。",
	"ride_mina": "いいなあ！\nつぎ、ミナの 番ね！",
	"ride_turn": "はは。\nじゅんばん、じゅんばん。",
	"ride_a": "胸の 灯りに 聞くと、\n昔の 日が 見える。",
	"ride_b": "……ふしぎだった。\n灯りを もらったのは、\nあの 夜なのに。",
	"ride_c": "その まえの 日まで、\nちゃんと 見える。",
	# 1 父と薪
	"wood_next": "よし。つぎは、\nパンやの 家だ。",
	"wood_why": "……なんで くばるのか、\nって？",
	"wood_was": "むかし、もらったからな。",
	"wood_what": "なにを、って？\nはは。いつか\n話して やるよ。",
	"wood_end": "その 話は、とうとう\n聞けなかった。",
	# 2 母のおやすみ
	"night_say": "……おやすみ、母さん。",
	"night_seen": "あら、見てたの？",
	"night_here": "ここにね、\nおばあちゃんが\nいるのよ。",
	"night_end": "おばあちゃんは、もう\nずっと 前に 死んで いた。",
	# 3 はんぶんこ
	"half_give": "はい、おだんご。\nふたりで はんぶんこね。",
	"half_mina": "わけると おいしい！",
	"half_wish": "灯りも、はんぶんこ\nできたら いいのに。",
	"half_yes": "ふふ。ほんとうね。",
	"half_why": "できないから、かわりに\nほかの ものを\nいっぱい わけるの。",
}

static func has(id: String) -> bool:
	return id.begins_with("recall:")

static func all_ids() -> Array:
	return range(1, COUNT + 1).map(func(n): return "recall:%d" % n)

## いま見られる思い出の数。region は倒した地方のぬしの数。
static func open_count(region: int) -> int:
	return UNLOCK.filter(func(n): return region >= n).size()

## つぎに見る思い出の番号（さいごまで見たら、はじめから）。
static func next(flags: Dictionary, region: int) -> int:
	return int(flags.get(LAST, 0)) % open_count(region) + 1

## まだ見ていない思い出があるか。
static func fresh(flags: Dictionary, region: int) -> bool:
	return range(1, open_count(region) + 1).any(func(n): return not flags.get(StoryScenes.seen_flag("recall:%d" % n), false))

static func steps(id: String) -> Array:
	match int(id.get_slice(":", 1)):
		1: return _wood()
		2: return _good_night()
	return _half()

static func _village(grade: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": "village", "angle": 0.0, "tone": TONE, "bgm": "lullaby", "air": "dusk", "cam": Vector2(9, 8.4), "actors": {"lantern": ["lantern", Vector2(9.5, 8.0)]}, "flat": {"grade": grade}}
	st["actors"].merge(actors, true)
	st.merge(o, true)
	return ["stage", st]

## 父の肩車（StoryOpening のおわりで流す）。
static func ride() -> Array:
	var t := LINES
	return [
		_village("day", {"dan": ["dan", Vector2(4.4, 8.9), E], "hero": ["kid", Vector2(4.4, 9.0), E, "", 17.0], "kid1": ["child", Vector2(3.0, 9.6), E], "lina": ["lina", Vector2(11.6, 8.8), W]}),
		["walk&", "dan", Vector2(8, 8.9), 34.0], ["walk&", "hero", Vector2(8, 9.0), 34.0], ["walk", "kid1", Vector2(6.6, 9.6), 34.0], ["sync"], ["face", "dan", N], ["face", "hero", N], ["emote&", "hero", "note", 1.8], ["say", "dan", t["ride_dan"]],
		["face", "kid1", "dan"], ["hop&", "kid1", 2], ["say", "kid1", t["ride_mina"]], ["face", "dan", "kid1"], ["emote&", "lina", "note", 1.8], ["say", "dan", t["ride_turn"]], ["face", "dan", E], ["face", "hero", E], ["emote&", "hero", "heart", 1.8], ["wait", 0.9],
		["say", "", t["ride_a"]], ["say", "", t["ride_b"]], ["say", "", t["ride_c"]], ["wait", 0.4], ["fade", 0.0, 0.9],
	]

## 朝、父と薪をくばる。
static func _wood() -> Array:
	var t := LINES
	return [
		_village("eve3", {"dan": ["dan", Vector2(6.6, 7.4), W], "hero": ["kid", Vector2(7.6, 7.8), W], "w1": ["firewood", Vector2(5.2, 6.8)], "w0": ["firewood", Vector2(4.2, 6.9)]}),
		["wait", 0.6], ["say", "dan", t["wood_next"]], ["walk&", "dan", Vector2(13, 7), 46.0], ["walk", "hero", Vector2(11.8, 7.6), 46.0], ["sync"], ["face", "dan", E], ["pose", "dan", "reach"], ["spawn", "w2", "firewood", Vector2(14.2, 6.9)], ["sfx", "land", -10.0], ["wait", 0.5], ["pose", "dan", ""],
		["face", "hero", E], ["emote", "hero", "?", 1.4], ["face", "dan", W], ["say", "dan", t["wood_why"]], ["wait", 0.4], ["face", "dan", S], ["emote", "dan", "dots", 1.6], ["say", "dan", t["wood_was"]], ["emote", "hero", "?", 1.2], ["face", "dan", W], ["hop&", "dan"], ["say", "dan", t["wood_what"]],
		["walk&", "dan", Vector2(9, 9.5), 46.0], ["walk&", "hero", Vector2(8, 9.6), 46.0], ["wait", 1.2], ["say", "", t["wood_end"]], ["fade", 0.0, 0.8],
	]

## 夜、母が自分の胸に おやすみを言う。
static func _good_night() -> Array:
	var t := LINES
	return [
		_village("night", {"lina": ["lina", Vector2(9.4, 9.5), S], "hero": ["kid", Vector2(5, 7), S]}, {"air": "night"}),
		["wait", 0.7], ["f_glow", "lina", 0.5], ["wait", 0.5], ["say", "lina", t["night_say"]], ["emote", "hero", "?", 1.2], ["walk", "hero", Vector2(8, 9.5), 40.0], ["face", "hero", "lina"], ["emote", "lina", "!"], ["face", "lina", "hero"], ["say", "lina", t["night_seen"]],
		["wait", 0.3], ["say", "lina", t["night_here"]], ["emote", "hero", "?", 1.4], ["emote&", "lina", "note", 2.0], ["wait", 0.9], ["f_glow", "lina", 0.0], ["say", "", t["night_end"]], ["fade", 0.0, 0.8],
	]

## おだんごの はんぶんこ。
static func _half() -> Array:
	var t := LINES
	return [
		_village("day", {"lina": ["lina", Vector2(8, 8.2), S], "hero": ["kid", Vector2(6.9, 9.7), N], "kid1": ["child", Vector2(9.1, 9.7), N]}),
		["wait", 0.5], ["pose", "lina", "reach"], ["spawn", "dish", "plate", Vector2(8.0, 9.4)], ["sfx", "chest", -10.0], ["say", "lina", t["half_give"]], ["pose", "lina", ""], ["emote&", "hero", "note", 1.6], ["hop&", "kid1", 2], ["say", "kid1", t["half_mina"]], ["wait", 0.3],
		["face", "kid1", "lantern"], ["emote", "kid1", "dots", 1.2], ["face", "kid1", "lina"], ["say", "kid1", t["half_wish"]], ["emote", "lina", "dots", 1.4], ["say", "lina", t["half_yes"]], ["wait", 0.4], ["face", "lina", "hero"], ["say", "lina", t["half_why"]], ["emote&", "hero", "heart", 1.8], ["emote&", "kid1", "heart", 1.8], ["wait", 1.2], ["fade", 0.0, 0.8],
	]
