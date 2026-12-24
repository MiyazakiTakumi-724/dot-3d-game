class_name Forge
extends RefCounted
## 鍛え直し（2026-12-24 やりこみ要素）【提案】。鍛冶屋で、持っている装備を ＋1〜＋5 まで鍛える。
## 気に入った装備を長く使えるようにする（＋5 で、ランク1つより少し強くなる）。
## 灯り石（試練の階段・二つ名の魔物）とお金が要り、＋3 からはランクごとの結晶も要る。数は Equipment が覚える。

const MAX := 5
const MONEY_PER := 40  ## 値段：これ × ランク × 次の数
const CRYSTAL_FROM := 3
const CRYSTALS := {3: "refined_shard", 4: "power_crystal", 5: "ancient_crystal"}

## 次の1つを鍛える材料 {id: 数}。もう鍛えられなければ空。
static func materials(id: String, plus: int) -> Dictionary:
	var n := plus + 1
	if n > MAX or not ItemCatalog.exists(id):
		return {}
	var out := {Trial.STONE: n}
	var crystal: String = CRYSTALS.get(ItemCatalog.rank(id), "")
	if n >= CRYSTAL_FROM and crystal != "":
		out[crystal] = 2 if n == MAX else 1
	return out

static func money(id: String, plus: int) -> int:
	return MONEY_PER * maxi(1, ItemCatalog.rank(id)) * (plus + 1)

static func can(inv: Inventory, id: String) -> bool:
	if not inv.equipment.has(id):
		return false
	var plus := inv.equipment.plus(id)
	if plus >= MAX or inv.money < money(id, plus):
		return false
	var mats := materials(id, plus)
	return mats.keys().all(func(m): return inv.count(m) >= mats[m])

static func forge(inv: Inventory, id: String) -> bool:
	if not can(inv, id):
		return false
	var plus := inv.equipment.plus(id)
	var mats := materials(id, plus)
	for m in mats:
		inv.take(m, mats[m])
	inv.money -= money(id, plus)
	inv.equipment.set_plus(id, plus + 1)
	return true

## 鍛えられる装備（装備している物が先、あとは枠とランクの順）。
static func listed(inv: Inventory) -> Array:
	var out: Array = []
	for s in Equipment.Slot.values():
		if inv.equipment.current(s) != "":
			out.append(inv.equipment.current(s))
	for s in Equipment.Slot.values():
		var list := inv.equipment.items(s)
		list.reverse()
		for id in list:
			if not id in out:
				out.append(id)
	return out

## その装備で足される強さの言葉（例：「つよさ＋12」）。
static func power_text(id: String, plus: int) -> String:
	var r := ItemCatalog.rank(id)
	if ItemCatalog.slot(id) == Equipment.Slot.ARMOR:
		return "いのち＋%d" % (r * Equipment.HP_PER_ARMOR_RANK + int(ItemCatalog.trait_value(id, "hp", 0)) + plus * Equipment.HP_PER_PLUS)
	return "つよさ＋%d" % (Equipment.rank_attack(r) + plus * Equipment.ATTACK_PER_PLUS)

static func cost_text(inv: Inventory, id: String) -> String:
	var plus := inv.equipment.plus(id)
	var mats := materials(id, plus)
	var parts: Array[String] = []
	for m in mats:
		parts.append("%s %d/%d" % [ItemCatalog.name_of(m), inv.count(m), mats[m]])
	parts.append("%dG" % money(id, plus))
	return "　".join(parts)
