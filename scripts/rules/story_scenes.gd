class_name StoryScenes
extends RefCounted
## イベントシーンの中身（2026-12-22、ユーザーの「ストーリーがテキストだけで進むせいで単調すぎる。ドットの映像や、
## ドラクエみたいに画面内でキャラクターが動いてもいい」）。言葉は Story のもの（ユーザーが決めた筋）をそのまま使い、
## 動き・カメラ・舞台と、ボスの前の短い言葉（BRIGHT_INTRO・HOME_VISION）はClaudeが決めた【提案】。
## ミナの話で思い出す場面は StoryMina、闇の王（ガルド）の場面は StoryKing、塔の上の終わりは StoryEnding、地方の話は StoryRegions、はじまりは StoryOpening。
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
const NAMES := {"garde": "ガルド", "lina": "母 リナ", "dan": "父 ダン", "sena": "狩人のセナ", "king": "黒いよろいの王",
	"eye": "ブライトの声", "voice": "ガルドの記憶", "boss_voice": "闇の王", "bright": "ブライト", "far": "？？？",
	"kid1": "友だちの ミナ", "mina": "ミナ", "keeper": "むかしの 灯り守"}

## 母リナの子守歌（村の人が、塔の目を眠らせるときに歌った歌）【提案】
const SONG := [
	"♪ ねむれ ねむれ 塔の目よ\n　 うらも おもても ゆめのなか",
	"♪ ねむれ ねむれ 灯りの子\n　 うらも おもても 見ておいで",
	"♪ 胸の おくにも ひとつずつ\n　 ちいさな 灯り ともるもの",
]

const BRIGHT_INTRO := ["……ようやく 来たか。\nわたしの かけらを 持つ子よ。", "見せて みろ。\nおまえの 目に 映る ものを。"]
## 焼けた村に はじめて帰ったとき
const HOME_VISION := "……胸の 灯りが、\nあの日の 村を 映した。"
const HOME_KING := "火の きえた 広場に、\n黒い 王が 立って いる。\n……お墓の ほうを むいて。"

## いまの村の跡（舞台 ruin）に、いつもある物：開いた裏口・もえつきた火・お墓（2026-12-27。歩ける mv_5 と同じ所）。
static func ruin_actors(more := {}, lit := false) -> Dictionary:
	var out := {"gate": ["backgate_open", Vector2(VillagePlaces.GATE), S], "lantern": ["lantern" if lit else "lantern_off", VillagePlaces.FIRE],
		"g1": ["grave", Vector2(VillagePlaces.GRAVE_DAN)], "g2": ["grave", Vector2(VillagePlaces.GRAVE_LINA)], "g3": ["grave", Vector2(VillagePlaces.GRAVE_ALL)]}
	out.merge(more, true)
	return out

## 一度だけの場面を見たことを覚える run.flags のキー
static func seen_flag(id: String) -> String:
	return "scene:" + id

## エリアに着いたときに見せる場面（なければ ""）。seen は run.flags、boss_alive はそのエリアのボスがいるか。
static func on_arrive(area_id: String, seen: Dictionary, boss_alive: bool) -> String:
	var id: String = {"tw_4": "bright_intro"}.get(area_id, "")
	if id == "" or seen.get(seen_flag(id), false) or not boss_alive:
		return ""
	return id

## 村の跡で、そこまで歩いたら始まる場面（2026-12-27）。裏口をくぐると、あの日の村（home）。広場の王に近づくと、向かいあう（king_intro）。
## cell は舞台のマス（VillagePlaces.OFFSET を引いたもの）、near_king は王に気づかれる近さか。
static func on_spot(area_id: String, cell: Vector2i, seen: Dictionary, boss_alive: bool, near_king: bool) -> String:
	if area_id != VillagePlaces.AREA or cell.y < VillagePlaces.GATE.y:
		return ""
	if not seen.get(seen_flag("home"), false):
		return "home"
	return "king_intro" if boss_alive and near_king and not seen.get(seen_flag("king_intro"), false) else ""

## 近づくと始まる、人との場面（人の id → 場面の id）
const MEET := {"sena_fort": "sena_fort", "sena_tower": "sena_tower", "trav_mt": "mt_tale", "mina_gate": "mina_gate"}
## 話の条件（Story.talk_key）で場面が変わる人（人の id → {条件: 場面の id}。2026-12-26）
const MEET_BY_KEY := {"trav_mt": {"mem_mt": "mt_truth", "giant": ""}, "trav_gr": {"mem_gr": "gr_truth"}, "trav_lv": {"mem_lv": "lv_truth"}, "gord": {"mem_cs": "cs_truth"},
	"mina": {"regions": "mina_song"}, "helmet": {"all_frags": "garde_late"}}

static func meet_scene(id: String, key: String) -> String:
	return MEET_BY_KEY.get(id, {}).get(key, MEET.get(id, ""))

const MEET_RANGE := 72.0

## すべての場面の id（テストと画面の確認に使う）
static func all_ids() -> Array:
	var out := ["prologue", "wake", "home", "sena_fort", "sena_tower", "king_intro", "charm", "bright_intro", "king_fall", "garde", "garde_late",
		"boss_beat", "bad_end", "true_prelude", "end_break", "end_sleep"] + StoryRecall.all_ids() + StoryMina.all_ids() + StoryRegions.all_ids()
	for i in Story.FRAGMENTS.size():
		out.append("frag:%d" % (i + 1))
	for i in Story.BRIGHT_VOICE.size():
		out.append("voice:%d" % (i + 1))
	return out

