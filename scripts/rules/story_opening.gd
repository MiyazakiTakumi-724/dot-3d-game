class_name StoryOpening
extends RefCounted
## はじまりの場面（2026-12-26 作り直し。ユーザーの決定：灯りを受け継ぐまでは、上から見た2Dのドット絵。十年前の一夜から始まり、
## 主人公は はじまりの町で大きくなった）。言葉と動きは【提案】。
## 筋：昼、伯父のガルドとかくれんぼ →「見える ものが、すべてじゃない」と対のお守り → 夜、四つの流れ星（塔の目の光が四つの地方へ落ちた）
## → 夕ぐれ、火をつぐ番（灯りを受け継ぐ村のしきたり）→ 三日たっても、ガルドは もどらない → 黒い王が村を焼き、父がたおれる → 母の別れの言葉と灯り → 絵が立体になる
## → 自分で向きを変えて、家のうらの裏口を見つけて、ミナと二人で逃げる →「ただ がむしゃらに 走った」→ 十年後、はじまりの町でセナと話す。
## 2026-12-26（夕方）ユーザーの感想で直した：父がたおれたときの、主人公と村の人の反応・灯りをわたす前の母の言葉・村のしきたりの説明。
## 2026-12-26（20:28）ユーザーの決定で直した：灯りは ただでは分けられない・灯りは見てきたことを覚えている・十年後の主人公は 灯りの中に昔の日を見ている。
## 灯りがわたる前に、子の胸が ほんの少し光っている（もとからある、自分の小さな灯り。わけが分かるのは StoryMina の mina_last）。
## 二回目のかくれんぼ（ミナを見つける）はなくして、裏口をさがして逃げる形にした（ユーザーの決定）。
## 2026-12-26（夜）ユーザーの決定：父は、主人公がかけよったときには もう息絶えている。ミナも いっしょに逃げて、町でずっと暮らす。
## 走ったあとのことを覚えていないわけは、終盤に ミナの話で思い出す（StoryMina）。
## 2026-12-26（18:51）ユーザーの感想で直した：家のうらからの呼び声は「こっちだぞ」・父がたおれるとき みんなが父を見る・
## 若者の言葉をなくし、主人公が父の胸に手をあててナレーション・さいごに母が ふりかえる。
## 2026-12-26（22:30）ユーザーの感想で直した：黒い王が入ってきたら、ダンも村の人も みんな そっちを向く（watch）・
## 「兄さん、おそいね」の数日後に襲われる（_waiting）・十年後に見る記憶は 灯りをもらったあとの、町での日々（StoryRecall.town_days）・合言葉。
## 2D の絵では、家のうらは見えない。立体になって、向きを変えて初めて、裏口が見える。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const FIRE := StoryScenes.FIRE

## 家のうら。昼は、ガルドがここにかくれる（伯父さんの ひみつの 場所）
const HIDE := Vector2(9.3, 2)
## ガルドが こどもの ころに 作った、村の裏口（家のうらの、木の切れ目）
const GATE := Vector2(11, 1.0)
## いちばん はじめの、黒い画面の言葉（灯りの村が どんな村か）
const LEGEND := "空の 塔に、\n大きな 目が ねむっている。\n\nその目を ねむらせる 火を、\n親から 子へ 受け継ぐ\n小さな 村が あった。"

const NAMES := {"garde": "伯父 ガルド", "kid1": "ミナ", "granny": "村の おばあさん", "man": "村の 若者"}

