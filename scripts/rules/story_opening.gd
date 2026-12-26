class_name StoryOpening
extends RefCounted
## はじまりの場面（2026-12-26 作り直し。ユーザーの決定：灯りを受け継ぐまでは、上から見た2Dのドット絵。十年前の一夜から始まり、
## 主人公は はじまりの町で大きくなった）。言葉と動きは【提案】。
## 筋：昼、伯父のガルドとかくれんぼ →「見えない ときは、うらへ まわれ」と対のお守り → 夜、四つの流れ星（塔の目の光が四つの地方へ落ちた）
## → 夕ぐれ、火をつぐ番 → 黒い王が村を焼く → 灯りを受け継ぐと絵が立体になり、自分で向きを変えて、うらのミナを見つける
## → ミナが魔物を引きつけて走る → 十年後、胸の灯りに引かれて谷の入口でたおれる。
## 2D の絵では、家のうらにいる人は見えない（うらへまわっても、絵には写らない）。それが、立体になって初めて見える。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const FIRE := StoryScenes.FIRE

## 家のうら。昼はガルドが、次の日はミナが、ここにかくれる
const HIDE := Vector2(4.3, 2)
## 言い伝えの合言葉。ガルドが教え、セナが受け継ぎ、闇の王になったガルドも、これだけは忘れない
const LESSON := "見えない ときは、\nうらへ まわれ。"

const NAMES := {"garde": "伯父 ガルド", "kid1": "ミナ"}

const LINES := {
	"count": "……はち。きゅう。じゅう！",
	"mina_left": "あと ひとり！\nガルドおじさん、どこかなあ。",
	"mina_none": "いないねえ……。",
	"garde_found": "ははは、見つかったか！\nそう、うらに いるんだ。",
	"garde_quiz": "おぼえておけよ。\n見えない ときは？",
	"mina_quiz": "うらへ まわれ！",
	"sena_go": "ガルド、日が くれる。\nそろそろ 行くぞ。",
	"garde_charm": "ほら、対の お守りだ。\nひとつは おまえが、\nひとつは 伯父さんが 持っていく。",
	"garde_fire": "リナ、火を たのむ。\n塔を 見て、あしたには もどる。",
	"mina_bye": "おみやげ、わすれないでね！",
	"mina_star": "あっ、ながれぼし！",
	"mina_four": "ひとつ、ふたつ……\nよっつも！",
	"mina_wish": "わたしはね、\nあしたも かくれんぼ できますように、\nって おねがいした！",
	"lina_turn": "さ、きょうは あなたの 番。\n火を ついで ちょうだい。",
	"lina_worry": "……兄さん、おそいね。",
	"mina_play": "ねえ、かくれんぼ しよ！\nわたしが かくれるね！",
	"dan_who": "……ガルド？\nいや、ちがう。\nみんな、にげろ！",
	"dan_stop": "ここは 通さん！",
	"lina_last": "生きて。あなたの 目で、\n本当の姿を 見てあげて。",
	"mina_found": "……あーあ。\n見つかっちゃった。",
	"mina_oni": "つぎは、わたしが おに。\n十 かぞえるまで、\n出てきちゃ だめだよ。",
	"mina_run": "おにさん、こっちだよー！",
	"count_1": "いーち。\nにーい。\nさーん……。",
	"count_2": "……きゅう。\nじゅう。",
	"sena_hey": "おい！\nしっかりしろ！",
	"sena_again": "……また、ここか。\n十年前と おんなじ 所だ。",
}

