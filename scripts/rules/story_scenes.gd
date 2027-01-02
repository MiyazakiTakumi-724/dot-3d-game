class_name StoryScenes
extends RefCounted
## イベントシーンの中身（『俺は勇者じゃない！』）。
## ミナ＆セナは StoryMina、闇の騎士は StoryKing、霧の谷の真実は StoryValley、
## 塔の上の終わりは StoryEnding、地方の話は StoryRegions、プロローグは StoryOpening、たき火記憶は StoryRecall。
## 命令の一覧は scripts/game/cutscene.gd の頭。舞台は SceneSets。座標はマス。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)

const GOLD := Color("ffd860")
const DARK := Color("7a48c8")
const FIRE := Color("ff8a3a")
const PALE := Color("d8ecff")

## 舞台だけに出る人の名前
const NAMES := {
	"hero": "主人公",
	"real_hero": "本物の勇者",
	"knight": "闇の騎士",
	"eye": "ブライト",
	"bright": "ブライト",
	"sena": "狩人のセナ",
	"mina": "ミナ",
	"mayor": "町長のバルド",
	"hana": "ハナ",
	"granny": "おばあさん",
	"king": "闇の騎士",
	"boss_voice": "闇の騎士",
	"voice": "記憶の声",
	"far": "？？？",
}

const BRIGHT_INTRO := [
	"……来たか、偽物の勇者。\n捨て駒が、\nよくここまで登った。",
	"勇者の魂は、もう我の一部だ。\nお前の役目は、\nとうに終わっている。",
]
const BRIGHT_ANSWER := "返してもらうぞ。\nあいつの魂も、\nみんなの記憶も。"

## 塔の目の話し手の名前。闇の騎士を倒して、主人公が名前を思い出すまでは「塔の目」（2027-01-02 ユーザー）。known は、思い出したあとか。
static func eye_name(known: bool) -> String:
	return "ブライト" if known else "塔の目"

## 一度だけの場面を見たことを覚える run.flags のキー
static func seen_flag(id: String) -> String:
	return "scene:" + id

## エリアに着いたときに見せる場面（なければ ""）。seen は run.flags、boss_alive はそのエリアのボスがいるか。
static func on_arrive(area_id: String, seen: Dictionary, boss_alive: bool) -> String:
	var id: String = {"tw_3": "king_intro", "tw_4": "bright_intro"}.get(area_id, "")
	if id == "" or seen.get(seen_flag(id), false) or not boss_alive:
		return ""
	return id

## 近づくと始まる、人との場面（人の id → 場面の id）
const MEET := {"sena_tower": "sena_tower", "mina_gate": "mina_gate"}
## 話の条件（Story.talk_key）で場面が変わる人（人の id → {条件: 場面の id}）
const MEET_BY_KEY := {
	"trav_mt": {"mem_mt": "mt_truth", "giant": ""},
	"trav_gr": {"mem_gr": "gr_truth"},
	"trav_lv": {"mem_lv": "lv_truth"},
	"gord": {"mem_cs": "cs_truth"},
	"mina_gate": {"resolved": ""},
	"mina": {"mems": "mina_guilt", "dark_king": "mina_guilt"},
}

static func meet_scene(id: String, key: String) -> String:
	return MEET_BY_KEY.get(id, {}).get(key, MEET.get(id, ""))

const MEET_RANGE := 72.0

## すべての場面の id（テストと画面の確認に使う）
static func all_ids() -> Array:
	var out := [
		"prologue", "wake", "sena_tower",
		"king_intro", "king_reveal", "king_alone", "valley_truth", "bright_intro", "lord_shard",
		"boss_beat", "bad_end", "true_end",
	] + StoryRaid.IDS + StoryRecall.all_ids() + StoryMina.all_ids() + StoryRegions.all_ids()
	for i in Story.FRAGMENTS.size():
		out.append("frag:%d" % (i + 1))
	for i in Story.BRIGHT_VOICE.size():
		out.append("voice:%d" % (i + 1))
	return out

