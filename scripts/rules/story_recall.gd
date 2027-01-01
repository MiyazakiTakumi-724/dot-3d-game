class_name StoryRecall
extends RefCounted
## たき火のそばで蘇る記憶の断片（recall:1〜5）。
## 一見すると過去の断片に見えるが、「町を外から冷たく見下ろす独白」「塔の上からの視点と黒い籠手」
## 「目の声の命令」「ためらいのない斬撃」「白い閃光と澄んだ声」など、
## 第1部のネタバレを避けつつ、中盤反転後にすべて繋がるミステリー伏線を張る。
##
## たき火のそばで G を使うと recall:1〜5 を順に見る。地方のぬしを倒すと増える。
## recall:2（NOTICE）は地方ボス1体撃破後、たき火に着いたときに自動で始まり、主人公の疑問が芽生える。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const TONE := 0.38  ## 過去の記憶のセピア調
const DARK := StoryScenes.DARK
const GOLD := StoryScenes.GOLD

const COUNT := 5
## 何体の地方のぬしを倒したら、その断片が増えるか
const UNLOCK := [0, 1, 1, 2, 3]
## 主人公が「自分の記憶なのか？」と違和感を抱く断片の番号
const NOTICE := 2
## さいごに見た断片の番号を覚える run.flags のキー
const LAST := "recall_last"

const NAMES := {
	"hero": "主人公",
	"mina": "ミナ",
	"mayor": "町長のバルド",
	"eye": "ブライトの声",
	"shadow": "？？？",
	"man": "旅人",
	"p1": "旅人",
	"p2": "おばあさん",
	"light": "？？？",
}

const LINES := {
	# 1. はじまりの町を外から見下ろす冷たい独白
	"r1_mina": "……あの日も、あんなふうに\nみんな笑っていたのに。",
	"r1_cold": "……くだらねえ。\n温い火に群がって、\n何を守れるってんだ。",
	"r1_hero": "……なんだ、今の声。\n俺が、あんなことを\n言ったのか……？",
	# 2. 塔の石段の上からの視点と黒い鉄の籠手（NOTICE：主人公の疑問が芽生える）
	"r2_view": "高い石段の上から、\n逃げ惑う人々を見下ろしていた。",
	"r2_hand": "視界の端に映ったのは――\n冷たい、黒い鉄の籠手。",
	"r2_doubt1": "……待てよ。おかしいだろ。\nなんで俺は、塔の上から\n見下ろしてるんだ……？",
	"r2_doubt2": "それに、今の黒い手は……。\n本当に、俺の記憶なのか？",
	# 3. 塔の目の冷たい命令（第1部の表向きの理由＝支配のための忘却）
	"r3_eye": "……行け。人の記憶を刈り取れ。\n反抗する心ごと、\nすべて霧に沈めるのだ。",
	"r3_weight": "逆らえない重みが、\n胸の奥を押しつぶす。",
	"r3_hero": "……くそっ、頭が痛い。\nなんで、あの『目』の声が\nこんなに近くで響くんだ……？",
	# 4. 草原での記憶狩り（選別の片鱗）
	"r4_blade": "泣き叫ぶ声を前にして、\n俺の剣は、ためらいもなく\n振るわれていた。",
	"r4_order": "『強い心ほど、先に奪え』\n耳の奥で、冷たい声が笑う。",
	"r4_hero": "……嘘だろ。\nあれは、俺が見た悪夢なのか……\nそれとも、誰かの記憶なのか。",
	# 5. 霧の中の白い閃光と澄んだ声
	"r5_clash": "刃がぶつかった瞬間、\n世界が真っ白に弾けた。",
	"r5_voice": "『――だめだ、これ以上は……！』\nひどく澄んだ声が、\nすぐ目の前で響いた気がした。",
	"r5_hero": "……誰の声だ、今の。\n知らないはずなのに、\n胸の奥が張り裂けそうだ。",
}

static func has(id: String) -> bool:
	return id.begins_with("recall:")

static func all_ids() -> Array:
	return range(1, COUNT + 1).map(func(n): return "recall:%d" % n)

## いま見られる断片の数。region は倒した地方のぬしの数。
static func open_count(region: int) -> int:
	return UNLOCK.filter(func(n): return region >= n).size()

## つぎに見る断片の番号（さいごまで見たら、はじめから）。
static func next(flags: Dictionary, region: int) -> int:
	return int(flags.get(LAST, 0)) % open_count(region) + 1

## 「本当に俺の記憶なのか？」と気づく断片を、まだ見ていない（ぬしを1体倒したあと、たき火のそばで自動発火）。
static func notice_due(flags: Dictionary, region: int) -> bool:
	return region >= UNLOCK[NOTICE - 1] and not flags.get(LightMemory.FLAG, false) and not flags.get(StoryScenes.seen_flag("recall:%d" % NOTICE), false)

## まだ見ていない断片があるか。
static func fresh(flags: Dictionary, region: int) -> bool:
	return range(1, open_count(region) + 1).any(func(n): return not flags.get(StoryScenes.seen_flag("recall:%d" % n), false))

