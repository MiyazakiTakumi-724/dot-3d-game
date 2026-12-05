class_name Loot
extends RefCounted
## 敵の落とし物（2026-11-25 の設計 4章）。お金は毎回、その地方の素材はよく、回復薬はときどき、装備はまれ。
## 装備は src に drop がある品物のうち、地方ごとに決めたランクのもの。割合は【提案】。

const MATERIAL_CHANCE := 0.6
const TOOL_CHANCE := 0.08
const GEAR_CHANCE := 0.03
## 擬態箱が装備を落とす割合
const MIMIC_GEAR_CHANCE := 0.4

const REGION_MATERIALS := {
	"はじまりの地": ["hide", "bone", "scrap", "wood", "herb"],
	"山岳": ["iron_ore", "snow", "bone", "scrap", "hide"],
	"草原": ["herb", "scale", "hide", "wood"],
	"廃城": ["old_steel", "silver", "scrap", "bone"],
	"溶岩": ["obsidian", "fire_stone", "bone", "scrap"],
	"神秘の塔": ["star_shard", "silver", "old_steel", "snow"],
	"霧の谷": ["mist_moss", "dark_shard", "bone", "hide"],
}
## 地方ごとに落ちる装備のランク
const REGION_GEAR_RANKS := {
	"はじまりの地": [1],
	"山岳": [1, 2, 3],
	"草原": [1, 2, 3],
	"廃城": [1, 2, 3],
	"溶岩": [1, 2, 3],
	"神秘の塔": [3, 4],
	"霧の谷": [3, 4],
}
## 強い敵だけが落とす素材（2026-12-01 段階制限）：[id, この敵のレベルから, 落とす割合]。
## ボス0体は各地方Lv2（魔石なし＝★2まで）、1体でLv3（魔石＝★3）、2体でLv4（力の結晶＝★4）、4体でLv6（いにしえの結晶・星のかけら＝★5）。
const LEVEL_MATERIALS := [["refined_shard", 3, 0.30], ["power_crystal", 4, 0.25], ["ancient_crystal", 6, 0.25], ["star_shard", 6, 0.15]]
## 地方ごとの敵の基本のレベル（倒したボスの数が足される）。霧の谷も他地方と同じ2にそろえて4体目まではLv6にならないようにする。
const REGION_LEVEL := {"はじまりの地": 1, "山岳": 2, "草原": 2, "廃城": 2, "溶岩": 2, "神秘の塔": 5, "霧の谷": 2}

static func _roll_tool(level: int, rng: RandomNumberGenerator) -> String:
	if level <= 2:
		return "potion"
	var pool: Array = ["potion_m", "potion_m", "potion", "ether", "bomb"] if level <= 4 else ["potion_l", "potion_m", "ether", "power", "guard", "swift", "bomb"]
	return pool[rng.randi_range(0, pool.size() - 1)]

static func _roll_gear(region: String, level: int, rng: RandomNumberGenerator) -> String:
	var list := gear_pool(region, level)
	if list.is_empty():
		return ""
	var min_rank := 1 if level <= 2 else (2 if level <= 4 else (3 if level <= 6 else 4))
	var strong := list.filter(func(id): return ItemCatalog.rank(id) >= min_rank)
	if not strong.is_empty():
		list = strong
	return list[rng.randi_range(0, list.size() - 1)]

## 敵1体の落とし物 [[id, 数], ...]。レベル（倒したボスの数）が上がると素材数・薬の種類・装備の質と確率も上がる。
static func roll(region: String, level: int, rng: RandomNumberGenerator, loot_mult := 1.0) -> Array:
	var out: Array = [[ItemCatalog.MONEY, 4 + 3 * level + rng.randi_range(0, 4)]]
	var mats: Array = REGION_MATERIALS.get(region, REGION_MATERIALS["はじまりの地"])
	if rng.randf() < minf(1.0, MATERIAL_CHANCE * loot_mult):
		var mat_amt := 2 if (level >= 7 or (level >= 5 and rng.randf() < 0.5)) else 1
		out.append([mats[rng.randi_range(0, mats.size() - 1)], mat_amt])
	for m in LEVEL_MATERIALS:
		var chance: float = m[2] + 0.04 * maxi(0, level - int(m[1]))
		if level >= m[1] and rng.randf() < chance:
			var amt := 2 if level >= 8 and rng.randf() < 0.4 else 1
			out.append([m[0], amt])
	if rng.randf() < TOOL_CHANCE + 0.015 * maxi(0, level - 2):
		out.append([_roll_tool(level, rng), 1])
	if rng.randf() < GEAR_CHANCE + 0.015 * maxi(0, level - 2):
		var gid := _roll_gear(region, level, rng)
		if gid != "":
			out.append([gid, 1])
	return out

## 敵の種類ごとの落とし物。擬態箱はお金が4倍、素材を2つ、装備をよく落とす（balance-pass 4章）【提案】。
static func roll_kind(k: EnemyKind.Kind, region: String, level: int, rng: RandomNumberGenerator, loot_mult := 1.0) -> Array:
	var out := roll(region, level, rng, loot_mult)
	if k != EnemyKind.Kind.MIMIC:
		return out
	out[0][1] *= 4
	var mats: Array = REGION_MATERIALS.get(region, REGION_MATERIALS["はじまりの地"])
	for i in 2:
		out.append([mats[rng.randi_range(0, mats.size() - 1)], 1])
	for m in LEVEL_MATERIALS:
		if level >= m[1] and rng.randf() < 0.5:
			out.append([m[0], 1])  # 擬態箱は強い素材もよく落とす
	var mimic_chance := minf(0.8, MIMIC_GEAR_CHANCE + 0.05 * maxi(0, level - 2))
	if rng.randf() < mimic_chance:
		var gid := _roll_gear(region, level, rng)
		if gid != "":
			out.append([gid, 1])
	return out

## その地方・レベルの敵が落とす装備の一覧（Lv2以下は★2まで、Lv3は★3まで、Lv4以上は★4まで）。
static func gear_pool(region: String, level := 99) -> Array:
	var ranks: Array = REGION_GEAR_RANKS.get(region, [1])
	var max_rank := 2 if level <= 2 else (3 if level == 3 else 4)
	var out: Array = []
	for id in ItemCatalog.ITEMS:
		var rk := ItemCatalog.rank(id)
		if "drop" in ItemCatalog.sources(id) and rk in ranks and rk <= max_rank:
			out.append(id)
	return out

static func region_level(region: String) -> int:
	return REGION_LEVEL.get(region, 1)