## 場面を作る。ctx：pages（人の言葉）・got（かけらの数）・known（反転を知っているか）・points（場所）
static func build(id: String, ctx := {}) -> Dictionary:
	var out := {}
	var pts: Dictionary = ctx.get("points", {})
	if id.begins_with("frag:"):
		var n := int(id.trim_prefix("frag:"))
		var known: bool = ctx.get("known", true)
		out = {"steps": _dark_fragment(n, int(ctx.get("got", 1))) if Story.is_dark(n, known) else _fragment(n, int(ctx.get("got", 1))) + _thought(n, known), "names": {"voice": Story.fragment_voice(n, known)}}
	elif id.begins_with("voice:"):
		var v := int(id.trim_prefix("voice:"))
		out = {"steps": _voice(v), "names": {"eye": eye_name(v > 5)}}
	elif id.begins_with("prologue"):
		out = {"steps": StoryOpening.steps(int(id.trim_prefix("prologue").trim_prefix(":"))), "names": StoryOpening.NAMES, "black": true}
	elif StoryRegions.has(id):
		out = {"steps": StoryRegions.steps(id, ctx.get("pages", [])), "people": StoryRegions.people(id), "names": StoryRegions.NAMES.duplicate()}
		out["names"]["eye"] = eye_name(not id.ends_with("_after"))
		if id.ends_with("_after") and ctx.get("voice", 0) > 0:
			out["steps"] += _voice(ctx["voice"])
	elif StoryRecall.has(id):
		out = {"steps": StoryRecall.steps(id), "names": StoryRecall.NAMES.duplicate()}
	elif StoryRaid.has(id):
		out = {"steps": StoryRaid.steps(id, ctx.get("soup", false)), "names": StoryRaid.NAMES.duplicate()}
	elif StoryMina.has(id):
		out = {"steps": StoryMina.steps(id, ctx.get("pages", [])), "people": StoryMina.people(id), "names": StoryMina.NAMES.duplicate(), "black": StoryMina.black(id)}
	else:
		match id:
			"wake": out = {"steps": _wake(ctx.get("pages", []), ctx.get("gift", false)), "people": ["sena", "mina"], "black": true}
			"sena_tower": out = {"steps": _sena_tower(ctx["pages"]), "people": ["sena_tower"]}
			"king_intro": out = {"steps": StoryKing.intro(pts), "hide_bosses": true}
			"king_reveal": out = {"steps": StoryKing.reveal(pts), "names": StoryKing.NAMES.duplicate()}
			"king_alone": out = {"steps": StoryKing.alone(pts, ctx.get("dreams", true)), "names": StoryKing.NAMES.duplicate()}
			"valley_truth": out = {"steps": StoryValley.truth(pts, ctx.get("mems", true), ctx.get("raid", true)), "names": StoryValley.NAMES.duplicate()}
			"bright_intro": out = {"steps": _bright_intro()}
			"lord_shard": out = {"steps": _lord_shard()}
			"boss_beat": out = {"steps": _boss_beat(ctx["pages"], ctx.get("dark", true)), "names": {}}
			"bad_end", "true_end": out = {"steps": StoryEnding.steps(id, ctx)}
	if ctx.has("points"):
		out["points"] = ctx["points"]
	if ctx.has("from"):
		var n: int = ctx["from"]
		for i in out["steps"].size():
			if out["steps"][i][0] == "stage":
				n -= 1
				if n == 0:
					out["steps"] = out["steps"].slice(i)
					break
	return out

# ---------------------------------------------------------------- はじまり

## 旅立ち（wake）：セナの言葉（Story.PEOPLE の sena、はじめの話）の間にはさむ、主人公の返事。番号は、そのページのあと。
const WAKE_ANSWERS := {
	0: "記憶も力も、\nあの目に取られたんだろ。\nなら、取り返しに行く。",
	1: "……なら、そいつらが先だな。",
}
## 見送るミナの言葉と、主人公の返事
const WAKE_MINA := [
	"……ほんとに、\n行っちゃうんだね。",
	"スープ、作って待ってるから。\n……ちゃんと、帰ってきてよ。",
]
const WAKE_HERO := "……ああ。行ってくる。"

## ミナが走ってきて、また走っていく所（町の西の通り。家は主人公の家のそば）
const MINA_FROM := Vector2(9.5, 16)