static func _village(grade: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": "village", "angle": 0.0, "actors": {"lantern": ["lantern", Vector2(9.5, 8.0)]}, "flat": {"grade": grade}}
	st["actors"].merge(actors, true)
	st.merge(o, true)
	return ["stage", st]

## 舞台ごとに分けた形（画面の確認で --scene=prologue:3 のように1つだけ見られる）
static func parts() -> Array:
	return [_day(), _night(), _evening() + _burning() + _inherit(), _ten_years()]

static func steps(part := 0) -> Array:
	if part > 0:
		return parts()[part - 1]
	var out := []
	for p in parts():
		out.append_array(p)
	return out

## 昼：かくれんぼ。はじめの1手から、遊ぶ人が歩いてさがす。
static func _day() -> Array:
	var t := LINES
	var walk := "%s %s %s %s：歩く" % [KeyBinds.label("move_up"), KeyBinds.label("move_left"), KeyBinds.label("move_down"), KeyBinds.label("move_right")]
	return [
		_village("day", {
			"hero": ["kid", Vector2(10, 10), S], "kid1": ["child", Vector2(12, 10), W], "garde": ["garde", HIDE, S],
			"lina": ["lina", Vector2(9, 7), S], "dan": ["dan", Vector2(14, 7), S], "granny": ["granny", Vector2(3, 8), E], "man": ["smith", Vector2(15, 9), W],
		}, {"bgm": "town", "air": "dusk", "cam": Vector2(9, 7.5), "dark": true}),
		["say", "", t["count"]], ["title&", "灯りの村", 2.6], ["fade", 1.0, 0.5], ["emote", "hero", "?", 0.9], ["hop&", "kid1"], ["say", "kid1", t["mina_left"]],
		["go", Vector2(5, 7), walk, {"range": 14.0, "sec": 25.0}],
		["cam&", Vector2(7, 5.5), 1.2], ["walk", "kid1", Vector2(7, 7), 72.0], ["face", "hero", N], ["wait", 0.3], ["face", "hero", W], ["wait", 0.3], ["face", "hero", N], ["emote", "hero", "?", 0.9], ["say", "kid1", t["mina_none"]],
		["emote&", "garde", "note", 1.6], ["wait", 0.5], ["say", "garde", LESSON], ["emote", "hero", "!", 0.9],
		["go", HIDE + E * 1.3, "家の うらへ まわろう", {"range": 12.0, "sec": 25.0}],
		["face", "hero", W], ["emote&", "hero", "!"], ["emote", "garde", "!"], ["say", "garde", t["garde_found"]],
		# 出てきて、合言葉とお守り
		["cam&", Vector2(9, 7.5), 1.6], ["walk&", "hero", Vector2(8, 6), 76.0], ["wait", 0.35], ["walk", "garde", Vector2(8, 5), 76.0], ["walk&", "hero", Vector2(6, 9), 76.0], ["walk", "garde", Vector2(8, 9), 76.0], ["walk", "kid1", Vector2(6, 8), 72.0],
		["face", "kid1", E], ["face", "hero", E], ["face", "garde", S], ["pose", "garde", "cover"], ["wait", 0.4], ["say", "garde", t["garde_quiz"]], ["pose", "garde", ""], ["face", "garde", W], ["hop&", "hero"], ["hop&", "kid1", 2], ["say", "kid1", t["mina_quiz"]], ["hop", "garde"],
		["spawn", "sena", "hunter", Vector2(9, 15), N], ["walk", "sena", Vector2(9, 11), 70.0], ["say", "sena", t["sena_go"]],
		["face", "garde", S], ["wait", 0.3], ["walk", "garde", Vector2(7, 9), 40.0], ["pose", "hero", "raise"], ["sfx", "chest"], ["emote&", "hero", "light", 1.6], ["say", "garde", t["garde_charm"]],
		["pose", "hero", ""], ["walk&", "lina", Vector2(8, 8), 50.0], ["face", "garde", N], ["say", "garde", t["garde_fire"]], ["emote", "lina", "dots", 1.2],
		["walk&", "sena", Vector2(9, 15), 56.0], ["walk&", "garde", Vector2(9, 15), 60.0], ["face", "hero", S], ["face", "kid1", S], ["wait", 0.6], ["hop&", "kid1", 2], ["say", "kid1", t["mina_bye"]], ["wait", 0.5], ["fade", 0.0, 0.7],
	]

## 夜：四つの流れ星。塔の目がひらき、光が四つの地方へ落ちた夜だと、あとで分かる。
static func _night() -> Array:
	var t := LINES
	var top := Vector2(160, 14)
	return [
		_village("night", {
			"hero": ["kid", Vector2(9, 2), N, "kneel"], "kid1": ["child", Vector2(11, 2), N, "kneel"], "lina": ["lina", Vector2(10, 7), S],
		}, {"bgm": "lullaby", "air": "night", "cam": Vector2(9.5, 3.4)}),
		["wait", 0.9], ["f_star", top, Vector2(-14, 74), 1.2], ["emote&", "hero", "!"], ["pose", "kid1", ""], ["hop&", "kid1"], ["say", "kid1", t["mina_star"]],
		["pose", "hero", ""], ["f_star&", top, Vector2(334, 66), 1.2], ["wait", 0.35], ["f_star&", top, Vector2(214, 196), 1.3], ["wait", 0.35], ["f_star", top, Vector2(110, -20), 0.6], ["wait", 0.5],
		["say", "kid1", t["mina_four"]], ["face", "kid1", W], ["face", "hero", E], ["hop&", "kid1"], ["say", "kid1", t["mina_wish"]], ["emote&", "hero", "heart", 1.6],
		["bgm", ""], ["sfx", "quake", -16.0], ["shake", 0.8], ["face", "lina", N], ["emote", "lina", "dots", 1.8], ["fade", 0.0, 0.8],
	]

## 次の夕ぐれ：火をつぐ番。母はだまって塔を見上げる。
static func _evening() -> Array:
	var t := LINES
	return [
		_village("dusk", {
			"hero": ["kid", Vector2(5, 9), E], "lina": ["lina", Vector2(8, 8), W], "kid1": ["child", Vector2(17, 7), W],
			"dan": ["dan", Vector2(14, 7), S], "granny": ["granny", Vector2(3, 7), S], "man": ["smith", Vector2(11, 12), N],
		}, {"bgm": "lullaby", "air": "dusk", "cam": Vector2(9, 7.5)}),
		["wait", 0.5], ["say", "lina", t["lina_turn"]], ["go", Vector2(9.5, 9.4), "火の そばへ", {"range": 12.0, "sec": 25.0}],
		["walk&", "lina", Vector2(8, 9), 40.0], ["face", "hero", N], ["wait", 0.3], ["pose", "hero", "raise"], ["f_glow", "lantern", 1.0], ["sfx", "seal"], ["grains", "lantern", GOLD, 30], ["wait", 0.7], ["pose", "hero", ""], ["f_glow", "lantern", 0.0],
		["face", "lina", E], ["emote&", "lina", "note", 2.0], ["say", "lina", StoryScenes.SONG[0]], ["face", "lina", N], ["emote", "lina", "dots", 1.6], ["face", "hero", W], ["say", "lina", t["lina_worry"]],
		# ミナが、家のうらに かくれる。絵には写らない
		["walk", "kid1", Vector2(11, 9), 90.0], ["face", "hero", E], ["hop", "kid1", 2], ["say", "kid1", t["mina_play"]],
		["cam&", Vector2(7.5, 5.5), 1.6], ["walk", "kid1", Vector2(10.5, 6), 110.0], ["walk", "kid1", Vector2(8, 5), 110.0], ["walk", "kid1", Vector2(8, 2), 110.0], ["walk", "kid1", HIDE, 110.0], ["face", "kid1", S],
		["face", "hero", S], ["emote", "hero", "dots", 1.0],
	]

## 黒い王が来る。
static func _burning() -> Array:
	var t := LINES
	return [
		["bgm", ""], ["sfx", "howl", -8.0], ["shake", 1.5], ["f_grade", "omen", 0.8], ["emote&", "hero", "!"], ["emote&", "lina", "!"], ["emote&", "man", "!"], ["wait", 0.7],
		["cam&", Vector2(9, 9.5), 1.0], ["spawn", "king", "king", Vector2(9.5, 15.5), N], ["walk", "king", Vector2(9.5, 13), 26.0], ["walk&", "man", Vector2(16, 9), 80.0], ["face", "dan", S], ["emote", "dan", "!"], ["say", "dan", t["dan_who"]],
		["bgm", "last"], ["shake", 2.0], ["f_grade", "burn", 0.5],
		["spawn", "f1", "fire", Vector2(3, 9)], ["spawn", "f2", "fire", Vector2(13, 6)], ["spawn", "f3", "fire", Vector2(16, 6)], ["spawn", "f4", "fire", Vector2(15, 12)], ["sfx", "fire"],
		["spawn", "w1", "wolf", Vector2(7, 15), N], ["spawn", "w2", "wolf", Vector2(12, 15), N], ["spawn", "k1", "knight", Vector2(5, 15), N],
		["walk&", "granny", Vector2(-1, 8), 64.0], ["walk&", "man", Vector2(20, 9), 80.0], ["walk&", "w1", Vector2(6, 11), 74.0], ["walk&", "w2", Vector2(13, 11), 74.0], ["walk&", "k1", Vector2(4, 12), 50.0],
		["walk&", "king", Vector2(10.4, 12), 26.0], ["walk", "dan", Vector2(9, 10), 96.0], ["face", "dan", S], ["pose", "dan", "raise"], ["say", "dan", t["dan_stop"]],
		["hide", "granny"], ["hide", "man"], ["walk", "king", Vector2(10.4, 11.3), 20.0], ["pose", "king", "sword"], ["wait", 0.35],
		["sfx", "enemy_swing"], ["flash", 0.12], ["wait", 0.12], ["flash", 0.12], ["pose", "king", ""], ["pose", "dan", "down"], ["shake", 3.0], ["emote", "hero", "!"], ["wait", 0.4],
		["sfx", "strike"], ["morph", "lantern", "lantern_off"], ["shake", 2.0], ["wait", 0.7],
	]

## 灯りを受け継ぐ：平らな絵が立体に変わり、うらのミナが見える。
static func _inherit() -> Array:
	var t := LINES
	var turn := "見えない ときは、うらへ まわれ　（%s・%s か 右ドラッグ）" % [KeyBinds.label("cam_left"), KeyBinds.label("cam_right")]
	return [
		["bgm", "lullaby_sad"], ["cam&", Vector2(8, 7.5), 0.9], ["walk&", "hero", Vector2(6, 7), 70.0], ["walk", "lina", Vector2(8, 7), 70.0], ["face", "lina", W], ["face", "hero", E], ["wait", 0.3], ["pose", "lina", "kneel"], ["wait", 0.4],
		["f_glow", "lina", 1.0], ["wait", 0.6], ["f_orb", "lina", "hero", 1.3], ["f_glow", "lina", 0.0], ["f_glow", "hero", 1.0], ["say", "lina", t["lina_last"]],
		["pose", "lina", ""], ["face", "lina", S], ["pose", "lina", "raise"], ["walk&", "king", Vector2(10.4, 9.8), 14.0],
		["air", "burn"], ["light", "hero", 120], ["flash", 0.12], ["wait", 0.35], ["sfx", "flash"], ["f_glow", "hero", 0.0], ["f_rise", "hero", 3.0], ["wait", 0.4],
		["face", "king", "lina"], ["shiver", "king", 2.0], ["emote", "hero", "!"],  # 王の剣が、とまる（ガルドがあらがっている）
		["look", PI * 0.86, turn, {"tol": 0.5, "sec": 14.0, "light": "hero"}],
		["emote", "kid1", "!"], ["follow", "hero"], ["walk", "hero", Vector2(7.2, 2), 84.0], ["walk", "hero", Vector2(5.5, 2), 60.0], ["face", "kid1", "hero"], ["zoom&", 2.0, 0.9], ["cam", Vector2(4.8, 2.4), 0.9],
		["face", "hero", Vector2(-0.94, -0.72)], ["face", "kid1", Vector2(0.26, -0.72)], ["say", "kid1", t["mina_found"]], ["face", "kid1", S], ["emote", "kid1", "dots", 1.4], ["face", "kid1", Vector2(0.26, -0.72)], ["say", "kid1", t["mina_oni"]], ["hop", "kid1"], ["emote", "kid1", "note", 1.0],
		# 正面へ戻ると、うらの主人公は見えない。だから魔物にも見つからない
		["zoom&", 1.0, 0.8], ["light", "hero", 0], ["walk&", "kid1", Vector2(8, 2.4), 100.0], ["cam&", Vector2(9.5, 7), 1.8], ["turn_to", 0.2, 1.8], ["walk", "kid1", Vector2(8, 5), 100.0], ["walk", "kid1", Vector2(11, 7), 100.0], ["face", "kid1", S], ["hop&", "kid1", 2], ["say", "kid1", t["mina_run"]],
		["emote&", "w1", "!"], ["emote&", "w2", "!"], ["emote&", "k1", "!"],
		["walk&", "kid1", Vector2(18, 7.4), 104.0], ["wait", 0.4], ["walk&", "w2", Vector2(17, 8), 92.0], ["walk&", "w1", Vector2(18, 7.6), 92.0], ["walk&", "k1", Vector2(16, 8.6), 70.0], ["wait", 1.3],
		# 王は、家のうらに だれがいるか知っている。教えたのは自分だから
		["face", "king", HIDE], ["emote", "king", "dots", 1.6], ["wait", 0.5], ["face", "king", E], ["walk&", "king", Vector2(16, 9), 22.0], ["wait", 0.7], ["fade", 0.0, 1.0],
		["bgm", ""], ["say", "", t["count_1"]], ["sfx", "strike", -14.0], ["wait", 1.2], ["say", "", t["count_2"]], ["wait", 0.5], ["say", "", Story.PROLOGUE[0]],
	]

## 十年後：大きくなった主人公が、胸の灯りに引かれて谷の入口まで歩き、たおれる。見つけるのは、あの日と同じセナ。
static func _ten_years() -> Array:
	var t := LINES
	return [
		["title", "――そして、十年――", 2.8],
		["stage", {"set": "mist", "cam": Vector2(5, 5.5), "angle": -0.2, "bgm": "mist", "actors": {"hero": ["hero", Vector2(1.5, 5.5), E]}}],
		["follow", "hero"], ["light", "hero", 40], ["walk&", "hero", Vector2(8, 5.5), 24.0], ["wait", 1.1], ["sfx", "seal", -10.0], ["light", "hero", 74], ["wait", 0.9], ["light", "hero", 40], ["wait", 0.7], ["sfx", "seal", -8.0], ["light", "hero", 86], ["sync"],
		["emote", "hero", "dots", 1.0], ["light", "hero", 34], ["pose", "hero", "kneel"], ["wait", 0.5], ["pose", "hero", "down"], ["sfx", "land", -8.0], ["wait", 0.7],
		["spawn", "sena", "hunter", Vector2(1, 6), E], ["walk", "sena", "hero", 96.0], ["pose", "sena", "kneel"], ["say", "sena", t["sena_hey"]],
		["pose", "sena", ""], ["face", "sena", E], ["emote", "sena", "dots", 1.4], ["say", "sena", t["sena_again"]], ["fade", 0.0, 0.9],
	]
