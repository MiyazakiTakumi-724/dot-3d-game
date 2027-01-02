class_name StoryOpening
extends RefCounted
## プロローグ：ベッドの目覚めと旅立ち（『俺は勇者じゃない！』）。
## 2部構成：
## 1. _bedroom()：はじまりの町の自宅の寝室で目覚める。ミナ・セナ・バルド村長・ハナ・おばあさんに囲まれ、
##    記憶喪失と粗暴な「俺」口調が覗き、命に関わる忘却の災厄を聞かされて「俺は勇者なんかじゃない」と否定する。
## 2. _town_resolve()：町へ出て、忘却の脅威に怯えながらも助け合い自分を信じる人々を見て、
##    記憶と力を取り戻し塔の目を討伐する決意を固める（直後に StoryScenes._wake でセナから鉤縄を受け取る）。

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
	"intro_title": "――数日前、空の塔のふもとで\nひとりの青年が倒れていた――",
	# 1. ベッドの目覚め
	"mayor_wake": "勇者様！\nお目覚めになりましたか！",
	"mina_wake": "よかった……！\nずっと目が覚めないから、\n本当に心配したんだよ！",
	"hana_wake": "勇者様、おかえりなさい！",
	"hero_where": "……ここは、どこだ。\n頭が割れるみてえに痛い……。",
	"hero_who": "っていうか、勇者様？\n……誰のこと言ってんだ、あんたら。",
	"mina_rough": "えっ……？ 冗談だよね？\n……あれ、なんだか前より\n口調がずいぶん荒いよ……？",
	"granny_loss": "まさか、本当に何も\n覚えておらんのかい……？",
	"sena_found": "数日前、塔の『目』を討つと\n言って出かけてな。\n塔の前で倒れていたのを運んだんだ。",
	"mayor_eye": "空の塔に開いた目『ブライト』は、\n光と霧で人の記憶を奪う。",
	"mayor_plague": "大事な人の顔も、自分の名も忘れ、\nやがて食べ方や呼吸さえ忘れて\n衰弱して命を落とす病じゃ……。",
	"mayor_curse": "隣村でも、もう何人も\n帰らぬ人になった。\nお前さんの記憶も、目の呪いじゃろう。",
	"hero_deny": "……悪いが、人違いじゃねえのか。\n俺は勇者なんかじゃない。\nそんな記憶、どこにもねえよ。",
	"sena_calm": "……落ち着け。\n今はまだ、無理もない。",
	"mina_outside": "まずは少し、外の空気を吸おう。\n町のことも、きっと\n少しずつ思い出せるよ。",
	# 2. 町での決意
	"hero_mutter": "……なんだよ、みんなして。\n俺は勇者なんかじゃないのに。",
	"granny_forget": "……あれ、お前さん……。\n名前、なんだったかね……？",
	"hana_cry": "ばあちゃん、ハナだよ！\nやだ、忘れないでよ……！",
	"mina_hold": "大丈夫だよ、ばあちゃん。\nほら、ハナちゃんの手だよ。\nちゃんとここにいるからね。",
	"granny_back": "……ああ、ハナ。すまないねえ。\nまた塔の霧が、\n濃くなったのかい……？",
	"mayor_hope": "こんな有様じゃが……。\nお前さんが戻ってくれただけで、\n町のみんなは前を向けるんじゃ。",
	"mayor_gate": "じゃが、お前さんが倒れた夜、\n塔の門が闇に閉ざされてな。",
	"mayor_lords": "四つの地方で暴れるぬしどもが、\nその闇を強めておるんじゃ。",
	"mina_trust": "ごめんね、重荷だよね。\nでも、記憶がなくても……\nわたしはあなたを信じてるよ。",
	"hero_sigh": "……ったく。\nこんなの見せられて、\n放っておけるわけねえだろ。",
	"hero_eye": "記憶も力も戻っちゃいねえが、\nあの『目』を放っておくわけには\nいかねえ。",
	"hero_go": "まずは四つの地方のぬしを倒して、\n塔の門を開ける。\n……町のみんなを守るためにな。",
}

## 舞台ごとに分けた形（--scene=prologue:1 / prologue:2 でも確認できる）
static func parts() -> Array:
	return [_bedroom(), _town_resolve()]

static func steps(part := 0) -> Array:
	if part > 0:
		return parts()[part - 1]
	var out := []
	for p in parts():
		out.append_array(p)
	return out

