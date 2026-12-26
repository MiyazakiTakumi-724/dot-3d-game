class_name StoryRecall
extends RefCounted
## 主人公が、胸の灯りの中に見る「自分の記憶」（2026-12-26 夜）。ユーザーの決定：
## ・主人公は、はじめから、灯りにある記憶を見ることができる（おもかげ灯し）。たまに自分の記憶を見て、なつかしんでいる。
## ・はじめに見えるのは、灯りをもらったあとの、はじまりの町での日々（十年後のはじめの場面 town_days と recall:1）。
## ・灯りを受け継ぐと、もとの自分の記憶は だんだん なくなっていく（2026-12-27 01:32）。だから十年後の主人公は、村の日々を思い出せない。
##   たき火で見ているうちに、もらう前の、わすれたはずの日が見えて、おどろく（recall:2）。
##   そのわけが分かるのは、StoryMina で こころ灯りに目覚めたとき。それまでは「どうして……？」のまま。
## 思い出の中身と言葉は【提案】。もらったあとの日は、灯りの瞳で見た日なので立体。もらう前の日は、はじまりと同じ、上から見た2Dのドット絵。
##
## たき火のそばで使う（G）と、recall:1〜5 を順に見る。地方のぬしを倒すと増える。どれも、あとの話につながっている：
## 1 毛布をなおすセナの「よく 生きてて くれた」→ 逃げた夜に ふたりが助かったわけ（_valley）／2 父の肩車。もらう前の日だと気づく／
## 3 父の「むかし、もらったからな」→ パンをぬすんだ少年（_dan）／4 母の「おやすみ、母さん」→ 灯りの中の昔の灯り守（_behind）。父と母も、受け継ぐと わすれることを話す／
## 5 はんぶんこの おだんご → 灯りは わけられない。だから、ほかの ものを わける。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const TONE := 0.32  ## 昔の日の色

const COUNT := 5
## 何体の地方のぬしを倒したら、その思い出が増えるか
const UNLOCK := [0, 1, 1, 2, 3]
## もらう前の日だと気づく思い出の番号
const NOTICE := 2
## さいごに見た思い出の番号を覚える run.flags のキー
const LAST := "recall_last"

const NAMES := {"kid1": "ミナ", "mina": "ミナ"}

