class_name WorldMap
extends RefCounted
## 大陸。エリアは大陸の上で重ならない長方形で、出口でつながる2つのエリアは辺を接して並ぶ。
## 出口は、相手のエリアの、大陸の上で同じ場所の出口とつながる。後で全体マップを描くときは、エリアの長方形を並べるだけでよい。

var _areas := {}
## 大陸に出さないエリア（祠。2026-12-24）。area() では引けるが、ids()（全体マップ・全エリアの確かめ）には入らない
var _hidden := {}

func add(a: AreaDef) -> void:
	_areas[a.id] = a

func add_hidden(a: AreaDef) -> void:
	add(a)
	_hidden[a.id] = true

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
func arrival(area_id: String, exit: ExitDef, cell: Vector2i) -> Dictionary:
	var a := area(area_id)
	var b := area(exit.target)
	var outside: Vector2i = a.origin + cell + exit.outward()
	var local: Vector2i = outside - b.origin
	return {"area": b.id, "cell": local + exit.outward()}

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
			var mine := {}
			for c in ex.cells(a.size()):
				mine[a.origin + c + ex.outward()] = true
			var theirs := {}
			for c in p.cells(b.size()):
				theirs[b.origin + c] = true
			if mine.keys().size() != theirs.keys().size() or not mine.keys().all(func(k): return theirs.has(k)):
				out.append("%s→%s の出口が、相手の出口と大陸の上で重ならない" % [a.id, ex.target])
	return out

## ボス部屋で死んだときに、墓石を置く「ボス部屋の前」のエリアとマスを返す。
## from_area が分かっていればその戻り口を使い、無ければ最初の出口（ボス部屋への入口側）を使う。
func boss_grave_spot(boss_area_id: String, map_loader: Callable, from_area := "") -> Dictionary:
	var a := area(boss_area_id)
	if a == null or a.bosses.is_empty() or a.exits.is_empty():
		return {}
	var ex: ExitDef = null
	if from_area != "":
		for e in a.exits:
			if e.target == from_area:
				ex = e
				break
	if ex == null:
		ex = a.exits[0]
	var front := area(ex.target)
	var pex := partner(boss_area_id, ex)
	if front == null or pex == null:
		return {}
	var loaded: Array = map_loader.call(front)
	var m: HeightMap = loaded[0]
	var info: Dictionary = loaded[1]
	var avoid := {}
	for e in front.exits:
		for c in e.cells(front.size()):
			avoid[c] = true
	if info.has("checkpoint"):
		avoid[info["checkpoint"]] = true
	for mk in front.merchants:
		avoid[mk[0]] = true
	for pk in front.pickups:
		avoid[pk[0]] = true
	for g in front.gimmicks:
		for c in g.cells:
			avoid[c] = true
		for c in g.trigger:
			avoid[c] = true
	var ecells := pex.cells(front.size())
	var mid: Vector2i = ecells[ecells.size() / 2]
	var inward := -pex.outward()
	var start: Vector2i = mid + inward * 2
	if not m.in_bounds(start):
		start = mid + inward
	var target_h := m.get_height(mid) if m.in_bounds(mid) else 0
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	var fallback := Vector2i(-1, -1)
	var head := 0
	while head < todo.size():
		var c := todo[head]
		head += 1
		if m.in_bounds(c) and not m.is_wall(c) and not m.is_water(c) and not m.is_pit(c) and not m.is_void(c) and not avoid.has(c):
			if m.get_height(c) == target_h:
				return {"area": front.id, "cell": c}
			if fallback.x < 0:
				fallback = c
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not m.in_bounds(n) or (n - start).abs().x > 5 or (n - start).abs().y > 5:
				continue
			if m.is_wall(n) or m.is_water(n) or m.is_pit(n) or m.is_void(n):
				continue
			if absi(m.get_height(n) - m.get_height(c)) > 1:
				continue
			seen[n] = true
			todo.append(n)
	return {"area": front.id, "cell": fallback if fallback.x >= 0 else mid + inward}
