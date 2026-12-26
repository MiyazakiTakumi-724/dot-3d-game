class_name StoryScenes
extends RefCounted
## イベントシーンの中身（2026-12-22、ユーザーの「ストーリーがテキストだけで進むせいで単調すぎる。ドットの映像や、
## ドラクエみたいに画面内でキャラクターが動いてもいい」）。言葉は Story のもの（ユーザーが決めた筋）をそのまま使い、
## 動き・カメラ・舞台と、ボスの前の短い言葉（KING_INTRO・BRIGHT_INTRO・HOME_VISION）はClaudeが決めた【提案】。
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
	"kid1": "友だちの ミナ", "mt_kid": "小屋の 子", "crowd": "ふもとの 人たち", "trav_mt": "山の旅人"}

## はじまりの村の言葉（2026-12-26）【提案】
const OPENING := [
	"おいで。きょうは、\nあなたが ともす 番よ。",
	"そう、手を かざして。\n……ゆっくりね。",
	"ねえ、かくれんぼ しよ！\n十 かぞえたら、さがしてね！",
	"……はち、きゅう、……じゅう！",
	"あーっ、見つかった！\nうらから のぞくなんて、ずるいよ！",
	"おーい、こっちだ！\nいいもの 見せてやる。",
	"もう 肩車って 年でも ないか。\n……ま、きょうくらいは いいだろう。",
	"どうだ、高いだろう。\nいつもの 村も、ちがって 見えるもんだ。",
	"……塔の 空が、おかしい。\n母さんの 所へ 走れ！",
	"ここは 通さん！",
	"生きて。あなたの 目で、\n本当の姿を 見てあげて。",
]
## 母リナの子守歌（村の人が、塔の目を眠らせるときに歌った歌）【提案】
const SONG := [
	"♪ ねむれ ねむれ 塔の目よ\n　 うらも おもても ゆめのなか",
	"♪ ねむれ ねむれ 灯りの子\n　 うらも おもても 見ておいで",
]

## 闇の王の間に はじめて入ったとき
const KING_INTRO := "……灯りの においが する……。"
const KING_INTRO_FRAGS := "……その 灯り……。\n……リ……ナ……？"
const BRIGHT_INTRO := ["……ようやく 来たか。\nわたしの かけらを 持つ子よ。", "見せて みろ。\nおまえの 目に 映る ものを。"]
## 焼けた村に はじめて帰ったとき
const HOME_VISION := "……胸の 灯りが、\nあの日の 村を 映した。"

## 一度だけの場面を見たことを覚える run.flags のキー
static func seen_flag(id: String) -> String:
	return "scene:" + id

## エリアに着いたときに見せる場面（なければ ""）。fl は Story.flags、seen は run.flags、boss_alive はそのエリアのボスがいるか。
static func on_arrive(area_id: String, seen: Dictionary, boss_alive: bool) -> String:
	var id: String = {"mv_2": "home", "mv_5": "king_intro", "tw_4": "bright_intro"}.get(area_id, "")
	if id == "" or seen.get(seen_flag(id), false) or (id != "home" and not boss_alive):
		return ""
	return id

## 近づくと始まる、人との場面（人の id → 場面の id）
const MEET := {"sena_fort": "sena_fort", "sena_tower": "sena_tower", "trav_mt": "mt_tale"}
## 話の条件（Story.talk_key）で場面が変わる人（人の id → {条件: 場面の id}。2026-12-26）
const MEET_BY_KEY := {"trav_mt": {"giant": "mt_truth"}}

static func meet_scene(id: String, key: String) -> String:
	return MEET_BY_KEY.get(id, {}).get(key, MEET.get(id, ""))

const MEET_RANGE := 72.0

## すべての場面の id（テストと画面の確認に使う）
static func all_ids() -> Array:
	var out := ["prologue", "wake", "home", "sena_fort", "sena_tower", "mt_tale", "mt_truth", "giant_after", "king_intro", "bright_intro", "king_fall", "garde", "garde_late",
		"boss_beat", "bad_end", "true_prelude", "end_break", "end_sleep"]
	for i in Story.FRAGMENTS.size():
		out.append("frag:%d" % (i + 1))
	for i in Story.BRIGHT_VOICE.size():
		out.append("voice:%d" % (i + 1))
	return out

## 場面を作る。ctx：pages（人の言葉）・got（かけらの数）・frags（かけらを8つ以上持っている）・points（場所）
static func build(id: String, ctx := {}) -> Dictionary:
	var out := {}
	if id.begins_with("frag:"):
		out = {"steps": _fragment(int(id.trim_prefix("frag:")), int(ctx.get("got", 1)))}
	elif id.begins_with("voice:"):
		out = {"steps": _voice(int(id.trim_prefix("voice:")))}
	else:
		match id:
			"prologue": out = {"steps": _prologue(), "black": true}
			"flat_sample": out = {"steps": _flat_sample(), "black": true}
			"wake": out = {"steps": _wake(ctx.get("pages", []), ctx.get("gift", false)), "people": ["sena"], "black": true}
			"home": out = {"steps": _home()}
			"sena_fort": out = {"steps": _sena_fort(ctx["pages"]), "people": ["sena_fort"]}
			"sena_tower": out = {"steps": _sena_tower(ctx["pages"]), "people": ["sena_tower"]}
			"mt_tale": out = {"steps": _mt_tale(ctx["pages"]), "people": ["trav_mt"]}
			"mt_truth": out = {"steps": _mt_truth(ctx["pages"]), "people": ["trav_mt"]}
			"giant_after": out = {"steps": _giant_after(ctx["pages"])}
			"king_intro": out = {"steps": _king_intro(ctx.get("frags", false))}
			"bright_intro": out = {"steps": _bright_intro()}
			"king_fall": out = {"steps": _king_fall()}
			"garde": out = {"steps": _garde()}
			"garde_late": out = {"steps": _garde_late()}
			"boss_beat": out = {"steps": _boss_beat(ctx["pages"], ctx.get("dark", true)), "names": {}}
			"bad_end": out = {"steps": _bad_end()}
			"true_prelude": out = {"steps": _true_prelude(), "hold": true}
			"end_break": out = {"steps": _end_break()}
			"end_sleep": out = {"steps": _end_sleep()}
	if ctx.has("points"):
		out["points"] = ctx["points"]
	return out

# ---------------------------------------------------------------- はじまり