static func steps(id: String) -> Array:
	match int(id.get_slice(":", 1)):
		1: return _recall_town()
		2: return _recall_tower_foot()
		3: return _recall_eye_order()
		4: return _recall_plain()
	return _recall_clash()

## 1. 町を外から眺める冷たい独白（魂入れ替え前の視点のため主人公の体は置かず、暗い外れから地の文で語る）
static func _recall_town() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "hamlet", "air": "dusk", "tone": TONE, "bgm": "mist", "cam": Vector2(8.6, 8.6), "angle": 0.15,
			"actors": {
				"f": ["fire", Vector2(8.3, 7.8)],
				"mina": ["mina", Vector2(7.4, 8.8), E],
				"mayor": ["elder", Vector2(9.2, 8.8), W],
			},
		}],
		["light", "f", 90],
		["wait", 0.5],
		["say", "mina", t["r1_mina"]],
		["cam", Vector2(13.2, 10.2), 1.6],
		["wait", 0.4],
		["say", "", t["r1_cold"]],
		["wait", 0.6],
		["fade", 0.0, 0.7],
		["say", "hero", t["r1_hero"]],
	]

## 2. 塔の石段の上からの視点と黒い鉄の籠手（NOTICE：主人公の疑問が芽生える）
static func _recall_tower_foot() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "tower_foot", "air": "omen", "tone": 0.45, "bgm": "tower", "cam": Vector2(7.5, 6.4), "angle": 0.0,
			"actors": {
				"shadow": ["king", Vector2(7.5, 5.2), S],
				"man": ["traveler", Vector2(7.5, 8.4), N],
			},
		}],
		["wait", 0.4],
		["emote&", "man", "!"],
		["shiver", "man", 0.7],
		["walk&", "man", Vector2(7.5, 11.4), 72.0],
		["cam&", Vector2(7.5, 7.6), 1.4],
		["say", "", t["r2_view"]],
		["pose", "shadow", "raise"],
		["grains", "shadow", DARK, 24, 18.0, 22.0, 1.4],
		["sfx", "stomp", -10.0],
		["say", "", t["r2_hand"]],
		["fade", 0.0, 0.6],
		["say", "hero", t["r2_doubt1"]],
		["say", "hero", t["r2_doubt2"]],
	]

## 3. 塔の目の冷たい命令
static func _recall_eye_order() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "tower_top", "air": "omen", "tone": 0.5, "bgm": "tower", "cam": Vector2(6.0, 5.2), "angle": 0.0,
			"actors": {
				"eye": ["eye", Vector2(6.0, 4.0), S, "open", 6.0],
				"shadow": ["king", Vector2(6.0, 7.6), N, "kneel"],
			},
		}],
		["light", "eye", 80],
		["wait", 0.5],
		["flow", "eye", "shadow", DARK, 36],
		["shiver", "shadow", 1.2],
		["say", "eye", t["r3_eye"]],
		["shake", 1.0],
		["say", "", t["r3_weight"]],
		["fade", 0.0, 0.7],
		["say", "hero", t["r3_hero"]],
	]

## 4. 草原での記憶狩り（選別の片鱗）
static func _recall_plain() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "plain", "air": "omen", "tone": 0.45, "bgm": "last", "cam": Vector2(8.5, 6.0), "angle": -0.1,
			"actors": {
				"shadow": ["king", Vector2(8.5, 7.6), S],
				"p1": ["traveler", Vector2(6.2, 8.8), N],
				"p2": ["granny", Vector2(10.8, 8.8), N],
			},
		}],
		["wait", 0.4],
		["pose", "shadow", "sword"],
		["sfx", "enemy_swing", -6.0],
		["shake", 1.2],
		["emote&", "p1", "!"],
		["emote&", "p2", "!"],
		["walk&", "p1", Vector2(4.4, 9.6), 66.0],
		["walk&", "p2", Vector2(12.6, 9.6), 60.0],
		["grains", "shadow", DARK, 28, 28.0, 20.0, 1.5],
		["say", "", t["r4_blade"]],
		["pose", "shadow", ""],
		["shiver", "shadow", 1.0],
		["say", "", t["r4_order"]],
		["fade", 0.0, 0.7],
		["say", "hero", t["r4_hero"]],
	]

## 5. 霧の中の白い閃光と澄んだ声
static func _recall_clash() -> Array:
	var t := LINES
	return [
		["stage", {
			"set": "mist", "air": "night", "tone": 0.45, "bgm": "mist", "cam": Vector2(8.0, 5.6), "angle": 0.0,
			"actors": {
				"light": ["hero", Vector2(5.6, 5.6), E],
				"shadow": ["king", Vector2(10.4, 5.6), W],
			},
		}],
		["light", "light", 55],
		["walk&", "light", Vector2(7.3, 5.6), 68.0],
		["walk", "shadow", Vector2(8.7, 5.6), 68.0],
		["pose", "light", "sword"],
		["pose", "shadow", "sword"],
		["sfx", "strike"],
		["flash", 0.35],
		["shake", 2.4],
		["grains", "light", GOLD, 36, 30.0, 24.0, 1.4],
		["say", "", t["r5_clash"]],
		["say", "", t["r5_voice"]],
		["fade", 0.0, 0.7],
		["say", "hero", t["r5_hero"]],
	]
