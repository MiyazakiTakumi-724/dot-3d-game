class_name BossKind
extends RefCounted
## ボスの数値と落とし物（2026-11-25 の設計 5章、夜に直した）。落とし物はボスの素材（ランク4の装備を作るのに使う）とお金。
## 装備は落とさない（倒してすぐ強い装備にならないように。作るのに地方の素材と、Lv6以上の敵が落とす力の結晶も要る）。
## 体力・攻撃力は、倒したボスの数で少しずつ上がる（1体ごとに10%）。数値は【提案】。
## 2026-11-27：闇の王を倒さないと塔に入れなくなった（塔に入るとき、倒したボスが前より1体多い）ので、
## 塔の3体（双子・らせん塔の番人・ブライト）は前と同じ強さになるよう、基本の数値を下げた。闇の王も塔の番人より弱くした【提案】。
## 双子は2体で1つのボス（名前「双子」）。像の名前「双子（左）」「双子（右）」は group で「双子」にまとめる。

## 名前 → [体力, 攻撃力, 経験値, 落とし物 [[id, 数], ...]]
const DATA := {
	"岩転がしの巨人": [320, 11, 120, [["giant_core", 2], ["money", 150]]],
	"草むらの大蛇": [300, 11, 120, [["serpent_fang", 2], ["money", 150]]],
	"満ち引きする溶岩": [360, 13, 140, [["lava_heart", 2], ["money", 180]]],
	"廃城の主": [380, 14, 140, [["crest", 2], ["money", 180]]],
	"岩窟のぬし": [420, 15, 160, [["cave_gem", 2], ["money", 200]]],
	"溶岩洞のぬし": [400, 16, 160, [["flame_tail", 2], ["money", 200]]],
	"女王蜂": [290, 14, 160, [["queen_sting", 2], ["money", 200]]],
	"宝箱の王": [360, 15, 160, [["king_crown", 2], ["money", 300]]],
	"双子": [245, 15, 220, [["twin_mirror", 2], ["star_shard", 2]]],
	"らせん塔の番人": [490, 16, 200, [["gear", 2], ["star_shard", 2]]],
	"ブライト": [600, 17, 300, [["bright_eye", 1], ["star_shard", 5]]],
	"闇の王": [540, 16, 260, [["dark_crest", 2], ["money", 300]]],  # 霧の谷の奥（2026-11-26）
}

## 体力がこの割合以下になると2段目（攻撃が増える）
const PHASE2_RATIO := 0.5

## 今の段（1か2）。
static func phase(hp_now: int, hp_max: int) -> int:
	return 2 if hp_now <= hp_max * PHASE2_RATIO else 1

## 浮いているボス（剣と鉄球が届かない）
static func flies(boss_name: String) -> bool:
	return group(boss_name) == "女王蜂"

static func group(statue_name: String) -> String:
	return "双子" if statue_name.begins_with("双子") else statue_name

## 画面に出す呼び名（DATA のキーはセーブ・AI・模型のため変えない）。
const DISPLAY_KIND := {
	"闇の王": "闇の騎士",
	"らせん塔の番人": "忘却の番人",
}
## 闇の騎士を倒すまでは、名前を出さないボス（2027-01-02 ユーザー。主人公が思い出すまで「塔の目」）
const HIDDEN := {"ブライト": "塔の目"}

## ボスの名前（2026-12-26、ユーザーの「ボスそれぞれにも名前を付けて、ブライト、ガルドのような形」。名前は【提案】）。
## データ・セーブの中では、前からの呼び名（DATA のキー）のまま使い、画面に出すときだけ title・given を使う。
const NAMES := {
	"岩転がしの巨人": "ムート",
	"草むらの大蛇": "シルヴァ",
	"満ち引きする溶岩": "イグナ",
	"廃城の主": "ローラン",
	"岩窟のぬし": "ドルガン",
	"溶岩洞のぬし": "ヴァルガ",
	"女王蜂": "メリッサ",
	"宝箱の王": "ミダス",
	"双子": "ルクスとノクス",
	"らせん塔の番人": "クロノ",
}

## 名前だけ（「ムート」）。短く呼ぶ所に使う。
static func given(boss_name: String, known := false) -> String:
	var g := group(boss_name)
	if HIDDEN.has(g) and not known:
		return HIDDEN[g]
	var kind := String(DISPLAY_KIND.get(g, g))
	return String(NAMES.get(g, kind))

## 呼び名と名前（「岩転がしの巨人 ムート」）。
static func title(boss_name: String, known := false) -> String:
	var g := group(boss_name)
	if HIDDEN.has(g):
		return given(g, known)
	var kind := String(DISPLAY_KIND.get(g, g))
	var n := given(g, known)
	return kind if n == kind else kind + " " + n

## 体力のバーの上に出す文字。怒り・崩れたときは、幅に収まるように名前だけにする。
static func bar_text(boss_name: String, angry: bool, broken: bool, known := false) -> String:
	if not angry and not broken:
		return title(boss_name, known)
	return given(boss_name, known) + ("（怒り）" if angry else "") + ("　崩れた！" if broken else "")

static func hp(boss_name: String, bosses_defeated := 0) -> int:
	return int(DATA[group(boss_name)][0] * (1.0 + 0.1 * bosses_defeated))

static func attack(boss_name: String, bosses_defeated := 0) -> int:
	return int(DATA[group(boss_name)][1] * (1.0 + 0.1 * bosses_defeated))

static func exp_reward(boss_name: String) -> int:
	return DATA[group(boss_name)][2]

static func drops(boss_name: String) -> Array:
	return DATA[group(boss_name)][3]