static func _village(air: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": "village", "air": air, "cam": Vector2(9.5, 8.0), "angle": 0.12, "actors": {"lantern": ["lantern", Vector2(9.5, 8.0)]}}
	st["actors"].merge(actors, true)
	st.merge(o, true)
	return ["stage", st]

## 焼かれる前の村を、少しだけ自分で歩く（2026-12-26 ユーザーが選んだ作りこみ。中身は【提案】）。
## 歩く・向きを変えて見る・高い所から見る、の3つを、遊びとして覚える。そのあと同じ場所が焼かれる。
static func _prologue() -> Array:
	var walk_keys := "%s %s %s %s：歩く" % [KeyBinds.label("move_up"), KeyBinds.label("move_left"), KeyBinds.label("move_down"), KeyBinds.label("move_right")]
	var turn_keys := "%s・%s か 右ドラッグ：見る 向きを 変える" % [KeyBinds.label("cam_left"), KeyBinds.label("cam_right")]
	return [
		_village("dusk", {
			"lantern": ["lantern_off", Vector2(9.5, 8.0)],
			"hero": ["hero", Vector2(4.6, 7), S], "lina": ["lina", Vector2(8.4, 8.6), W], "dan": ["dan", Vector2(13.2, 8.0), S],
			"kid1": ["child", Vector2(11.4, 9.8), W], "kid2": ["child", Vector2(12.4, 10.2), W], "granny": ["granny", Vector2(13, 6.4), W],
			"man": ["smith", Vector2(11.6, 11.4), S],
		}, {"bgm": "lullaby", "cam": Vector2(5.4, 7.0), "zoom": 2.0}),
		["title&", "灯りの村", 3.0], ["walk&", "kid2", Vector2(8.4, 11), 40.0], ["emote", "hero", "note"], ["zoom&", 1.0, 2.6], ["cam", Vector2(7.4, 7.6), 2.2],
		["emote&", "lina", "note"], ["face", "lina", "hero"], ["say", "lina", OPENING[0]],
		["go", "lina", walk_keys, {"range": 20.0, "sec": 25.0}],
		# 灯りをともす
		["walk", "hero", Vector2(10.7, 8.4), 46.0], ["face", "lina", "lantern"], ["face", "hero", "lantern"], ["cam&", Vector2(9.5, 8.6), 0.8], ["zoom", 2.0, 0.9],
		["say", "lina", OPENING[1]], ["pose", "hero", "reach"], ["wait", 0.5], ["morph", "lantern", "lantern"], ["sfx", "seal"], ["grains", "lantern", GOLD, 40], ["light", "lantern", 70],
		["wait", 0.5], ["pose", "hero", ""], ["emote&", "lina", "note", 3.0], ["say", "lina", SONG[0]], ["emote", "hero", "heart"],
		["zoom&", 1.0, 1.0],
		# かくれんぼ：向きを変えて見つける
		["follow", "hero"], ["walk", "kid1", "hero", 80.0], ["hop", "kid1", 2], ["say", "kid1", OPENING[2]],
		["walk&", "kid1", Vector2(5.4, 8), 84.0], ["face", "hero", S], ["emote", "hero", "dots", 1.0], ["fade", 0.0, 0.5], ["say", "", OPENING[3]],
		["sync"], ["hide", "kid1"], ["spawn", "kid1", "child", Vector2(4.5, 1.7), S], ["walk", "hero", Vector2(6.8, 6.6), 200.0], ["face", "hero", W],
		["cam", Vector2(6.0, 4.2), 0.01], ["turn_to", 0.0, 0.01], ["fade", 1.0, 0.5], ["emote", "hero", "?"],
		["look", PI * 0.86, turn_keys, {"tol": 0.9, "sec": 12.0, "light": "hero"}],
		["face", "kid1", N], ["emote", "kid1", "!"], ["light", "hero", 0], ["zoom&", 2.0, 0.7], ["cam", Vector2(4.8, 2.4), 0.7], ["say", "kid1", OPENING[4]],
		["hop", "kid1", 2], ["zoom&", 1.0, 0.8], ["turn_to&", 0.12, 1.6], ["cam", Vector2(9.0, 7.4), 1.4], ["walk&", "kid1", Vector2(8, 10.4), 60.0],
		# 父の肩車：高い所から見る
		["emote&", "dan", "!"], ["face", "dan", "hero"], ["say", "dan", OPENING[5]],
		["go", "dan", walk_keys, {"range": 20.0, "sec": 25.0}],
		["face", "dan", "hero"], ["face", "hero", "dan"], ["emote", "hero", "light"], ["say", "dan", OPENING[6]],
		["pose", "dan", "raise"], ["hop", "hero"], ["mount", "hero", "dan"], ["float", "hero", 14.0, 0.5], ["zoom&", 2.0, 0.9], ["face", "hero", S], ["face", "dan", S], ["emote&", "hero", "heart", 1.6],
		["wait", 0.5], ["zoom&", 1.0, 2.0], ["turn&", 1.0, 5.0], ["say", "dan", OPENING[7]], ["sync"],
		# 塔の目がひらく
		["bgm", ""], ["air", "night"], ["sfx", "howl", -10.0], ["emote", "dan", "dots", 1.0], ["shake", 1.5], ["sfx", "growl"],
		["float", "hero", 0.0, 0.3], ["pose", "dan", ""], ["face", "dan", S], ["turn_to&", 0.12, 1.2], ["say", "dan", OPENING[8]],
		["walk&", "lina", Vector2(5, 7), 80.0], ["walk&", "hero", Vector2(6.3, 7), 90.0], ["follow", "hero"],
		# 南から魔物の群れ
		["bgm", "last"], ["sfx", "howl"], ["shake", 2.0], ["air", "burn"],
		["spawn", "king", "king", Vector2(9.5, 14), N], ["spawn", "w1", "wolf", Vector2(8.2, 14), N], ["spawn", "w2", "wolf", Vector2(10.8, 14), N],
		["spawn", "k1", "knight", Vector2(9.0, 14), N],
		["spawn", "f1", "fire", Vector2(3.4, 11.4)], ["spawn", "f2", "fire", Vector2(16.2, 11)], ["sfx", "fire"],
		["emote&", "man", "!"], ["emote&", "kid1", "!"], ["emote&", "granny", "!"], ["face", "man", S], ["face", "kid1", S],
		["cam&", Vector2(9.5, 9.8), 0.8],
		["walk&", "w1", Vector2(7.2, 11.2), 90.0], ["walk&", "w2", Vector2(12, 11), 90.0], ["walk&", "king", Vector2(9.5, 11.3), 32.0],
		["walk&", "kid1", Vector2(1.5, 7), 70.0], ["walk&", "kid2", Vector2(1, 8), 70.0], ["walk&", "granny", Vector2(17, 7), 40.0], ["walk&", "man", Vector2(16, 8), 66.0],
		["wait", 1.2],
		# 父が立ちはだかる
		["walk", "dan", Vector2(8.6, 9.9), 90.0], ["face", "dan", S], ["pose", "dan", "raise"], ["emote&", "dan", "anger"], ["say", "dan", OPENING[9]],
		["walk", "king", Vector2(10.0, 10.6), 30.0], ["face", "king", "dan"], ["zoom&", 2.0, 0.4], ["wait", 0.5],
		["sfx", "enemy_swing"], ["flash", 0.25], ["shake", 3.0], ["fx", "ring", "dan"], ["pose", "dan", "down"], ["wait", 0.7], ["zoom&", 1.0, 0.6],
		["spawn", "f3", "fire", Vector2(3, 6)], ["spawn", "f4", "fire", Vector2(15.5, 6)], ["spawn", "f5", "fire", Vector2(4.4, 6)], ["sfx", "burn"],
		["emote&", "lina", "!"], ["emote", "hero", "!"],
		["sfx", "strike"], ["morph", "lantern", "lantern_off"], ["light", "lantern", 0], ["grains", "lantern", FIRE, 30], ["shake", 2.0], ["wait", 0.5],
		# 母が、主人公の胸に灯りをともす
		["bgm", "lullaby_sad"], ["cam&", Vector2(5.8, 7.2), 0.8], ["walk&", "king", Vector2(9.4, 8.9), 12.0], ["walk&", "w1", Vector2(5.4, 9.6), 40.0],
		["walk", "lina", Vector2(5.4, 7), 50.0], ["face", "lina", "hero"], ["face", "hero", "lina"], ["zoom", 2.0, 0.8],
		["pose", "lina", "reach"], ["light", "hero", 40], ["sfx", "seal"], ["flow", "lina", "hero", GOLD, 40], ["emote&", "lina", "note", 2.4], ["say", "lina", SONG[1]],
		["say", "lina", OPENING[10]],
		["light", "hero", 90], ["fx", "beam", "hero"], ["flash", 0.5], ["grains", "hero", GOLD, 50, 50.0, 30.0], ["wait", 0.5],
		["fade", 0.0, 0.8], ["say", "", Story.PROLOGUE[0]],
		# 霧の谷で、セナが見つける
		["stage", {"set": "mist", "cam": Vector2(8, 5.5), "angle": -0.2, "bgm": "mist",
			"actors": {"hero": ["hero", Vector2(8, 5.5), W, "down"], "sena": ["hunter", Vector2(14, 6), W]}}],
		["light", "hero", 40], ["walk", "sena", Vector2(11, 6), 30.0], ["emote", "sena", "!"],
		["walk", "sena", "hero", 74.0], ["pose", "sena", "kneel"], ["emote", "sena", "dots", 1.2],
		["say", "sena", "……息が ある。\nおい、しっかりしろ！"],
		["fade", 0.0, 0.8],
	]

## 見本（2026-12-26）：灯りを受け継ぐまでは、昔のRPGのような平らなドット絵。受け継ぐと立体に。ブライトの見る世界も平らな絵。--scene=flat_sample だけで見る。
static func _flat_sample() -> Array:
	var turn_keys := "%s・%s か 右ドラッグ：見る 向きを 変える" % [KeyBinds.label("cam_left"), KeyBinds.label("cam_right")]
	return [
		_village("dusk", {
			"lantern": ["lantern_off", Vector2(9.5, 8.0)], "hero": ["kid", Vector2(6, 9), E], "lina": ["lina", Vector2(8, 8), E], "kid1": ["child", Vector2(13, 9), W],
			"dan": ["dan", Vector2(14, 7), S], "granny": ["granny", Vector2(4, 7), S], "man": ["smith", Vector2(11, 11), N],
		}, {"angle": 0.0, "bgm": "lullaby", "cam": Vector2(9, 7), "flat": {"grade": "dusk"}}),
		["wait", 0.7], ["face", "lina", "hero"], ["say", "lina", OPENING[0]], ["walk", "hero", Vector2(9, 9), 48.0], ["walk", "hero", Vector2(10, 9), 48.0], ["face", "hero", N], ["face", "lina", E], ["pose", "hero", "raise"], ["wait", 0.4],
		["flash", 0.12], ["morph", "lantern", "lantern"], ["sfx", "seal"], ["wait", 0.5], ["pose", "hero", ""], ["emote&", "lina", "note", 1.4], ["wait", 0.9],
		# 家のうらに かくれた子が、見えない
		["walk", "kid1", Vector2(11, 9), 64.0], ["face", "hero", E], ["hop", "kid1", 2], ["say", "kid1", "かくれんぼ しよ！\nわたしが かくれるね！"],
		["walk&", "hero", Vector2(8, 10), 40.0], ["cam&", Vector2(7, 5), 1.8], ["walk", "kid1", Vector2(10.5, 6), 96.0], ["walk", "kid1", Vector2(8, 5), 96.0], ["walk", "kid1", Vector2(8, 2), 96.0], ["walk", "kid1", Vector2(4.5, 2), 96.0], ["face", "kid1", S],
		["walk", "hero", Vector2(7, 7), 64.0], ["face", "hero", W], ["wait", 0.35], ["face", "hero", E], ["wait", 0.35], ["face", "hero", N], ["emote", "hero", "?", 1.3], ["wait", 0.3],
		["say", "kid1", "ここだよ！\nうらに いるのに、見えないの？"], ["emote", "hero", "dots", 1.0],
		# 塔の目がひらく
		["bgm", ""], ["sfx", "howl", -10.0], ["shake", 1.5], ["f_grade", "omen", 0.8], ["emote&", "hero", "!"], ["emote&", "lina", "!"], ["wait", 0.8], ["say", "dan", "……塔の 目が、ひらいた。\nみんな、にげろ！"],
		["bgm", "last"], ["cam&", Vector2(9, 9), 0.9], ["shake", 2.0], ["f_grade", "burn", 0.5],
		["spawn", "f1", "fire", Vector2(3, 9)], ["spawn", "f2", "fire", Vector2(13, 6)], ["spawn", "f3", "fire", Vector2(16, 6)], ["sfx", "fire"], ["walk&", "granny", Vector2(-1, 8), 60.0], ["walk&", "dan", Vector2(11, 9), 60.0],
		["spawn", "king", "king", Vector2(9.5, 15), N], ["spawn", "w1", "wolf", Vector2(7, 15), N], ["spawn", "w2", "wolf", Vector2(12, 15), N],
		["walk&", "man", Vector2(19, 10), 70.0], ["walk&", "w1", Vector2(6, 11), 70.0], ["walk&", "w2", Vector2(13, 11), 70.0], ["walk", "king", Vector2(9.5, 11.4), 34.0], ["hide", "granny"], ["hide", "man"],
		["sfx", "enemy_swing"], ["flash", 0.12], ["wait", 0.12], ["flash", 0.12], ["morph", "lantern", "lantern_off"], ["shake", 3.0], ["pose", "dan", "down"], ["wait", 0.7],
		# 灯りを受け継ぐ
		["bgm", "lullaby_sad"], ["cam&", Vector2(8, 7), 0.9], ["walk", "lina", Vector2(8, 7), 60.0], ["face", "lina", W], ["face", "hero", E], ["wait", 0.4], ["pose", "lina", "kneel"], ["wait", 0.5],
		["f_glow", "lina", 1.0], ["wait", 0.7], ["f_orb", "lina", "hero", 1.3], ["f_glow", "lina", 0.0], ["f_glow", "hero", 1.0], ["say", "lina", OPENING[10]],
		["air", "burn"], ["light", "hero", 120], ["flash", 0.12], ["wait", 0.35], ["sfx", "flash"], ["f_glow", "hero", 0.0], ["f_rise", "hero", 3.0], ["wait", 0.5],
		["look", PI * 0.86, turn_keys, {"tol": 0.5, "sec": 12.0, "light": "hero"}],
		["emote", "kid1", "!"], ["zoom&", 2.0, 0.9], ["cam", Vector2(4.6, 2.6), 0.9], ["hop", "kid1", 2], ["say", "kid1", "見えた！？\nこっち！ ここなら、塔から 見えない！"],
		["fade", 0.0, 0.7], ["title", "ブライトから 見た 山", 2.4],
		# ブライトの見る世界：石を投げる人と、投げかえす巨人
		["stage", {"set": "giant_back_old", "air": "dusk", "cam": Vector2(4.6, 8.6), "cam_h": 10, "angle": 0.0, "bgm": "mist", "actors": {
			"giant": ["giant", Vector2(2.6, 5.4), S], "mt_kid": ["mt_kid", Vector2(5.2, 5.0), W],
			"v1": ["smith", Vector2(4, 11), N], "v2": ["elder", Vector2(5.4, 11.6), N], "v3": ["traveler", Vector2(2, 11.4), N]},
			"flat": {"lens": 1.0, "tint": 0.9, "solid": ["mt_kid"]}}],
		["wait", 0.7], ["emote&", "v1", "anger", 1.6], ["hop&", "v1"], ["throw", "v1", "giant"], ["wait", 0.55], ["sfx", "land"], ["shiver", "giant", 0.4], ["hop&", "v3"], ["throw", "v3", "giant"], ["wait", 0.55], ["sfx", "land"], ["shiver", "giant", 0.4],
		["pose", "giant", "raise"], ["sfx", "roar"], ["shake", 2.0], ["wait", 0.5], ["pose", "giant", ""], ["throw", "giant", Vector2(3.2, 10.0), "pebble", 0.7], ["wait", 0.7], ["sfx", "stomp"], ["emote&", "v2", "!"], ["hop", "v3"],
		["say", "bright", "見よ。人は 石を 投げ、\n巨人は 投げかえす。\nおろかな ものだ。"],
		["f_turn", PI * 0.86, turn_keys],
		["bgm", "lullaby"], ["zoom&", 2.0, 0.9], ["cam", Vector2(4.0, 5.4), 0.9], ["emote&", "giant", "note", 1.8], ["hop", "mt_kid", 2], ["say", "mt_kid", "よかったね！\nみんなも、石で あいさつ してくれたよ！"], ["emote", "giant", "heart", 1.8],
		["wait", 0.6], ["fade", 0.0, 0.8],
	]

## はじまりの町で目がさめる（その場）。言葉はセナの最初の話。
static func _wake(pages: Array, gift: bool) -> Array:
	var out := [
		["bgm", "town"], ["pose", "hero", "down"], ["cam", "hero", 0.01],
		["fade&", 1.0, 1.2],
		["say", "", Story.PROLOGUE[1]],
		["walk&", "sena", "hero", 40.0], ["wait", 0.7],
		["pose", "hero", ""], ["hop", "hero"], ["emote", "hero", "?"], ["sync"],
		["face", "hero", "sena"], ["face", "sena", "hero"], ["emote", "sena", "!"],
	]
	for i in pages.size():
		if i == 1:
			out.append_array([["face", "sena", S], ["emote&", "sena", "dots", 1.6]])
		if i == 2:
			out.append(["face", "sena", "hero"])
		if gift and i == pages.size() - 1:
			out.append_array([["pose", "hero", "raise"], ["sfx", "chest"], ["emote&", "hero", "light", 2.0]])
		out.append(["say", "sena", pages[i]])
	out.append(["pose", "hero", ""])
	return out

# ---------------------------------------------------------------- 山岳：巨人の表と裏（2026-12-26）【提案】

const SHELF := Vector2(8.5, 8.2)  ## 岩棚の上（舞台 giant_back）
const HUT_SIDE := PI * 0.46  ## 岩棚のうらが見える向き

## 山小屋の旅人がする、巨人のうわさ（表）。はじめは その場、途中から舞台。
static func _mt_tale(p: Array) -> Array:
	var id := "trav_mt"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk&", "hero", id, 40.0], ["say", id, p[0]], ["sync"], ["emote&", id, "dots", 1.4],
		["stage", {"set": "giant_back", "air": "omen", "cam": Vector2(8.5, 9.6), "cam_h": 17, "angle": 0.0, "bgm": "mountain", "actors": {
			"giant": ["giant", SHELF, S], "t1": ["merchant0", Vector2(6.6, 13.2), N], "t2": ["smith", Vector2(8.2, 13.6), N]}}],
		["walk&", "t1", Vector2(6.8, 11.6), 26.0], ["walk&", "t2", Vector2(8.4, 11.9), 26.0], ["wait", 0.9], ["sfx", "growl"], ["shake", 2.0], ["zoom&", 2.0, 0.5], ["cam", Vector2(8.5, 8.2), 0.5, 17],
		["pose", "giant", "raise"], ["wait", 0.6], ["zoom&", 1.0, 0.4], ["cam&", Vector2(8.5, 9.6), 0.4, 16], ["pose", "giant", "sword"],
		["throw", "giant", Vector2(8, 10.8), "boulder", 0.6], ["emote&", "t1", "!"], ["emote&", "t2", "!"], ["wait", 0.6], ["fx", "ring", Vector2(8, 10.8)], ["shake", 3.5], ["sfx", "stomp"],
		["walk&", "t1", Vector2(2, 13), 90.0], ["walk&", "t2", Vector2(15, 13), 90.0], ["pose", "giant", "raise"], ["wait", 0.5], ["pose", "giant", "sword"],
		["throw", "giant", Vector2(11, 11.6), "boulder", 0.6], ["wait", 0.6], ["fx", "ring", Vector2(11, 11.6)], ["shake", 3.5], ["sfx", "stomp"],
		["pose", "giant", ""], ["say", id, p[1]], ["turn&", 0.3, 4.0], ["say", id, p[2]],
	]