## プロローグ直後のはじまりの町（その場）。自分の記憶と力を取り返すために町を出る。セナから鉤縄を受け取り、ミナに見送られる。
static func _wake(pages: Array, gift: bool) -> Array:
	var out := [
		["bgm", "town"], ["hide", "mina"], ["cam", "hero", 0.01], ["face", "hero", S], ["fade&", 1.0, 1.0], ["title&", "次の朝", 2.0], ["wait", 1.0],
		["walk", "sena", "hero", 48.0], ["face", "sena", "hero"], ["emote&", "hero", "!"], ["face", "hero", "sena"],
	]
	for i in pages.size():
		if gift and i == pages.size() - 1:
			out.append_array([["pose", "hero", "raise"], ["sfx", "chest"], ["emote&", "hero", "light", 1.8]])
		out.append(["say", "sena", pages[i]])
		if WAKE_ANSWERS.has(i) and i < pages.size() - 1:
			out.append_array([["emote&", "hero", "dots", 1.0], ["say", "hero", WAKE_ANSWERS[i]]])
	out.append_array([
		["pose", "hero", ""], ["place", "mina", MINA_FROM], ["show", "mina"], ["emote&", "mina", "!"],
		["walk&", "mina", "hero", 84.0], ["wait", 0.6], ["face", "hero", "mina"], ["emote&", "hero", "!"], ["sync"],
		["say", "mina", WAKE_MINA[0]], ["say", "mina", WAKE_MINA[1]],
		["say", "hero", WAKE_HERO], ["hop", "mina"],
		["walk", "mina", MINA_FROM, 100.0], ["hide", "mina"],
	])
	return out

# ---------------------------------------------------------------- セナ・ボスの前

static func _sena_tower(p: Array) -> Array:
	var id := "sena_tower"
	return [
		["emote", id, "!"], ["follow", id], ["walk", id, "hero", 74.0], ["face", "hero", id], ["say", id, p[0]],
		["face", id, "tower"], ["emote", id, "dots", 1.2], ["say", id, p[1]], ["face", id, "hero"], ["say", id, p[2]],
		["face", "hero", "tower"], ["emote", "hero", "light"], ["face", "hero", id], ["say", id, p[3]], ["face", id, "exit"],
	]

static func _bright_intro() -> Array:
	return [
		["bgm", ""], ["walk", "hero", "step_in", 34.0], ["emote", "hero", "!"], ["cam", "boss", 1.4],
		["light", "boss", 80], ["sfx", "seal"], ["grains", "boss", GOLD, 40, 36.0, 30.0], ["turn&", 0.5, 6.0],
		["say", "bright", BRIGHT_INTRO[0]], ["cam", "hero", 0.7], ["light", "hero", 46], ["flow", "boss", "hero", DARK, 24], ["wait", 0.7],
		["say", "bright", BRIGHT_INTRO[1]], ["pose", "hero", "sword"], ["say", "hero", BRIGHT_ANSWER], ["pose", "hero", ""],
		["cam", "boss", 0.6], ["bgm", "last"], ["fx", "beam", "boss"], ["flash", 0.35], ["shake", 3.5], ["wait", 0.7], ["cam", "hero", 0.5],
	]

# ---------------------------------------------------------------- ボスのあと

static func _boss_beat(p: Array, dark: bool) -> Array:
	var c := DARK if dark else PALE
	var out := [["face", "hero", "boss"], ["cam&", "boss", 0.8], ["walk", "hero", "boss", 40.0], ["wait", 0.4],
		["grains", "boss", c, 34, 14.0, 40.0, 2.0], ["sfx", "seal", -8.0], ["turn&", 0.35, 5.0]]
	for i in p.size():
		if i == 1:
			out.append_array([["grains", "boss", c, 24, 40.0, 60.0, 1.8], ["emote&", "hero", "dots", 1.6]])
		out.append(["say", "", p[i]])
	return out

# ---------------------------------------------------------------- 記憶のかけら（1〜6：本物の勇者／7〜12：闇の騎士・魂入れ替え）

static func _memory(set_name: String, air: String, cam: Vector2, actors: Dictionary, o := {}) -> Array:
	var st := {"set": set_name, "air": air, "cam": cam, "actors": actors, "tone": 0.72, "bgm": "lullaby", "angle": 0.1}
	st.merge(o, true)
	return ["stage", st]

static func _frag_title(n: int, got: int) -> Array:
	return ["title&", "記憶のかけら %d（%d / %d）" % [n, got, Story.FRAGMENTS.size()], 2.2]

