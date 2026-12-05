class_name Hook
extends RefCounted
## 鉤縄（2026-11-26 独自の開発1。テラリアの鉤縄から）。R でカーソルの所へ投げる。
## ・1〜3段高い地面（届くのは RANGE まで）にかかると、そこへ体を引き上げる。高い所を素早く取れる。
## ・敵にかかると、その敵を手前へ引き寄せる。高い所にいる敵は段差から引きずり下ろされ、落ちた段数で痛い（EnemyWalker.knock）。
##   飛ぶ敵・重い敵（黒騎士・擬態箱）は動かない。下から上へは攻撃できない決まりでも、引き下ろしてから斬れる。
## はじまりの町でセナと話してもらえる（大事な物。死んでも墓石に入らない）。

const ID := "hook"
const RANGE := 56.0
const MAX_UP := 3
const COOLDOWN := 1.0
const PULL_TIME := 0.32
## 敵を引き寄せて、主人公からこの距離で止める
const PULL_STOP := 14.0

var cooldown := 0.0

func update(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)

func is_ready() -> bool:
	return cooldown <= 0.0

func use() -> void:
	cooldown = COOLDOWN

## aim（地面の点）のマスへ体を引き上げられるなら、そのマス。だめなら (-1, -1)。
## 記憶の足場・高台（blocked_cells）と、川・奈落・壁・仕掛けを越える経路は禁止する。
static func ledge(map: HeightMap, from_pos: Vector2, from_h: int, aim: Vector2, blocked_cells: Dictionary = {}) -> Vector2i:
	var c := HeightMap.world_to_cell(aim)
	var none := Vector2i(-1, -1)
	if not map.in_bounds(c) or map.is_wall(c) or map.is_pit(c) or map.is_water(c) or map.is_void(c) or map.get_blocker(c) != HeightMap.Blocker.NONE:
		return none
	if blocked_cells.has(c):
		return none
	var h := map.get_height(c)
	if h <= from_h or h > from_h + MAX_UP:
		return none
	var to_pos := HeightMap.cell_center(c)
	if from_pos.distance_to(to_pos) > RANGE:
		return none
	if not _path_clear(map, from_pos, from_h, c, h, blocked_cells):
		return none
	return c

static func _corner_ok(map: HeightMap, cell: Vector2i, blocked_cells: Dictionary) -> bool:
	return map.in_bounds(cell) and not map.is_void(cell) and not map.is_pit(cell) \
		and not map.is_water(cell) and not map.is_wall(cell) \
		and map.get_blocker(cell) == HeightMap.Blocker.NONE and not blocked_cells.has(cell)

static func _step_cell_ok(map: HeightMap, cell: Vector2i, _from_h: int, target_h: int, blocked_cells: Dictionary) -> bool:
	if not _corner_ok(map, cell, blocked_cells):
		return false
	return map.get_height(cell) <= target_h

static func _path_clear(map: HeightMap, from_pos: Vector2, from_h: int, to_cell: Vector2i, target_h: int, blocked_cells: Dictionary) -> bool:
	var from_cell := HeightMap.world_to_cell(from_pos)
	var to_pos := HeightMap.cell_center(to_cell)
	var dist := from_pos.distance_to(to_pos)
	var steps := maxi(4, int(ceilf(dist / 4.0)))
	var prev := from_cell
	for i in range(1, steps + 1):
		var p := from_pos.lerp(to_pos, float(i) / float(steps))
		var cur := HeightMap.world_to_cell(p)
		if cur == prev:
			continue
		if absi(cur.x - prev.x) == 1 and absi(cur.y - prev.y) == 1:
			if not _corner_ok(map, Vector2i(prev.x, cur.y), blocked_cells) or not _corner_ok(map, Vector2i(cur.x, prev.y), blocked_cells):
				return false
		if cur != from_cell and cur != to_cell and not _step_cell_ok(map, cur, from_h, target_h, blocked_cells):
			return false
		prev = cur
	return true

## 高さを無視して、水・壁・仕掛けを越えずにたどり着けるマスの集合。
static func open_region(map: HeightMap, start: Vector2i, extra_blocked: Dictionary = {}) -> Dictionary:
	var seen := {}
	if not map.in_bounds(start):
		return seen
	seen[start] = true
	var q: Array[Vector2i] = [start]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var n: Vector2i = c + d
			if seen.has(n) or not map.in_bounds(n):
				continue
			if map.is_void(n) or map.is_pit(n) or map.is_water(n) or map.is_wall(n):
				continue
			if map.get_blocker(n) != HeightMap.Blocker.NONE or extra_blocked.has(n):
				continue
			seen[n] = true
			q.append(n)
	return seen

## 敵に届くか。
static func reaches(from_pos: Vector2, enemy_pos: Vector2) -> bool:
	return from_pos.distance_to(enemy_pos) <= RANGE