## 巨人を倒したあと：くずれた岩棚のうらを、自分で向きを変えて見る（裏）。
static func _giant_after(p: Array) -> Array:
	var turn_keys := "%s・%s か 右ドラッグ：見る 向きを 変える" % [KeyBinds.label("cam_left"), KeyBinds.label("cam_right")]
	var t: Array = Story.GIANT_TRUTH
	return [
		["bgm", ""], ["spawn", "giant", "giant", "boss", S], ["pose", "giant", "kneel"], ["face", "giant", "hero"], ["face", "hero", "boss"], ["cam", "boss", 0.8],
		["shiver", "giant", 1.6], ["grains", "boss", DARK, 50, 30.0, 44.0, 2.0], ["sfx", "seal", -8.0], ["say", "", p[0]],
		["face", "giant", N], ["pose", "giant", "reach"], ["wait", 0.7], ["say", "", p[1]],
		["pose", "giant", "kneel"], ["sfx", "crack"], ["shake", 2.5], ["grains", "giant", PALE, 60, 50.0, 14.0, 1.8], ["vanish", "giant", 1.6],
		# 岩棚のうら
		["stage", {"set": "giant_back", "air": "dusk", "cam": Vector2(8.5, 9.0), "cam_h": 13, "angle": 0.0, "bgm": "", "actors": {"hero": ["hero", Vector2(8.5, 11.6), N], "plate": ["plate", Vector2(6.9, 4.15), S]}}],
		["walk", "hero", Vector2(8.5, 10.6), 26.0], ["sfx", "door", -8.0], ["emote", "hero", "?"],
		["look", HUT_SIDE, turn_keys, {"tol": 0.35, "sec": 12.0, "light": "hero"}],
		["light", "hero", 0], ["bgm", "lullaby"], ["emote&", "hero", "!"], ["cam", Vector2(7.4, 4.2), 1.6],
		["spawn", "hero", "hero", Vector2(3.6, 4.5), E], ["walk", "hero", Vector2(6.5, 4.8), 34.0], ["face", "hero", "plate"], ["cam&", Vector2(6.7, 4.5), 0.9], ["zoom", 2.0, 0.9],
		["say", "", t[0]], ["pose", "hero", "kneel"], ["light", "hero", 50], ["grains", "plate", GOLD, 30], ["sfx", "seal"], ["wait", 0.8],
		# 昔：毎日パンを持ってきた子
		["stage", {"set": "giant_back_old", "air": "dusk", "tone": 0.7, "cam": Vector2(6.3, 4.2), "angle": HUT_SIDE, "zoom": 2.0, "bgm": "lullaby", "actors": {
			"giant": ["giant", Vector2(6.4, 4.3), W, "kneel"], "mt_kid": ["mt_kid", Vector2(3.6, 3.0), S]}}],
		["wait", 0.4], ["walk", "mt_kid", Vector2(4.6, 3.8), 36.0], ["face", "mt_kid", "giant"], ["spawn", "bread", "bread", Vector2(5.0, 4.6), S], ["emote&", "mt_kid", "note"], ["say", "mt_kid", t[1]],
		["pose", "giant", "reach"], ["wait", 0.7], ["hide", "bread"], ["pose", "giant", "kneel"], ["emote", "giant", "heart", 1.6],
		["zoom&", 1.0, 0.8], ["cam&", Vector2(8.6, 4.2), 0.8], ["mount", "mt_kid", "giant"], ["pose", "giant", ""], ["float", "mt_kid", 40.0, 0.9], ["face", "mt_kid", W], ["face", "giant", W], ["say", "mt_kid", t[2]],
		# 大人たちが石を投げる
		["fade", 0.0, 0.5], ["bgm", "lullaby_sad"], ["hide", "mt_kid"], ["pose", "giant", "kneel"], ["place", "giant", Vector2(5.6, 4.2)], ["face", "giant", W],
		["spawn", "v1", "smith", Vector2(3.4, 3.2), E], ["spawn", "v2", "elder", Vector2(2.7, 4.0), E], ["spawn", "v3", "merchant3", Vector2(3.4, 5.0), E], ["spawn", "v4", "traveler", Vector2(2.4, 5.2), E],
		["cam", Vector2(5.0, 4.2), 0.01], ["fade", 1.0, 0.5], ["emote&", "v1", "anger", 1.8], ["emote&", "v3", "anger", 1.8], ["say", "crowd", t[3]],
		["pose", "v1", "raise"], ["throw", "v1", "giant"], ["wait", 0.25], ["pose", "v3", "raise"], ["throw", "v3", "giant"], ["wait", 0.3], ["sfx", "land"], ["shiver", "giant", 1.6], ["throw", "v1", "giant"], ["wait", 0.5], ["sfx", "land"],
		["emote", "giant", "?", 1.0], ["zoom&", 2.0, 0.6], ["cam", "v4", 0.6], ["emote", "v4", "dots", 1.6], ["pose", "v4", "raise"], ["wait", 0.4], ["throw", "v4", "giant", "pebble", 0.7],
		["zoom&", 1.0, 0.5], ["cam", Vector2(5.4, 4.2), 0.6], ["sfx", "land"], ["face", "giant", E], ["emote", "giant", "tear", 1.8],
		["walk&", "v1", Vector2(0.6, 4), 40.0], ["walk&", "v2", Vector2(0.6, 5), 36.0], ["walk&", "v3", Vector2(0.6, 5), 40.0], ["walk&", "v4", Vector2(0.6, 4), 30.0], ["wait", 1.6], ["hide", "v1"], ["hide", "v2"], ["hide", "v3"], ["hide", "v4"],
		# 山がくずれ、巨人は道を岩でふさぐ
		["sfx", "quake"], ["shake", 3.5], ["throw", Vector2(5.0, 1.0), Vector2(1.4, 3.6), "boulder", 0.7], ["wait", 0.7], ["fx", "ring", Vector2(1.4, 3.6)], ["shake", 3.0], ["sfx", "stomp"],
		["emote", "giant", "!"], ["pose", "giant", ""], ["face", "giant", W], ["pose", "giant", "sword"], ["throw", "giant", Vector2(2.4, 4.6), "boulder", 0.5], ["wait", 0.5], ["spawn", "b1", "boulder", Vector2(2.4, 4.6)], ["shake", 2.0], ["sfx", "stomp"],
		["say", "", t[4]],
		["pose", "giant", "kneel"], ["face", "giant", S], ["air", "omen"], ["bgm", "mist"], ["sfx", "flash"], ["shiver", "giant", 2.0], ["grains", "giant", DARK, 70, 50.0, 40.0, 2.0], ["wait", 1.0], ["pose", "giant", "raise"], ["sfx", "roar"], ["shake", 3.0], ["wait", 0.7],
		# 今
		["stage", {"set": "giant_back", "air": "dusk", "cam": Vector2(6.7, 4.5), "angle": HUT_SIDE, "zoom": 2.0, "bgm": "lullaby", "actors": {"hero": ["hero", Vector2(6.5, 4.8), N, "kneel"], "plate": ["plate", Vector2(6.9, 4.15), S]}}],
		["wait", 0.4], ["pose", "hero", "reach"], ["wait", 0.4], ["spawn", "cairn", "cairn", Vector2(6.1, 4.1), S], ["sfx", "land", -8.0], ["wait", 0.5], ["pose", "hero", ""], ["say", "", t[5]],
		["zoom&", 1.0, 2.4], ["turn", 0.35, 2.6],
	]

