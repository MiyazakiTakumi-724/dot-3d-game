class_name Inventory
extends RefCounted
## プレイヤーの持ち物。所持数に制限はない。武器と防具は equipment（最初は鉄球だけ）。
## 素材・道具・矢は、品物の id（ItemCatalog）ごとの数で持つ（2026-11-25）。

var money: int = 0
## 素材・道具・矢・大事な物の数（id → 数）と、区分ごとの袋（セーブ互換を保ちつつ区分ごとに管理）。
var counts := {}:
	set(v):
		counts = v
		_sync_bags()
var material_bag := {}
var key_bag := {}
var tool_bag := {}
## 武器と防具
var equipment := Equipment.new()
## 撃つ矢の種類（インベントリで選ぶ）
var arrow_kind: Arrow.Kind = Arrow.Kind.NORMAL
## 5番で手に持つ道具（ItemCatalog.TOOLS の id）
var tool_id := "potion"

func _sync_item(id: String, n: int) -> void:
	for bag in [material_bag, key_bag, tool_bag]:
		bag.erase(id)
	if n <= 0:
		return
	match ItemCatalog.category_of(id):
		ItemCatalog.Category.MATERIAL:
			material_bag[id] = n
		ItemCatalog.Category.KEY:
			key_bag[id] = n
		ItemCatalog.Category.TOOL:
			tool_bag[id] = n

func _sync_bags() -> void:
	material_bag.clear()
	key_bag.clear()
	tool_bag.clear()
	for id in counts:
		var n := int(counts[id])
		if n > 0:
			_sync_item(str(id), n)

func count(id: String) -> int:
	return counts.get(id, 0)

## 品物を足す。装備は1つ持つ（もう持っていれば false）、お金はお金に、ほかは区分ごとの袋＋数を足す。知らない id は false。
func add(id: String, n := 1) -> bool:
	if id == ItemCatalog.MONEY:
		money += n
		return true
	if ItemCatalog.exists(id):
		return equipment.gain(id)
	if not ItemCatalog.is_counted(id) or n <= 0:
		return false
	var nxt := count(id) + n
	counts[id] = nxt
	_sync_item(id, nxt)
	return true

## n 個を使う（足りなければ使わずに false）。
func take(id: String, n := 1) -> bool:
	if count(id) < n:
		return false
	var nxt := count(id) - n
	if nxt == 0:
		counts.erase(id)
	else:
		counts[id] = nxt
	_sync_item(id, nxt)
	return true

## 区分ごとの辞書（装備は {id: 1}）。
func bucket(cat: ItemCatalog.Category) -> Dictionary:
	match cat:
		ItemCatalog.Category.GEAR:
			var out := {}
			for slot in Equipment.WEAPONS + Equipment.ARMOR:
				for id in equipment.items(slot):
					out[id] = 1
			return out
		ItemCatalog.Category.MATERIAL:
			return material_bag
		ItemCatalog.Category.KEY:
			return key_bag
		ItemCatalog.Category.TOOL:
			return tool_bag
	return counts

## 区分 cat の id 一覧（カタログ順）。
func category_ids(cat: ItemCatalog.Category) -> Array:
	if cat == ItemCatalog.Category.GEAR:
		var out: Array = []
		for slot in Equipment.WEAPONS + Equipment.ARMOR:
			out.append_array(equipment.items(slot))
		return out
	if cat == ItemCatalog.Category.ALL:
		return category_ids(ItemCatalog.Category.GEAR) + keys() + tools() + ids(ItemCatalog.is_arrow) + materials()
	var b := bucket(cat)
	var list: Array = []
	for id in b:
		if int(b[id]) > 0:
			list.append(id)
	list.sort_custom(func(a, c): return ItemCatalog.order(a) < ItemCatalog.order(c))
	return list

## 持っている素材・道具・矢・大事な物の id（一覧の順）。
func ids(filter: Callable) -> Array:
	var out: Array = []
	for id in counts:
		if filter.call(id) and count(id) > 0:
			out.append(id)
	out.sort_custom(func(a, b): return ItemCatalog.order(a) < ItemCatalog.order(b))
	return out

func materials() -> Array:
	return category_ids(ItemCatalog.Category.MATERIAL)

func keys() -> Array:
	return category_ids(ItemCatalog.Category.KEY)

func tools() -> Array:
	return ids(ItemCatalog.is_tool_item)

## 持っている道具を手に選ぶ。持っていなければ false。
func select_tool(id: String) -> bool:
	if not ItemCatalog.is_tool_item(id) or count(id) <= 0:
		return false
	tool_id = id
	return true

## 手に持つ道具。選んだものがなくなっていれば、持っている道具の最初のもの。何もなければ空。
func current_tool() -> String:
	if count(tool_id) > 0:
		return tool_id
	var list := tools()
	return list[0] if not list.is_empty() else ""

## 手に持つ道具を替える（ホイール）。
func cycle_tool(d: int) -> void:
	var list := tools()
	if list.is_empty():
		return
	var i := list.find(current_tool())
	tool_id = list[posmod(i + d, list.size())]

func arrow_count(k: Arrow.Kind) -> int:
	return count(Arrow.ID[k])

## 所持しているすべての矢の合計数。
func all_arrows() -> int:
	var total := 0
	for k in Arrow.KINDS:
		total += count(Arrow.ID[k])
	return total

func add_arrows(k: Arrow.Kind, n: int) -> void:
	add(Arrow.ID[k], n)

## 撃つ矢を1本取り出して種類を返す。選んだ種類が使えて残っていればそれ、なければ普通の矢。どちらもなければ -1。
func take_arrow(bow_skills: int) -> int:
	var k := arrow_kind
	if not Arrow.usable(k, bow_skills) or arrow_count(k) <= 0:
		k = Arrow.Kind.NORMAL
	if not take(Arrow.ID[k]):
		return -1
	return k

## セーブ（2026-11-26 独自の開発1）。
func to_dict() -> Dictionary:
	return {"money": money, "counts": counts.duplicate(),
		"bags": {"materials": material_bag.duplicate(), "keys": key_bag.duplicate(), "tools": tool_bag.duplicate()},
		"equipment": equipment.to_dict(),
		"arrow_kind": int(arrow_kind), "tool_id": tool_id}

## ロード：中身だけを入れ替える。知らない品物は捨てる。
func load_dict(d: Dictionary) -> void:
	money = int(d.get("money", 0))
	var next_counts := {}
	var c: Dictionary = d.get("counts", {})
	for id in c:
		if ItemCatalog.is_counted(str(id)) and int(c[id]) > 0:
			next_counts[str(id)] = int(c[id])
	if next_counts.is_empty() and d.has("bags"):
		var bags: Dictionary = d.get("bags", {})
		for b_key in ["materials", "keys", "tools"]:
			var bd: Dictionary = bags.get(b_key, {})
			for id in bd:
				if ItemCatalog.is_counted(str(id)) and int(bd[id]) > 0:
					next_counts[str(id)] = int(bd[id])
	counts = next_counts
	equipment.load_dict(d.get("equipment", {}))
	var ak := int(d.get("arrow_kind", 0))
	arrow_kind = ak as Arrow.Kind if Arrow.KINDS.has(ak) else Arrow.Kind.NORMAL
	tool_id = str(d.get("tool_id", "potion"))