const LINES := {
	"count": "……はち。きゅう。じゅう！",
	"mina_left": "あと ひとり！\nガルドおじさん、どこかなあ。",
	"mina_none": "いないねえ……。",
	"garde_call": "こっちだぞ！",
	"garde_found": "ははは、見つかったか！\nここは 伯父さんの、\nひみつの 場所なんだ。",
	# この物語の合言葉（Story.MOTTO）。ガルドが教え、セナが受け継ぎ、闇の王になったガルドも、これだけは忘れない
	"mina_where": "広場からは、\nいないように 見えたのに！",
	"garde_motto": "見える ものが、\nすべてじゃない。",
	"run_king": "黒い王は、\nすぐ うしろまで\n来て いたのに。",
	"run_why": "どうして たすかったのか、\nいまも 分からない。",
	"garde_still": "見えなく ても、\nちゃんと いるんだ。\n……おぼえておけよ。",
	"mina_motto": "見える ものが、\nすべてじゃない！",
	"sena_go": "ガルド、日が くれる。\nそろそろ 行くぞ。",
	"garde_charm": "ほら、対の お守りだ。\nはんぶんは おまえが、\nはんぶんは 伯父さんが 持つ。",
	"garde_fire": "リナ、火を たのむ。\n塔を 見て、あしたには もどる。",
	"mina_bye": "おみやげ、わすれないでね！",
	"mina_star": "あっ、ながれぼし！",
	"mina_four": "ひとつ、ふたつ……\nよっつも！",
	"mina_wish": "わたしはね、\nあしたも いっしょに\nあそべますように、って！",
	# 火をつぐ番：村のしきたり
	"lina_turn": "さ、きょうは あなたの 番。\n火を ついで ちょうだい。",
	"granny_fire": "おお、じょうずだ。\nこれで こんやも、\n塔の 目は ねむって いるよ。",
	"lina_fire": "むかしから 村の みんなで、\nこの火を 守って きたの。\n目を さまさせない ように。",
	"lina_chest": "そしてね。灯り守の 胸には、\nもうひとつ、\n古い 灯りが あるの。",
	"lina_heir": "おばあちゃんから、わたしへ。\nいつか、わたしから\nあなたへ わたすのよ。",
	"lina_eye": "受け継ぐとね、\n見えない ものが\n見えるように なるの。",
	"lina_keep": "それに、この 灯りはね。\n見て きた ことを、\nぜんぶ おぼえて いるの。",
	"mina_envy": "いいなあ！\nミナも ほしい！",
	# 灯りは、ただでは わけられない（2026-12-26 20:28 のユーザーの決定）
	"lina_one": "ごめんね。これだけは、\nわけて あげられないの。",
	"lina_only": "ひとりから、ひとりへ。\nわたせるのは、\nそれだけなのよ。",
	"mina_pout": "……ちぇっ。",
	"dan_later": "はは、つぐのは まだ 先だ。\nおまえが、父さんより\n大きく なったらな。",
	"lina_worry": "……兄さん、おそいね。",
	# 三日後の夕ぐれ
	"three_days": "三日 たっても、\nガルドは もどらなかった。",
	"mina_gift": "おじさん、\nきょうは かえって くるかな。\nおみやげ、なにかなあ。",
	"lina_again": "……きょうも、\nもどらなかったね。",
	"dan_seek": "あしたの 朝、\nおれが さがしに 行く。\nだいじょうぶだ。",
	# 黒い王が来る
	"granny_eye": "と、塔の 目が……！\nこっちを、見て おる！",
	"mina_back": "あっ、だれか 来た！\nガルドおじさん！？",
	"dan_who": "……ガルド？\nいや、ちがう。\nみんな、にげろ！",
	"man_gate": "だめだ、門が！\nかこまれてる！",
	"dan_ask": "リナ、その子を たのむ。",
	"lina_wait": "ダン、まって！",
	"dan_stop": "ここは 通さん！",
	"lina_dan": "ダン！！",
	"mina_dan": "おじさん！！",
	"dan_chest": "父の 胸に、\nそっと 手を あてた。",
	"dan_gone": "……父は、もう\n息を していなかった。",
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
	"mina_lina": "リナおばさんは？\nねえ、リナおばさんは……？",
	"mina_hand": "……行こう。\n手、はなさないでね。",
}

