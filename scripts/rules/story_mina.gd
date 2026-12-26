class_name StoryMina
extends RefCounted
## 幼なじみのミナ（2026-12-26 夜）。ユーザーの決定：ミナは主人公と いっしょに逃げて、はじまりの町でずっと暮らす。途中までは
## 思い出話が中心で、終盤に村の話をする。それがきっかけで、主人公は とても重要なことを思い出し、新しい灯りの力に目覚める。
## 思い出すこと・力の中身・言葉・動きは【提案】（Gemini の2つのモデルにも比べてもらった）。
##
## 思い出すこと：「灯りは、わけても へらない」。あの夜、谷でミナが黒い光にのまれかけたとき、主人公は胸の灯りをミナに分けた。
## 大きな闇をはらって、おさない二人は力つき、灯りも ねむった（だから、走ったあとのことを覚えていない）。そこへ来た黒い王の
## 左手が、二人を外とうでくるんだ（記憶のかけら11）。ミナの胸には、十年ずっと小さな灯りがあった
## （伏線：まっくらな道も冬も、胸が ぽかぽかして平気。お団子は はんぶんこ）。
## 力「灯りわけ」（LightShare）：足もとに、小さな灯りを置く。
##
## 場面は2つ続けて流す：mina_memory（塔の門の前で呼びとめる → 村の夕方の2D → あの夜の谷）→ mina_light（その場で目覚める）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE

const NAMES := {"kid1": "ミナ", "mina": "ミナ", "lina": "母 リナ"}
## 塔の門の前で待っているミナ（Story.PEOPLE の id）
const WHO := "mina_gate"

const LINES := {
	"lamps": "夕方に なると、みんな\nランプを 持って、\n火を もらいに 来たよね。",
	"kid_ask": "リナおばさん。\nそんなに わけたら、\nなくなっちゃうよ？",
	"lina_share": "ふふ、だいじょうぶ。\n灯りはね、\nわけても へらないの。",
	"lina_more": "ほら、見て。\nわけた ぶんだけ、\n明るく なったでしょう。",
	"cold": "……さむい。\nからだが、\nうごかないよ……。",
	"dark": "黒い 光が、ミナを\nのみこもうと していた。\n魔物に なった けものの ように。",
	"warm": "……あったかい。",
	"sleep": "ふたつの 灯りは、\nよりそって ねむりに ついた。",
	"glow": "え……？\nわたしの 胸、\n光ってる……。",
	"gave": "……そっか。\nあの夜、わたしに\nわけて くれたんだ。",
	"ten": "十年、ずっと ここに あったんだね。\nだから ちっとも、\nさむく なかったんだ。",
	"wake": "灯りは、わけても へらない。\n胸の 灯りが、\n大きく 燃えあがった。",
	"power": "新しい 力「灯りわけ」に 目覚めた！\n%s：足もとに 灯りを 置く",
	"more": "ほら、ふえたでしょ？\nリナおばさんの\n言った とおり。",
	"go": "いって らっしゃい。\nあしたも いっしょに\nあそぼうね。",
}

static func has(id: String) -> bool:
	return id in ["mina_memory", "mina_light"]

static func steps(id: String, pages: Array) -> Array:
	return _call(pages) + _village() + _valley() if id == "mina_memory" else _light()

## 塔の門の前。ミナが呼びとめて、夢の話をはじめる。
static func _call(pages: Array) -> Array:
	var out: Array = [["emote", WHO, "!"], ["follow", WHO], ["walk", WHO, "hero", 70.0], ["face", "hero", WHO]]
	for i in pages.size():
		if i == 1:
			out.append_array([["emote&", WHO, "dots", 1.4], ["wait", 0.5]])
		out.append(["say", WHO, pages[i]])
	return out

## 村の夕方（平らな2D）。みんなが火をもらいに来る。
static func _village() -> Array:
	var t := LINES
	var out: Array = [
		["stage", {"set": "village_back", "angle": 0.0, "flat": {"grade": "eve1"}, "bgm": "lullaby", "air": "dusk", "cam": Vector2(9, 8.0), "actors": {
			"lantern": ["lantern", Vector2(9.5, 8.0)], "lina": ["lina", Vector2(8.2, 8.4), E], "hero": ["kid", Vector2(7.2, 9.4), E], "kid1": ["child", Vector2(8.4, 10.2), N],
			"a1": ["granny", Vector2(4, 9), E], "a2": ["smith", Vector2(15, 9), W], "a3": ["elder", Vector2(13, 12), N]}}],
		["f_lamp", "lantern"], ["wait", 0.5], ["say", "mina", t["lamps"]],
	]
	# 火をわけるたびに、村が少しずつ明るくなる
	for row in [["a2", Vector2(11.2, 8.2), Vector2(14.4, 8.6), "eve1"], ["a3", Vector2(10.8, 9.6), Vector2(12.4, 11.2), "eve2"], ["a1", Vector2(9.4, 10.2), Vector2(5.4, 10.6), "eve3"]]:
		out.append_array([["walk", row[0], row[1], 84.0], ["face", row[0], "lantern"], ["pose", "lina", "reach"], ["f_orb", "lantern", row[0], 0.7], ["sfx", "seal", -9.0], ["f_lamp", row[0]], ["f_grade&", row[3], 0.6], ["pose", "lina", ""], ["walk&", row[0], row[2], 60.0], ["wait", 0.2]])
	return out + [
		["face", "kid1", "lina"], ["hop&", "kid1"], ["say", "kid1", t["kid_ask"]], ["face", "lina", "kid1"], ["emote&", "lina", "note"], ["say", "lina", t["lina_share"]],
		["f_orb", "lantern", "kid1", 0.7], ["f_lamp", "kid1"], ["f_orb&", "lantern", "hero", 0.7], ["f_lamp", "hero"], ["f_grade&", "dusk", 0.8], ["hop&", "kid1", 2], ["say", "lina", t["lina_more"]], ["emote&", "hero", "heart", 1.6], ["wait", 1.6],
		["fade", 0.0, 0.9], ["bgm", ""], ["title", "――あの夜の、つづき――", 2.6],
	]