## 巨人を倒したことを、山小屋の旅人に話す（その場）。
static func _mt_truth(p: Array) -> Array:
	var id := "trav_mt"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["say", id, p[0]], ["bgm", "lullaby_sad"], ["face", id, S], ["emote", id, "dots", 1.6],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["say", id, p[1]], ["face", id, "hero"], ["say", id, p[2]], ["face", id, S], ["say", id, p[3]],
		["emote&", "hero", "light", 1.6], ["wait", 0.8], ["face", id, "hero"], ["emote", id, "tear", 1.6], ["say", id, p[4]],
		["bgm", "lullaby"], ["zoom&", 1.0, 1.0], ["hop", id], ["say", id, p[5]],
	]

# ---------------------------------------------------------------- 焼けた村・セナ・ボスの前

static func _home() -> Array:
	return [
		_village("dusk", {
			"dan": ["dan", Vector2(13, 6.6), S], "lina": ["lina", Vector2(9.5, 9.6), S], "kid": ["kid", Vector2(7.5, 11), E],
			"kid1": ["child", Vector2(8.6, 11), W], "elder": ["elder", Vector2(5, 7), S], "granny": ["granny", Vector2(6, 7), W],
		}, {"tone": 0.7, "bgm": "lullaby", "cam": Vector2(9.5, 9.0)}),
		["emote&", "kid1", "note"], ["walk&", "kid1", Vector2(12, 9.6), 50.0], ["walk&", "kid", Vector2(11, 9.8), 46.0],
		["turn&", 0.25, 7.0], ["say", "", HOME_VISION],
		["emote&", "kid", "note"], ["walk", "dan", Vector2(10.6, 8.6)], ["face", "dan", "lina"], ["face", "lina", "dan"], ["emote", "lina", "heart"],
		["walk", "kid", "lina", 60.0], ["emote", "kid", "heart"], ["wait", 0.6],
		["grains", "lina", GOLD, 24], ["vanish&", "lina", 1.0], ["vanish&", "dan", 1.0], ["vanish&", "kid1", 1.0], ["vanish&", "elder", 1.0], ["vanish&", "granny", 1.0],
		["vanish", "kid", 1.2],
		["stage", {"set": "ruin", "cam": Vector2(9.5, 9.0), "angle": 0.37, "bgm": "mist",
			"actors": {"hero": ["hero", Vector2(9.5, 9.8), N], "lantern": ["lantern_off", Vector2(9.5, 8)]}}],
		["wait", 0.5], ["emote", "hero", "dots", 1.6], ["pose", "hero", "kneel"], ["emote", "hero", "tear", 1.4], ["wait", 0.6], ["pose", "hero", ""],
	]