static func _village(grade: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": "village", "angle": 0.0, "actors": {"lantern": ["lantern", Vector2(14.5, 8.0)]}, "flat": {"grade": grade}}
	st["actors"].merge(actors, true)
	st.merge(o, true)
	return ["stage", st]

## 舞台ごとに分けた形（画面の確認で --scene=prologue:3 のように1つだけ見られる）
static func parts() -> Array:
	return [_day(), _night(), _evening() + _waiting() + _burning() + _inherit(), _run()]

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
			"hero": ["kid", Vector2(15, 10), S], "kid1": ["child", Vector2(17, 10), W], "garde": ["garde", HIDE, S],
			"lina": ["lina", Vector2(14, 7), S], "dan": ["dan", Vector2(19, 7), S], "granny": ["granny", Vector2(8, 8), E], "man": ["smith", Vector2(20, 9), W],
		}, {"bgm": "town", "air": "dusk", "cam": Vector2(14, 7.5), "dark": true}),
		["title", LEGEND, 5.6], ["say", "", t["count"]], ["title&", "灯りの村", 2.6], ["fade", 1.0, 0.5], ["emote", "hero", "?", 0.9], ["hop&", "kid1"], ["say", "kid1", t["mina_left"]],
		["go", Vector2(10, 7), walk, {"range": 14.0, "sec": 25.0}],
		["cam&", Vector2(12, 5.5), 1.2], ["walk", "kid1", Vector2(12, 7), 72.0], ["face", "hero", N], ["wait", 0.3], ["face", "hero", W], ["wait", 0.3], ["face", "hero", N], ["emote", "hero", "?", 0.9], ["say", "kid1", t["mina_none"]],
		["emote&", "garde", "note", 1.6], ["wait", 0.5], ["say", "garde", t["garde_call"]], ["emote", "hero", "!", 0.9],
		["go", HIDE + E * 1.3, "家の うらへ まわろう", {"range": 12.0, "sec": 25.0}],
		["face", "hero", W], ["emote&", "hero", "!"], ["emote", "garde", "!"], ["say", "garde", t["garde_found"]],
		# 出てきて、合言葉とお守り
		["cam&", Vector2(14, 7.5), 1.6], ["walk&", "hero", Vector2(13, 6), 76.0], ["wait", 0.35], ["walk", "garde", Vector2(13, 5), 76.0], ["walk&", "hero", Vector2(11, 9), 76.0], ["walk", "garde", Vector2(13, 9), 76.0], ["walk", "kid1", Vector2(11, 8), 72.0],
		["face", "kid1", E], ["face", "hero", E], ["hop&", "kid1"], ["say", "kid1", t["mina_where"]], ["face", "garde", S], ["pose", "garde", "cover"], ["wait", 0.5], ["say", "garde", t["garde_motto"]], ["pose", "garde", ""], ["face", "garde", W], ["say", "garde", t["garde_still"]], ["hop&", "hero"], ["hop&", "kid1", 2], ["say", "kid1", t["mina_motto"]], ["hop", "garde"],
		["spawn", "sena", "hunter", Vector2(14, 15), N], ["walk", "sena", Vector2(14, 11), 70.0], ["say", "sena", t["sena_go"]],
		["face", "garde", S], ["wait", 0.3], ["walk", "garde", Vector2(12, 9), 40.0], ["pose", "hero", "raise"], ["sfx", "chest"], ["emote&", "hero", "light", 1.6], ["say", "garde", t["garde_charm"]],
		["pose", "hero", ""], ["walk&", "lina", Vector2(13, 8), 50.0], ["face", "garde", N], ["say", "garde", t["garde_fire"]], ["emote", "lina", "dots", 1.2],
		["walk&", "sena", Vector2(14, 15), 56.0], ["walk&", "garde", Vector2(14, 15), 60.0], ["face", "hero", S], ["face", "kid1", S], ["wait", 0.6], ["hop&", "kid1", 2], ["say", "kid1", t["mina_bye"]], ["wait", 0.5], ["fade", 0.0, 0.7],
	]

