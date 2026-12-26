class_name StoryOpening
extends RefCounted
## はじまりの場面（2026-12-26 作り直し。ユーザーの決定：灯りを受け継ぐまでは、上から見た2Dのドット絵。十年前の一夜から始まり、
## 主人公は はじまりの町で大きくなった）。言葉と動きは【提案】。
## 筋：昼、伯父のガルドとかくれんぼ →「見えない ときは、うらへ まわれ」と対のお守り → 夜、四つの流れ星（塔の目の光が四つの地方へ落ちた）
## → 夕ぐれ、火をつぐ番（灯りを受け継ぐ村のしきたり）→ 黒い王が村を焼き、父がたおれる → 母の別れの言葉と灯り → 絵が立体になる
## → 自分で向きを変えて、家のうらの裏口を見つけて逃げる。ミナは魔物を引きつけて走る → 十年後、胸の灯りに引かれて谷の入口でたおれる。
## 2026-12-26（夕方）ユーザーの感想で直した：父がたおれたときの、主人公と村の人の反応・灯りをわたす前の母の言葉・村のしきたりの説明。
## 二回目のかくれんぼ（ミナを見つける）はなくして、裏口をさがして逃げる形にした（ユーザーの決定）。
## 2D の絵では、家のうらは見えない。立体になって、向きを変えて初めて、裏口が見える。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const FIRE := StoryScenes.FIRE

## 家のうら。昼は、ガルドがここにかくれる（伯父さんの ひみつの 場所）
const HIDE := Vector2(4.3, 2)
## ガルドが こどもの ころに 作った、村の裏口（家のうらの、木の切れ目）
const GATE := Vector2(6, 1.0)
## 言い伝えの合言葉。ガルドが教え、セナが受け継ぎ、闇の王になったガルドも、これだけは忘れない
const LESSON := "見えない ときは、\nうらへ まわれ。"
## いちばん はじめの、黒い画面の言葉（灯りの村が どんな村か）
const LEGEND := "空の 塔に、\n大きな 目が ねむっている。\n\nその目を ねむらせる 火を、\n親から 子へ 受け継ぐ\n小さな 村が あった。"

const NAMES := {"garde": "伯父 ガルド", "kid1": "ミナ", "granny": "村の おばあさん", "man": "村の 若者"}