## 場面を作る。ctx：pages（人の言葉）・got（かけらの数）・known（王がガルドだと知っている）・points（場所）
static func build(id: String, ctx := {}) -> Dictionary:
	var out := {}
	var pts: Dictionary = ctx.get("points", {})
	if id.begins_with("frag:"):
		var n := int(id.trim_prefix("frag:"))
		var known: bool = ctx.get("known", true)
		out = {"steps": _dark_fragment(n, int(ctx.get("got", 1))) if Story.is_dark(n, known) else _fragment(n, int(ctx.get("got", 1))), "names": {"voice": Story.fragment_voice(n, known)}}
	elif id.begins_with("voice:"):
		out = {"steps": _voice(int(id.trim_prefix("voice:")))}
	elif id.begins_with("prologue"):
		out = {"steps": StoryOpening.steps(int(id.trim_prefix("prologue").trim_prefix(":"))), "names": StoryOpening.NAMES, "black": true}
	elif StoryRegions.has(id):
		out = {"steps": StoryRegions.steps(id, ctx.get("pages", [])), "people": StoryRegions.people(id), "names": StoryRegions.NAMES.duplicate()}
		if id.ends_with("_after") and ctx.get("voice", 0) > 0:  # 絵のあとに、ブライトの声が続く
			out["steps"] += _voice(ctx["voice"])
	elif StoryRecall.has(id):
		out = {"steps": StoryRecall.steps(id), "names": StoryRecall.NAMES.duplicate()}
	elif StoryMina.has(id):
		out = {"steps": StoryMina.steps(id, ctx.get("pages", [])), "people": StoryMina.people(id), "names": StoryMina.NAMES.duplicate(), "black": StoryMina.black(id)}
	else:
		match id:
			"wake": out = {"steps": _wake(ctx.get("pages", []), ctx.get("gift", false)), "people": ["sena", "mina"], "black": true}
			"home": out = {"steps": _home()}
			"sena_fort": out = {"steps": _sena_fort(ctx["pages"]), "people": ["sena_fort"]}
			"sena_tower": out = {"steps": _sena_tower(ctx["pages"]), "people": ["sena_tower"]}
			"king_intro": out = {"steps": StoryKing.intro(pts), "hide_bosses": true}
			"charm": out = {"steps": StoryKing.charm(), "names": StoryKing.CHARM_NAMES.duplicate()}
			"bright_intro": out = {"steps": _bright_intro()}
			"king_fall": out = {"steps": StoryKing.fall(pts), "names": StoryKing.NAMES.duplicate()}
			"garde": out = {"steps": StoryKing.garde(), "names": StoryKing.NAMES.duplicate()}
			"garde_late": out = {"steps": StoryKing.late(pts), "people": ["helmet"], "names": StoryKing.NAMES.duplicate()}
			"boss_beat": out = {"steps": _boss_beat(ctx["pages"], ctx.get("dark", true)), "names": {}}
			"bad_end": out = {"steps": StoryEnding.steps(id, ctx)}
			"true_prelude": out = {"steps": StoryEnding.steps(id, ctx), "hold": true}
			"end_break", "end_sleep": out = {"steps": StoryEnding.steps(id, ctx)}
	if ctx.has("points"):
		out["points"] = ctx["points"]
	if ctx.has("from"):  # 確認用：何番目かの舞台から始める（--scene=mt_after@2）
		var n: int = ctx["from"]
		for i in out["steps"].size():
			if out["steps"][i][0] == "stage":
				n -= 1
				if n == 0:
					out["steps"] = out["steps"].slice(i)
					break
	return out

# ---------------------------------------------------------------- はじまり