## 夜：四つの流れ星。塔の目がひらき、光が四つの地方へ落ちた夜だと、あとで分かる。
static func _night() -> Array:
	var t := LINES
	var top := Vector2(160, 14)
	return [
		_village("night", {
			"hero": ["kid", Vector2(14, 2), N, "kneel"], "kid1": ["child", Vector2(16, 2), N, "kneel"], "lina": ["lina", Vector2(15, 7), S],
		}, {"bgm": "lullaby", "air": "night", "cam": Vector2(14.5, 3.4)}),
		["wait", 0.9], ["f_star", top, Vector2(-14, 74), 1.2], ["emote&", "hero", "!"], ["pose", "kid1", ""], ["hop&", "kid1"], ["say", "kid1", t["mina_star"]],
		["pose", "hero", ""], ["f_star&", top, Vector2(334, 66), 1.2], ["wait", 0.35], ["f_star&", top, Vector2(214, 196), 1.3], ["wait", 0.35], ["f_star", top, Vector2(110, -20), 0.6], ["wait", 0.5],
		["face", "hero", N], ["say", "kid1", t["mina_four"]], ["face", "kid1", W], ["face", "hero", E], ["hop&", "kid1"], ["say", "kid1", t["mina_wish"]], ["emote&", "hero", "heart", 1.6],
		["bgm", ""], ["sfx", "quake", -16.0], ["shake", 0.8], ["face", "lina", N], ["emote", "lina", "dots", 1.8], ["fade", 0.0, 0.8],
	]

## 次の夕ぐれ：火をつぐ番。灯りを受け継ぐ村のしきたりを、母と村の人の言葉で見せる。
static func _evening() -> Array:
	var t := LINES
	return [
		_village("dusk", {
			"hero": ["kid", Vector2(10, 9), E], "lina": ["lina", Vector2(13, 8), W], "kid1": ["child", Vector2(16.5, 10), W],
			"dan": ["dan", Vector2(19, 7), S], "granny": ["granny", Vector2(16.4, 8.2), W], "man": ["smith", Vector2(18, 12), N],
		}, {"set": "village_back", "bgm": "lullaby", "air": "dusk", "cam": Vector2(14, 7.5)}),
		["title&", "つぎの 日の 夕ぐれ", 2.2], ["wait", 1.6], ["say", "lina", t["lina_turn"]], ["go", Vector2(14.5, 9.4), "火の そばへ", {"range": 12.0, "sec": 25.0}],
		["walk&", "lina", Vector2(13, 9), 40.0], ["face", "hero", N], ["wait", 0.3], ["pose", "hero", "raise"], ["f_glow", "lantern", 1.0], ["sfx", "seal"], ["grains", "lantern", GOLD, 30], ["wait", 0.7], ["pose", "hero", ""],
		["hop&", "kid1", 2], ["emote&", "granny", "heart", 1.6], ["say", "granny", t["granny_fire"]], ["face", "lina", N], ["say", "lina", t["lina_fire"]], ["f_glow", "lantern", 0.0],
		["face", "lina", E], ["face", "hero", W], ["f_glow", "lina", 0.8], ["say", "lina", t["lina_chest"]], ["emote", "hero", "!", 0.9], ["say", "lina", t["lina_heir"]], ["say", "lina", t["lina_eye"]], ["say", "lina", t["lina_keep"]], ["f_glow", "lina", 0.0],
		["hop&", "kid1", 2], ["say", "kid1", t["mina_envy"]], ["face", "lina", "kid1"], ["emote", "lina", "dots", 1.0], ["say", "lina", t["lina_one"]], ["say", "lina", t["lina_only"]], ["face", "kid1", S], ["say", "kid1", t["mina_pout"]], ["walk", "dan", Vector2(15.6, 9.2), 66.0], ["face", "dan", W], ["face", "hero", E], ["pose", "dan", "reach"], ["emote&", "hero", "heart", 1.6], ["say", "dan", t["dan_later"]], ["pose", "dan", ""],
		["face", "hero", W], ["emote&", "lina", "note", 2.0], ["say", "lina", StoryScenes.SONG[0]], ["face", "lina", N], ["emote", "lina", "dots", 1.6], ["say", "lina", t["lina_worry"]], ["wait", 0.6], ["fade", 0.0, 0.9],
	]

