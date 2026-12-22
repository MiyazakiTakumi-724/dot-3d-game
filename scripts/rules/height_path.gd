class_name HeightPath
extends RefCounted
## 高さを考えた道さがし（2026-12-22 の見直し）【提案】。敵とボスが、高い所にいる主人公の所まで段を回りこんで登り、
## 撃つ敵が、撃ちおろせる高い所をさがすのに使う。
## 高い所を取るのは強いが、そこにずっといられるわけではない（敵も高さを取り返しに来る）、というのがねらい。

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## 回り道の長さの上限（マス）。これより遠回りになるなら追わない
const MAX_STEPS := 36

## 歩けるマスか（壁・奈落・水・入らないマスでない）。
static func open(map: HeightMap, c: Vector2i, forbidden: Dictionary) -> bool:
	return map.in_bounds(c) and not (map.is_wall(c) or map.is_pit(c) or map.is_water(c) or forbidden.has(c))

## 高さ h から高さ nh へ1歩で移れるか（登りは climb 段、下りは drop 段まで）。
static func can_step(h: int, nh: int, climb: int, drop: int) -> bool:
	return nh - h <= climb and h - nh <= drop

## from から to まで、まっすぐ歩いて行けるか。通るマスを1つずつ、段差も入れて調べる。
static func straight(map: HeightMap, from: Vector2, to: Vector2, climb: int, forbidden := {}) -> bool:
	var d := to - from
	var n := maxi(1, ceili(d.length() / 4.0))
	var c := HeightMap.world_to_cell(from)
	for i in range(1, n + 1):
		var nc := HeightMap.world_to_cell(from + d * (float(i) / n))
		if nc == c:
			continue
		if not open(map, nc, forbidden) or absi(map.get_height(nc) - map.get_height(c)) > climb:
			return false
		c = nc
	return true

## start から goal までの一番短い道（start は入れず、goal で終わる）。行けないか、遠回りすぎるなら空。
static func find(map: HeightMap, start: Vector2i, goal: Vector2i, climb: int, drop: int, forbidden := {}, max_steps := MAX_STEPS) -> Array[Vector2i]:
	return _search(map, start, climb, drop, forbidden, max_steps, func(c: Vector2i) -> bool: return c == goal)

## 撃つ敵のための高い所：target の高さ以上で、target から near〜far（px）離れた一番近いマスまでの道。なければ空。
static func find_high_ground(map: HeightMap, start: Vector2i, target: Vector2, target_h: int, near: float, far: float,
		climb: int, drop: int, forbidden := {}, max_steps := MAX_STEPS) -> Array[Vector2i]:
	return _search(map, start, climb, drop, forbidden, max_steps, func(c: Vector2i) -> bool:
		if map.get_height(c) < target_h:
			return false
		var d := HeightMap.cell_center(c).distance_to(target)
		return d >= near and d <= far)

static func _search(map: HeightMap, start: Vector2i, climb: int, drop: int, forbidden: Dictionary, max_steps: int, done: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not map.in_bounds(start):
		return out
	var from := {start: start}
	var line: Array[Vector2i] = [start]
	for step in max_steps:
		var next: Array[Vector2i] = []
		for c in line:
			var h := map.get_height(c)
			for d in DIRS:
				var n := c + d
				if from.has(n) or not open(map, n, forbidden) or not can_step(h, map.get_height(n), climb, drop):
					continue
				from[n] = c
				if done.call(n):
					while n != start:
						out.push_front(n)
						n = from[n]
					return out
				next.append(n)
		if next.is_empty():
			break
		line = next
	return out
