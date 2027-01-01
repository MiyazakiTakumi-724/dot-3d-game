class_name StoryMina
extends RefCounted
## ミナとセナの物語（『俺は勇者じゃない！』）。
## ・第1部（mina_ask:1..3 / sena_ask:1..3）：口調（僕→俺）や剣の構え・魔物への反応の違和感を伏線として描く（ネタバレなし）。
## ・第2部（mina_guilt）：中盤反転後、何も知らず「勇者様」と頼るミナを前に、主人公が罪悪感に苛まれる。
## ・最上階前（mina_gate → mina_vow）：4地方の記憶の断片とクロノ撃破のあと、塔の門の前でミナと向き合い、
##   罪を背負ったまま人々を守るため最上階へ向かう決意を固める（LightMemory.RESOLVE を立てて Story.TOP_DOOR を開く）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD

const NAMES := {
	"hero": "主人公",
	"mina": "ミナ",
	"mina_gate": "ミナ",
	"sena": "狩人のセナ",
}
## 塔の門の前で待っているミナ（Story.PEOPLE の id）
const WHO := "mina_gate"
## 相談できるのは、地方のぬしを1〜3体倒したとき
const ASK_MAX := 3
## 場面 → 次に続けて流す場面
const NEXT := {"mina_gate": "mina_vow"}

const LINES := {
	# 第1部 ミナ相談（口調・優しさの伏線。ネタバレなし）
	"ask1_a": "おかえり！ 無事だったんだね。\n……よかった、顔色はまだ\n少し硬いみたいだけど。",
	"ask1_b": "前までは、もっと柔らかく\n『僕』って言ってたのに……。\n今の『俺』、少し荒っぽいかも。",
	"ask1_c": "……まあ、目の呪いのせいかな。\n口調が違っても、あなたが\n守ろうとしてくれるのは同じだよ。",
	"ask1_hero": "……悪いな。\n昔のこと、本当に思い出せねえんだ。",
	"ask2_a": "また地方のぬしを倒したんだね。\n町の人も、みんなほっとしてたよ。",
	"ask2_b": "昔のあなたは、誰が相手でも\nもっと優しい言葉をかけてくれた。\n今は、少しだけ鋭い感じがする。",
	"ask2_hero": "……そうか。\n俺は、そこまで優しいやつか……。",
	"ask2_c": "ううん、ごめんね。\n今のあなたも、ちゃんと\nみんなを守ってくれてるから。",
	"ask3_a": "……ねえ、隣の里でも\n家族の名前を忘れた人が\n増えているんだって。",
	"ask3_b": "昔のあなたは戦うのを嫌がってた。\nでも今の目、魔物を見ると\n迷いがないみたいで、少し怖い。",
	"ask3_c": "……ごめん、変なこと言った。\nわたしは、どんなあなたでも\n信じてるよ。",
	"ask3_hero": "……ああ。俺も、\nあいつらを見捨てる気はねえよ。",
	# 第1部 セナ相談（剣の構え・魔物への反応の伏線。ネタバレなし）
	"sena1_a": "戻ったか。傷はないようだな。",
	"sena1_b": "……ひとつ言わせろ。\nお前の剣の構え、\n前よりずっと荒くて冷たい。",
	"sena1_c": "生き残るためなら悪くない。\nだが、昔を知ってると……\n少し妙な感じはするな。",
	"sena1_hero": "……構え、か。\n体が勝手に動くんだよ。",
	"sena2_a": "魔物の気配に対する反応が\n速すぎる。迷いがない。",
	"sena2_b": "昔の勇者なら、剣を抜く前に\nもう少しためらっていた。\n呪いで性格まで変わるのか……。",
	"sena2_hero": "……なんだよ、\n俺が別人とでも言いてえのか。",
	"sena3_a": "……いや、疑っているわけじゃない。\nただ、戦い方も立ち姿も、\n昔の『勇者』とは少し違う。",
	"sena3_b": "……高みから見下ろすような目だ。\n塔の呪いが、そこまで\n深いということかもしれん。",
	"sena3_c": "それでも、町を守っているのは\n今のお前だ。死ぬなよ。",
	# 第2部 罪悪感（ミナは真相を知らない）
	"guilt_a": "おかえりなさい、勇者様！\n……よかった、塔の光が急に強くなって\nすごく心配したんだよ。",
	"guilt_b": "町の人もね、勇者様がいてくれるから\n大丈夫だって、みんな\n信じて待ってるんだよ。",
	"guilt_c": "……あれ、なんだかすごく\nつらそうな顔してる。\n無理しないでね。",
	"guilt_hero1": "（……やめてくれ。\nそんなふうに、真っ直ぐに\n俺を頼らないでくれ……）",
	"guilt_hero2": "（俺が、本物の勇者を殺したなんて……\nこの人に、言えるわけがねえ）",
	"guilt_hero3": "……ああ、平気だ。\nまだ、終わってねえからな。",
	# 最上階前（mina_gate → mina_vow）
	"gate_a": "待って！ ……最上階へ、\n行くんだね。",
	"gate_b": "ずっと、ひとりで\n抱え込んでたんでしょ。\n目がすごく苦しそうなんだ。",
	"gate_c": "何が起きたのか、わたしには\n全部は分からないけど……。",
	"gate_d": "ここまでみんなを守ってくれたのは、\n間違いなく、目の前のあなただよ。",
	"gate_e": "だから、お願い。\n必ず生きて、戻ってきて。",
	"vow_hero1": "（……俺は偽物だ。\nあいつを斬った罪は、\n一生消えやしねえ）",
	"vow_hero2": "（それでも――\n目の前で怯えてる連中を、\n見殺しにはできねえ）",
	"vow_hero3": "……ああ。行ってくる。\nあの目の企み、俺の手で終わらせる。",
	"vow_seal": "覚悟が胸に宿り、\n塔の最上階への封印が\n静かに開いた。",
	"vow_go": "気をつけて！\nみんなで、待ってるからね。",
}