## 三日後の夕ぐれ：ガルドは もどらない。子どもたちは、道のほうを見て待っている。父は、あしたの朝 さがしに行くと言う。
static func _waiting() -> Array:
	var t := LINES
	return [
		["bgm", ""], ["title", t["three_days"], 3.4],
		_village("dusk", {
			"hero": ["kid", Vector2(13.4, 11), S], "kid1": ["child", Vector2(15.6, 11), S], "lina": ["lina", Vector2(13, 8.2), S],
			"dan": ["dan", Vector2(18, 8.4), W], "granny": ["granny", Vector2(16.4, 8.2), W], "man": ["smith", Vector2(19, 11.4), W],
		}, {"set": "village_back", "bgm": "mist", "air": "dusk", "cam": Vector2(14, 8.6)}),
		["wait", 0.8], ["hop&", "kid1"], ["face", "hero", S], ["say", "kid1", t["mina_gift"]], ["face", "kid1", S], ["emote", "hero", "dots", 1.4],
		["walk", "dan", Vector2(15, 9.2), 44.0], ["face", "dan", "lina"], ["face", "hero", S], ["face", "kid1", S], ["say", "lina", t["lina_again"]], ["wait", 0.3], ["say", "dan", t["dan_seek"]], ["emote", "lina", "dots", 1.4],
	]