## あの夜の谷。言葉を減らして、動きで見せる：ころぶ → 黒い光 → 灯りを分ける → 二人とも ねむる → 黒い王の左手。
static func _valley() -> Array:
	var t := LINES
	return [
		["stage", {"set": "mist", "air": "night", "cam": Vector2(5, 5.6), "angle": -0.2, "bgm": "mist", "actors": {"hero": ["kid", Vector2(2.4, 5.5), E], "kid1": ["child", Vector2(1.4, 6.0), E]}}],
		["light", "hero", 46], ["walk&", "hero", Vector2(8.4, 5.5), 62.0], ["cam&", Vector2(6.6, 5.6), 1.6], ["walk", "kid1", Vector2(5.8, 6.0), 62.0], ["sfx", "land", -6.0], ["pose", "kid1", "kneel"], ["shiver", "kid1", 0.5], ["wait", 0.4],
		["fx", "dark", "kid1"], ["sfx", "growl", -8.0], ["grains", "kid1", DARK, 50, 26.0, 24.0, 2.4], ["shiver", "kid1", 3.0], ["emote", "hero", "!"], ["face", "hero", "kid1"], ["pose", "kid1", "down"], ["grains", "kid1", DARK, 50, 22.0, 20.0, 2.6], ["say", "kid1", t["cold"]],
		["walk", "hero", Vector2(7.0, 6.0), 96.0], ["face", "hero", "kid1"], ["pose", "hero", "kneel"], ["emote", "hero", "tear", 1.2], ["say", "", t["dark"]],
		["zoom&", 2.0, 0.8], ["cam&", Vector2(6.4, 5.9), 0.8], ["light", "hero", 74], ["wait", 0.7], ["pose", "hero", "reach"], ["flow", "hero", "kid1", GOLD, 60], ["sfx", "seal"], ["wait", 0.8], ["light", "kid1", 56], ["flash", 0.2], ["grains", "kid1", DARK, 40, 14.0, 46.0, 1.4], ["grains", "kid1", GOLD, 40, 20.0, 26.0, 2.0],
		["bgm", "lullaby"], ["pose", "kid1", "kneel"], ["wait", 0.6], ["emote&", "kid1", "light", 1.4], ["say", "kid1", t["warm"]], ["emote", "hero", "heart", 1.2],
		["shiver", "hero", 0.8], ["light", "hero", 30], ["light", "kid1", 30], ["pose", "hero", "down"], ["sfx", "land", -10.0], ["wait", 0.5], ["pose", "kid1", "down"], ["wait", 0.6], ["light", "hero", 20], ["light", "kid1", 20], ["say", "", t["sleep"]],
		["zoom&", 1.0, 1.4], ["cam&", Vector2(8.0, 5.4), 1.4], ["bgm", "lullaby_sad"], ["spawn", "king", "king", Vector2(13.4, 5.2), W], ["walk", "king", Vector2(8.4, 5.6), 30.0], ["wait", 0.4], ["pose", "king", "kneel"], ["shiver", "king", 1.4], ["wait", 1.4], ["fade", 0.0, 1.2],
	]

## 塔の門の前に戻る。二人の灯りが ひびき合い、「灯りわけ」に目覚める。
static func _light() -> Array:
	var t := LINES
	return [
		["air", "dusk"], ["walk", WHO, "hero", 240.0], ["cam", "hero", 0.01], ["zoom", 2.0, 0.01], ["face", "hero", WHO], ["face", WHO, "hero"], ["fade", 1.0, 0.9], ["emote&", "hero", "tear", 1.8], ["wait", 0.8], ["light", "hero", 34], ["sfx", "seal", -8.0], ["wait", 0.7],
		["light", WHO, 30], ["sfx", "seal", -6.0], ["emote", WHO, "!"], ["say", WHO, t["glow"]], ["grains", WHO, GOLD, 20, 14.0, 20.0], ["emote&", "hero", "light", 1.4], ["say", WHO, t["gave"]], ["emote&", WHO, "tear", 1.6], ["say", WHO, t["ten"]],
		["pose", WHO, "reach"], ["flow", WHO, "hero", GOLD, 50], ["light", WHO, 60], ["wait", 0.6], ["flow", "hero", WHO, GOLD, 50], ["light", "hero", 70], ["wait", 0.6], ["pose", WHO, ""],
		["zoom&", 1.0, 1.0], ["pose", "hero", "raise"], ["fx", "beam", "hero"], ["fx", "ring", "hero"], ["sfx", "flash"], ["flash", 0.4], ["shake", 2.0], ["light", "hero", 130], ["grains", "hero", GOLD, 80, 50.0, 40.0, 2.2], ["turn&", 0.4, 5.0], ["say", "", t["wake"]],
		["sfx", "chest"], ["say", "", t["power"] % KeyBinds.label("light")], ["pose", "hero", ""], ["light", "hero", 60], ["hop&", WHO, 2], ["say", WHO, t["more"]], ["emote&", "hero", "heart", 1.6], ["say", WHO, t["go"]],
	]
