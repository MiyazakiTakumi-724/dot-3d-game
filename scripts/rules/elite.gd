class_name Elite
extends RefCounted
## 二つ名の魔物（2026-12-24 やりこみ要素）【提案】。ときどき、ふつうの敵が光る強い姿で出る。体が大きく、灯り石と素材を多く落とす。
## 試練の階段では5階ごとに必ず出る。出し方と絵は FieldElite。

## 二つ名：id → [名前, いのち, 攻撃力, 速さ, 押されやすさ, 光の色]（倍率）
const DATA := {
	"rage": ["怒れる", 2.0, 1.4, 1.15, 1.0, Color("ff5a3c")],
	"rock": ["岩肌の", 3.2, 1.1, 0.9, 0.3, Color("ffc24a")],
	"gale": ["疾風の", 1.8, 1.15, 1.4, 1.0, Color("5ae0ff")],
	"eater": ["灯り喰いの", 2.2, 1.2, 1.0, 0.8, Color("c07aff")],
}
const CHANCE := 0.06      ## エリアに入ったとき、敵1体ごとに二つ名になる割合（1つのエリアに1体まで）
const FROM_LEVEL := 3     ## 主人公がこのレベルになるまでは出ない（はじめは敵の動きを覚える時間）
const SIZE := 1.25
const EXP_MULT := 4
const REGEN := 0.02       ## 灯り喰い：1秒に戻る いのち（最大の割合）
const REGEN_WAIT := 3.0   ## 攻撃を受けてから、戻りはじめるまでの秒

static func label(id: String, kind: EnemyKind.Kind) -> String:
	return DATA[id][0] + EnemyKind.name_of(kind)

static func color(id: String) -> Color:
	return DATA[id][5]

static func pick(rng: RandomNumberGenerator) -> String:
	return DATA.keys()[rng.randi_range(0, DATA.size() - 1)]

## 二つ名になれる種類か（宝箱のふりをする擬態箱と、弾けて消える火の玉はならない）。
static func can_be(kind: EnemyKind.Kind) -> bool:
	return not kind in [EnemyKind.Kind.MIMIC, EnemyKind.Kind.BOMBER]

static func chance(run: RunState) -> float:
	if run.stats.level < FROM_LEVEL:
		return 0.0
	return CHANCE * (Charms.BELL_ELITE if Charms.has(run.inventory, Charms.BELL) else 1.0)

## ふつうの落とし物に足す物：灯り石と、その敵の素材。強い敵は結晶も。
static func bonus(kind: EnemyKind.Kind, region: String, level: int) -> Array:
	var out: Array = [[Trial.STONE, 2 + level / 6], [ItemCatalog.MONEY, 20 + 10 * level]]
	var own := Loot.kind_material(kind, region)
	if own != "":
		out.append([own, 3])
	var best := ""
	for m in Loot.LEVEL_MATERIALS:
		if level >= m[1]:
			best = m[0]
	if best != "":
		out.append([best, 1])
	return out
