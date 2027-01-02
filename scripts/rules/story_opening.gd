class_name StoryOpening
extends RefCounted
## プロローグ（『俺は勇者じゃない！』。2027-01-02 の直しで3部にした）。
## 1. _bedroom()：自宅のベッドで目を覚ます。何も覚えていない → みんなが驚く → 塔の目のしわざだと推測する → 主人公が、どういうことか尋ねる。
## 2. _town()：町へ出る。おばあさんがハナを忘れる。ハナの顔を見て、さっきのミナも同じ顔をしていたと気づく。
## 3. _mock_fight()：数日後、自信を持ってセナと模擬戦をする。一瞬だけセナの手が止まるが、だれもそのことは言わない。
##    黒い画面に「まったく、歯が立たなかった。」。負けたのを知っているのは、セナとミナだけ。
## このあと、町でセナが鉤縄を渡す（StoryScenes._wake）。ここではまだ「町を守る」と言わない（気づくのは、町の襲撃のあと）。
## 「ブライト」の名前も出さない（闇の騎士を倒して記憶が戻った主人公が、自分で口にする）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const BED_AT := Vector2(6.0, 3.2)

const NAMES := {
	"hero": "主人公",
	"mina": "ミナ",
	"sena": "狩人のセナ",
	"mayor": "町長のバルド",
	"hana": "ハナ",
	"granny": "おばあさん",
}

const LINES := {
	# 1. 目覚め
	"hero_where": "……ここはどこだ？\n頭が割れるみたいに痛い……。",
	"mina_glad": "よかった……！\nずっと目を覚まさないから……。",
	"hero_who": "……悪い。誰だ？",
	"mina_me": "え……？\nわたしだよ。ミナだよ？",
	"hana_me": "勇者様、ハナのことも\nわからないの？",
	"hero_hero": "勇者？\n……俺のことか？",
	"mayor_no": "まさか、\n勇者様まで……。",
	"sena_guess": "いや、病ならこうはならない。\n……塔の目だな。\nあそこで何かされたんだ。",
	"hero_eye": "塔の目？\nどういうことだ。",
	"sena_eye": "空の塔に開いた、でかい目だ。\nあれの霧が、\n人の記憶を奪っていく。",
	"mayor_ill": "名前も、家族の顔も……。\nしまいには、息の仕方まで\n忘れてしまうんじゃ。",
	"sena_found": "お前は、それを止めに行った。\nそして、塔の前に倒れていた。",
	"hero_me": "……俺が、か。",
	"name": "俺の名前も教わった。\nでも、知らないだれかの\n名前にしか聞こえなかった。",
	"mina_out": "……ね、外に出てみない？\nなにか、思い出すかも。",
	# 2. 町
	"mina_here": "ここが、わたしたちの町。\n……どう？",
	"hero_none": "……いや。何も。",
	"granny_who": "おや、かわいい子だねえ。\nどこの子だい？",
	"hana_say": "……ばあちゃん。ハナだよ。",
	"granny_back": "……ああ、ハナ。\nそうだ、ハナだったねえ。",
	"hero_face": "……さっきのお前も、\nああいう顔をしてたな。",
	"mina_yes": "……うん。ちょっとだけ。",
	"hero_sorry": "……悪かった。",
	"mina_slow": "ううん。\nゆっくりでいいよ。",
	"hero_want": "……思い出したい、とは思う。\n何をなくしたのかも\n分からないままじゃな。",
	# 3. 数日後の模擬戦
	"later": "数日後",
	"sena_sure": "もう立てるのか。",
	"hero_fine": "立てる。剣も振れる。\n……勇者だったんだろ、俺は。",
	"sena_wood": "なら、確かめよう。\n木の剣だ。手加減はしない。",
	"hero_win": "そっちこそ、\n泣いても知らないぞ。",
	"mina_care": "ふたりとも、けがしないでよ！",
	"lost": "まったく、歯が立たなかった。",
	"hero_see": "……ほらな。\n俺は勇者なんかじゃない。",
	"mina_rest": "まだ、起きたばかりだもん。\n力だって、きっと戻るよ。",
	"sena_secret": "今日のことは、三人だけの話だ。\n……町の連中は、お前が戻って\nやっと眠れているんだ。",
	"hero_wait": "待ってて戻るものなら、\n待つけどな。",
}

## 舞台ごとに分けた形（--scene=prologue:1 〜 prologue:3 でも確認できる）
static func parts() -> Array:
	return [_bedroom(), _town(), _mock_fight()]