static func _sena_fort(p: Array) -> Array:
	var id := "sena_fort"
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

static func _king_intro(frags: bool) -> Array:
	return [
		["bgm", ""], ["walk", "hero", "step_in", 34.0], ["emote", "hero", "!"], ["cam", "boss", 1.3], ["wait", 0.4],
		["sfx", "growl"], ["shake", 2.0], ["grains", "boss", DARK, 36, 34.0, 26.0], ["turn&", 0.4, 4.0],
		["say", "boss_voice", KING_INTRO_FRAGS if frags else KING_INTRO],
		["light", "hero", 46], ["bgm", "last"], ["sfx", "roar"], ["fx", "ring", "boss"], ["shake", 3.5], ["wait", 0.7],
		["cam", "hero", 0.6], ["hop", "hero"],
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

static func _king_fall() -> Array:
	var p: Array = Story.BOSS_BEATS[Story.DARK_KING]
	return [
		["spawn", "king", "king", "boss", S], ["cam", "boss", 0.7], ["face", "king", "hero"], ["shake", 2.5], ["pose", "king", "kneel"], ["sfx", "stomp"],
		["say", "", p[0]], ["walk", "hero", "king", 34.0], ["shiver", "king", 2.5], ["emote&", "king", "dots", 2.0],
		["say", "", p[1]], ["emote", "hero", "!"],
		["grains", "king", DARK, 70, 70.0, 34.0, 2.2], ["sfx", "boss_die"], ["vanish&", "king", 1.8], ["shake", 2.0], ["turn&", 0.5, 5.0],
		["say", "", p[2]], ["emote&", "hero", "dots", 1.6], ["say", "", p[3]],
	]

static func _garde_words(p: Array) -> Array:
	return [
		["walk", "hero", "garde", 34.0], ["emote", "garde", "heart", 1.4], ["say", "garde", p[1]],
		["emote", "hero", "!"], ["pose", "garde", "kneel"], ["say", "garde", p[2]],
		["pose", "garde", ""], ["face", "garde", N], ["say", "garde", p[3]],
		["face", "garde", "hero"], ["pose", "garde", "reach"], ["hop", "garde"], ["light", "hero", 60],
		["flow", "garde", "hero", GOLD, 70], ["sfx", "seal"], ["vanish&", "garde", 2.0], ["say", "", p[4]],
		["light", "hero", 0], ["emote", "hero", "tear", 1.4],
	]

static func _garde() -> Array:
	var p: Array = Story.GARDE_BEAT
	return [
		["spawn", "king", "king", "boss", S], ["cam", "boss", 0.7], ["face", "king", "hero"], ["shake", 2.5], ["pose", "king", "kneel"], ["sfx", "stomp"],
		["shiver", "king", 1.4], ["wait", 0.9], ["sfx", "crack"], ["grains", "king", DARK, 60, 60.0, 34.0], ["flash", 0.35],
		["hide", "king"], ["spawn", "garde", "garde", "boss", S], ["face", "garde", "hero"], ["pose", "garde", "kneel"], ["bgm", "lullaby_sad"],
		["say", "", p[0]], ["pose", "garde", ""],
	] + _garde_words(p)

static func _garde_late() -> Array:
	var p: Array = Story.GARDE_LATE
	return [
		["cam", "hero", 0.3], ["light", "hero", 70], ["pose", "hero", "raise"], ["sfx", "seal"], ["grains", "hero", GOLD, 60, 40.0, 40.0, 1.8], ["wait", 0.8], ["flash", 0.3],
		["pose", "hero", ""], ["spawn", "garde", "garde", "beside", S], ["face", "garde", "hero"], ["bgm", "lullaby_sad"], ["appear", "garde", 1.0], ["face", "hero", "garde"],
		["say", "", p[0]],
	] + _garde_words(p)

# ---------------------------------------------------------------- 記憶のかけら（ガルドの記憶。セピア色）

static func _memory(set_name: String, air: String, cam: Vector2, actors: Dictionary, o := {}) -> Array:
	var st := {"set": set_name, "air": air, "cam": cam, "actors": actors, "tone": 0.75, "bgm": "town", "angle": 0.1}
	st.merge(o, true)
	return ["stage", st]

static func _fragment(n: int, got: int) -> Array:
	var t := Story.fragment(n)
	var title := ["title&", "記憶のかけら %d（%d / %d）" % [n, got, Story.FRAGMENTS.size()], 2.2]
	var lamp := {"lantern": ["lantern", Vector2(9.5, 8)]}
	match n:
		1:  # 灯りの村の騎士と、灯り守の妹
			var a := {"garde": ["garde", Vector2(9.5, 13.6), N], "lina": ["lina", Vector2(9.5, 9.4), N], "kid": ["kid", Vector2(12, 9.4), W], "elder": ["elder", Vector2(6, 7), E]}
			a.merge(lamp)
			return [_memory("village", "dusk", Vector2(9.5, 9.6), a, {"bgm": "lullaby"}), title, ["pose", "lina", "reach"], ["grains", "lantern", GOLD, 14], ["walk", "garde", Vector2(9.5, 10.8)],
				["pose", "lina", ""], ["face", "lina", "garde"], ["emote", "lina", "note"], ["turn&", 0.4, 7.0], ["say", "voice", t],
				["walk", "kid", "garde", 60.0], ["emote", "kid", "heart"], ["face", "garde", "kid"], ["hop", "garde"], ["wait", 0.6]]
		2:  # 目を眠らせる火
			var a := {"p1": ["elder", Vector2(7.6, 8.6), E], "p2": ["granny", Vector2(11.4, 8.6), W], "p3": ["smith", Vector2(8.3, 10), N], "lina": ["lina", Vector2(9.5, 10), N], "p4": ["traveler", Vector2(10.8, 10), N], "lantern": ["lantern_off", Vector2(9.5, 8)]}
			return [_memory("village", "night", Vector2(9.5, 8.6), a), title, ["pose", "lina", "reach"], ["wait", 0.5], ["morph", "lantern", "lantern"], ["sfx", "seal"], ["grains", "lantern", GOLD, 40], ["wait", 0.6],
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
		6:  # 目が見る
			return [_memory("tower_top", "omen", Vector2(6, 4.5), {"eye": ["eye", Vector2(6, 4), S, "half", 6.0], "garde": ["garde", Vector2(6, 10.5), N]}, {"bgm": "tower"}), title,
				["walk", "garde", Vector2(6, 7), 32.0], ["pose", "garde", "sword"], ["wait", 0.3], ["pose", "eye", "open"], ["sfx", "flash"], ["shake", 2.0], ["emote", "garde", "!"], ["say", "voice", t.get_slice("\n", 0)],
				["light", "garde", 70], ["flow", "eye", "garde", GOLD, 60], ["fx", "beam", "garde"], ["shiver", "garde", 3.0], ["pose", "garde", "kneel"], ["say", "voice", t.get_slice("\n", 1)]]
		7:  # わたしの手が
			return [_memory("tower_top", "omen", Vector2(6, 4.5), {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "garde": ["garde", Vector2(6, 7), N, "kneel"]}, {"bgm": "last"}), title,
				["light", "garde", 60], ["emote&", "eye", "anger", 1.6], ["shake", 1.5], ["say", "voice", t.get_slice("\n", 0)], ["pose", "garde", "sword"], ["shiver", "garde", 4.0], ["flow", "eye", "garde", DARK, 50],
				["hop", "garde"], ["face", "garde", E], ["wait", 0.3], ["face", "garde", W], ["wait", 0.3], ["face", "garde", S], ["emote&", "garde", "dots", 1.6], ["say", "voice", t.get_slice("\n", 1) + "\n" + t.get_slice("\n", 2)]]
		8:  # 黒いよろい
			return [_memory("tower_top", "omen", Vector2(6, 4.7), {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "garde": ["garde", Vector2(6, 7), S, "kneel"]}, {"bgm": "last"}), title,
				["shiver", "garde", 3.0], ["fx", "dark", Vector2(4.6, 7)], ["wait", 0.3], ["fx", "dark", Vector2(7.4, 7)], ["wait", 0.3], ["say", "voice", t.get_slice("\n", 0)],
				["fx", "dark", "garde"], ["flash", 0.3], ["shake", 3.0], ["morph", "garde", "king"], ["grains", "garde", DARK, 60, 50.0], ["wait", 0.8], ["turn&", 0.5, 5.0], ["say", "voice", t.get_slice("\n", 1)],
				["walk", "garde", Vector2(6, 9), 22.0]]
		9:  # 村を焼いた剣と、リナの灯り
			var a := {"king": ["king", Vector2(9.5, 11.4), N], "lina": ["lina", Vector2(8.6, 7), S], "kid": ["kid", Vector2(7.4, 7), E], "lantern": ["lantern", Vector2(9.5, 8.2)], "f1": ["fire", Vector2(4, 6)], "f2": ["fire", Vector2(15, 6)], "f3": ["fire", Vector2(3.4, 11.4)], "f4": ["fire", Vector2(16.2, 11)]}
			return [_memory("village", "burn", Vector2(9.0, 7.6), a, {"bgm": "last"}), title, ["walk", "king", Vector2(9.5, 9.8), 26.0], ["sfx", "enemy_swing"], ["fx", "ring", "lantern"], ["shake", 3.0], ["morph", "lantern", "lantern_off"], ["say", "voice", t.get_slice("\n", 0)],
				["face", "lina", "kid"], ["pose", "lina", "reach"], ["face", "kid", "lina"], ["light", "kid", 60], ["flow", "lina", "kid", GOLD, 50], ["sfx", "seal"], ["shiver", "king", 3.0], ["emote&", "king", "tear", 2.6],
				["say", "voice", t.get_slice("\n", 1) + "\n" + t.get_slice("\n", 2)], ["fx", "beam", "kid"], ["wait", 0.6]]
		10:  # 向きを変えて見る：家のうしろに隠れたものが、カメラを回すと見える
			var a := {"lina": ["lina", Vector2(7.6, 3.4), W], "kid": ["kid", Vector2(8.4, 5), N], "box": ["mote_light", Vector2(4.5, 1.7), S, "", 5.0]}
			a.merge(lamp)
			return [_memory("village", "dusk", Vector2(5.6, 3.8), a, {"angle": 0.0, "bgm": "lullaby"}), title, ["emote", "kid", "?"], ["hop", "lina"], ["say", "voice", t.get_slice("\n", 0)],
				["light", "box", 40], ["turn", PI * 0.86, 3.4], ["sfx", "seal"], ["grains", "box", GOLD, 24], ["emote", "kid", "!"], ["say", "voice", t.get_slice("\n", 1)],
				["emote", "lina", "heart"], ["say", "voice", t.get_slice("\n", 2)]]
		11:  # 霧が隠した子
			return [_memory("mist", "mist", Vector2(8, 4.4), {"hero": ["hero", Vector2(8, 6.2), W, "down"], "king": ["king", Vector2(14, 4), W], "w1": ["wolf", Vector2(1, 3.6), E], "w2": ["wolf", Vector2(1, 4.8), E]}, {"bgm": "mist"}), title,
				["walk&", "w1", Vector2(12, 3.6), 44.0], ["walk&", "w2", Vector2(13, 4.8), 44.0], ["walk", "king", Vector2(9, 5), 24.0], ["face", "king", "hero"], ["emote", "king", "dots", 1.4],
				["say", "voice", t.get_slice("\n", 0)], ["shiver", "king", 1.6], ["grains", "king", PALE, 70, 60.0, 12.0, 2.2], ["sfx", "magic", -8.0], ["wait", 0.7], ["face", "king", E], ["walk&", "king", Vector2(14, 4), 26.0], ["say", "voice", t.get_slice("\n", 1)]]
		_:  # わたしを止めてくれ
			return [_memory("hall", "castle", Vector2(6.5, 3.2), {"king": ["king", Vector2(6.5, 3), S]}, {"bgm": "mist"}), title,
				["emote", "king", "dots", 1.4], ["pose", "king", "kneel"], ["spawn", "garde", "garde", Vector2(6.5, 5.2), S], ["appear", "garde", 1.2], ["say", "voice", t.get_slice("\n", 0)],
				["light", "garde", 60], ["turn&", 0.4, 5.0], ["pose", "garde", "reach"], ["grains", "garde", GOLD, 40], ["say", "voice", t.get_slice("\n", 1)], ["vanish", "garde", 1.4]]

# ---------------------------------------------------------------- ブライトの心の声（昔の世界）

static func _eye_stage(state: String, o := {}) -> Array:
	var st := {"set": "tower_top", "air": "omen", "cam": Vector2(6, 3.9), "angle": 0.0, "bgm": "tower", "actors": {"eye": ["eye", Vector2(6, 4), S, state, 6.0]}}
	st.merge(o, true)
	return ["stage", st]

static func _voice(n: int) -> Array:
	var p: Array = Story.BRIGHT_VOICE[n - 1]
	match n:
		1:
			return [_eye_stage("closed", {"actors": {"eye": ["eye", Vector2(6, 4), S, "closed", 6.0], "m1": ["mote_light", Vector2(3, 7), S, "", 10.0], "m2": ["mote_light", Vector2(9, 7), S, "", 10.0], "m3": ["mote_light", Vector2(2.6, 4), S, "", 10.0], "m4": ["mote_light", Vector2(9.4, 4), S, "", 10.0]}}),
				["wait", 0.5], ["sfx", "crack"], ["grains", "m1", GOLD, 30], ["vanish", "m1", 0.7], ["say", "eye", p[0]],
				["pose", "eye", "half"], ["shake", 1.5], ["say", "eye", p[1]], ["pose", "eye", "open"], ["sfx", "flash"], ["turn&", 0.4, 5.0], ["say", "eye", p[2]]]
		2:
			return [_eye_stage("half"), ["say", "eye", p[0]],
				_memory("plain", "dusk", Vector2(8.5, 6.8), {"a1": ["ancient", Vector2(7, 5.6), S], "a2": ["ancient", Vector2(10, 5.6), S], "a3": ["ancient", Vector2(6.4, 8.8), N], "a4": ["ancient", Vector2(10.6, 8.8), N], "g1": ["ghost", Vector2(3, 10), E], "s1": ["slime", Vector2(14, 10), W], "s2": ["wolf", Vector2(15, 4), W]}, {"bgm": "tower"}),
				["walk&", "s1", Vector2(12.4, 9.4), 16.0], ["walk&", "s2", Vector2(13, 5), 20.0], ["emote", "a4", "!"], ["pose", "a1", "raise"], ["pose", "a2", "raise"], ["pose", "a3", "raise"], ["pose", "a4", "raise"],
				["spawn", "eye", "eye", Vector2(8.5, 6.5), S], ["pose", "eye", "closed"], ["float&", "eye", 6.0, 1.6], ["sfx", "seal"], ["light", "eye", 90], ["appear", "eye", 1.2], ["say", "eye", p[1]],
				["pose", "eye", "open"], ["sfx", "flash"], ["flash", 0.3], ["walk&", "s1", Vector2(17, 10), 80.0], ["walk&", "s2", Vector2(17, 4), 80.0], ["walk&", "g1", Vector2(0, 10), 80.0], ["emote&", "a1", "note"], ["emote&", "a3", "note"], ["say", "eye", p[2]]]
		3:
			return [_memory("plain", "dusk", Vector2(8.5, 6.2), {"eye": ["eye", Vector2(8.5, 5.8), S, "open", 6.0], "a1": ["ancient_red", Vector2(6, 8.2), E], "a2": ["ancient_blue", Vector2(11, 8.2), W], "a3": ["ancient", Vector2(4.6, 7.4), E], "a4": ["ancient", Vector2(12.4, 7.4), W], "b1": ["boar", Vector2(3, 5), E]}, {"bgm": "tower"}),
				["light", "eye", 80], ["face", "eye", Vector2(-1, 0.4)], ["emote", "b1", "!"], ["say", "eye", p[0]], ["walk&", "a1", Vector2(4, 6), 70.0], ["pose", "a1", "sword"], ["walk&", "b1", Vector2(0, 4), 90.0], ["wait", 0.8], ["emote&", "a3", "note"], ["emote&", "a4", "note"], ["hop&", "a4", 2], ["say", "eye", p[1]],
				["face", "eye", S], ["walk", "a1", Vector2(7.6, 8.3), 60.0], ["face", "a1", "a2"], ["face", "a2", "a1"], ["emote&", "a1", "dots", 2.0], ["emote&", "a2", "anger", 2.0], ["tone&", 1.0, 1.0], ["say", "eye", p[2]]]
		4:
			return [_memory("plain", "omen", Vector2(8.5, 6.0), {"eye": ["eye", Vector2(8.5, 5.4), S, "open", 6.0], "r1": ["ancient_red", Vector2(4, 6), E], "r2": ["ancient_red", Vector2(4, 7.2), E], "r3": ["ancient_red", Vector2(3, 8.2), E], "b1": ["ancient_blue", Vector2(13, 6), W], "b2": ["ancient_blue", Vector2(13, 7.2), W], "b3": ["ancient_blue", Vector2(14, 8.2), W]}, {"bgm": "last"}),
				["emote&", "r1", "anger", 2.0], ["emote&", "b1", "anger", 2.0], ["say", "eye", p[0]], ["face", "eye", Vector2(1, 0.6)], ["pose", "r1", "sword"], ["pose", "r2", "sword"], ["pose", "r3", "sword"], ["pose", "b1", "sword"], ["pose", "b2", "sword"], ["pose", "b3", "sword"], ["say", "eye", p[1]],
				["walk&", "r1", Vector2(6.2, 7.3), 70.0], ["walk&", "r2", Vector2(8, 7.9), 70.0], ["walk&", "r3", Vector2(5.2, 8.5), 70.0], ["walk&", "b1", Vector2(9.4, 7.9), 70.0], ["walk&", "b2", Vector2(7.6, 7.3), 70.0], ["walk&", "b3", Vector2(6.6, 8.5), 70.0], ["sync"],
				["sfx", "sword"], ["shake", 2.0], ["fx", "ring", "r1"], ["fx", "ring", "r2"], ["pose", "r1", "down"], ["pose", "b2", "down"], ["wait", 0.35], ["sfx", "sword"], ["shake", 2.0], ["pose", "b1", "down"], ["pose", "r3", "down"], ["face", "eye", S], ["pose", "eye", "half"], ["say", "eye", p[2]]]
		5:
			var a := {"eye": ["eye", Vector2(9.5, 5.4), S, "half", 6.0], "p1": ["ancient", Vector2(7.4, 8.4), N], "p2": ["ancient", Vector2(11.6, 8.4), N], "lina": ["ancient", Vector2(9.5, 9.2), N], "lantern": ["lantern_off", Vector2(9.5, 7.6)]}
			return [_memory("village", "night", Vector2(9.5, 6.6), a, {"bgm": "tower"}), ["pose", "lina", "reach"], ["morph", "lantern", "lantern"], ["sfx", "seal"], ["flow", "lantern", "eye", GOLD, 40], ["wait", 0.7], ["pose", "eye", "closed"], ["say", "eye", p[0]],
				["shiver", "eye", 1.4], ["emote&", "eye", "zzz", 1.8], ["say", "eye", p[1]], ["flow", "eye", "lina", GOLD, 60], ["light", "lina", 60], ["emote", "lina", "light", 1.4], ["say", "eye", p[2]],
				_eye_stage("open", {"actors": {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "garde": ["garde", Vector2(6, 7), N, "sword"]}, "tone": 0.6, "cam": Vector2(6, 4.5)}), ["flow", "eye", "garde", DARK, 50], ["shiver", "garde", 2.0], ["wait", 0.4], ["fx", "dark", "garde"], ["morph", "garde", "king"], ["say", "eye", p[3]]]
		6:
			return [_eye_stage("open"), ["shake", 2.0], ["say", "eye", p[0]],
				["stage", {"set": "plain", "air": "omen", "cam": Vector2(8.5, 6.1), "angle": -0.2, "bgm": "last", "actors": {"eye": ["eye", Vector2(8.5, 5.6), S, "open", 6.0], "b1": ["boar", Vector2(5, 7), S], "b2": ["wolf", Vector2(12, 7), S], "m1": ["traveler", Vector2(8, 8.3), N], "m2": ["granny", Vector2(9.6, 8.3), N]}}],
				["shiver", "b1", 1.4], ["shiver", "b2", 1.4], ["flow", "eye", "b1", DARK, 40], ["flow", "eye", "b2", DARK, 40], ["wait", 1.0], ["fx", "dark", "b1"], ["fx", "dark", "b2"], ["morph", "b1", "knight"], ["morph", "b2", "ghost"], ["emote&", "m1", "!"], ["emote&", "m2", "!"], ["say", "eye", p[1]],
				["fx", "beam", "m1"], ["fx", "beam", "m2"], ["flash", 0.6], ["vanish&", "m1", 0.6], ["vanish&", "m2", 0.6], ["vanish&", "b1", 1.6], ["vanish&", "b2", 1.6], ["air", "dawn"], ["say", "eye", p[2]]]
		_:
			return [_eye_stage("open", {"cam": Vector2(6, 4.5), "actors": {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "hero": ["hero", Vector2(6, 9), N]}}), ["light", "hero", 50], ["walk&", "hero", Vector2(6, 7), 22.0], ["say", "eye", p[0]],
				["turn&", 0.5, 6.0], ["emote&", "hero", "light", 1.6], ["say", "eye", p[1]], ["shake", 2.0], ["sfx", "flash"], ["flow", "eye", "hero", GOLD, 40], ["say", "eye", p[2]]]

# ---------------------------------------------------------------- 終わり

static func _bad_end() -> Array:
	var p: Array = Story.BAD_ENDING
	return [
		_eye_stage("open", {"cam": Vector2(6, 4.5), "bgm": "last", "actors": {"eye": ["eye", Vector2(6, 4), S, "half", 6.0], "hero": ["hero", Vector2(6, 7), N]}}),
		["shiver", "eye", 1.6], ["wait", 0.8], ["pose", "eye", "closed"], ["wait", 0.7], ["pose", "eye", "open"], ["sfx", "flash"], ["shake", 3.0], ["emote&", "hero", "!"], ["say", "", p[0]],
		["say", "eye", p[1]], ["face", "eye", S], ["turn&", 0.4, 5.0], ["say", "eye", p[2]],
		["light", "hero", 120], ["fx", "beam", "hero"], ["flow", "eye", "hero", GOLD, 80], ["shiver", "hero", 3.0], ["pose", "hero", "kneel"], ["flash", 0.8], ["say", "", p[3]],
		["fx", "beam", "hero"], ["pose", "hero", "down"], ["light", "hero", 0], ["vanish", "hero", 1.2], ["fade", 0.0, 1.0], ["title", p[4], 3.0],
		["stage", {"set": "mist", "cam": Vector2(8, 5.2), "bgm": "mist", "tone": 0.4, "actors": {"hero": ["hero", Vector2(8, 5.5), W, "down"], "garde": ["garde", Vector2(8, 3.8), S]}}],
		["appear", "garde", 1.2], ["pose", "garde", "reach"], ["say", "", p[5]],
		["flow", "garde", "hero", GOLD, 60], ["light", "hero", 60], ["sfx", "seal"], ["vanish&", "garde", 1.6], ["wait", 0.8], ["pose", "hero", "kneel"], ["emote&", "hero", "light", 1.6], ["say", "", p[6]],
		["pose", "hero", ""], ["say", "", p[7]],
	]

static func _true_prelude() -> Array:
	var p: Array = Story.TRUE_PRELUDE
	return [
		_eye_stage("open", {"cam": Vector2(6, 4.5), "bgm": "last", "actors": {"eye": ["eye", Vector2(6, 4), S, "open", 6.0], "hero": ["hero", Vector2(6, 7.2), N]}}),
		["shiver", "eye", 1.4], ["wait", 0.4], ["pose", "eye", "crack"], ["sfx", "crack"], ["shake", 3.5], ["flash", 0.3], ["say", "", p[0]],
		# 主人公の中に見えるもの：母・ガルド・セナ
		["bgm", "title"], ["light", "hero", 90], ["spawn", "lina", "lina", Vector2(4.4, 7.2), N], ["appear&", "lina", 0.9], ["spawn", "garde", "garde", Vector2(7.6, 7.2), N], ["appear&", "garde", 1.4], ["spawn", "sena", "hunter", Vector2(9, 7.4), N], ["appear&", "sena", 1.9],
		["grains", "hero", GOLD, 40], ["say", "eye", p[1]], ["turn&", 0.4, 6.0], ["say", "eye", p[2]],
		["vanish&", "lina", 1.2], ["vanish&", "garde", 1.2], ["vanish&", "sena", 1.2], ["air", "tower"], ["float&", "eye", 6.0, 1.6], ["say", "", p[3]], ["walk", "hero", Vector2(6, 6.4), 24.0], ["say", "", p[4]],
	]

static func _graves(o := {}) -> Array:
	var st := {"set": "ruin", "air": "dawn", "cam": Vector2(9.5, 8.6), "angle": 0.2, "bgm": "title",
		"actors": {"g1": ["grave", Vector2(8, 6.8)], "g2": ["grave", Vector2(9.5, 6.8)], "g3": ["grave", Vector2(11, 6.8)], "hero": ["hero", Vector2(9.5, 11.4), N], "lantern": ["lantern_off", Vector2(13, 8.4)]}}
	st.merge(o, true)
	return ["stage", st]

static func _end_break() -> Array:
	var p: Array = Story.ENDING_BREAK
	return [
		_eye_stage("crack", {"cam": Vector2(6, 4.5), "bgm": "tower", "air": "tower", "actors": {"eye": ["eye", Vector2(6, 4), S, "crack", 6.0], "hero": ["hero", Vector2(6, 6.6), N]}}),
		["wait", 0.4], ["pose", "hero", "raise"], ["wait", 0.6], ["pose", "hero", ""], ["hop", "hero"], ["sfx", "sword"], ["flash", 0.6], ["shake", 4.0], ["sfx", "break"], ["grains", "eye", GOLD, 120, 90.0, 60.0, 2.4], ["vanish&", "eye", 1.0], ["say", "", p[0]],
		["stage", {"set": "plain", "air": "omen", "cam": Vector2(8.5, 7.5), "bgm": "title", "actors": {"b1": ["knight", Vector2(5, 7), S], "b2": ["ghost", Vector2(12, 7), S], "b3": ["wolf", Vector2(8.5, 9), S]}}],
		["wait", 0.4], ["air", "dawn"], ["flash", 0.4], ["grains", "b1", DARK, 30, 50.0, 50.0], ["grains", "b2", DARK, 30, 50.0, 50.0], ["morph", "b1", "boar"], ["morph", "b2", "boar"], ["emote&", "b1", "note"], ["hop&", "b3", 2], ["walk&", "b2", Vector2(14, 9), 20.0], ["say", "", p[1]],
		_graves({"actors": {"g1": ["grave", Vector2(8, 6.8)], "g2": ["grave", Vector2(9.5, 6.8)], "g3": ["grave", Vector2(11, 6.8)], "hero": ["hero", Vector2(9.5, 11.4), N]}}),
		["light", "hero", 50], ["walk", "hero", Vector2(9.5, 9), 28.0], ["wait", 0.4], ["light", "hero", 0], ["grains", "hero", GOLD, 26, 12.0, 40.0, 2.0], ["emote&", "hero", "dots", 1.6], ["say", "", p[2]],
		["walk", "hero", Vector2(9.5, 7.8), 28.0], ["pose", "hero", "kneel"], ["say", "", p[3]],
		_village("dawn", {"sena": ["hunter", Vector2(9.5, 9.8), S], "hero": ["hero", Vector2(9.5, 13.6), N], "mayor": ["elder", Vector2(12, 8), S], "hana": ["child", Vector2(7, 8.6), S], "granny": ["granny", Vector2(6, 7), S]}, {"cam": Vector2(9.5, 10), "bgm": "town"}),
		["emote&", "hana", "!"], ["walk&", "sena", Vector2(9.5, 10.6)], ["walk", "hero", Vector2(9.5, 11.9), 34.0], ["emote", "sena", "heart"], ["say", "", p[4]],
		["walk&", "hana", Vector2(8, 11.4), 60.0], ["face", "hero", "sena"], ["hop", "sena"], ["say", "sena", p[5]], ["emote&", "hana", "note"], ["hop&", "hana", 3], ["emote&", "hero", "heart", 1.8], ["turn", 0.5, 3.0],
		["fade", 0.0, 1.0], ["title", p[6], 4.0],
	]

static func _end_sleep() -> Array:
	var p: Array = Story.ENDING_SLEEP
	return [
		_eye_stage("crack", {"cam": Vector2(6, 4.5), "bgm": "tower", "air": "tower", "actors": {"eye": ["eye", Vector2(6, 4), S, "crack", 6.0], "hero": ["hero", Vector2(6, 6.8), N]}}),
		["light", "hero", 80], ["emote", "hero", "light", 1.4], ["flow", "hero", "eye", GOLD, 60], ["say", "", p[0]], ["say", "eye", p[1]],
		["pose", "eye", "half"], ["wait", 0.7], ["pose", "eye", "closed"], ["sfx", "rest"], ["emote&", "eye", "zzz", 2.4], ["air", "dawn"], ["say", "", p[2]],
		_graves(), ["light", "hero", 60], ["walk", "hero", Vector2(12, 8.6), 30.0], ["face", "hero", "lantern"], ["pose", "hero", "reach"], ["flow", "hero", "lantern", GOLD, 50], ["wait", 0.8], ["morph", "lantern", "lantern"], ["sfx", "seal"], ["light", "hero", 0], ["grains", "lantern", GOLD, 40], ["say", "", p[3]],
		["pose", "hero", ""], ["walk", "hero", Vector2(9.5, 7.8), 30.0], ["pose", "hero", "kneel"], ["say", "", p[4]],
		["spawn", "sena", "hunter", Vector2(9.5, 13.6), N], ["walk", "sena", "hero", 40.0], ["pose", "hero", ""], ["face", "hero", "sena"], ["emote", "hero", "!"], ["hop", "sena"], ["say", "sena", p[5]], ["emote&", "hero", "heart", 1.8],
		["cam&", Vector2(9.5, 8), 3.0], ["turn&", 0.7, 5.0], ["say", "", p[6]], ["sync"], ["fade", 0.0, 1.0], ["title", p[7], 4.0],
	]
