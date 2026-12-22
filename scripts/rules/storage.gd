class_name Storage
extends RefCounted
## 主人公の家の収納（好きなだけアイテムをしまえる）。どの町の家でも同じ中身を開けられる。
## 装備（ランク1の鉄球以外）と、数で持つアイテム（道具・矢・素材）を預けられる。鍵（印・鉤縄・装飾品・お守り）は持ち歩く。

var gear: Array[String] = []
var counts := {}

## 今持っている品物 id を収納にしまえるか。
static func can_store(inv: Inventory, id: String) -> bool:
	if ItemCatalog.exists(id):
		return inv.equipment.has(id) and id != "ball_1"
	if ItemCatalog.is_counted(id) and not ItemCatalog.is_key(id):
		return inv.count(id) > 0
	return false

func count(id: String) -> int:
	if ItemCatalog.exists(id):
		return 1 if gear.has(id) else 0
	return int(counts.get(id, 0))

func has_gear(id: String) -> bool:
	return gear.has(id)

func is_empty() -> bool:
	return gear.is_empty() and counts.is_empty()

## 持ち物 inv から収納へしまう。装備は1つ、数で持つ物は amount 個まで（足りなければある分だけ）。
func store(inv: Inventory, id: String, amount := 1) -> bool:
	if ItemCatalog.exists(id):
		if not can_store(inv, id) or gear.has(id):
			return false
		if not inv.equipment.remove(id):
			return false
		gear.append(id)
		gear.sort_custom(func(a, b): return ItemCatalog.order(a) < ItemCatalog.order(b))
		return true
	if ItemCatalog.is_counted(id) and not ItemCatalog.is_key(id):
		var n := mini(maxi(1, amount), inv.count(id))
		if n <= 0:
			return false
		inv.take(id, n)
		counts[id] = int(counts.get(id, 0)) + n
		return true
	return false

## 収納から持ち物 inv へ取り出す。
func withdraw(inv: Inventory, id: String, amount := 1) -> bool:
	if ItemCatalog.exists(id):
		if not gear.has(id) or inv.equipment.has(id):
			return false
		gear.erase(id)
		inv.equipment.gain(id)
		return true
	if ItemCatalog.is_counted(id) and not ItemCatalog.is_key(id):
		var have := int(counts.get(id, 0))
		var n := mini(maxi(1, amount), have)
		if n <= 0:
			return false
		var left := have - n
		if left <= 0:
			counts.erase(id)
		else:
			counts[id] = left
		inv.add(id, n)
		return true
	return false

## 手持ちからしまえる品物の一覧 [[id, 数], ...]
static func bag_items(inv: Inventory) -> Array:
	var out: Array = []
	for slot in Equipment.WEAPONS + Equipment.ARMOR:
		for id in inv.equipment.items(slot):
			if id != "ball_1":
				out.append([id, 1])
	for id in inv.tools():
		out.append([id, inv.count(id)])
	for id in inv.ids(ItemCatalog.is_arrow):
		out.append([id, inv.count(id)])
	for id in inv.materials():
		out.append([id, inv.count(id)])
	return out

## 収納に入っている品物の一覧 [[id, 数], ...]
func items() -> Array:
	var out: Array = []
	for id in gear:
		out.append([id, 1])
	var keys := counts.keys()
	keys.sort_custom(func(a, b): return ItemCatalog.order(a) < ItemCatalog.order(b))
	for id in keys:
		var n := int(counts[id])
		if n > 0:
			out.append([id, n])
	return out

func to_dict() -> Dictionary:
	return {"gear": gear.duplicate(), "counts": counts.duplicate()}

func load_dict(d: Dictionary) -> void:
	gear.clear()
	counts = {}
	for id in d.get("gear", []):
		var sid := str(id)
		if ItemCatalog.exists(sid) and sid != "ball_1" and not gear.has(sid):
			gear.append(sid)
	gear.sort_custom(func(a, b): return ItemCatalog.order(a) < ItemCatalog.order(b))
	var c: Dictionary = d.get("counts", {})
	for id in c:
		var sid := str(id)
		var n := int(c[id])
		if ItemCatalog.is_counted(sid) and not ItemCatalog.is_key(sid) and n > 0:
			counts[sid] = n