## 1. ベッドの目覚め：主人公の家（bedroom）で5人の町人に囲まれて目を覚ます。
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
		["title", t["intro_title"], 3.2],
		["light", "lamp", 70],
		["fade", 1.0, 0.8],
		["wait", 0.5],
		["shiver", "hero", 0.6],
		["emote&", "mina", "!"],
		["emote&", "mayor", "!"],
		["emote&", "hana", "!"],
		["wait", 0.4],
		["pose", "hero", ""],
		["float", "hero", 0.0, 0.25],
		["walk", "hero", Vector2(6.0, 4.5), 40.0],
		["face", "hero", S],
		["hop&", "mayor"],
		["say", "mayor", t["mayor_wake"]],
		["walk", "mina", Vector2(4.9, 4.5), 54.0],
		["face", "mina", "hero"],
		["face", "hero", "mina"],
		["hop&", "mina", 2],
		["say", "mina", t["mina_wake"]],
		["hop&", "hana"],
		["say", "hana", t["hana_wake"]],
		# 記憶喪失と粗暴な「俺」口調
		["emote", "hero", "?", 1.1],
		["face", "hero", S],
		["say", "hero", t["hero_where"]],
		["say", "hero", t["hero_who"]],
		["emote&", "mina", "!"],
		["emote&", "mayor", "!"],
		["emote&", "sena", "dots", 1.2],
		["face", "hero", "mina"],
		["say", "mina", t["mina_rough"]],
		["shiver", "granny", 0.8],
		["say", "granny", t["granny_loss"]],
		# セナと村長の説明：塔の前で倒れていたこと・命に関わる忘却の災厄
		["walk", "sena", Vector2(7.3, 4.5), 48.0],
		["face", "sena", "hero"],
		["face", "hero", "sena"],
		["say", "sena", t["sena_found"]],
		["walk", "mayor", Vector2(7.0, 5.4), 40.0],
		["face", "mayor", "hero"],
		["face", "hero", "mayor"],
		["emote", "mayor", "dots", 1.2],
		["say", "mayor", t["mayor_eye"]],
		["say", "mayor", t["mayor_plague"]],
		["say", "mayor", t["mayor_curse"]],
		# 主人公の否定
		["emote", "hero", "dots", 1.2],
		["face", "hero", W],
		["say", "hero", t["hero_deny"]],
		["emote", "mina", "tear", 1.2],
		["say", "sena", t["sena_calm"]],
		["face", "hero", "mina"],
		["say", "mina", t["mina_outside"]],
		["wait", 0.4],
		["fade", 0.0, 0.7],
	]

## 2. 町での決意：忘却の病に苦しみながらも支え合い自分を信じる町人を見て、旅立つ覚悟を決める。
static func _town_resolve() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "village", "air": "dusk", "bgm": "town", "cam": Vector2(14.7, 8.8), "angle": 0.1,
			"actors": {
				"f": ["fire", Vector2(14.5, 7.8)],
				"hero": ["hero", Vector2(11.6, 9.2), E],
				"mina": ["mina", Vector2(13.0, 9.5), E],
				"granny": ["granny", Vector2(16.2, 9.0), W],
				"hana": ["child", Vector2(17.1, 9.3), W],
				"mayor": ["elder", Vector2(15.4, 7.4), S],
			},
		}],
		["light", "f", 95],
		["title&", "はじまりの町", 2.2],
		["walk&", "hero", Vector2(12.8, 9.2), 42.0],
		["walk", "mina", Vector2(13.8, 9.5), 42.0],
		["emote", "hero", "dots", 1.2],
		["say", "hero", t["hero_mutter"]],
		# 忘却の病の現実を目の当たりにする
		["emote", "granny", "?", 1.1],
		["shiver", "granny", 1.0],
		["face", "hero", "granny"],
		["face", "mina", "granny"],
		["say", "granny", t["granny_forget"]],
		["emote&", "hana", "!"],
		["shiver", "hana", 1.0],
		["say", "hana", t["hana_cry"]],
		["walk", "mina", Vector2(15.4, 9.2), 78.0],
		["face", "mina", "granny"],
		["pose", "mina", "reach"],
		["say", "mina", t["mina_hold"]],
		["pose", "mina", ""],
		["emote&", "granny", "tear", 1.4],
		["say", "granny", t["granny_back"]],
		# それでも自分を信じる町人たちを見て、守る決意が芽生える
		["walk", "mayor", Vector2(15.0, 8.4), 38.0],
		["face", "mayor", "hero"],
		["say", "mayor", t["mayor_hope"]],
		["walk", "mina", Vector2(14.2, 9.4), 52.0],
		["face", "mina", "hero"],
		["face", "hero", "mina"],
		["say", "mina", t["mina_trust"]],
		["emote", "hero", "dots", 1.4],
		["face", "hero", N],
		["wait", 0.4],
		["face", "hero", "mina"],
		["say", "hero", t["hero_sigh"]],
		["say", "hero", t["hero_eye"]],
		["face", "hero", "mayor"],
		["say", "mayor", t["mayor_gate"]],
		["say", "mayor", t["mayor_lords"]],
		["face", "hero", "mina"],
		["say", "hero", t["hero_go"]],
		["emote&", "mina", "heart", 1.6],
		["hop", "mina"],
		["wait", 0.5],
		["fade", 0.0, 0.8],
	]
