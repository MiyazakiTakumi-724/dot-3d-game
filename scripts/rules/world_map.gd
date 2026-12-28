class_name WorldMap
extends RefCounted
## 大陸。エリアは大陸の上で重ならない長方形で、出口でつながる2つのエリアは向かい合って並ぶ。
## 出口は、相手のエリアの、向かい合う同じ幅の出口とつながる。町や休憩所のまわりは、数マスまではなれていてよい（MAX_GAP）。後で全体マップを描くときは、エリアの長方形を並べるだけでよい。

## つながる出口どうしの、大陸の上でのずれの上限（マス）
const MAX_GAP := 6

var _areas := {}
## 大陸に出さないエリア（祠。2026-12-24）。area() では引けるが、ids()（全体マップ・全エリアの確かめ）には入らない
var _hidden := {}

func add(a: AreaDef) -> void:
	_areas[a.id] = a

func add_hidden(a: AreaDef) -> void:
	add(a)
	_hidden[a.id] = true

func remove(id: String) -> void:
	_areas.erase(id)
	_hidden.erase(id)

func area(id: String) -> AreaDef:
	return _areas.get(id)

func ids() -> Array:
	return _areas.keys().filter(func(id): return not _hidden.has(id))

## cell が出口のマスで、push（外へ歩こうとした向き）がその出口の外向きなら、その出口。なければ null。
func exit_through(area_id: String, cell: Vector2i, push: Vector2i) -> ExitDef:
	var a := area(area_id)
	if a == null or push == Vector2i.ZERO:
		return null
	for ex in a.exits:
		if ex.outward() == push and ex.has_cell(cell, a.size()):
			return ex
	return null

## 出口を出た先。{"area": 相手のエリア, "cell": 相手の出口の1マス内側}
## 出口どうしは、はしから数えて同じ番目のマスがつながる（2026-12-28 から、大陸の上で数マスはなれていてもよい）。
func arrival(area_id: String, exit: ExitDef, cell: Vector2i) -> Dictionary:
	var b := area(exit.target)
	var p := partner(area_id, exit)
	var along: int = cell.x if exit.outward().x == 0 else cell.y
	return {"area": b.id, "cell": p.cells(b.size())[along - exit.from] + exit.outward()}

## 相手のエリアの、この出口とつながる出口。
func partner(area_id: String, exit: ExitDef) -> ExitDef:
	var b := area(exit.target)
	if b == null:
		return null
	for ex in b.exits:
		if ex.target == area_id and ex.outward() == -exit.outward():
			return ex
	return null

## データの問題を文字で返す。問題がなければ空。
func problems() -> Array[String]:
	var out: Array[String] = []
	var list := _areas.values()
	for i in list.size():
		for j in range(i + 1, list.size()):
			if list[i].rect().intersects(list[j].rect()):
				out.append("%s と %s が重なっている" % [list[i].id, list[j].id])
	for a in list:
		for ex in a.exits:
			if area(ex.target) == null:
				out.append("%s の出口の相手 %s がない" % [a.id, ex.target])
				continue
			var p := partner(a.id, ex)
			if p == null:
				out.append("%s→%s の出口に、向かい合う出口がない" % [a.id, ex.target])
				continue
			var b := area(ex.target)
			var mine: Array[Vector2i] = ex.cells(a.size())
			var theirs: Array[Vector2i] = p.cells(b.size())
			if mine.size() != theirs.size():
				out.append("%s→%s の出口の幅が、相手の出口とちがう" % [a.id, ex.target])
				continue
			var gap: Vector2i = (b.origin + theirs[0]) - (a.origin + mine[0] + ex.outward())
			if maxi(absi(gap.x), absi(gap.y)) > MAX_GAP:
				out.append("%s→%s の出口が、相手の出口とはなれすぎている %s" % [a.id, ex.target, gap])
	return out