## 黒い王が来る。父がたおれ、村の火が消える。
static func _burning() -> Array:
	var t := LINES
	return [
		# 塔の目が、村を見る。みんなが塔（北）を見あげる
		["bgm", ""], ["sfx", "howl", -8.0], ["shake", 1.5], ["f_grade", "omen", 0.8], ["emote&", "hero", "!"], ["emote&", "lina", "!"], ["emote&", "man", "!"], ["emote&", "kid1", "!"], ["emote&", "dan", "!"], ["face", "granny", N], ["face", "dan", N], ["face", "lina", N], ["wait", 0.25], ["face", "hero", N], ["face", "kid1", N], ["face", "man", N], ["wait", 0.5], ["shiver", "granny", 2.0], ["say", "granny", t["granny_eye"]],
		# 道のほうから、足音。帰ってきたと思ったミナが よぶ。入ってくるのは黒い王：父も母も村の人も、みんながそっちを見る
		["sfx", "stomp", -10.0], ["wait", 0.5], ["sfx", "stomp", -6.0], ["face", "kid1", S], ["emote&", "kid1", "!"], ["cam&", Vector2(14, 9.8), 1.0], ["spawn", "king", "king", Vector2(14.5, 15.5), N], ["watch", "king"], ["hop&", "kid1", 2], ["say", "kid1", t["mina_back"]],
		["walk", "king", Vector2(14.5, 13.6), 22.0], ["shake", 1.2], ["emote&", "dan", "!"], ["emote&", "lina", "!"], ["emote&", "man", "!"], ["emote&", "granny", "!"], ["emote&", "hero", "!"], ["shiver", "kid1", 1.4], ["wait", 0.9], ["walk&", "dan", Vector2(14.6, 10.0), 70.0], ["wait", 0.5], ["say", "dan", t["dan_who"]],
		["bgm", "last"], ["shake", 2.0], ["f_grade", "burn", 0.5],
		["spawn", "f1", "fire", Vector2(8, 9)], ["spawn", "f2", "fire", Vector2(18, 6)], ["spawn", "f3", "fire", Vector2(21, 6)], ["spawn", "f4", "fire", Vector2(20, 12)], ["sfx", "fire"],
		["spawn", "w1", "wolf", Vector2(12, 15), N], ["spawn", "w2", "wolf", Vector2(17, 15), N], ["spawn", "k1", "knight", Vector2(12.5, 16), N],
		["walk&", "w1", Vector2(11, 11.6), 74.0], ["walk&", "w2", Vector2(18.4, 12), 74.0], ["walk&", "k1", Vector2(9, 12), 50.0], ["walk&", "hero", Vector2(13.4, 8.4), 84.0], ["walk&", "kid1", Vector2(11.4, 8.4), 96.0], ["walk&", "man", Vector2(18, 9.6), 80.0], ["wait", 0.6], ["shiver", "man", 1.6], ["hop&", "man"], ["say", "man", t["man_gate"]],
		# ここから 父がたおれるまで、みんなの目は 父を追う
		["walk&", "lina", Vector2(12.4, 8.2), 70.0], ["sync"], ["face", "dan", "lina"], ["watch", "dan", ["lina", "hero", "kid1", "granny", "man"]], ["say", "dan", t["dan_ask"]], ["say", "lina", t["lina_wait"]],
		["walk&", "king", Vector2(16, 12.4), 26.0], ["walk", "dan", Vector2(14.4, 10.4), 96.0], ["face", "dan", S], ["pose", "dan", "raise"], ["say", "dan", t["dan_stop"]],
		["walk", "king", Vector2(15.6, 11.4), 20.0], ["face", "king", "dan"], ["face", "dan", "king"], ["pose", "king", "sword"], ["wait", 0.35],
		["bgm", ""], ["sfx", "enemy_swing"], ["flash", 0.12], ["wait", 0.12], ["flash", 0.12], ["pose", "king", ""], ["shake", 3.0], ["shiver", "dan", 0.5], ["walk&", "king", Vector2(16.4, 11.6), 14.0], ["wait", 0.5], ["pose", "dan", "down"], ["sfx", "land", -4.0],
		# みんなが、息をのむ。母が さけび、子は 父へ かけよる
		["emote&", "hero", "!"], ["emote&", "lina", "!"], ["emote&", "kid1", "!"], ["emote&", "man", "!"], ["emote&", "granny", "!"], ["wait", 1.1], ["say", "lina", t["lina_dan"]], ["say", "kid1", t["mina_dan"]], ["shiver", "kid1", 2.0], ["emote&", "kid1", "tear", 2.0],
		["bgm", "lullaby_sad"], ["cam&", Vector2(14, 8.8), 0.8], ["walk", "hero", Vector2(13.6, 9.8), 120.0], ["face", "hero", E], ["pose", "hero", "kneel"], ["wait", 0.7],
		# ゆすっても、もう動かない。胸に手をあてて、たしかめる（かけよったときには、息絶えている。ユーザーの決定で、言葉は ナレーションにする）
		["pose", "hero", "reach"], ["shiver", "dan", 0.35], ["wait", 0.9], ["shiver", "dan", 0.35], ["wait", 1.1], ["pose", "hero", "kneel"], ["wait", 0.5],
		["walk", "hero", Vector2(13.8, 9.9), 14.0], ["face", "hero", "dan"], ["pose", "hero", "reach"], ["wait", 0.4], ["say", "", t["dan_chest"]], ["wait", 1.2], ["say", "", t["dan_gone"]],
		["pose", "hero", "kneel"], ["emote&", "hero", "tear", 2.4], ["shiver", "hero", 2.0], ["wait", 1.6],
		# 村の火が消える。みんなが王を、それから 火を見る
		["watch", "king", ["lina", "kid1", "granny", "man"]], ["face", "king", N], ["wait", 0.4], ["pose", "king", "sword"], ["wait", 0.3], ["sfx", "strike"], ["flash", 0.12], ["morph", "lantern", "lantern_off"], ["watch", "lantern", ["lina", "kid1", "granny", "man"]], ["pose", "king", ""], ["shake", 2.0], ["pose", "granny", "kneel"], ["emote&", "granny", "tear", 2.0], ["say", "granny", t["granny_dark"]],
		["walk&", "granny", Vector2(25, 8), 64.0], ["walk&", "man", Vector2(25, 8.4), 84.0], ["walk&", "w2", Vector2(23, 8.2), 70.0],
		["face", "king", "hero"], ["pose", "king", "sword"], ["shiver", "king", 5.0], ["emote", "king", "dots", 1.0],  # 振り上げた剣が、とまる（ガルドがあらがっている）
		["watch", ""], ["walk", "lina", Vector2(13, 9), 110.0], ["face", "lina", "hero"], ["say", "lina", t["lina_come"]], ["pose", "hero", ""], ["walk&", "kid1", Vector2(10.4, 7.2), 84.0], ["walk&", "hero", Vector2(11.4, 7), 84.0], ["walk", "lina", Vector2(12.6, 7), 84.0], ["hide", "granny"], ["hide", "man"],
	]