static func steps(part := 0) -> Array:
	if part > 0:
		return parts()[part - 1]
	var out := []
	for p in parts():
		out.append_array(p)
	return out

## 1. 目覚め：主人公の家（bedroom）で、町の人たちに囲まれて目を覚ます。
static func _bedroom() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "bedroom", "air": "home", "bgm": "town", "cam": Vector2(6.0, 4.6), "angle": 0.0, "dark": true,
			"actors": {
				"bed": ["bed", BED_AT],
				"lamp": ["lamp", Vector2(4.2, 2.4)],
				"hero": ["hero", BED_AT + Vector2(0.05, 0.1), E, "down", 9.0],
				"mina": ["mina", Vector2(4.4, 4.2), E],
				"sena": ["hunter", Vector2(7.8, 4.2), W],
				"mayor": ["elder", Vector2(7.5, 5.6), N],
				"hana": ["child", Vector2(4.8, 5.7), N],
				"granny": ["granny", Vector2(6.1, 6.2), N],
			},
		}],
		["light", "lamp", 70],
		["fade", 1.0, 1.4],
		["wait", 0.6],
		["shiver", "hero", 0.6],
		["emote&", "mina", "!"],
		["emote&", "hana", "!"],
		["wait", 0.4],
		["pose", "hero", ""],
		["float", "hero", 0.0, 0.25],
		["walk", "hero", Vector2(6.0, 4.5), 40.0],
		["face", "hero", S],
		["say", "hero", t["hero_where"]],
		["walk", "mina", Vector2(4.9, 4.5), 54.0],
		["face", "mina", "hero"],
		["hop&", "mina", 2],
		["say", "mina", t["mina_glad"]],
		["face", "hero", "mina"],
		["emote", "hero", "?", 1.1],
		["say", "hero", t["hero_who"]],
		["emote", "mina", "!"],
		["say", "mina", t["mina_me"]],
		["emote&", "mayor", "!"],
		["emote&", "granny", "!"],
		["walk", "hana", Vector2(5.5, 5.5), 44.0],
		["say", "hana", t["hana_me"]],
		["face", "hero", "hana"],
		["emote", "hero", "dots", 1.1],
		["say", "hero", t["hero_hero"]],
		["shiver", "mayor", 0.8],
		["say", "mayor", t["mayor_no"]],
		["emote", "sena", "dots", 1.2],
		["walk", "sena", Vector2(7.3, 4.5), 48.0],
		["face", "sena", "hero"],
		["say", "sena", t["sena_guess"]],
		["face", "hero", "sena"],
		["say", "hero", t["hero_eye"]],
		["say", "sena", t["sena_eye"]],
		["say", "mayor", t["mayor_ill"]],
		["face", "hero", "mayor"],
		["say", "sena", t["sena_found"]],
		["face", "hero", "sena"],
		["emote", "hero", "dots", 1.2],
		["say", "hero", t["hero_me"]],
		["say", "", t["name"]],
		["face", "hero", "mina"],
		["say", "mina", t["mina_out"]],
		["wait", 0.3],
		["fade", 0.0, 0.7],
	]

## 2. 町：おばあさんがハナを忘れる。主人公はこわがらず、忘れられた側の顔に気づく。
static func _town() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "village", "air": "dusk", "bgm": "town", "cam": Vector2(14.7, 8.8), "angle": 0.1,
			"actors": {
				"f": ["fire", Vector2(14.5, 7.8)],
				"hero": ["hero", Vector2(11.6, 9.2), E],
				"mina": ["mina", Vector2(13.0, 9.5), E],
				"granny": ["granny", Vector2(16.4, 9.0), W],
				"hana": ["child", Vector2(18.6, 10.2), W],
			},
		}],
		["light", "f", 95],
		["title&", "はじまりの町", 2.2],
		["walk&", "hero", Vector2(12.8, 9.2), 42.0],
		["walk", "mina", Vector2(13.8, 9.5), 42.0],
		["face", "mina", "hero"],
		["say", "mina", t["mina_here"]],
		["face", "hero", S],
		["wait", 0.5],
		["face", "hero", N],
		["wait", 0.5],
		["face", "hero", "mina"],
		["say", "hero", t["hero_none"]],
		# ハナが、おばあさんのところへ走ってくる
		["walk&", "hana", Vector2(17.5, 9.2), 92.0],
		["hop&", "hana"],
		["sync"],
		["face", "hana", "granny"],
		["face", "granny", "hana"],
		["face", "hero", "granny"],
		["face", "mina", "granny"],
		["emote", "granny", "?", 1.1],
		["say", "granny", t["granny_who"]],
		["emote", "hana", "!"],
		["wait", 0.7],
		["say", "hana", t["hana_say"]],
		["emote", "granny", "dots", 1.3],
		["say", "granny", t["granny_back"]],
		["emote&", "hana", "tear", 1.6],
		["wait", 0.6],
		# ハナの顔を見て、さっきのミナの顔を思い出す
		["face", "hero", "mina"],
		["emote", "hero", "dots", 1.3],
		["say", "hero", t["hero_face"]],
		["face", "mina", S],
		["wait", 0.5],
		["face", "mina", "hero"],
		["say", "mina", t["mina_yes"]],
		["say", "hero", t["hero_sorry"]],
		["say", "mina", t["mina_slow"]],
		["face", "hero", S],
		["wait", 0.4],
		["say", "hero", t["hero_want"]],
		["fade", 0.0, 0.8],
	]