const LINES := {
	# はじまりのおわり（十年後、町で思い出している。灯りをもらったあとの日々）
	"town_soup": "……食え。\nからだが、あったまる。",
	"town_mina": "……あったかいね。",
	"town_sword": "剣を 見るな。\n相手の 足を 見ろ。",
	"town_cheer": "がんばれー！",
	"town_half": "はい、おだんご。\nはんぶんこ！",
	"town_a": "胸の 灯りに 聞くと、\n昔の 日が 見える。",
	"town_b": "この 町へ 来てからの\n日は、ぜんぶ 見える。",
	"town_c": "でも、その まえの ことは\nもう、父さんの\n顔も 思い出せない。",
	"town_d": "灯り守は みんな そうなると、\n母が 言って いた。",
	"town_tell": "じゃあ、きょうも\n話して あげる。\nむかしの、村の こと！",
	# 1 毛布
	"quilt_sena": "……ふたりとも。\nよく、生きてて くれた。",
	"quilt_end": "ねた ふりを して、\n聞いて いた。",
	# 2 父の肩車（もらう前の日だと、気づく）
	"ride_dan": "ほら、どうだ。\n父さんの かたは、\n高いだろう。",
	"ride_mina": "いいなあ！\nつぎ、ミナの 番ね！",
	"ride_turn": "はは。\nじゅんばん、じゅんばん。",
	"ride_a": "……父さん？",
	"ride_b": "わすれた はずの 顔が、\nわらって いた。",
	"ride_c": "これは 灯りを\nもらう 前の 記憶……？\nどうして……？",
	# 3 父と薪
	"wood_next": "よし。つぎは、\nパンやの 家だ。",
	"wood_why": "……なんで くばるのか、\nって？",
	"wood_was": "むかし、もらったからな。",
	"wood_her": "母さんは、もう\nおぼえて ないけどな。",
	"wood_what": "なにを、って？\nはは。いつか\n話して やるよ。",
	"wood_end": "その 話は、とうとう\n聞けなかった。",
	# 4 母のおやすみ
	"night_say": "……おやすみ、母さん。",
	"night_seen": "あら、見てたの？",
	"night_here": "ここにね、\nおばあちゃんが\nいるのよ。",
	"night_gone": "灯りを わたして、\nすぐに いっちゃった。",
	"night_face": "顔は、もう\n思い出せないの。\nでも、おやすみは 言いたいの。",
	"night_end": "母が そう 言って いた\nことも、わすれて いた。",
	# 5 はんぶんこ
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

## 「もらう前の日も まざっている」と気づく思い出を、まだ見ていない（ぬしを1体倒したあと、たき火のそばで ひとりでに始まる）。
static func notice_due(flags: Dictionary, region: int) -> bool:
	return region >= UNLOCK[NOTICE - 1] and not flags.get(LightMemory.FLAG, false) and not flags.get(StoryScenes.seen_flag("recall:%d" % NOTICE), false)

## まだ見ていない思い出があるか。
static func fresh(flags: Dictionary, region: int) -> bool:
	return range(1, open_count(region) + 1).any(func(n): return not flags.get(StoryScenes.seen_flag("recall:%d" % n), false))

static func steps(id: String) -> Array:
	match int(id.get_slice(":", 1)):
		1: return _quilt()
		2: return _ride()
		3: return _wood()
		4: return _good_night()
	return _half()

static func _village(grade: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": "village", "angle": 0.0, "tone": TONE, "bgm": "lullaby", "air": "dusk", "cam": Vector2(14, 8.4), "actors": {"lantern": ["lantern", Vector2(14.5, 8.0)]}, "flat": {"grade": grade}}
	st["actors"].merge(actors, true)
	st.merge(o, true)
	return ["stage", st]

## はじまりの町の舞台（立体。灯りをもらったあとの日）。
static func _town(air: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": "hamlet", "air": air, "tone": 0.4, "cam": Vector2(8.3, 8.4), "angle": 0.1, "bgm": "lullaby", "actors": {"f": ["fire", Vector2(8.3, 7.8)]}}
	st["actors"].merge(actors, true)
	st.merge(o, true)
	return ["stage", st]

## 十年後、町で思い出している日々（StoryOpening のおわりで流す）：はじめての冬 → 剣のけいこ → はんぶんこ。
static func town_days() -> Array:
	var t := LINES
	return [
		_town("snow_night", {"sena": ["hunter", Vector2(10.4, 8.6), W], "hero": ["kid", Vector2(6.8, 8.9), E], "kid1": ["child", Vector2(7.7, 9.5), N]}, {"zoom": 1.6}),
		["title&", "はじめての 冬、はじまりの町で", 2.8], ["light", "f", 100], ["wait", 0.9], ["walk", "sena", Vector2(8.3, 9.0), 34.0], ["face", "sena", "hero"], ["pose", "sena", "reach"], ["spawn", "dish", "plate", Vector2(7.5, 8.9)], ["sfx", "chest", -12.0], ["say", "sena", t["town_soup"]], ["pose", "sena", ""], ["wait", 0.3], ["face", "kid1", "sena"], ["say", "kid1", t["town_mina"]], ["emote", "hero", "tear", 1.6],
		_town("dusk", {"sena": ["hunter", Vector2(9.8, 9.4), W], "hero": ["kid", Vector2(7.0, 9.4), E], "kid1": ["child", Vector2(11.6, 10.0), W]}, {"zoom": 1.6}),
		["title&", "五年後", 1.8], ["wait", 0.5], ["pose", "hero", "sword"], ["sfx", "enemy_swing", -8.0], ["walk", "hero", Vector2(8.6, 9.4), 90.0], ["pose", "hero", ""], ["pose", "sena", "raise"], ["sfx", "strike", -14.0], ["shake", 0.4], ["walk", "hero", Vector2(7.4, 9.4), 60.0], ["pose", "sena", ""], ["face", "hero", "sena"], ["say", "sena", t["town_sword"]], ["hop&", "kid1", 2], ["say", "kid1", t["town_cheer"]], ["hop", "hero"],
		_town("night", {"hero": ["hero", Vector2(7.2, 9.0), E], "mina": ["mina", Vector2(9.4, 9.0), W]}, {"zoom": 2.0}),
		["light", "f", 100], ["wait", 0.5], ["pose", "mina", "reach"], ["spawn", "dish", "plate", Vector2(8.3, 9.1)], ["say", "mina", t["town_half"]], ["pose", "mina", ""], ["emote&", "hero", "heart", 1.8], ["emote&", "mina", "note", 1.8], ["wait", 0.9],
		["ember", "hero", 0.9], ["say", "", t["town_a"]], ["say", "", t["town_b"]], ["say", "", t["town_c"]], ["say", "", t["town_d"]], ["ember", "hero", 0.0], ["emote", "hero", "dots", 1.4], ["say", "mina", t["town_tell"]], ["hop&", "mina"], ["emote&", "hero", "heart", 1.6], ["wait", 0.8], ["fade", 0.0, 0.9],
	]

## はじめての冬の夜、セナが毛布をなおす。
static func _quilt() -> Array:
	var t := LINES
	return [
		_town("snow_night", {"hero": ["kid", Vector2(7.4, 9.2), S, "down"], "kid1": ["child", Vector2(9.0, 9.4), S, "down"], "sena": ["hunter", Vector2(11.6, 10.2), W]}, {"zoom": 2.0}),
		["light", "f", 90], ["emote&", "kid1", "zzz", 2.4], ["wait", 0.9], ["walk", "sena", Vector2(9.8, 9.9), 26.0], ["face", "sena", "kid1"], ["pose", "sena", "kneel"], ["wait", 0.5], ["morph", "kid1", "bundle2"], ["sfx", "rest", -12.0], ["wait", 0.7],
		["walk", "sena", Vector2(8.2, 10.2), 26.0], ["face", "sena", "hero"], ["pose", "sena", "kneel"], ["wait", 0.5], ["morph", "hero", "bundle"], ["sfx", "rest", -12.0], ["wait", 0.8], ["emote", "sena", "dots", 1.8], ["say", "sena", t["quilt_sena"]], ["ember", "sena", 0.7], ["wait", 1.0], ["say", "", t["quilt_end"]], ["fade", 0.0, 0.8],
	]

## 父の肩車。父がいる、ということは、灯りをもらう前の日。昔の日も まざっていると気づく。
static func _ride() -> Array:
	var t := LINES
	return [
		_village("day", {"dan": ["dan", Vector2(9.4, 8.9), E], "hero": ["kid", Vector2(9.4, 9.0), E, "", 17.0], "kid1": ["child", Vector2(8, 9.6), E], "lina": ["lina", Vector2(16.6, 8.8), W]}),
		["walk&", "dan", Vector2(13, 8.9), 34.0], ["walk&", "hero", Vector2(13, 9.0), 34.0], ["walk", "kid1", Vector2(11.6, 9.6), 34.0], ["sync"], ["face", "dan", N], ["face", "hero", N], ["emote&", "hero", "note", 1.8], ["say", "dan", t["ride_dan"]],
		["face", "kid1", "dan"], ["hop&", "kid1", 2], ["say", "kid1", t["ride_mina"]], ["face", "dan", "kid1"], ["emote&", "lina", "note", 1.8], ["say", "dan", t["ride_turn"]], ["face", "dan", E], ["face", "hero", E], ["emote&", "hero", "heart", 1.8], ["wait", 0.9],
		["say", "", t["ride_a"]], ["say", "", t["ride_b"]], ["say", "", t["ride_c"]], ["wait", 0.4], ["fade", 0.0, 0.9],
	]

## 朝、父と薪をくばる。
static func _wood() -> Array:
	var t := LINES
	return [
		_village("eve3", {"dan": ["dan", Vector2(11.6, 7.4), W], "hero": ["kid", Vector2(12.6, 7.8), W], "w1": ["firewood", Vector2(10.2, 6.8)], "w0": ["firewood", Vector2(9.2, 6.9)]}),
		["wait", 0.6], ["say", "dan", t["wood_next"]], ["walk&", "dan", Vector2(18, 7), 46.0], ["walk", "hero", Vector2(16.8, 7.6), 46.0], ["sync"], ["face", "dan", E], ["pose", "dan", "reach"], ["spawn", "w2", "firewood", Vector2(19.2, 6.9)], ["sfx", "land", -10.0], ["wait", 0.5], ["pose", "dan", ""],
		["face", "hero", E], ["emote", "hero", "?", 1.4], ["face", "dan", W], ["say", "dan", t["wood_why"]], ["wait", 0.4], ["face", "dan", S], ["emote", "dan", "dots", 1.6], ["say", "dan", t["wood_was"]], ["face", "dan", W], ["say", "dan", t["wood_her"]], ["emote", "hero", "?", 1.2], ["face", "dan", W], ["hop&", "dan"], ["say", "dan", t["wood_what"]],
		["walk&", "dan", Vector2(14, 9.5), 46.0], ["walk&", "hero", Vector2(13, 9.6), 46.0], ["wait", 1.2], ["say", "", t["wood_end"]], ["fade", 0.0, 0.8],
	]

## 夜、母が自分の胸に おやすみを言う。
static func _good_night() -> Array:
	var t := LINES
	return [
		_village("night", {"lina": ["lina", Vector2(14.4, 9.5), S], "hero": ["kid", Vector2(10, 7), S]}, {"air": "night"}),
		["wait", 0.7], ["f_glow", "lina", 0.5], ["wait", 0.5], ["say", "lina", t["night_say"]], ["emote", "hero", "?", 1.2], ["walk", "hero", Vector2(13, 9.5), 40.0], ["face", "hero", "lina"], ["emote", "lina", "!"], ["face", "lina", "hero"], ["say", "lina", t["night_seen"]],
		["wait", 0.3], ["say", "lina", t["night_here"]], ["say", "lina", t["night_gone"]], ["emote", "hero", "?", 1.4], ["say", "lina", t["night_face"]], ["wait", 0.9], ["f_glow", "lina", 0.0], ["say", "", t["night_end"]], ["fade", 0.0, 0.8],
	]

## おだんごの はんぶんこ。
static func _half() -> Array:
	var t := LINES
	return [
		_village("day", {"lina": ["lina", Vector2(13, 8.2), S], "hero": ["kid", Vector2(11.9, 9.7), N], "kid1": ["child", Vector2(14.1, 9.7), N]}),
		["wait", 0.5], ["pose", "lina", "reach"], ["spawn", "dish", "plate", Vector2(13, 9.4)], ["sfx", "chest", -10.0], ["say", "lina", t["half_give"]], ["pose", "lina", ""], ["emote&", "hero", "note", 1.6], ["hop&", "kid1", 2], ["say", "kid1", t["half_mina"]], ["wait", 0.3],
		["face", "kid1", "lantern"], ["emote", "kid1", "dots", 1.2], ["face", "kid1", "lina"], ["say", "kid1", t["half_wish"]], ["emote", "lina", "dots", 1.4], ["say", "lina", t["half_yes"]], ["wait", 0.4], ["face", "lina", "hero"], ["say", "lina", t["half_why"]], ["emote&", "hero", "heart", 1.8], ["emote&", "kid1", "heart", 1.8], ["wait", 1.2], ["fade", 0.0, 0.8],
	]
