class_name RareDrops
extends RefCounted
## 決まった敵だけがまれに落とす装備（2026-12-24）。店にも鍛冶屋にもない。
## 運が悪くても SURE 体目では必ず落ちる。持っている間は落ちない。数値は【提案】。

const OF := {
	EnemyKind.Kind.WASP: "sword_sting",
	EnemyKind.Kind.GOAT: "armor_goat",
	EnemyKind.Kind.GAZER: "ball_gaze",
	EnemyKind.Kind.BEETLE: "armor_shell",
	EnemyKind.Kind.MAGE: "staff_dual",
	EnemyKind.Kind.WOLF: "bow_fang",
	EnemyKind.Kind.DARK_KNIGHT: "sword_black",
}
const CHANCE := 0.08
const SURE := 15

## その装備が落ちはじめる敵のレベル（ランク3は Lv3、ランク4は Lv4 から。ほかの落とし物の装備と同じ段階）。
static func min_level(id: String) -> int:
	return maxi(1, ItemCatalog.rank(id)) if ItemCatalog.rank(id) >= 3 else 1

## 敵 k を倒した。落とす装備の id（なければ空）。
static func roll(run: RunState, k: EnemyKind.Kind, level: int, rng: RandomNumberGenerator) -> String:
	var id: String = OF.get(k, "")
	if id == "" or level < min_level(id) or run.owns_gear(id):
		return ""
	var key := "rare_try:%d" % k
	run.add_feat(key)
	return id if run.feat(key) >= SURE or rng.randf() < CHANCE else ""

## 拾った。数え直す（売ってしまったあと、次の1体ですぐまた落ちないように）。
static func got(run: RunState, id: String) -> void:
	var k = OF.find_key(id)
	if k != null:
		run.feats.erase("rare_try:%d" % k)
