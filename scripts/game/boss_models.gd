class_name BossModels
extends RefCounted
## ぬしの絵（2026-12-29 に、向きごとのドット絵へ作り直した。形は tools/dot_mock/bosses.py・foes.py の king）。
## 組（BossKind.group）→ art/sprites の名前。姿の名前は DirAnim：立つ・walk・wind 構え・hit 当てる・follow 振り抜く・cast 放つ・hurt 目を回す。
## 闇の王だけの姿：cover かぶとをかくす合図・hold 振りあげた右うでを左手がつかむ・grip・strain・kneel（場面）。

const VOXEL_SCALE := 0.5
const DRAW_SCALE := VOXEL_SCALE
## 体が大きくなった分、プレイヤーの攻撃が当たる範囲を広げる量（px）
const BODY_EXTRA := 14.0
## 敵側からの体当たり判定に足す量（px）
const TOUCH_EXTRA := 8.0

const POSES := ["", "walk0", "walk1", "walk2", "walk3", "wind", "hit", "follow", "cast", "hurt"]
const SHEETS := {
	"岩転がしの巨人": "mute", "岩窟のぬし": "dorgan", "草むらの大蛇": "snake", "満ち引きする溶岩": "igna", "廃城の主": "roland", "闇の王": "king",
	"溶岩洞のぬし": "varga", "双子": "lux", "らせん塔の番人": "chrono", "ブライト": "bright", "女王蜂": "melissa", "宝箱の王": "midas",
}
## 同じ人の、ちがう姿（場面で使う）：くさりのない巨人・剣を置いた騎士・外とうの長い王・剣をはなした王・からっぽのよろい・転がす大岩
const VARIANTS := {"岩転がしの巨人/free": "mute_free", "廃城の主/rest": "roland_rest", "闇の王/cloak": "king_cloak", "闇の王/rest": "king_rest",
	"闇の王/empty": "king_empty", "/boulder": "boulder", "双子/nox": "nox"}
## 剣のあとの光まで絵に入っているぬし（画面では、もう描かない）
const ARC_IN_PICTURE := ["廃城の主", "闇の王"]
## 闇の王の よろいと結晶の色（場面の物で使う。TaleProps）
const EDGE := Color("6a6190")
const CRYSTAL := Color("191624")

## boss_name が「双子（右）」なら、銀のノクス。
static func sheet_name(g: String, variant := "", boss_name := "") -> String:
	if boss_name == "双子（右）":
		variant = "nox"
	return VARIANTS.get(g + "/" + variant, SHEETS.get(g, "boulder"))

static func sheet(g: String, variant := "", boss_name := "") -> DirSheet:
	return DirSheet.of(sheet_name(g, variant, boss_name))

## 形の1コマ。variant は VARIANTS のほかに、宝箱の王の "open"（口を開けた）・"decoy"（にせもの。金のしっぽがない）、岩窟のぬしの "curl"（丸まった）。
static func model(g: String, variant := "", pose := "") -> VoxelModel:
	if g == "宝箱の王" and variant != "open":
		pose = "decoy" if variant == "decoy" else "shut"
	elif variant == "curl":
		pose = "curl"
	return DirAnim.still(sheet(g, variant), pose)

## 歩く動きを1回まわすあいだに進む距離（px）。
static func stride(g: String) -> float:
	match g:
		"廃城の主", "闇の王":
			return 18.0
		"草むらの大蛇", "溶岩洞のぬし":
			return 26.0
	return 24.0

## 歩いた距離でなく時間で動く（羽ばたく・ただよう・はずむ）ぬしか。
static func floats(g: String) -> bool:
	return g in ["女王蜂", "満ち引きする溶岩", "双子", "ブライト", "らせん塔の番人", "宝箱の王"]