static func has(id: String) -> bool:
	return id in all_ids()

static func all_ids() -> Array:
	return [
		"mina_ask:1", "mina_ask:2", "mina_ask:3",
		"sena_ask:1", "sena_ask:2", "sena_ask:3",
		"mina_guilt", "mina_gate", "mina_vow",
	]

## その場に立つ人（Story.PEOPLE の id）。
static func people(id: String) -> Array:
	if id.begins_with("sena_ask"):
		return ["sena"]
	return [WHO] if id in ["mina_gate", "mina_vow"] else ["mina"]

## 黒い画面から始まる（前の場面から続く）か。
static func black(id: String) -> bool:
	return id in NEXT.values()

## いま相談できるなら場面の id（なければ ""）。region は倒した地方のぬしの数。
static func ask_due(person_id: String, seen: Dictionary, region: int) -> String:
	if not person_id in ["mina", "sena"] or region < 1 or region > ASK_MAX:
		return ""
	var id := "%s_ask:%d" % [person_id, region]
	return "" if seen.get(StoryScenes.seen_flag(id), false) else id

## 第2部（反転後、決意・クリア前）の罪悪感シーンがまだ再生されていないか。
static func guilt_due(person_id: String, seen: Dictionary, midpoint: bool, resolved := false, cleared := false) -> bool:
	return person_id == "mina" and midpoint and not resolved and not cleared and not seen.get(StoryScenes.seen_flag("mina_guilt"), false)

static func steps(id: String, _pages: Array) -> Array:
	if id.contains("_ask:"):
		return _ask(id.get_slice("_", 0), int(id.get_slice(":", 1)))
	match id:
		"mina_guilt": return _guilt()
		"mina_gate": return _gate()
	return _vow()