## 反転前の7〜12で聞こえる音（ノイズの記憶）
const DARK_SOUNDS := {
	7: ["seal", "stomp"],
	8: ["magic", "growl"],
	9: ["flash", "crack"],
	10: ["land", "land"],
	11: ["block", "seal"],
	12: ["rest", "seal"],
}

## 反転前の7〜12：映像はノイズで伏せられ、音と断片だけが届く。
static func _dark_fragment(n: int, got: int) -> Array:
	var bgm := "lullaby_sad" if n >= 11 else "mist"
	return [
		["fade", 0.0, 0.6], ["bgm", bgm], _frag_title(n, got), ["wait", 1.2],
		["say", "", Story.DARK_FRAG],
		["sfx", DARK_SOUNDS[n][0], -4.0], ["wait", 0.6],
		["sfx", DARK_SOUNDS[n][1], -4.0], ["wait", 0.5],
		["say", "voice", Story.DARK_FRAGS[n]],
		["wait", 0.4], ["fade", 1.0, 0.7], ["emote", "hero", "dots", 1.4],
	]

## 見おわって目を開けた主人公のひとこと（ない番号では、何も足さない）。
static func _thought(n: int, known: bool) -> Array:
	var t := Story.fragment_thought(n, known)
	return [["fade", 0.0, 0.7], ["wait", 0.3], ["say", "hero", t]] if t != "" else []

## 1体目のぬしのいた所に落ちている、記憶のかけらを拾う（その場。このあと frag:N が続く）。
static func _lord_shard() -> Array:
	return [
		["spawn", "shard", "mote_light", "boss"], ["float&", "shard", 8.0], ["light", "shard", 60], ["sfx", "seal", -6.0],
		["face", "hero", "boss"], ["emote", "hero", "?", 1.0], ["cam&", "boss", 0.8],
		["say", "", "ぬしのいた所に、\n光るかけらが残っている。"],
		["walk", "hero", "beside_boss", 44.0], ["face", "hero", "boss"], ["pose", "hero", "reach"], ["wait", 0.4],
		["sfx", "chest"], ["light", "shard", 120], ["say", "hero", "……なんだ、これ。\nあたたかい。"],
		["flash", 0.5], ["hide", "shard"],
	]

