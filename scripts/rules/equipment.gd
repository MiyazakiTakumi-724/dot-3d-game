class_name Equipment
extends RefCounted
## 武器と防具の持ち物と装備。品物（ItemCatalog の id）で持ち、種類（Slot）ごとに1つ装備する。
## ランク1が最低ランク、5が最高（2026-11-25 に10から5へ）。死んでも失わない（2026-12-24）。
## 最初から持っているのは鉄球（ランク1）だけ（2026-11-25）。品物の特色（ItemCatalog の traits）は trait_of・armor_bonus で読む。

enum Slot { BALL, SWORD, BOW, STAFF, ARMOR }

const NAMES := {
	Slot.BALL: "鉄球",
	Slot.SWORD: "剣",
	Slot.BOW: "弓",
	Slot.STAFF: "杖",
	Slot.ARMOR: "防具",
}
const WEAPONS := [Slot.BALL, Slot.SWORD, Slot.BOW, Slot.STAFF]
## 防具は頭・体・足に分けず、1つの枠だけ（2026-11-24 まさのりさんの指示）
const ARMOR := [Slot.ARMOR]
const MIN_RANK := 1
const MAX_RANK := 5
## ランクが1上がるごとに足されるつよさ【調整】（★2..5 の差を手応えある値に）。
const ATTACK_PER_RANK := 4
## 防具のランク1つにつき足される最大いのち【調整】
const HP_PER_ARMOR_RANK := 5

## 鍛え直し（Forge、2026-12-24）の ＋1 につき足される つよさと、防具の いのち【提案】
const ATTACK_PER_PLUS := 1
const HP_PER_PLUS := 2

var _owned: Array[String] = []
var _equipped := {}  # Slot → id（好み）
var _plus := {}  # id → 鍛えた数

func _init() -> void:
	gain("ball_1")

## 武器のランクで足されるつよさ。持っていない（0）とランク1は0。
static func rank_attack(rank: int) -> int:
	return maxi(0, rank - 1) * ATTACK_PER_RANK

## 品物を手に入れる。知らない品物と、もう持っている品物は false。その種類で初めてのものは、すぐ装備する。
func gain(id: String) -> bool:
	if not ItemCatalog.exists(id) or _owned.has(id):
		return false
	_owned.append(id)
	var s := ItemCatalog.slot(id)
	if not _equipped.has(s):
		_equipped[s] = id
	return true

## 品物を手放す（売るとき）。
func remove(id: String) -> bool:
	if not _owned.has(id):
		return false
	_owned.erase(id)
	_plus.erase(id)
	return true

func has(id: String) -> bool:
	return _owned.has(id)

## 鍛えた数（0〜Forge.MAX）。
func plus(id: String) -> int:
	return int(_plus.get(id, 0))

func set_plus(id: String, n: int) -> void:
	if n > 0:
		_plus[id] = mini(n, Forge.MAX)
	else:
		_plus.erase(id)

## 品物を手に持ったときに足される つよさ（ランクの分と、鍛えた分）。
func attack_of(id: String) -> int:
	return rank_attack(ItemCatalog.rank(id)) + plus(id) * ATTACK_PER_PLUS if id != "" else 0

## 画面に出す名前（例：「鋼の剣★3＋2」）。
func label(id: String) -> String:
	return ItemCatalog.label(id) + ("＋%d" % plus(id) if plus(id) > 0 else "")

## その種類の持っている品物（ランクの低い順）。
func items(slot: Slot) -> Array:
	var out: Array = []
	for id in _owned:
		if ItemCatalog.slot(id) == slot:
			out.append(id)
	out.sort_custom(func(a, b): return ItemCatalog.rank(a) < ItemCatalog.rank(b) \
			or (ItemCatalog.rank(a) == ItemCatalog.rank(b) and ItemCatalog.order(a) < ItemCatalog.order(b)))
	return out

func equip(id: String) -> bool:
	if not has(id):
		return false
	_equipped[ItemCatalog.slot(id)] = id
	return true

## 選んでいる品物（好み）。持っているかは問わない。
func chosen(slot: Slot) -> String:
	return _equipped.get(slot, "")

## 実際に使う品物。選んだものが手元になければ、持っている一番低いランクのもの。何もなければ空。
func current(slot: Slot) -> String:
	var c := chosen(slot)
	if has(c):
		return c
	var list := items(slot)
	return list[0] if not list.is_empty() else ""

## 実際に使う品物のランク。何もなければ0。
func effective(slot: Slot) -> int:
	return ItemCatalog.rank(current(slot))

## 装備している防具で足される最大いのち（ランクの分と、特色の hp）。
func armor_hp() -> int:
	var total := 0
	for slot in ARMOR:
		total += effective(slot) * HP_PER_ARMOR_RANK + int(ItemCatalog.trait_value(current(slot), "hp", 0)) + plus(current(slot)) * HP_PER_PLUS
	return total

## その枠で実際に使う品物の特色の値（なければ dflt）。
func trait_of(slot: Slot, key: String, dflt: Variant = 0):
	return ItemCatalog.trait_value(current(slot), key, dflt)

## 防具の特色の値（守り・足・マナ・いのちの回復）。
func armor_bonus(key: String) -> float:
	var total := 0.0
	for slot in ARMOR:
		total += float(ItemCatalog.trait_value(current(slot), key, 0))
	return total

## セーブ（2026-11-26 独自の開発1）。
func to_dict() -> Dictionary:
	var eq := {}
	for s in _equipped:
		eq[str(int(s))] = _equipped[s]
	return {"owned": _owned.duplicate(), "equipped": eq, "plus": _plus.duplicate()}

## ロード：中身だけを入れ替える。知らない品物（版が変わって消えたもの）は捨てる。
func load_dict(d: Dictionary) -> void:
	_owned.clear()
	_equipped = {}
	_plus = {}
	for id in d.get("owned", []):
		if ItemCatalog.exists(str(id)) and not _owned.has(str(id)):
			_owned.append(str(id))
	var eq: Dictionary = d.get("equipped", {})
	for k in eq:
		if ItemCatalog.exists(str(eq[k])):
			_equipped[int(k)] = str(eq[k])
	var pl = d.get("plus", {})
	if pl is Dictionary:
		for id in pl:
			if _owned.has(str(id)):
				set_plus(str(id), int(pl[id]))
	if _owned.is_empty():
		gain("ball_1")
