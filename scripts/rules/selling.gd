class_name Selling
extends RefCounted
## 持ち物を店で売る（2026-12-24 ユーザーの決めたこと：収納をなくし、代わりに売れるように。値は元の値段のおよそ2割）。
## 元の値段は、店で売っている物はその値段（一番安い店）、売っていない物は下の表。表の数は【提案】。
## 売れない物：大事な物（印・鉤縄・装飾品・お守り）、最初の鉄球、今装備している物、古の兵法書。

const RATE := 0.2

## 店にない装備の元の値段（ランク → 値段）
const GEAR_VALUE := {1: 40, 2: 150, 3: 400, 4: 1000, 5: 2500}
## 素材の元の値段。ここにない素材は、どこでも出る物が COMMON、地方の物が REGION、ボスの物が BOSS
const COMMON := ["scrap", "hide", "bone", "wood", "herb"]
const COMMON_VALUE := 10
const REGION_VALUE := 20
const BOSS_VALUE := 500
const MATERIAL_VALUE := {"refined_shard": 50, "power_crystal": 100, "star_shard": 150, "ancient_crystal": 200}
const TOOL_VALUE := {"elixir": 300}

## 一度に売る数。矢は店で買うときと同じ束で売る（1本ずつだと、切り上げで得になってしまう）。
static func lot(id: String) -> int:
	var row := _cheapest(id)
	return row[2] if not row.is_empty() else 1

## 元の値段（lot 個分）。売れない物は 0。
static func value(id: String) -> int:
	if ItemCatalog.is_key(id) or id == "ball_1" or id == "skill_book":
		return 0
	var row := _cheapest(id)
	if not row.is_empty():
		return row[1]
	if ItemCatalog.exists(id):
		return GEAR_VALUE[ItemCatalog.rank(id)]
	if ItemCatalog.is_material(id):
		if MATERIAL_VALUE.has(id):
			return MATERIAL_VALUE[id]
		if id in COMMON:
			return COMMON_VALUE
		return BOSS_VALUE if ItemCatalog.MATERIALS[id]["where"] in BossKind.DATA else REGION_VALUE
	return TOOL_VALUE.get(id, 0)

## 売り値（lot 個分）。
static func price(id: String) -> int:
	var v := value(id)
	return maxi(1, floori(v * RATE)) if v > 0 else 0

## 今売れるか（売れない物・足りない数・装備している物は false）。
static func can_sell(inv: Inventory, id: String) -> bool:
	if price(id) <= 0:
		return false
	if ItemCatalog.exists(id):
		return inv.equipment.has(id) and not is_equipped(inv, id)
	return inv.count(id) >= lot(id)

static func is_equipped(inv: Inventory, id: String) -> bool:
	return inv.equipment.current(ItemCatalog.slot(id)) == id

## 売る。all なら、持っている分をすべて（装備は1つ）。{"id", "n" 売った数, "money" もらったお金} を返す。売れなければ空。
static func sell(inv: Inventory, id: String, all := false) -> Dictionary:
	if not can_sell(inv, id):
		return {}
	var lots := 1
	var plus := inv.equipment.plus(id)
	if ItemCatalog.exists(id):
		inv.equipment.remove(id)
	else:
		if all:
			lots = inv.count(id) / lot(id)
		inv.take(id, lots * lot(id))
	var got := price(id) * lots
	inv.money += got
	return {"id": id, "n": lots * lot(id), "money": got, "plus": plus}

## 売った物を、同じ値段で買い戻す。お金が足りない・もう持っている装備なら false。
static func buy_back(inv: Inventory, sold: Dictionary) -> bool:
	if sold.is_empty() or inv.money < sold["money"]:
		return false
	if not inv.add(sold["id"], sold["n"]):
		return false
	inv.money -= sold["money"]
	inv.equipment.set_plus(sold["id"], int(sold.get("plus", 0)))  # 鍛えた数も戻る
	return true

## 売る画面に並べる物（売り値のある物だけ。装備・道具・矢・素材の順）。
static func listed(inv: Inventory) -> Array:
	return (inv.category_ids(ItemCatalog.Category.GEAR) + inv.tools() + inv.ids(ItemCatalog.is_arrow) + inv.materials()) \
		.filter(func(id): return price(id) > 0)

## その品物を一番安く（1つあたり）売っている店の行。どこにもなければ空。
static func _cheapest(id: String) -> Array:
	var best: Array = []
	for k in Shop.STOCK:
		for row in Shop.STOCK[k]:
			if row[0] == id and (best.is_empty() or float(row[1]) / row[2] < float(best[1]) / best[2]):
				best = row
	return best