## 灯りを受け継ぐ：母の別れの言葉のあと、平らな絵が立体に変わる。向きを変えて、家のうらの裏口を見つけ、自分で歩いて逃げる。
static func _inherit() -> Array:
	var t := LINES
	return [
		["cam&", Vector2(13, 7.5), 0.9], ["sync"], ["pose", "king", ""], ["face", "lina", W], ["face", "hero", E], ["face", "kid1", E], ["emote", "hero", "tear", 1.4], ["pose", "lina", "kneel"], ["say", "lina", t["lina_listen"]],
		["f_glow", "lina", 1.0], ["say", "lina", t["lina_left"]], ["say", "lina", t["lina_early"]], ["wait", 0.3], ["ember", "hero", 0.45], ["wait", 0.5], ["f_orb", "lina", "hero", 1.6], ["ember", "hero", 0.0], ["sfx", "seal"], ["f_glow", "lina", 0.0], ["f_glow", "hero", 1.0], ["wait", 0.3], ["say", "lina", t["lina_warm"]],
		["walk", "hero", Vector2(11.9, 7), 30.0], ["face", "hero", E], ["emote&", "hero", "tear", 2.4], ["emote&", "lina", "heart", 2.4], ["wait", 1.4], ["say", "lina", t["lina_wish"]], ["say", "lina", t["lina_last"]],
		["walk&", "king", Vector2(15.4, 9.8), 14.0], ["sfx", "stomp", -6.0], ["pose", "lina", ""], ["face", "lina", S], ["pose", "lina", "raise"], ["say", "lina", t["lina_gate"]], ["watch", "king", ["lina"]],
		["spawn", "gate", "backgate", GATE, S],
		["air", "burn"], ["light", "hero", 120], ["flash", 0.12], ["wait", 0.35], ["sfx", "flash"], ["f_glow", "hero", 0.0], ["f_rise", "hero", 3.0], ["wait", 0.4],
		["face", "king", "lina"], ["shiver", "king", 2.0], ["emote", "hero", "!"],
		# うらへ まわると、裏口が見える
		["look", PI * 0.86, Story.turn_hint(), {"tol": 0.5, "sec": 14.0, "light": "hero"}],
		["light", "gate", 60], ["sfx", "emote_up"], ["emote&", "hero", "!"], ["hop&", "kid1"], ["zoom&", 2.0, 0.9], ["cam", GATE + S * 0.7, 0.9], ["say", "kid1", t["mina_gate"]], ["zoom&", 1.0, 0.6], ["cam", "hero", 0.6],
		["walk&", "kid1", Vector2(12.2, 2.2), 70.0], ["go", GATE + S * 1.0, "うらぐちへ", {"range": 13.0, "sec": 22.0}], ["face", "hero", N], ["sync"], ["pose", "hero", "reach"], ["wait", 0.4], ["sfx", "door"], ["morph", "gate", "backgate_open"], ["pose", "hero", ""], ["wait", 0.4],
		# ふたりとも、母のほうを ふりかえる。ミナが手をとって、いっしょに出ていく
		["sfx", "howl", -4.0], ["emote&", "kid1", "!"], ["emote", "hero", "!"], ["zoom&", 2.0, 0.9], ["cam", Vector2(11.6, 2.4), 0.9], ["face", "hero", S], ["face", "kid1", S], ["emote&", "hero", "tear", 2.0], ["say", "kid1", t["mina_lina"]], ["wait", 0.7],
		["face", "kid1", "hero"], ["emote", "kid1", "tear", 1.4], ["walk", "kid1", GATE + Vector2(0.7, 0.9), 50.0], ["face", "hero", "kid1"], ["pose", "kid1", "reach"], ["wait", 0.3], ["pose", "hero", "reach"], ["say", "kid1", t["mina_hand"]], ["pose", "kid1", ""], ["pose", "hero", ""],
		["walk", "kid1", GATE, 50.0], ["walk&", "kid1", Vector2(11, 0.3), 50.0], ["walk", "hero", GATE, 44.0], ["vanish&", "kid1", 0.5], ["walk&", "hero", Vector2(11, 0.3), 50.0], ["vanish", "hero", 0.5], ["light", "hero", 0],
		# 対のお守りが落ちて、裏口に のこる（十年後、焼けた村で見つける。Story.KEEPSAKE）
		["spawn", "charm", "charm", GATE + Vector2(0, -0.4), S], ["float", "charm", 9.0, 0.01], ["float", "charm", 0.0, 0.3], ["sfx", "land", -12.0], ["light", "gate", 0], ["light", "charm", 30], ["grains", "charm", GOLD, 14], ["wait", 1.8], ["light", "charm", 0],
		# 母が、子どもたちの出ていった裏口を ふりかえる（うらから見ているので、顔が見える。ユーザーの決定）
		["zoom&", 2.0, 1.2], ["cam", "lina", 1.4], ["light", "lina", 40], ["wait", 0.4], ["pose", "lina", ""], ["wait", 0.3], ["face", "lina", "gate"], ["wait", 0.9], ["emote&", "lina", "heart", 2.0], ["wait", 1.9],
		["face", "lina", "king"], ["wait", 0.3], ["pose", "lina", "raise"], ["wait", 0.3], ["light", "lina", 0],
		# 正面へ戻ると、裏口は見えない。王は、そこに裏口があるのを知っている。作ったのは自分だから
		["zoom&", 1.0, 1.4], ["cam&", Vector2(13.6, 7.6), 1.8], ["turn_to", 0.2, 1.8], ["light", "gate", 0], ["face", "king", "gate"], ["emote", "king", "dots", 1.6], ["wait", 0.6], ["face", "king", "lina"], ["pose", "king", "sword"], ["shiver", "king", 2.0], ["wait", 0.9], ["fade", 0.0, 0.7],
		["bgm", ""], ["sfx", "strike", -14.0], ["wait", 0.8],
	]