static func _fragment(n: int, got: int) -> Array:
	var t := Story.fragment(n)
	var title := _frag_title(n, got)
	match n:
		1:  # 本物の勇者：出発の朝、ミナへの言葉
			var a := {"f": ["fire", Vector2(14.5, 7.8)], "real_hero": ["hero", Vector2(13.4, 9.0), E], "mina": ["mina", Vector2(15.8, 9.0), W]}
			return [_memory("village", "dusk", Vector2(14.7, 8.6), a), title,
				["light", "f", 80], ["walk", "real_hero", Vector2(14.2, 9.0), 32.0], ["emote&", "mina", "dots", 1.2],
				["say", "voice", t], ["emote&", "mina", "tear", 1.4], ["wait", 0.5]]
		2:  # 本物の勇者：困った人を放っておけない優しさ
			var a := {"f": ["fire", Vector2(14.5, 7.8)], "real_hero": ["hero", Vector2(14.2, 9.0), E], "hana": ["child", Vector2(15.8, 9.0), W], "granny": ["granny", Vector2(13.0, 9.4), E]}
			return [_memory("village", "dawn", Vector2(14.7, 8.6), a), title,
				["light", "f", 80], ["pose", "real_hero", "reach"], ["hop&", "hana"],
				["say", "voice", t], ["emote&", "hana", "heart", 1.4], ["pose", "real_hero", ""], ["wait", 0.5]]
		3:  # 本物の勇者：旅立つ前、セナに町を頼む
			var a := {"f": ["fire", Vector2(14.5, 7.8)], "real_hero": ["hero", Vector2(13.6, 9.6), E], "sena": ["hunter", Vector2(15.2, 9.6), W],
				"hana": ["child", Vector2(12.0, 7.8), S], "granny": ["granny", Vector2(11.0, 7.8), E]}
			return [_memory("village", "dusk", Vector2(14.0, 8.6), a), title,
				["light", "f", 80], ["hop&", "hana", 2], ["face", "real_hero", "hana"], ["wait", 0.8], ["face", "real_hero", "sena"],
				["say", "voice", t], ["emote&", "sena", "dots", 1.2], ["wait", 0.5]]
		4:  # 本物の勇者：各地で広がる忘却の病
			var a := {"real_hero": ["hero", Vector2(7.0, 7.6), E], "p1": ["traveler", Vector2(9.6, 7.4), W], "p2": ["granny", Vector2(10.8, 7.8), W, "kneel"]}
			return [_memory("plain", "dusk", Vector2(8.5, 6.8), a, {"bgm": "lullaby_sad"}), title,
				["grains", "p2", DARK, 24, 20.0, 26.0, 1.8], ["walk", "real_hero", Vector2(9.4, 7.8), 46.0], ["pose", "real_hero", "kneel"],
				["say", "voice", t], ["emote&", "p1", "tear", 1.4], ["wait", 0.5]]
		5:  # 本物の勇者：ふるえながら、塔へ向かう
			var a := {"real_hero": ["hero", Vector2(7.5, 9.4), N]}
			return [_memory("tower_foot", "omen", Vector2(7.5, 7.4), a, {"bgm": "tower"}), title,
				["light", "real_hero", 50], ["shiver", "real_hero", 1.0], ["say", "voice", t],
				["pose", "real_hero", "sword"], ["sfx", "sword", -8.0], ["walk", "real_hero", Vector2(7.5, 6.6), 34.0], ["wait", 0.4]]
		6:  # 本物の勇者：最上階前で黒鎧と剣を交え、白い光に裂かれる
			var a := {"eye": ["eye", Vector2(6.0, 4.0), S, "open", 6.0], "real_hero": ["hero", Vector2(4.4, 7.4), E, "sword"], "knight": ["king", Vector2(7.6, 7.4), W, "sword"]}
			return [_memory("tower_top", "omen", Vector2(6.0, 5.6), a, {"bgm": "last"}), title,
				["walk&", "real_hero", Vector2(4.9, 7.4), 48.0], ["walk", "knight", Vector2(7.2, 7.4), 48.0],
				["sfx", "strike"], ["flash", 0.3], ["shake", 2.2], ["flow", "eye", "real_hero", DARK, 40],
				["pose", "real_hero", "kneel"], ["say", "voice", t], ["wait", 0.5]]
		7:  # 闇の騎士：4つの美徳を選別して奪えという命令
			var a := {"eye": ["eye", Vector2(6.0, 4.0), S, "open", 6.0], "knight": ["king", Vector2(6.0, 7.4), N, "kneel"]}
			return [_memory("tower_top", "omen", Vector2(6.0, 5.6), a, {"bgm": "tower"}), title,
				["light", "eye", 76], ["flow", "eye", "knight", DARK, 44], ["shiver", "knight", 1.2],
				["say", "voice", t], ["pose", "knight", ""], ["wait", 0.5]]
		8:  # 闇の騎士：不要な記憶は霧の谷へ捨てられ、綺麗なものだけが塔へ上がる
			var a := {"knight": ["king", Vector2(6.4, 6.0), E], "m1": ["mote_dark", Vector2(9.4, 5.4), S, "", 8.0], "m2": ["mote_light", Vector2(9.8, 6.6), S, "", 12.0]}
			return [_memory("mist", "night", Vector2(8.0, 5.8), a, {"bgm": "mist"}), title,
				["grains", "m1", DARK, 30, 26.0, 14.0, 2.0], ["grains", "m2", GOLD, 30, 16.0, 48.0, 2.0],
				["say", "voice", t], ["wait", 0.5]]
		9:  # 闇の騎士：勇者に追い詰められ、目が魂を入れ替えた
			var a := {"eye": ["eye", Vector2(6.0, 4.0), S, "open", 6.0], "real_hero": ["hero", Vector2(4.6, 7.4), E, "sword"], "knight": ["king", Vector2(7.4, 7.4), W, "kneel"]}
			return [_memory("tower_top", "omen", Vector2(6.0, 5.6), a, {"bgm": "last"}), title,
				["flow", "real_hero", "knight", GOLD, 50], ["flow", "knight", "real_hero", DARK, 50],
				["flash", 0.3], ["shake", 2.4], ["morph", "knight", "king_torn"], ["pose", "knight", "hold"],
				["say", "voice", t], ["wait", 0.5]]
		10:  # 闇の騎士：勇者の体へ押し込まれ、記憶を奪われ塔の外へ放り出された
			var a := {"hero": ["hero", Vector2(7.5, 8.4), S, "down"]}
			return [_memory("tower_foot", "night", Vector2(7.5, 8.2), a, {"bgm": "lullaby_sad"}), title,
				["grains", "hero", PALE, 40, 42.0, 14.0, 2.2], ["shiver", "hero", 1.2],
				["say", "voice", t], ["wait", 0.6]]
		11:  # 黒鎧の本物の勇者：左手だけはまだ僕のもの
			var a := {"knight": ["king_torn", Vector2(8.0, 6.0), S, "hold"]}
			return [_memory("mist", "night", Vector2(8.0, 5.6), a, {"bgm": "lullaby_sad"}), title,
				["light", "knight", 46], ["shiver", "knight", 1.4],
				["say", "voice", t], ["grains", "knight", GOLD, 24, 18.0, 26.0, 1.8], ["wait", 0.5]]
		_:  # 黒鎧の本物の勇者：絶対にキミを斬らない、みんなを頼んだよ
			var a := {"eye": ["eye", Vector2(6.0, 4.0), S, "half", 6.0], "knight": ["king_torn", Vector2(6.0, 7.4), S, "grip"]}
			return [_memory("tower_top", "night", Vector2(6.0, 5.6), a, {"bgm": "lullaby_sad"}), title,
				["light", "knight", 44], ["ember", "knight", 1.0],
				["say", "voice", t], ["pose", "knight", "kneel"],
				["grains", "knight", GOLD, 36, 22.0, 38.0, 2.0], ["wait", 0.6]]