## 3. 数日後：セナと模擬戦。自信があったのに、歯が立たない。
static func _mock_fight() -> Array:
	var t := LINES
	return [
		["bgm", ""],
		["title", t["later"], 1.8],
		["stage", {
			"set": "village", "air": "dawn", "bgm": "town", "cam": Vector2(14.5, 12.0), "angle": 0.0, "dark": true,
			"actors": {
				"hero": ["hero", Vector2(12.2, 12.6), E],
				"sena": ["hunter", Vector2(16.6, 12.6), W],
				"mina": ["mina", Vector2(14.4, 10.9), S],
			},
		}],
		["fade", 1.0, 0.8],
		["walk", "hero", Vector2(12.8, 12.6), 40.0],
		["say", "sena", t["sena_sure"]],
		["say", "hero", t["hero_fine"]],
		["say", "sena", t["sena_wood"]],
		["pose", "hero", "sword"],
		["sfx", "sword", -8.0],
		["say", "hero", t["hero_win"]],
		["face", "mina", "hero"],
		["hop&", "mina"],
		["say", "mina", t["mina_care"]],
		["pose", "sena", "sword"],
		["zoom&", 2.0, 0.6],
		["wait", 0.7],
		["bgm", "boss"],
		# 1合目：打ち合う
		["walk&", "sena", Vector2(15.2, 12.6), 90.0],
		["walk", "hero", Vector2(13.9, 12.6), 90.0],
		["pose", "hero", "sword"],
		["pose", "sena", "sword"],
		["sfx", "block"],
		["shake", 1.2],
		["walk&", "hero", Vector2(13.2, 12.6), 110.0],
		["walk", "sena", Vector2(15.9, 12.6), 110.0],
		["wait", 0.25],
		# 2合目：主人公がふみこむ。一瞬、セナの手が止まる（だれも、わけは言わない）
		["walk", "hero", Vector2(14.9, 12.6), 150.0],
		["pose", "hero", "sword"],
		["sfx", "enemy_swing"],
		["emote", "sena", "dots", 0.9],
		["wait", 0.35],
		["pose", "sena", "sword"],
		["sfx", "strike"],
		["fade", 0.0, 0.08],
		["bgm", ""],
		["wait", 0.5],
		["sfx", "block"],
		["wait", 0.45],
		["sfx", "block"],
		["wait", 0.3],
		["sfx", "strike"],
		["wait", 0.35],
		["sfx", "land"],
		["wait", 0.9],
		["title", t["lost"], 3.0],
		["stage", {
			"set": "village", "air": "dusk", "bgm": "lullaby_sad", "cam": Vector2(14.3, 12.0), "angle": 0.0, "dark": true,
			"actors": {
				"hero": ["hero", Vector2(13.4, 12.6), E, "kneel"],
				"sena": ["hunter", Vector2(15.8, 12.6), W],
				"mina": ["mina", Vector2(13.0, 10.9), S],
			},
		}],
		["zoom", 1.0, 0.01],
		["fade", 1.0, 0.9],
		["shiver", "hero", 0.8],
		["walk", "mina", Vector2(12.3, 12.1), 70.0],
		["face", "mina", "hero"],
		["say", "hero", t["hero_see"]],
		["say", "mina", t["mina_rest"]],
		["emote", "sena", "dots", 1.2],
		["say", "sena", t["sena_secret"]],
		["pose", "hero", ""],
		["face", "hero", S],
		["wait", 0.4],
		["say", "hero", t["hero_wait"]],
		["emote&", "mina", "dots", 1.2],
		["wait", 0.5],
		["fade", 0.0, 0.8],
	]