static func _ask(who: String, n: int) -> Array:
	var t := LINES
	if who == "sena":
		var out: Array = [
			["face", "sena", "hero"],
			["walk", "hero", "sena", 44.0],
			["face", "hero", "sena"],
			["zoom&", 2.0, 0.8],
			["cam&", "sena", 0.8],
			["emote", "sena", "dots", 1.2],
			["say", "sena", t["sena%d_a" % n]],
			["face", "sena", S],
			["say", "sena", t["sena%d_b" % n]],
		]
		if t.has("sena%d_c" % n):
			out.append_array([["face", "sena", "hero"], ["say", "sena", t["sena%d_c" % n]]])
		if t.has("sena%d_hero" % n):
			out.append_array([["emote&", "hero", "dots", 1.2], ["say", "hero", t["sena%d_hero" % n]]])
		return out + [["face", "sena", "hero"], ["zoom&", 1.0, 0.6], ["cam", "hero", 0.6]]

	var o: Array = [
		["emote", "mina", "!"],
		["walk", "mina", "hero", 78.0],
		["face", "hero", "mina"],
		["zoom&", 2.0, 0.8],
		["cam&", "hero", 0.8],
		["say", "mina", t["ask%d_a" % n]],
		["face", "mina", S],
		["emote", "mina", "dots", 1.2],
		["say", "mina", t["ask%d_b" % n]],
	]
	if n == 2:
		o.append_array([["emote&", "hero", "dots", 1.2], ["say", "hero", t["ask2_hero"]]])
	o.append_array([["face", "mina", "hero"], ["say", "mina", t["ask%d_c" % n]]])
	if n in [1, 3]:
		o.append_array([["emote&", "hero", "dots", 1.2], ["say", "hero", t["ask%d_hero" % n]]])
	return o + [["zoom", 1.0, 0.6]]

static func _guilt() -> Array:
	var t := LINES
	return [
		["emote", "mina", "!"],
		["walk", "mina", "hero", 78.0],
		["face", "hero", "mina"],
		["zoom&", 2.0, 0.8],
		["cam&", "hero", 0.8],
		["hop&", "mina"],
		["say", "mina", t["guilt_a"]],
		["say", "mina", t["guilt_b"]],
		["face", "hero", S],
		["shiver", "hero", 0.9],
		["emote", "hero", "dots", 1.4],
		["say", "hero", t["guilt_hero1"]],
		["say", "hero", t["guilt_hero2"]],
		["emote", "mina", "?", 1.0],
		["say", "mina", t["guilt_c"]],
		["face", "hero", "mina"],
		["say", "hero", t["guilt_hero3"]],
		["zoom", 1.0, 0.6],
	]

static func _gate() -> Array:
	var t := LINES
	return [
		["emote", WHO, "!"],
		["follow", WHO],
		["walk", WHO, "hero", 70.0],
		["face", "hero", WHO],
		["zoom&", 2.0, 0.8],
		["cam&", "hero", 0.8],
		["say", WHO, t["gate_a"]],
		["emote", WHO, "dots", 1.2],
		["say", WHO, t["gate_b"]],
		["face", "hero", S],
		["shiver", "hero", 0.8],
		["say", WHO, t["gate_c"]],
		["say", WHO, t["gate_d"]],
		["face", "hero", WHO],
		["emote&", WHO, "tear", 1.4],
		["say", WHO, t["gate_e"]],
		["fade", 0.0, 0.6],
	]

static func _vow() -> Array:
	var t := LINES
	return [
		["air", "dusk"],
		["walk", WHO, "hero", 240.0],
		["cam", "hero", 0.01],
		["zoom", 2.0, 0.01],
		["face", "hero", WHO],
		["face", WHO, "hero"],
		["bgm", "lullaby"],
		["fade", 1.0, 0.8],
		["light", "hero", 42],
		["say", "hero", t["vow_hero1"]],
		["face", "hero", "gate"],
		["zoom&", 1.0, 0.9],
		["say", "hero", t["vow_hero2"]],
		["bgm", "title"],
		["pose", "hero", "raise"],
		["fx", "ring", "hero"],
		["sfx", "flash", -4.0],
		["flash", 0.25],
		["light", "hero", 120],
		["grains", "hero", GOLD, 60, 40.0, 40.0, 2.2],
		["say", "", t["vow_seal"]],
		["pose", "hero", ""],
		["light", "hero", 60],
		["face", "hero", WHO],
		["say", "hero", t["vow_hero3"]],
		["hop&", WHO, 2],
		["say", WHO, t["vow_go"]],
		["emote", "hero", "heart", 1.4],
	]