static func _village(air: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": "village", "air": air, "cam": Vector2(14.5, 8.0), "angle": 0.12, "actors": {"lantern": ["lantern", Vector2(14.5, 8.0)]}}
	st["actors"].merge(actors, true)
	st.merge(o, true)
	return ["stage", st]

## 十年後のミナが、旅に出る主人公に言うこと（wake のさいご）【提案】
const WAKE_MINA := ["あっ、いた！\n……やっぱり、行くんだ。", "わたしは 町で 待ってる。\nだから、ちゃんと\n帰って きてね。", "あしたも いっしょに あそぼう、\nって お願い したんだから。\nながれぼしに！"]

## ミナが走ってきて、また走っていく所（町の西の通り。家は主人公の家のそば）
const MINA_FROM := Vector2(9.5, 16)

## 十年後のはじまりの町（その場）。「その後の ことは、覚えて いない」から、そのままセナとの話で始まる（ユーザーの決定、2026-12-26 夜）。
static func _wake(pages: Array, gift: bool) -> Array:
	var out := [
		["bgm", "town"], ["hide", "mina"], ["cam", "hero", 0.01], ["face", "hero", S], ["fade&", 1.0, 1.2], ["title&", "はじまりの町", 2.6], ["wait", 1.3],
		["light", "hero", 44], ["emote", "hero", "dots", 1.4],  # まだ、胸の灯りに 昔の日を見ている
		["walk", "sena", "hero", 44.0], ["face", "sena", "hero"], ["emote&", "hero", "!"], ["face", "hero", "sena"],
	]
	for i in pages.size():
		if i == 1:
			out.append_array([["light", "hero", 0], ["face", "sena", S], ["emote&", "sena", "dots", 1.6]])
		if i == 2:
			out.append_array([["face", "sena", "hero"], ["emote&", "hero", "dots", 1.6]])
		if gift and i == pages.size() - 1:
			out.append_array([["pose", "hero", "raise"], ["sfx", "chest"], ["emote&", "hero", "light", 2.0]])
		out.append(["say", "sena", pages[i]])
	out.append_array([["pose", "hero", ""], ["place", "mina", MINA_FROM], ["show", "mina"], ["emote&", "mina", "!"], ["walk&", "mina", "hero", 84.0], ["wait", 0.6], ["face", "hero", "mina"], ["emote&", "hero", "!"], ["sync"], ["say", "mina", WAKE_MINA[0]], ["hop&", "mina"], ["say", "mina", WAKE_MINA[1]], ["emote&", "hero", "heart", 1.6], ["say", "mina", WAKE_MINA[2]], ["hop", "mina"], ["walk", "mina", MINA_FROM, 100.0], ["hide", "mina"]])
	return out

# ---------------------------------------------------------------- 焼けた村・セナ・ボスの前

static func _home() -> Array:
	return [
		StoryRecall._village("eve3", {  # 受け継ぐ前の日なので、平らな絵で見せる
			"dan": ["dan", Vector2(18, 6.6), S], "lina": ["lina", Vector2(14.5, 9.6), S], "kid": ["kid", Vector2(12.5, 10.4), E],
			"kid1": ["mina_kid", Vector2(13.6, 10.4), W], "elder": ["elder", Vector2(10, 7), S], "granny": ["granny", Vector2(11, 7), W],
		}),
		["emote&", "kid1", "note"], ["walk&", "kid1", Vector2(17, 9.6), 50.0], ["walk&", "kid", Vector2(16, 9.8), 46.0],
		["say", "", HOME_VISION],
		["emote&", "kid", "note"], ["walk", "dan", Vector2(15.6, 8.6)], ["face", "dan", "lina"], ["face", "lina", "dan"], ["emote", "lina", "heart"],
		["walk", "kid", "lina", 60.0], ["emote", "kid", "heart"], ["wait", 0.6],
		["grains", "lina", GOLD, 24], ["vanish&", "lina", 1.0], ["vanish&", "dan", 1.0], ["vanish&", "elder", 1.0], ["vanish&", "granny", 1.0],
		["face", "kid", "kid1"], ["face", "kid1", "kid"], ["wait", 0.5], ["vanish&", "kid1", 1.2], ["vanish", "kid", 1.2],
		# いま：裏口をくぐった所。広場まで見わたすと、火の あとに 黒い王が立っている（2026-12-27）
		["stage", {"set": "ruin", "cam": Vector2(11.6, 3.4), "angle": 0.14, "bgm": "mist", "actors": ruin_actors({"hero": ["hero", Vector2(11, 1.8), S], "king": ["king_torn", Vector2(VillagePlaces.KING), N]})}],
		["wait", 0.5], ["walk", "hero", Vector2(12.8, 2.6), 30.0], ["emote", "hero", "dots", 1.6], ["cam", Vector2(14.5, 7.4), 2.4], ["wait", 0.7], ["shiver&", "king", 1.2], ["say", "", HOME_KING],
		["cam", "hero", 1.2], ["emote", "hero", "tear", 1.4], ["wait", 0.3],
	]

static func _sena_fort(p: Array) -> Array:
	var id := "sena_fort"
	if p.size() <= 3:  # もう、王がガルドだと知っている（やられて もどってきたとき）
		return [["emote", id, "!"], ["face", id, "hero"], ["say", id, p[0]], ["face", id, "exit"], ["emote&", id, "dots", 1.5], ["say", id, p[1]], ["walk", id, "hero", 30.0], ["say", id, p[2]], ["emote", "hero", "light"], ["hop", id]]
	return [
		["emote", "hero", "!"], ["cam", id, 0.6], ["face", id, "hero"], ["say", id, p[0]],
		["walk&", "hero", id, 50.0], ["face", id, "exit"], ["emote&", id, "dots", 1.5], ["say", id, p[1]],
		["sync"], ["turn&", 0.35, 6.0], ["say", id, p[2]], ["pose", id, "kneel"], ["say", id, p[3]],
		["pose", id, ""], ["face", id, "hero"], ["hop", id], ["say", id, p[4]],
		["walk", id, "hero", 30.0], ["emote", id, "tear", 1.4], ["say", id, p[5]],
		["face", "hero", id], ["emote", "hero", "light"], ["hop", id], ["say", id, p[6]],
	]

static func _sena_tower(p: Array) -> Array:
	var id := "sena_tower"
	if p.size() <= 4:  # 悪い終わりのあと：無事を喜ぶ
		return [["emote", id, "!"], ["follow", id], ["walk", id, "hero", 74.0], ["say", id, p[0]], ["emote", id, "dots", 1.2], ["say", id, p[1]],
			["face", "hero", id], ["say", id, p[2]], ["emote", "hero", "light"], ["hop", id], ["say", id, p[3]]]
	return [
		["emote", id, "!"], ["say", id, p[0]], ["follow", id], ["walk", id, "hero", 70.0], ["face", "hero", id],
		["face", id, "tower"], ["emote&", id, "dots", 1.4], ["say", id, p[1]],
		["face", id, "hero"], ["hop", id, 2], ["emote&", id, "tear", 1.6], ["say", id, p[2]],
		["wait", 0.3], ["face", "hero", "tower"], ["light", "hero", 46], ["sfx", "seal", -8.0], ["wait", 0.9], ["face", "hero", id],
		["emote", id, "dots", 1.2], ["say", id, p[3]], ["face", id, "exit"], ["say", id, p[4]],
		["face", id, "hero"], ["say", id, p[5]], ["emote", "hero", "light"], ["hop", id],
	]

static func _bright_intro() -> Array:
	return [
		["bgm", ""], ["walk", "hero", "step_in", 34.0], ["emote", "hero", "!"], ["cam", "boss", 1.4],
		["light", "boss", 80], ["sfx", "seal"], ["grains", "boss", GOLD, 40, 36.0, 30.0], ["turn&", 0.5, 6.0],
		["say", "bright", BRIGHT_INTRO[0]], ["cam", "hero", 0.7], ["light", "hero", 46], ["flow", "boss", "hero", GOLD, 24], ["wait", 0.7],
		["say", "bright", BRIGHT_INTRO[1]],
		["cam", "boss", 0.6], ["bgm", "last"], ["fx", "beam", "boss"], ["flash", 0.35], ["shake", 3.5], ["wait", 0.7], ["cam", "hero", 0.5],
	]

# ---------------------------------------------------------------- ボスのあと

## ふつうのボス：倒れた所から光が立ちのぼるのを、主人公が見上げる。
static func _boss_beat(p: Array, dark: bool) -> Array:
	var c := DARK if dark else PALE
	var out := [["face", "hero", "boss"], ["cam&", "boss", 0.8], ["walk", "hero", "boss", 40.0], ["wait", 0.4],
		["grains", "boss", c, 34, 14.0, 40.0, 2.0], ["sfx", "seal", -8.0], ["turn&", 0.35, 5.0]]
	for i in p.size():
		if i == 1:
			out.append_array([["grains", "boss", c, 24, 40.0, 60.0, 1.8], ["emote&", "hero", "dots", 1.6]])
		out.append(["say", "", p[i]])
	return out

# ---------------------------------------------------------------- 記憶のかけら（ガルドの記憶。セピア色）

static func _memory(set_name: String, air: String, cam: Vector2, actors: Dictionary, o := {}) -> Array:
	var st := {"set": set_name, "air": air, "cam": cam, "actors": actors, "tone": 0.75, "bgm": "town", "angle": 0.1}
	st.merge(o, true)
	return ["stage", st]

static func _frag_title(n: int, got: int) -> Array:
	return ["title&", "記憶のかけら %d（%d / %d）" % [n, got, Story.FRAGMENTS.size()], 2.2]

## まっくらな記憶で聞こえる音（7つ目から。王がガルドだと知るまで。2026-12-28）
const DARK_SOUNDS := {7: ["flash", "growl"], 8: ["land", "stomp"], 9: ["fire", "enemy_swing"], 10: ["stomp", "rest"], 11: ["block", "rest"], 12: ["land", "land"]}

## 知る前の7つ目から：絵は黒くぬりつぶされていて、音と一言だけ。だれの記憶かも分からない。
static func _dark_fragment(n: int, got: int) -> Array:
	var bgm := "lullaby_sad" if n >= 11 else "mist"
	return [["fade", 0.0, 0.6], ["bgm", bgm], _frag_title(n, got), ["wait", 1.6], ["say", "", Story.DARK_FRAG], ["sfx", DARK_SOUNDS[n][0], -4.0], ["wait", 0.8], ["sfx", DARK_SOUNDS[n][1], -4.0], ["wait", 0.6], ["say", "voice", Story.DARK_FRAGS[n]], ["wait", 0.5], ["fade", 1.0, 0.7], ["emote", "hero", "dots", 1.4]]

static func _fragment(n: int, got: int) -> Array:
	var t := Story.fragment(n)
	var title := _frag_title(n, got)
	var lamp := {"lantern": ["lantern", Vector2(14.5, 8)]}
	match n:
		1:  # 灯りの村の騎士と、灯り守の妹
			var a := {"garde": ["garde", Vector2(14.5, 13.6), N], "lina": ["lina", Vector2(14.5, 9.4), N], "kid": ["kid", Vector2(17, 9.4), W], "elder": ["elder", Vector2(11, 7), E]}
			a.merge(lamp)
			return [_memory("village", "dusk", Vector2(14.5, 9.6), a, {"bgm": "lullaby"}), title, ["pose", "lina", "reach"], ["grains", "lantern", GOLD, 14], ["walk", "garde", Vector2(14.5, 10.8)],
				["pose", "lina", ""], ["face", "lina", "garde"], ["emote", "lina", "note"], ["turn&", 0.4, 7.0], ["say", "voice", t],
				["walk", "kid", "garde", 60.0], ["emote", "kid", "heart"], ["face", "garde", "kid"], ["hop", "garde"], ["wait", 0.6]]
		2:  # 目を眠らせる火
			var a := {"p1": ["elder", Vector2(12.6, 8.6), E], "p2": ["granny", Vector2(16.4, 8.6), W], "p3": ["smith", Vector2(13.3, 10), N], "lina": ["lina", Vector2(14.5, 10), N], "p4": ["traveler", Vector2(15.8, 10), N], "lantern": ["lantern_off", Vector2(14.5, 8)]}
			return [_memory("village", "night", Vector2(14.5, 8.6), a), title, ["pose", "lina", "reach"], ["wait", 0.5], ["morph", "lantern", "lantern"], ["sfx", "seal"], ["grains", "lantern", GOLD, 40], ["wait", 0.6],
				["turn&", 0.9, 8.0], ["say", "voice", t.get_slice("\n", 0)],
				_memory("tower_top", "tower", Vector2(6, 3.9), {"eye": ["eye", Vector2(6, 4), S, "half", 6.0]}, {"bgm": "tower"}), ["wait", 0.5], ["pose", "eye", "closed"], ["emote", "eye", "zzz", 1.8],
				["say", "voice", t.get_slice("\n", 1) + "\n" + t.get_slice("\n", 2)]]
		3:  # 目がひらき、けものが荒れる
			return [_memory("tower_top", "omen", Vector2(6, 3.9), {"eye": ["eye", Vector2(6, 4), S, "closed", 6.0]}, {"bgm": "tower"}), title, ["shiver", "eye", 1.0], ["wait", 0.8], ["pose", "eye", "half"], ["sfx", "growl"], ["shake", 2.0], ["wait", 0.9],
				_memory("plain", "omen", Vector2(8.5, 6.4), {"b1": ["boar", Vector2(4, 6), E], "b2": ["boar", Vector2(12.6, 8), W], "w1": ["wolf", Vector2(8.5, 5), S], "man": ["traveler", Vector2(8.5, 8), S]}, {"bgm": "mountain"}),
				["shake", 2.5], ["sfx", "quake"], ["shiver", "b1", 1.6], ["shiver", "b2", 1.6], ["shiver", "w1", 1.6], ["grains", "b1", DARK], ["grains", "b2", DARK], ["grains", "w1", DARK],
				["emote&", "b1", "anger", 2.0], ["emote&", "w1", "anger", 2.0], ["emote", "man", "!"], ["walk&", "man", Vector2(3, 8.4), 70.0], ["walk&", "b1", Vector2(12, 6.6), 74.0], ["walk&", "b2", Vector2(5, 8), 60.0], ["walk&", "w1", Vector2(6, 7.4), 60.0],
				["say", "voice", t]]
		4:  # セナと塔へ
			return [_memory("tower_foot", "omen", Vector2(8, 10.6), {"garde": ["garde", Vector2(7, 12), N], "sena": ["hunter", Vector2(8.6, 12.2), N]}, {"bgm": "tower"}), title,
				["cam&", Vector2(7.5, 7.2), 3.0], ["walk&", "sena", Vector2(8.6, 8.6), 32.0], ["walk&", "garde", Vector2(6.9, 8.2), 32.0], ["say", "voice", t.get_slice("\n", 0)], ["sync"],
				["face", "sena", "garde"], ["face", "garde", "sena"], ["emote", "sena", "note"], ["face", "garde", N], ["pose", "garde", "sword"], ["sfx", "thrust"], ["say", "voice", t.get_slice("\n", 1)]]
		5:  # ひとりで登る
			return [_memory("tower_foot", "omen", Vector2(7.5, 6.6), {"garde": ["garde", Vector2(7.5, 7), S], "sena": ["hunter", Vector2(7.5, 9), N]}, {"bgm": "tower"}), title,
				["walk", "sena", Vector2(7.5, 8.2)], ["pose", "garde", "reach"], ["hop", "garde"], ["emote", "sena", "!"], ["say", "voice", t.get_slice("\n", 0)],
				["pose", "garde", ""], ["walk&", "garde", Vector2(7.5, 1), 26.0], ["cam&", Vector2(7.5, 4.5), 3.0], ["wait", 1.0], ["walk", "sena", Vector2(7.5, 7.2)], ["emote&", "sena", "tear", 2.4], ["say", "voice", t.get_slice("\n", 1)], ["sync"]]
		6:  # 剣はとどかず、四つの光が落ちる（はじまりの夜の流れ星）
			return [_memory("tower_top", "omen", Vector2(6, 4.5), {"eye": ["eye", Vector2(6, 4), S, "half", 6.0], "garde": ["garde", Vector2(6, 10.5), N]}, {"bgm": "tower"}), title,
				["walk", "garde", Vector2(6, 7), 32.0], ["pose", "garde", "sword"], ["wait", 0.3], ["pose", "eye", "open"], ["sfx", "flash"], ["shake", 2.0], ["emote", "garde", "!"], ["pose", "garde", "kneel"], ["say", "voice", t.get_slice("\n", 0)],
				["fx", "beam", "eye"], ["throw", "eye", Vector2(-7, 6), "mote_light", 1.3], ["sfx", "seal"], ["wait", 0.35], ["throw", "eye", Vector2(19, 6), "mote_light", 1.3], ["sfx", "seal"], ["wait", 0.35], ["throw", "eye", Vector2(1, 14), "mote_light", 1.3], ["sfx", "seal"], ["wait", 0.35], ["throw", "eye", Vector2(8, -5), "mote_light", 1.3], ["sfx", "seal"],
				["say", "voice", t.get_slice("\n", 1) + "\n" + t.get_slice("\n", 2)], ["flow", "eye", "garde", DARK, 60], ["shiver", "garde", 2.0], ["wait", 0.8]]
		7:  # わたしの手が
			return [_memory("tower_top", "omen", Vector2(6, 4.5), {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "garde": ["garde", Vector2(6, 7), N, "kneel"]}, {"bgm": "last"}), title,
				["light", "garde", 60], ["emote&", "eye", "anger", 1.6], ["shake", 1.5], ["say", "voice", t.get_slice("\n", 0)], ["pose", "garde", "sword"], ["shiver", "garde", 4.0], ["flow", "eye", "garde", DARK, 50],
				["hop", "garde"], ["face", "garde", E], ["wait", 0.3], ["face", "garde", W], ["wait", 0.3], ["face", "garde", S], ["emote&", "garde", "dots", 1.6], ["say", "voice", t.get_slice("\n", 1) + "\n" + t.get_slice("\n", 2)]]
		8:  # 黒いよろい
			return [_memory("tower_top", "omen", Vector2(6, 4.7), {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "garde": ["garde", Vector2(6, 7), S, "kneel"]}, {"bgm": "last"}), title,
				["shiver", "garde", 3.0], ["fx", "dark", Vector2(4.6, 7)], ["wait", 0.3], ["fx", "dark", Vector2(7.4, 7)], ["wait", 0.3], ["say", "voice", t.get_slice("\n", 0)],
				["fx", "dark", "garde"], ["flash", 0.3], ["shake", 3.0], ["morph", "garde", "king"], ["grains", "garde", DARK, 60, 50.0], ["wait", 0.8], ["say", "voice", t.get_slice("\n", 1)], ["turn&", 0.5, 5.0], ["wait", 0.6], ["say", "voice", t.get_slice("\n", 2)],
				["walk", "garde", Vector2(6, 9), 22.0]]
		9:  # 村を焼いた剣と、リナの灯り
			var a := {"king": ["king", Vector2(14.5, 11.4), N], "lina": ["lina", Vector2(13.6, 7), S], "kid": ["kid", Vector2(12.4, 7), E], "lantern": ["lantern", Vector2(14.5, 8.2)], "f1": ["fire", Vector2(9, 6)], "f2": ["fire", Vector2(20, 6)], "f3": ["fire", Vector2(8.4, 11.4)], "f4": ["fire", Vector2(21.2, 11)]}
			return [_memory("village", "burn", Vector2(14, 7.6), a, {"bgm": "last"}), title, ["walk", "king", Vector2(14.5, 9.8), 26.0], ["sfx", "enemy_swing"], ["fx", "ring", "lantern"], ["shake", 3.0], ["morph", "lantern", "lantern_off"], ["say", "voice", t.get_slice("\n", 0)],
				["face", "lina", "kid"], ["pose", "lina", "reach"], ["face", "kid", "lina"], ["light", "kid", 60], ["flow", "lina", "kid", GOLD, 50], ["sfx", "seal"], ["shiver", "king", 3.0], ["emote&", "king", "tear", 2.6],
				["say", "voice", t.get_slice("\n", 1) + "\n" + t.get_slice("\n", 2)], ["fx", "beam", "kid"], ["wait", 0.6]]
		10:  # 家のうらの子。王は知っていて、背を向けた
			var a := {"king": ["king", Vector2(13, 8.6), W], "kid": ["kid", StoryOpening.GATE + S, N, "reach"], "kid1": ["mina_kid", StoryOpening.GATE + S + E * 0.9, N], "gate": ["backgate", StoryOpening.GATE, S], "lantern": ["lantern_off", Vector2(14.5, 8)], "f1": ["fire", Vector2(8, 9)], "f2": ["fire", Vector2(18, 6)]}
			return [_memory("village_back", "burn", Vector2(11.4, 6.4), a, {"angle": 0.0, "bgm": "lullaby_sad"}), title, ["walk", "king", Vector2(10, 7.2), 26.0], ["face", "king", N], ["emote", "king", "dots", 1.6],
				["light", "kid", 46], ["cam&", Vector2(10.6, 4.9), 2.6], ["turn_to", PI * 0.86, 2.8], ["shiver&", "kid1", 1.4], ["shiver", "kid", 1.4], ["say", "voice", t.get_slice("\n", 0) + "\n" + t.get_slice("\n", 1)],
				["face", "king", S], ["wait", 0.5], ["cam&", Vector2(11.6, 6.4), 2.2], ["walk", "king", Vector2(12.4, 8.4), 22.0], ["sfx", "flash", -8.0], ["shake", 1.0], ["emote", "king", "!"], ["shiver&", "king", 1.6], ["say", "voice", t.get_slice("\n", 2)]]
		11:  # 追いついた王の左手。外とうでくるんで、谷の入口へ（セナが見つけた朝。StoryValley と同じ立ち位置）
			return StoryValley.fragment(t, title)
		_:  # 墓と霧。わたしを止めてくれ
			var graves := Vector2(VillagePlaces.GRAVE_DAN) + Vector2(0.3, 1.5)  # 広場の火と重ならない所
			return [_memory("ruin", "dusk", Vector2(14.5, 6.4), ruin_actors({"king": ["king_torn", graves, N, "sword"]}), {"bgm": "lullaby_sad"}), title,
				["sfx", "land", -8.0], ["shiver", "king", 1.2], ["wait", 0.7], ["pose", "king", "kneel"], ["say", "voice", t.get_slice("\n", 0)], ["air", "mist"], ["grains", "king", PALE, 90, 90.0, 14.0, 2.8], ["sfx", "magic", -8.0], ["wait", 1.0],
				["pose", "king", ""], ["cam&", Vector2(16.4, 9.4), 2.0], ["walk", "king", Vector2(VillagePlaces.KING), 24.0], ["face", "king", N], ["shiver", "king", 2.0], ["say", "voice", t.get_slice("\n", 1)],
				["pose", "king", "strain"], ["zoom&", 1.5, 1.6], ["cam&", Vector2(VillagePlaces.KING) + Vector2(0.2, 1.2), 2.4], ["turn_to&", StoryRegions.BACK, 2.4], ["shiver", "king", 2.4], ["light", "king", 50], ["say", "voice", t.get_slice("\n", 2)], ["wait", 0.8]]

# ---------------------------------------------------------------- ブライトの心の声（昔の世界）

static func _eye_stage(state: String, o := {}) -> Array:
	var st := {"set": "tower_top", "air": "omen", "cam": Vector2(6, 3.9), "angle": 0.0, "bgm": "tower", "actors": {"eye": ["eye", Vector2(6, 4), S, state, 6.0]}}
	st.merge(o, true)
	return ["stage", st]

static func _voice(n: int) -> Array:
	var p: Array = Story.BRIGHT_VOICE[n - 1]
	match n:
		1:  # 目の とじかたを知らない目
			return [_eye_stage("closed", {"actors": {"eye": ["eye", Vector2(6, 4), S, "closed", 6.0], "m1": ["mote_light", Vector2(3, 7), S, "", 10.0], "m2": ["mote_light", Vector2(9, 7), S, "", 10.0], "m3": ["mote_light", Vector2(2.6, 4), S, "", 10.0], "m4": ["mote_light", Vector2(9.4, 4), S, "", 10.0]}}),
				["wait", 0.5], ["sfx", "crack"], ["grains", "m1", GOLD, 30], ["vanish", "m1", 0.7], ["pose", "eye", "half"], ["shake", 1.5], ["say", "eye", p[0]], ["pose", "eye", "open"], ["sfx", "flash"], ["say", "eye", p[1]], ["turn&", 0.4, 6.0], ["shiver&", "eye", 1.2], ["say", "eye", p[2]]]
		2:  # 作られた日 → 守った人たちが、いがみあう
			return [
				_memory("plain", "dusk", Vector2(8.5, 6.8), {"a1": ["ancient", Vector2(7, 5.6), S], "a2": ["ancient", Vector2(10, 5.6), S], "a3": ["ancient", Vector2(6.4, 8.8), N], "a4": ["ancient", Vector2(10.6, 8.8), N], "g1": ["ghost", Vector2(3, 10), E], "s1": ["slime", Vector2(14, 10), W], "s2": ["wolf", Vector2(15, 4), W]}, {"bgm": "tower"}),
				["walk&", "s1", Vector2(12.4, 9.4), 16.0], ["walk&", "s2", Vector2(13, 5), 20.0], ["emote", "a4", "!"], ["pose", "a1", "raise"], ["pose", "a2", "raise"], ["pose", "a3", "raise"], ["pose", "a4", "raise"],
				["spawn", "eye", "eye", Vector2(8.5, 6.5), S], ["pose", "eye", "closed"], ["float&", "eye", 6.0, 1.6], ["sfx", "seal"], ["light", "eye", 90], ["appear", "eye", 1.2], ["say", "eye", p[0]],
				["pose", "eye", "open"], ["sfx", "flash"], ["flash", 0.3], ["walk&", "s1", Vector2(17, 10), 80.0], ["walk&", "s2", Vector2(17, 4), 80.0], ["walk&", "g1", Vector2(0, 10), 80.0], ["emote&", "a1", "note"], ["emote&", "a3", "note"], ["say", "eye", p[1]],
				_memory("plain", "omen", Vector2(8.5, 6.6), {"eye": ["eye", Vector2(8.5, 5.0), S, "open", 6.0], "r1": ["ancient_red", Vector2(5.6, 7.4), E], "r2": ["ancient_red", Vector2(5.0, 8.6), E], "b1": ["ancient_blue", Vector2(11.4, 7.4), W], "b2": ["ancient_blue", Vector2(12, 8.6), W], "a1": ["ancient", Vector2(8.5, 9), N, "kneel"]}, {"bgm": "tower"}),
				["pose", "r1", "raise"], ["pose", "b1", "raise"], ["emote&", "r1", "anger", 1.8], ["emote&", "b1", "anger", 1.8], ["throw", "r1", "b1"], ["throw", "b2", "r2"], ["wait", 0.5], ["sfx", "land"], ["shake", 1.0], ["walk&", "r2", Vector2(7.4, 8.0), 60.0], ["walk&", "b2", Vector2(9.8, 8.0), 60.0], ["face", "eye", Vector2(-1, 0.6)], ["wait", 0.4], ["face", "eye", Vector2(1, 0.6)], ["wait", 0.4], ["pose", "eye", "half"], ["say", "eye", p[2]]]
		3:  # 目が見つけ、瞳を持つ者が うらへまわって たしかめる → たしかめるのをやめ、目の言うことだけで裁く
			return [_memory("plain", "dusk", Vector2(8.5, 6.2), {"eye": ["eye", Vector2(8.5, 5.4), S, "open", 6.0], "a1": ["ancient", Vector2(6.4, 8.2), N], "a2": ["ancient", Vector2(10.6, 8.2), N], "rock": ["boulder", Vector2(13, 8.4)], "b1": ["slime", Vector2(14.3, 7.2), W]}, {"bgm": "tower"}),
				["light", "eye", 80], ["face", "eye", Vector2(1, 0.5)], ["emote", "a2", "light", 1.4], ["light", "a2", 40], ["walk", "a2", Vector2(12, 10), 60.0], ["walk", "a2", Vector2(14.6, 9.4), 60.0], ["face", "a2", N], ["emote", "a2", "!"], ["pose", "a2", "raise"], ["hop&", "a1", 2], ["say", "eye", p[0]],
				_memory("plain", "omen", Vector2(8.5, 6.4), {"eye": ["eye", Vector2(8.5, 5.4), S, "open", 6.0], "a2": ["ancient", Vector2(14, 6), E], "r1": ["ancient_red", Vector2(6.4, 7.6), E], "r2": ["ancient_red", Vector2(6.4, 9), E], "r3": ["ancient", Vector2(10.8, 9), W], "b1": ["ancient_blue", Vector2(8.6, 8.6), S]}, {"bgm": "last"}),
				["emote", "a2", "dots", 1.4], ["walk&", "a2", Vector2(17, 5.6), 24.0], ["say", "eye", p[1]], ["light", "b1", 60], ["face", "eye", S], ["flow", "eye", "b1", GOLD, 40], ["emote&", "r1", "anger", 2.0], ["emote&", "r3", "anger", 2.0], ["pose", "r1", "raise"], ["pose", "r2", "raise"], ["pose", "r3", "raise"], ["pose", "b1", "kneel"], ["shake", 1.5], ["say", "eye", p[2]],
				["throw", "r1", "b1"], ["throw", "r3", "b1"], ["wait", 0.5], ["sfx", "land"], ["shiver", "b1", 1.4], ["emote&", "b1", "tear", 2.0], ["tone&", 1.0, 1.0], ["pose", "eye", "half"], ["say", "eye", p[3]]]
		4:  # 見た四つの絵の人たちを ならべて、灯りの子に聞く → 夜道をひとりで帰る
			return [_eye_stage("open", {"cam": Vector2(6, 4.7), "tone": 0.6, "bgm": "last", "actors": {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "v1": ["smith", Vector2(2.6, 5.4), Vector2(-1, -0.4), "raise"], "v2": ["young", Vector2(4.4, 7.4), S, "raise"], "v3": ["foreman", Vector2(7.9, 7.7), S], "v4": ["roland", Vector2(9.8, 5.4), S, "raise"]}}),
				["turn&", 0.4, 8.0], ["say", "eye", p[0]], ["vanish&", "v1", 0.9], ["vanish&", "v2", 0.9], ["vanish&", "v3", 0.9], ["vanish&", "v4", 0.9], ["pose", "eye", "half"], ["wait", 0.9], ["say", "eye", p[1]], ["bgm", ""], ["pose", "eye", "open"], ["zoom&", 2.0, 2.0], ["shake", 1.0], ["say", "eye", p[2]],
				["stage", {"set": "plain", "air": "night", "cam": Vector2(8.5, 8.0), "angle": 0.2, "bgm": "lullaby_sad", "actors": {"hero": ["hero", Vector2(12, 8.6), W]}}],
				["light", "hero", 44], ["walk", "hero", Vector2(9.2, 8.4), 22.0], ["shiver", "hero", 0.8], ["light", "hero", 22], ["emote", "hero", "dots", 1.8], ["say", "", Story.DOUBT[0]], ["face", "hero", N], ["wait", 0.7], ["face", "hero", W], ["say", "", Story.DOUBT[1]], ["light", "hero", 34], ["walk&", "hero", Vector2(4, 8.0), 34.0], ["wait", 1.2]]
		5:
			var a := {"eye": ["eye", Vector2(14.5, 5.4), S, "half", 6.0], "p1": ["ancient", Vector2(12.4, 8.4), N], "p2": ["ancient", Vector2(16.6, 8.4), N], "lina": ["ancient", Vector2(14.5, 9.2), N], "lantern": ["lantern_off", Vector2(14.5, 7.6)]}
			return [_memory("village", "night", Vector2(14.5, 6.6), a, {"bgm": "tower"}), ["pose", "lina", "reach"], ["morph", "lantern", "lantern"], ["sfx", "seal"], ["flow", "lantern", "eye", GOLD, 40], ["wait", 0.7], ["pose", "eye", "closed"], ["say", "eye", p[0]],
				["shiver", "eye", 1.4], ["emote&", "eye", "zzz", 1.8], ["say", "eye", p[1]], ["light", "lina", 60], ["emote", "lina", "light", 1.4], ["say", "eye", p[2]],
				_eye_stage("open", {"actors": {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "king": ["king", Vector2(6, 7), N, "sword"]}, "tone": 0.6, "cam": Vector2(6, 4.5)}), ["flow", "eye", "king", DARK, 50], ["shiver", "king", 2.4], ["pose", "king", "kneel"], ["emote", "king", "dots", 1.6], ["say", "eye", p[3]]]
		6:
			return [_eye_stage("open"), ["shake", 2.0], ["say", "eye", p[0]],
				["stage", {"set": "plain", "air": "omen", "cam": Vector2(8.5, 6.1), "angle": -0.2, "bgm": "last", "actors": {"eye": ["eye", Vector2(8.5, 5.6), S, "open", 6.0], "b1": ["boar", Vector2(5, 7), S], "b2": ["wolf", Vector2(12, 7), S], "m1": ["traveler", Vector2(8, 8.3), N], "m2": ["granny", Vector2(9.6, 8.3), N]}}],
				["shiver", "b1", 1.4], ["shiver", "b2", 1.4], ["flow", "eye", "b1", DARK, 40], ["flow", "eye", "b2", DARK, 40], ["wait", 1.0], ["fx", "dark", "b1"], ["fx", "dark", "b2"], ["morph", "b1", "knight"], ["morph", "b2", "ghost"], ["emote&", "m1", "!"], ["emote&", "m2", "!"], ["say", "eye", p[1]],
				["fx", "beam", "m1"], ["fx", "beam", "m2"], ["flash", 0.6], ["vanish&", "m1", 0.6], ["vanish&", "m2", 0.6], ["vanish&", "b1", 1.6], ["vanish&", "b2", 1.6], ["air", "dawn"], ["say", "eye", p[2]]]
		_:
			return [_eye_stage("open", {"cam": Vector2(6, 4.5), "actors": {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "hero": ["hero", Vector2(6, 9), N]}}), ["light", "hero", 50], ["walk&", "hero", Vector2(6, 7), 22.0], ["say", "eye", p[0]],
				["turn&", 0.5, 6.0], ["emote&", "hero", "light", 1.6], ["say", "eye", p[1]], ["shake", 2.0], ["sfx", "flash"], ["flow", "eye", "hero", GOLD, 40], ["say", "eye", p[2]]]