# ---------------------------------------------------------------- ブライトの囁き（1〜4：第1部ミスリード／5：双子／6〜7：第2部不穏）

static func _eye_stage(state: String, o := {}) -> Array:
	var st := {"set": "tower_top", "air": "omen", "cam": Vector2(6, 3.9), "angle": 0.0, "bgm": "tower", "actors": {"eye": ["eye", Vector2(6, 4), S, state, 6.0]}}
	st.merge(o, true)
	return ["stage", st]

static func _voice(n: int) -> Array:
	var p: Array = Story.BRIGHT_VOICE[n - 1]
	match n:
		1:  # 第1部：忘れるのは楽だろう、と言う
			return [
				_eye_stage("half", {"actors": {
					"eye": ["eye", Vector2(6, 4), S, "half", 6.0],
					"m1": ["mote_light", Vector2(3, 7), S, "", 10.0],
					"m2": ["mote_light", Vector2(9, 7), S, "", 10.0],
					"m3": ["mote_light", Vector2(2.6, 4), S, "", 10.0],
					"m4": ["mote_light", Vector2(9.4, 4), S, "", 10.0],
				}}),
				["wait", 0.4], ["sfx", "crack"], ["grains", "m1", DARK, 30], ["vanish", "m1", 0.6],
				["say", "eye", p[0]],
				["pose", "eye", "open"], ["sfx", "flash"], ["say", "eye", p[1]],
				["shiver&", "eye", 1.0], ["say", "eye", p[2]],
			]
		2:  # 第1部：町で笑っている主人公を、塔の上から見ている
			return [
				_memory("village", "dusk", Vector2(14.5, 9.0), {
					"fire": ["fire", Vector2(14.5, 7.8)],
					"hero": ["hero", Vector2(13.0, 9.0), E],
					"mina": ["mina", Vector2(16.0, 9.0), W],
					"hana": ["child", Vector2(14.5, 10.2), N],
				}, {"bgm": "tower", "tone": 0.55}),
				["light", "fire", 60], ["hop&", "hana"], ["emote&", "mina", "heart", 1.4],
				["say", "eye", p[0]],
				["say", "eye", p[1]],
				_eye_stage("half", {"cam": Vector2(6, 4.4)}), ["light", "eye", 80],
				["pose", "eye", "open"], ["shake", 1.2], ["say", "eye", p[2]],
			]
		3:  # 第1部：塔へ近づいていく足音
			return [
				_memory("tower_foot", "omen", Vector2(7.5, 7.4), {"hero": ["hero", Vector2(7.5, 8.9), N]}, {"bgm": "last", "tone": 0.5}),
				["light", "hero", 44], ["walk&", "hero", Vector2(7.5, 7.0), 8.0],
				["say", "eye", p[0]],
				["say", "eye", p[1]],
				_eye_stage("half", {"cam": Vector2(6, 4.4), "bgm": "last"}), ["light", "eye", 80],
				["pose", "eye", "open"], ["shake", 1.2], ["say", "eye", p[2]],
			]
		4:  # 第1部：4つの封印が解け、主人公が苛立つ
			return [
				_eye_stage("open", {"cam": Vector2(6, 4.7), "tone": 0.5, "bgm": "last"}),
				["light", "eye", 82], ["say", "eye", p[0]],
				["pose", "eye", "half"], ["say", "eye", p[1]],
				["pose", "eye", "open"], ["shake", 1.2], ["say", "eye", p[2]],
				["stage", {"set": "plain", "air": "night", "cam": Vector2(8.5, 8.0), "angle": 0.2, "bgm": "lullaby_sad", "actors": {"hero": ["hero", Vector2(10.8, 8.4), W]}}],
				["light", "hero", 44], ["walk", "hero", Vector2(9.0, 8.4), 24.0], ["shiver", "hero", 0.7],
				["emote", "hero", "dots", 1.4], ["say", "hero", Story.DOUBT[0]],
				["face", "hero", N], ["wait", 0.4], ["say", "hero", Story.DOUBT[1]],
			]
		5:  # 双子（ルクス＆ノクス）：鏡と器の違和感
			return [
				_eye_stage("half", {"cam": Vector2(6, 5.8), "bgm": "tower", "actors": {
					"eye": ["eye", Vector2(6, 4.0), S, "half", 6.0],
					"lux": ["lux", Vector2(4.2, 7.6), E],
					"nox": ["nox", Vector2(7.8, 7.6), W],
					"hero": ["hero", Vector2(6.0, 8.2), N],
				}}),
				["say", "eye", p[0]],
				["face", "hero", "lux"], ["wait", 0.25], ["face", "hero", "nox"], ["emote", "hero", "?", 1.0],
				["say", "eye", p[1]],
				["vanish&", "lux", 0.8], ["vanish&", "nox", 0.8],
				["pose", "eye", "open"], ["say", "eye", p[2]],
			]
		6:  # 闇の騎士撃破後：捨て駒への嘲笑と完璧な核
			return [
				_eye_stage("open", {"cam": Vector2(6, 5.6), "bgm": "last", "dark": true, "actors": {
					"eye": ["eye", Vector2(6, 4.0), S, "open", 6.0],
					"soul": ["mote_light", Vector2(6.0, 8.2), N, "", 10.0],
				}}),
				["light", "eye", 90], ["light", "soul", 56], ["shake", 1.8],
				["say", "eye", p[0]],
				["flow", "soul", "eye", GOLD, 55], ["vanish&", "soul", 1.0], ["say", "eye", p[1]],
				["fx", "beam", "eye"], ["flash", 0.25], ["say", "eye", p[2]],
			]
		_:  # クロノ撃破後：最後の仕上げ
			return [
				_eye_stage("open", {"cam": Vector2(6, 5.6), "bgm": "last", "dark": true, "actors": {
					"eye": ["eye", Vector2(6, 4.0), S, "open", 6.0],
					"m1": ["mote_light", Vector2(3.4, 7.4), N, "", 10.0],
					"m2": ["mote_light", Vector2(5.0, 8.6), N, "", 10.0],
					"m3": ["mote_light", Vector2(7.0, 8.6), N, "", 10.0],
					"m4": ["mote_light", Vector2(8.6, 7.4), N, "", 10.0],
				}}),
				["light", "eye", 96], ["shake", 1.8],
				["say", "eye", p[0]],
				["flow", "m1", "eye", GOLD, 24], ["flow", "m2", "eye", GOLD, 24],
				["flow", "m3", "eye", GOLD, 24], ["flow", "m4", "eye", GOLD, 24],
				["say", "eye", p[1]],
				["fx", "beam", "eye"], ["flash", 0.3], ["shake", 2.5], ["say", "eye", p[2]],
			]