const LINES := {
	"count": "……はち。きゅう。じゅう！",
	"mina_left": "あと ひとり！\nガルドおじさん、どこかなあ。",
	"mina_none": "いないねえ……。",
	"garde_found": "ははは、見つかったか！\nここは 伯父さんの、\nひみつの 場所なんだ。",
	"garde_quiz": "おぼえておけよ。\n見えない ときは？",
	"mina_quiz": "うらへ まわれ！",
	"sena_go": "ガルド、日が くれる。\nそろそろ 行くぞ。",
	"garde_charm": "ほら、対の お守りだ。\nひとつは おまえが、\nひとつは 伯父さんが 持っていく。",
	"garde_fire": "リナ、火を たのむ。\n塔を 見て、あしたには もどる。",
	"mina_bye": "おみやげ、わすれないでね！",
	"mina_star": "あっ、ながれぼし！",
	"mina_four": "ひとつ、ふたつ……\nよっつも！",
	"mina_wish": "わたしはね、\nあしたも いっしょに\nあそべますように、って！",
	# 火をつぐ番：村のしきたり
	"lina_turn": "さ、きょうは あなたの 番。\n火を ついで ちょうだい。",
	"granny_fire": "おお、じょうずだ。\nこれで こんやも、\n塔の 目は ねむって いるよ。",
	"lina_fire": "むかしから 村の みんなで、\nこの火を 守って きたの。\n目を さまさせない ように。",
	"lina_chest": "そしてね。灯り守の 胸には、\nもうひとつ、\n小さな 灯りが あるの。",
	"lina_heir": "おばあちゃんから、わたしへ。\nいつか、わたしから\nあなたへ わたすのよ。",
	"lina_eye": "受け継ぐとね、\n見えない ものが\n見えるように なるの。",
	"mina_envy": "いいなあ！\nミナも ほしい！",
	"dan_later": "はは、まだ 先の 話だ。\nおまえが、父さんより\n大きく なったらな。",
	"lina_worry": "……兄さん、おそいね。",
	# 黒い王が来る
	"granny_eye": "と、塔の 目が……\nひらいて おる！",
	"dan_who": "……ガルド？\nいや、ちがう。\nみんな、にげろ！",
	"man_gate": "だめだ、門が！\nかこまれてる！",
	"dan_ask": "リナ、その子を たのむ。",
	"lina_wait": "ダン、まって！",
	"dan_stop": "ここは 通さん！",
	"lina_dan": "ダン！！",
	"mina_dan": "おじさん！！",
	"man_dan": "そんな……\nダンさんが……！",
	"dan_last": "……泣くな。\n大きく、なれよ。\n父さん、より……。",
	"granny_dark": "ああ、灯りが……\n村の 灯りが……！",
	"lina_come": "……おいで。\nこっちへ、はやく！",
	# 母の別れの言葉
	"lina_listen": "こわいね。かなしいね。\n……でも、よく 聞いて。",
	"lina_left": "村の 火は、消えて しまった。\n残った 灯りは、\nもう ここだけ。",
	"lina_early": "いつか わたすって、\n言ったでしょう。\n……すこし、早く なっちゃった。",
	"lina_warm": "ね、あったかいでしょう。\nお母さんは これから、\nずっと そこに いるからね。",
	"lina_wish": "……もっと、\nいっしょに いたかったな。",
	"lina_last": "生きて。あなたの 目で、\n本当の姿を 見てあげて。",
	"lina_gate": "うらぐちを さがして！\n兄さんが 作った ひみつの\nうらぐちが、どこかに ある。",
	# 裏口
	"mina_gate": "あった！\nおじさんの、うらぐち！",
	"mina_first": "……さき、行って。\nわたし、足 はやいもん。",
	"mina_tomorrow": "あした、\nまた いっしょに あそぼうね。",
	"mina_run": "こっちだよーっ！",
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
		["title", LEGEND, 5.6], ["say", "", t["count"]], ["title&", "灯りの村", 2.6], ["fade", 1.0, 0.5], ["emote", "hero", "?", 0.9], ["hop&", "kid1"], ["say", "kid1", t["mina_left"]],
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

## 次の夕ぐれ：火をつぐ番。灯りを受け継ぐ村のしきたりを、母と村の人の言葉で見せる。
static func _evening() -> Array:
	var t := LINES
	return [
		_village("dusk", {
			"hero": ["kid", Vector2(5, 9), E], "lina": ["lina", Vector2(8, 8), W], "kid1": ["child", Vector2(11.5, 10), W],
			"dan": ["dan", Vector2(14, 7), S], "granny": ["granny", Vector2(11.4, 8.2), W], "man": ["smith", Vector2(13, 12), N],
		}, {"set": "village_back", "bgm": "lullaby", "air": "dusk", "cam": Vector2(9, 7.5)}),
		["wait", 0.5], ["say", "lina", t["lina_turn"]], ["go", Vector2(9.5, 9.4), "火の そばへ", {"range": 12.0, "sec": 25.0}],
		["walk&", "lina", Vector2(8, 9), 40.0], ["face", "hero", N], ["wait", 0.3], ["pose", "hero", "raise"], ["f_glow", "lantern", 1.0], ["sfx", "seal"], ["grains", "lantern", GOLD, 30], ["wait", 0.7], ["pose", "hero", ""],
		["hop&", "kid1", 2], ["emote&", "granny", "heart", 1.6], ["say", "granny", t["granny_fire"]], ["face", "lina", N], ["say", "lina", t["lina_fire"]], ["f_glow", "lantern", 0.0],
		["face", "lina", E], ["face", "hero", W], ["f_glow", "lina", 0.8], ["say", "lina", t["lina_chest"]], ["emote", "hero", "!", 0.9], ["say", "lina", t["lina_heir"]], ["say", "lina", t["lina_eye"]], ["f_glow", "lina", 0.0],
		["hop&", "kid1", 2], ["say", "kid1", t["mina_envy"]], ["walk", "dan", Vector2(10.6, 9.2), 66.0], ["face", "dan", W], ["face", "hero", E], ["pose", "dan", "reach"], ["emote&", "hero", "heart", 1.6], ["say", "dan", t["dan_later"]], ["pose", "dan", ""],
		["face", "hero", W], ["emote&", "lina", "note", 2.0], ["say", "lina", StoryScenes.SONG[0]], ["face", "lina", N], ["emote", "lina", "dots", 1.6], ["say", "lina", t["lina_worry"]],
	]

## 黒い王が来る。父がたおれ、村の火が消える。
static func _burning() -> Array:
	var t := LINES
	return [
		["bgm", ""], ["sfx", "howl", -8.0], ["shake", 1.5], ["f_grade", "omen", 0.8], ["emote&", "hero", "!"], ["emote&", "lina", "!"], ["emote&", "man", "!"], ["emote&", "kid1", "!"], ["emote&", "dan", "!"], ["wait", 0.7], ["face", "granny", N], ["shiver", "granny", 2.0], ["say", "granny", t["granny_eye"]],
		["cam&", Vector2(9, 9.5), 1.0], ["spawn", "king", "king", Vector2(9.5, 15.5), N], ["walk&", "man", Vector2(13, 9.6), 80.0], ["walk", "king", Vector2(9.5, 13), 26.0], ["face", "dan", S], ["emote", "dan", "!"], ["say", "dan", t["dan_who"]],
		["bgm", "last"], ["shake", 2.0], ["f_grade", "burn", 0.5],
		["spawn", "f1", "fire", Vector2(3, 9)], ["spawn", "f2", "fire", Vector2(13, 6)], ["spawn", "f3", "fire", Vector2(16, 6)], ["spawn", "f4", "fire", Vector2(15, 12)], ["sfx", "fire"],
		["spawn", "w1", "wolf", Vector2(7, 15), N], ["spawn", "w2", "wolf", Vector2(12, 15), N], ["spawn", "k1", "knight", Vector2(5, 15), N],
		["walk&", "w1", Vector2(6, 11.6), 74.0], ["walk&", "w2", Vector2(13.4, 12), 74.0], ["walk&", "k1", Vector2(4, 12), 50.0], ["face", "man", S], ["shiver", "man", 1.6], ["hop&", "man"], ["say", "man", t["man_gate"]],
		["walk&", "lina", Vector2(7.4, 8), 70.0], ["walk&", "hero", Vector2(8.4, 8), 70.0], ["walk&", "kid1", Vector2(6.4, 8.2), 90.0], ["face", "dan", W], ["say", "dan", t["dan_ask"]], ["say", "lina", t["lina_wait"]],
		["walk&", "king", Vector2(11, 12.4), 26.0], ["walk", "dan", Vector2(9.4, 10.2), 96.0], ["face", "dan", S], ["pose", "dan", "raise"], ["say", "dan", t["dan_stop"]],
		["walk", "king", Vector2(10.6, 11.4), 20.0], ["face", "king", "dan"], ["pose", "king", "sword"], ["wait", 0.35],
		["bgm", ""], ["sfx", "enemy_swing"], ["flash", 0.12], ["wait", 0.12], ["flash", 0.12], ["pose", "king", ""], ["shake", 3.0], ["shiver", "dan", 0.5], ["walk&", "king", Vector2(11.4, 11.6), 14.0], ["wait", 0.5], ["pose", "dan", "down"], ["sfx", "land", -4.0],
		# みんなが、息をのむ。母が さけび、子は 父へ かけよる
		["emote&", "hero", "!"], ["emote&", "lina", "!"], ["emote&", "kid1", "!"], ["emote&", "man", "!"], ["emote&", "granny", "!"], ["wait", 1.1], ["say", "lina", t["lina_dan"]], ["say", "kid1", t["mina_dan"]], ["shiver", "kid1", 2.0], ["emote&", "kid1", "tear", 2.0],
		["bgm", "lullaby_sad"], ["cam&", Vector2(9, 8.8), 0.8], ["walk", "hero", Vector2(8.6, 9.8), 120.0], ["face", "hero", E], ["pose", "hero", "kneel"], ["emote", "hero", "tear", 1.4], ["say", "dan", t["dan_last"]], ["shiver", "hero", 1.8], ["wait", 0.9],
		["emote", "dan", "dots", 1.2], ["pose", "hero", "reach"], ["shiver", "dan", 0.8], ["wait", 0.9], ["pose", "hero", "kneel"], ["emote&", "hero", "tear", 2.2], ["shiver", "man", 1.6], ["say", "man", t["man_dan"]],
		# 村の火が消える
		["face", "king", N], ["pose", "king", "sword"], ["wait", 0.3], ["sfx", "strike"], ["flash", 0.12], ["morph", "lantern", "lantern_off"], ["pose", "king", ""], ["shake", 2.0], ["pose", "granny", "kneel"], ["emote&", "granny", "tear", 2.0], ["say", "granny", t["granny_dark"]],
		["walk&", "granny", Vector2(20, 8), 64.0], ["walk&", "man", Vector2(20, 9), 84.0], ["walk&", "w2", Vector2(18, 10), 70.0],
		["face", "king", "hero"], ["pose", "king", "sword"], ["shiver", "king", 5.0], ["emote", "king", "dots", 1.0],  # 振り上げた剣が、とまる（ガルドがあらがっている）
		["walk", "lina", Vector2(8, 9), 110.0], ["face", "lina", "hero"], ["say", "lina", t["lina_come"]], ["pose", "hero", ""], ["walk&", "kid1", Vector2(5.4, 7.2), 84.0], ["walk&", "hero", Vector2(6.4, 7), 84.0], ["walk", "lina", Vector2(7.6, 7), 84.0], ["hide", "granny"], ["hide", "man"],
	]

## 灯りを受け継ぐ：母の別れの言葉のあと、平らな絵が立体に変わる。向きを変えて、家のうらの裏口を見つけ、自分で歩いて逃げる。
static func _inherit() -> Array:
	var t := LINES
	var turn := "見えない ときは、うらへ まわれ　（%s・%s か 右ドラッグ）" % [KeyBinds.label("cam_left"), KeyBinds.label("cam_right")]
	return [
		["cam&", Vector2(8, 7.5), 0.9], ["pose", "king", ""], ["face", "lina", W], ["face", "hero", E], ["face", "kid1", E], ["emote", "hero", "tear", 1.4], ["pose", "lina", "kneel"], ["say", "lina", t["lina_listen"]],
		["f_glow", "lina", 1.0], ["say", "lina", t["lina_left"]], ["say", "lina", t["lina_early"]], ["wait", 0.3], ["f_orb", "lina", "hero", 1.6], ["sfx", "seal"], ["f_glow", "lina", 0.0], ["f_glow", "hero", 1.0], ["wait", 0.3], ["say", "lina", t["lina_warm"]],
		["walk", "hero", Vector2(6.9, 7), 30.0], ["face", "hero", E], ["emote&", "hero", "tear", 2.4], ["emote&", "lina", "heart", 2.4], ["wait", 1.4], ["say", "lina", t["lina_wish"]], ["say", "lina", t["lina_last"]],
		["walk&", "king", Vector2(10.4, 9.8), 14.0], ["sfx", "stomp", -6.0], ["pose", "lina", ""], ["face", "lina", S], ["pose", "lina", "raise"], ["say", "lina", t["lina_gate"]],
		["spawn", "gate", "backgate", GATE, S],
		["air", "burn"], ["light", "hero", 120], ["flash", 0.12], ["wait", 0.35], ["sfx", "flash"], ["f_glow", "hero", 0.0], ["f_rise", "hero", 3.0], ["wait", 0.4],
		["face", "king", "lina"], ["shiver", "king", 2.0], ["emote", "hero", "!"],
		# うらへ まわると、裏口が見える
		["look", PI * 0.86, turn, {"tol": 0.5, "sec": 14.0, "light": "hero"}],
		["light", "gate", 60], ["sfx", "emote_up"], ["emote&", "hero", "!"], ["hop&", "kid1"], ["zoom&", 2.0, 0.9], ["cam", GATE + S * 0.7, 0.9], ["say", "kid1", t["mina_gate"]], ["zoom&", 1.0, 0.6], ["cam", "hero", 0.6],
		["walk&", "kid1", Vector2(7.2, 2.2), 70.0], ["go", GATE + S * 1.0, "うらぐちへ", {"range": 13.0, "sec": 22.0}], ["face", "hero", N], ["sync"], ["pose", "hero", "reach"], ["wait", 0.4], ["sfx", "door"], ["morph", "gate", "backgate_open"], ["pose", "hero", ""], ["wait", 0.4],
		["sfx", "howl", -4.0], ["emote&", "kid1", "!"], ["emote", "hero", "!"], ["zoom&", 2.0, 0.9], ["cam", Vector2(6.6, 2.4), 0.9], ["face", "kid1", S], ["emote", "kid1", "dots", 1.4], ["face", "kid1", "hero"], ["face", "hero", "kid1"], ["say", "kid1", t["mina_first"]], ["say", "kid1", t["mina_tomorrow"]], ["hop", "kid1"], ["emote&", "hero", "!", 1.0],
		# 正面へ戻ると、うらの主人公は見えない。だから魔物にも見つからない
		["zoom&", 1.0, 0.8], ["light", "gate", 0], ["light", "hero", 0], ["walk&", "kid1", Vector2(8, 2.4), 100.0], ["cam&", Vector2(9.5, 7), 1.8], ["turn_to", 0.2, 1.8], ["walk", "kid1", Vector2(8, 5), 100.0], ["walk", "kid1", Vector2(11, 7), 100.0], ["face", "kid1", S], ["hop&", "kid1", 2], ["say", "kid1", t["mina_run"]],
		["emote&", "w1", "!"], ["emote&", "k1", "!"],
		["walk&", "kid1", Vector2(18, 7.4), 104.0], ["wait", 0.4], ["walk&", "w1", Vector2(18, 7.6), 92.0], ["walk&", "k1", Vector2(16, 8.6), 70.0], ["wait", 1.3],
		# 王は、家のうらに裏口があるのを知っている。作ったのは自分だから
		["face", "king", HIDE], ["emote", "king", "dots", 1.6], ["wait", 0.5], ["face", "king", E], ["walk&", "king", Vector2(16, 9), 22.0], ["wait", 0.9],
		# うらへ もどる：主人公は 一度だけ ふりむいて、裏口から出ていく
		["cam&", Vector2(6.2, 3.0), 1.6], ["turn_to", PI * 0.86, 1.6], ["light", "gate", 50], ["face", "hero", S], ["emote", "hero", "tear", 1.6], ["face", "hero", N], ["walk", "hero", GATE, 40.0], ["walk&", "hero", Vector2(6, 0.3), 50.0], ["vanish", "hero", 0.5], ["wait", 0.4], ["fade", 0.0, 0.9],
		["bgm", ""], ["sfx", "strike", -14.0], ["wait", 0.8],
		# 霧の谷の入口まで走って、たおれる（十年後に、また同じ所でたおれる）
		["stage", {"set": "mist", "air": "night", "cam": Vector2(4, 5.5), "angle": -0.2, "bgm": "mist", "actors": {"hero": ["kid", Vector2(1.5, 5.5), E]}}],
		["follow", "hero"], ["light", "hero", 50], ["walk&", "hero", Vector2(8, 5.5), 54.0], ["say", "", Story.PROLOGUE[0]], ["sync"], ["pose", "hero", "kneel"], ["shiver", "hero", 1.0], ["light", "hero", 26], ["wait", 0.7], ["pose", "hero", "down"], ["sfx", "land", -8.0], ["wait", 0.5], ["light", "hero", 0], ["wait", 0.5], ["fade", 0.0, 0.9],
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