## 霧の谷を、二人で走る。黒い王が、すぐうしろまで来ている。そのあとのことは、覚えていない（助かったわけは StoryMina の _valley）。
## 十年後：主人公は、胸の灯りに 昔の日を見ている。見えるのは、灯りをもらったあとの、はじまりの町での日々（2026-12-26 22:30 のユーザーの決定）。
## もらう前の日まで まざっていると気づくのは、あとで たき火で見たとき（StoryRecall の recall:2）。
## そのまま、町でセナと話し始める（StoryScenes の wake）。
static func _run() -> Array:
	return [
		["stage", {"set": "mist", "air": "night", "cam": Vector2(3, 5.5), "angle": -0.2, "bgm": "mist", "actors": {"hero": ["kid", Vector2(1.5, 5.5), E], "kid1": ["child", Vector2(0.8, 6.1), E]}}],
		["follow", "hero"], ["light", "hero", 50], ["walk&", "hero", Vector2(12, 5.5), 60.0], ["walk&", "kid1", Vector2(11.3, 6.1), 60.0], ["wait", 0.8], ["spawn", "king", "king", Vector2(0.6, 5.4), E], ["sfx", "stomp", -8.0], ["walk&", "king", Vector2(8.0, 5.5), 58.0], ["wait", 1.6], ["fade", 0.0, 1.2],
		["say", "", Story.PROLOGUE[0]], ["say", "", LINES["run_king"]], ["say", "", LINES["run_why"]], ["bgm", ""], ["wait", 0.3], ["title", "――そして、十年――", 2.8],
	] + StoryRecall.town_days()
