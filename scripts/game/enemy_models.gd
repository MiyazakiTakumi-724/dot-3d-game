class_name EnemyModels
extends RefCounted
## 敵の絵（2026-12-29 に、向きごとのドット絵へ作り直した）。種類 → art/sprites の名前と、歩く速さ。
## 前は輪切りを積んだ模型で、回すと点がくずれて見えた。今は16の向きから描いた絵を出し分ける（DirSheet・DirAnim）。
## 絵の形は tools/dot_mock/（foes.py・foes2.py・foes3.py）。画面の1点は、いつも本当の画面の1px。

const VOXEL_SCALE := 0.5
const DRAW_SCALE := VOXEL_SCALE
## 体が大きい分、攻撃が当たる範囲を広げる量（px）
const BODY_EXTRA := 2.5

const SHEETS := {
	EnemyKind.Kind.WEAK: "slime", EnemyKind.Kind.MELEE: "goblin", EnemyKind.Kind.SHOOTER: "archer", EnemyKind.Kind.SHIELD: "shield",
	EnemyKind.Kind.SHADOW: "shadow", EnemyKind.Kind.FLYER: "bat", EnemyKind.Kind.CHARGER: "boar", EnemyKind.Kind.BOMBER: "bomber",
	EnemyKind.Kind.GHOST: "ghost", EnemyKind.Kind.SPEAR: "spear", EnemyKind.Kind.LOBBER: "lobber", EnemyKind.Kind.MAGE: "mage",
	EnemyKind.Kind.BEETLE: "beetle", EnemyKind.Kind.WASP: "wasp", EnemyKind.Kind.MIMIC: "mimic", EnemyKind.Kind.WOLF: "wolf",
	EnemyKind.Kind.DARK_KNIGHT: "dark_knight", EnemyKind.Kind.GAZER: "gazer", EnemyKind.Kind.GOAT: "goat",
}
## 分かれた小さいスライム（引きのばしや縮めをせず、小さく描き直した絵）
const SMALL := "slime_small"
## 剣のあとの光まで絵に入っている種類（画面では、もう描かない）
const ARC_IN_PICTURE := [EnemyKind.Kind.DARK_KNIGHT, EnemyKind.Kind.SHADOW]

static func sheet(k: EnemyKind.Kind, small := false) -> DirSheet:
	return DirSheet.of(SMALL if small else SHEETS[k])

## 二つ名の魔物の、1.25倍に描き直した絵（なければ、ふつうの絵）。
static func big_sheet(k: EnemyKind.Kind) -> DirSheet:
	var big: String = SHEETS[k] + "_big"
	return DirSheet.of(big if DirSheet.exists(big) else SHEETS[k])

## 種類の形の1コマ。pose は "" 立つ・walk0〜3・wind 構え・hit 当てる・follow 振り抜く・hurt 痛い。眠っている擬態箱は、本物の宝箱と同じ。
static func model(k: EnemyKind.Kind, awake := true, pose := "") -> VoxelModel:
	if k == EnemyKind.Kind.MIMIC and not awake:
		return Props.chest()
	return DirAnim.still(sheet(k), pose)

## 歩く動きを1回まわすあいだに進む距離（px）。足が地面をすべらない長さ（絵の歩幅 × 大きさ）。
static func stride(k: EnemyKind.Kind) -> float:
	match k:
		EnemyKind.Kind.CHARGER, EnemyKind.Kind.WOLF, EnemyKind.Kind.GOAT:
			return 24.0
		EnemyKind.Kind.BEETLE:
			return 10.0
		EnemyKind.Kind.WEAK:
			return 16.0
	return 14.0

## 歩いた距離でなく時間で動く（羽ばたく・ゆらめく・はずむ）種類か。止まっていても動かす。
static func floats(k: EnemyKind.Kind) -> bool:
	return k in [EnemyKind.Kind.FLYER, EnemyKind.Kind.WASP, EnemyKind.Kind.BOMBER, EnemyKind.Kind.GHOST, EnemyKind.Kind.SHADOW]
